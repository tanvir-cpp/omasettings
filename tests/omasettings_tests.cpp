#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLocalServer>
#include <QLocalSocket>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickItem>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QRegularExpression>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QtTest>

#include "backend.h"
#include "theme.h"
#include "translator.h"

namespace {

bool write(const QString &path, const QByteArray &contents) {
    QFile file(path);
    return file.open(QIODevice::WriteOnly) && file.write(contents) == contents.size();
}

int lines(const QString &path) {
    QFile file(path);
    return file.open(QIODevice::ReadOnly) ? file.readAll().count('\n') : 0;
}

// The window's item with this objectName. What a Repeater, ListView or Loader
// makes isn't a QObject child of the window, so findChild never finds it; walk
// the items instead. Popups aren't items: find those with findChild.
QQuickItem *item(QQuickItem *from, const QString &name) {
    for (auto *child : from->childItems()) {
        if (child->objectName() == name)
            return child;
        if (auto *found = item(child, name))
            return found;
    }
    return nullptr;
}

// A hyprctl that answers with response.json beside it and counts its calls.
QString fakeHyprctl(const QString &directory) {
    const QString command = directory + "/hyprctl";
    write(command, "#!/bin/bash\necho >> '" + directory.toUtf8() + "/calls'\ncat '" + directory.toUtf8()
                       + "/response.json'\n");
    QFile::setPermissions(command, QFile::ReadOwner | QFile::WriteOwner | QFile::ExeOwner);
    return command;
}

QJsonObject readCatalog(const QString &path) {
    QFile file(path);
    return file.open(QIODevice::ReadOnly) ? QJsonDocument::fromJson(file.readAll()).object() : QJsonObject();
}

// The placeholders in a text, sorted: %1 to %99, and the count (%n, %Ln).
QStringList placeholders(const QString &text) {
    static const QRegularExpression placeholder("%L?(?:[1-9][0-9]?|n)");
    QStringList found;
    for (auto it = placeholder.globalMatch(text); it.hasNext();)
        found << it.next().captured();
    found.sort();
    return found;
}

// Every text the sources hand to qsTr() or tr(), and whether a call passes it
// a count. It walks the code a token at a time, so a string never hides a
// comment or the other way round, C++'s adjacent literals join, and QML's
// single quotes count. A text that isn't a literal can't be in a catalog.
QMap<QString, bool> translatables(const QString &folder, QStringList *problems) {
    QMap<QString, bool> found;
    for (const QFileInfo &info : QDir(folder).entryInfoList({"*.qml", "*.js", "*.cpp", "*.h"}, QDir::Files)) {
        QFile file(info.filePath());
        if (!file.open(QIODevice::ReadOnly))
            continue;
        const QString code = QString::fromUtf8(file.readAll());
        qsizetype i = 0;
        auto literal = [&](QString *text) {
            const QChar quote = code[i++];
            for (; i < code.size() && code[i] != quote; ++i) {
                if (code[i] == '\\' && i + 1 < code.size()) {
                    const QChar escaped = code[++i];
                    const int digits = escaped == 'u' ? 4 : escaped == 'x' ? 2 : 0;
                    bool hex = false;
                    const ushort unit = code.mid(i + 1, digits).toUShort(&hex, 16);
                    if (digits && hex) {
                        *text += QChar(unit);
                        i += digits;
                    } else {
                        *text += escaped == 'n' ? QChar('\n') : escaped == 't' ? QChar('\t') : escaped;
                    }
                } else {
                    *text += code[i];
                }
            }
            ++i;
        };
        auto skipSpace = [&] {
            while (i < code.size() && code[i].isSpace())
                ++i;
        };
        while (i < code.size()) {
            const QChar c = code[i];
            if (code.mid(i, 2) == "//") {
                i = code.indexOf('\n', i);
                if (i < 0)
                    break;
            } else if (code.mid(i, 2) == "/*") {
                i = code.indexOf("*/", i + 2);
                if (i < 0)
                    break;
                i += 2;
            } else if (c == '"' || c == '\'') {
                QString skipped;
                literal(&skipped);
            } else if (c.isLetter() || c == '_') {
                const qsizetype start = i;
                while (i < code.size() && (code[i].isLetterOrNumber() || code[i] == '_'))
                    ++i;
                const QString word = code.mid(start, i - start);
                skipSpace();
                if ((word != "qsTr" && word != "tr") || i >= code.size() || code[i] != '(')
                    continue;
                ++i;
                skipSpace();
                if (i >= code.size() || (code[i] != '"' && code[i] != '\'')) {
                    *problems << info.fileName() + ": not a literal: " + code.mid(start, 40);
                    continue;
                }
                QString text;
                do {
                    literal(&text);
                    skipSpace();
                } while (i < code.size() && code[i] == '"');
                // The arguments after the text, to the call's closing parenthesis.
                int depth = 0, commas = 0;
                while (i < code.size()) {
                    const QChar d = code[i];
                    if (d == '"' || d == '\'') {
                        QString skipped;
                        literal(&skipped);
                        continue;
                    }
                    if (d == '(' || d == '[' || d == '{')
                        ++depth;
                    else if ((d == ')' || d == ']' || d == '}') && depth-- == 0)
                        break;
                    else if (d == ',' && depth == 0)
                        ++commas;
                    ++i;
                }
                found[text] = found.value(text) || commas >= 2;
            } else {
                ++i;
            }
        }
    }
    return found;
}

// The stand-in system in tests/system, with its own state and call log for
// each test, so nothing here reads or changes the machine it runs on.
struct System {
    QTemporaryDir dir;
    Backend::Options options;

    System() {
        options.binDirectory = QFileInfo(QFINDTESTDATA("system/omarchy")).absolutePath();
        options.home = dir.path();
        options.themeRoots = {options.binDirectory + "/themes"};
        QDir().mkpath(dir.path() + "/state");
        qputenv("OMASETTINGS_STATE", (dir.path() + "/state").toUtf8());
        qputenv("OMASETTINGS_LOG", (dir.path() + "/log").toUtf8());
    }

    // An answer the stand-ins give from now on.
    bool set(const QString &name, const QByteArray &value) const { return write(dir.path() + "/state/" + name, value); }

    // Every command run so far that changes something: the ones the pages only read with are left out.
    QStringList log() const {
        QFile file(dir.path() + "/log");
        return file.open(QIODevice::ReadOnly) ? QString::fromUtf8(file.readAll()).split('\n', Qt::SkipEmptyParts)
                                              : QStringList();
    }
};

// The real window on the stand-in system, with a language and theme of its own
// so it never depends on the desktop's.
struct App {
    QTemporaryDir dir;
    Translator translator{dir.path() + "/language"};
    Theme theme{dir.path()};
    System system;
    Backend backend{system.options};
    QStringList warnings;
    QQmlApplicationEngine engine;
    QQuickWindow *window = nullptr;

    App() {
        QCoreApplication::installTranslator(&translator);
        QObject::connect(&engine, &QQmlEngine::warnings, &engine, [this](const QList<QQmlError> &errors) {
            for (const auto &error : errors)
                warnings << error.toString();
        });
        engine.rootContext()->setContextProperty("translator", &translator);
        engine.rootContext()->setContextProperty("theme", &theme);
        engine.rootContext()->setContextProperty("backend", &backend);
        engine.load(QUrl("qrc:/Main.qml"));
        if (!engine.rootObjects().isEmpty())
            window = qobject_cast<QQuickWindow *>(engine.rootObjects().first());
    }
    ~App() { QCoreApplication::removeTranslator(&translator); }

    bool open() {
        if (!window || !QTest::qWaitForWindowExposed(window))
            return false;
        window->requestActivate();
        return QTest::qWaitForWindowActive(window) && settled();
    }
    // The page has been read, and nothing asked for is still running.
    bool settled() {
        return QTest::qWaitFor([this] {
            return backend.busy().isEmpty() && backend.section(current())->value("loaded").toBool()
                && !backend.section(current())->value("reading").toBool();
        }, 10000);
    }
    QString current() const { return window->property("current").toString(); }
    bool show(const QString &page) {
        QMetaObject::invokeMethod(window, "show", Q_ARG(QVariant, page));
        return current() == page && settled();
    }
    QQuickItem *find(const QString &name) const { return item(window->contentItem(), name); }
    // A dialog of the page being shown.
    QObject *dialog(const QString &name) const {
        auto *page = find("page")->property("item").value<QObject *>();
        return page ? page->findChild<QObject *>(name) : nullptr;
    }
    bool click(const QString &name) {
        if (!QTest::qWaitFor([&] { return find(name) && find(name)->isVisible(); }))
            return false;
        auto *on = find(name);
        QTest::mouseClick(window, Qt::LeftButton, {},
                          on->mapToScene(QPointF(on->width() / 2, on->height() / 2)).toPoint());
        return true;
    }
};

// The titles of every setting that can be seen under an item.
QStringList titles(QQuickItem *from) {
    QStringList found;
    for (auto *child : from->childItems()) {
        if (!child->isVisible())
            continue;
        if (child->property("isSettingRow").toBool())
            found << child->property("title").toString();
        found << titles(child);
    }
    return found;
}

bool loaded(Backend &backend, const QString &section) {
    backend.refresh(section);
    return QTest::qWaitFor([&] { return backend.section(section)->value("loaded").toBool(); }, 10000);
}

} // namespace

class SettingsTests : public QObject {
    Q_OBJECT

private slots:
    void initTestCase() { QQuickStyle::setStyle("Material"); }

    void sectionsReadTheSystem() {
        System system;
        Backend backend(system.options);

        QVERIFY(loaded(backend, "network"));
        QCOMPARE(backend.network()->value("wifi").toMap().value("ssid").toString(), QString("Workshop"));
        QCOMPARE(backend.network()->value("networks").toList().size(), 4);
        QCOMPARE(backend.network()->value("ethernet").toList().size(), 1);

        QVERIFY(loaded(backend, "sound"));
        const QVariantList outputs = backend.sound()->value("outputs").toList();
        QCOMPARE(outputs.size(), 2);
        QCOMPARE(outputs.first().toMap().value("volume").toInt(), 45);
        QCOMPARE(outputs.first().toMap().value("port").toString(), QString("Speakers"));
        // The monitor of the speakers is not a microphone.
        QCOMPARE(backend.sound()->value("inputs").toList().size(), 2);
        QCOMPARE(backend.sound()->value("output").toString(), QString("speakers"));

        QVERIFY(loaded(backend, "display"));
        const QVariantList monitors = backend.display()->value("monitors").toList();
        QCOMPARE(monitors.size(), 2);
        QCOMPARE(monitors.last().toMap().value("mode").toString(), QString("3840x2160@60.00Hz"));
        QCOMPARE(monitors.last().toMap().value("rotation").toInt(), 90);
        QCOMPARE(monitors.last().toMap().value("modes").toStringList().size(), 2);
        QCOMPARE(backend.display()->value("textSize").toInt(), 12);
        QCOMPARE(backend.display()->value("brightness").toInt(), 70);

        QVERIFY(loaded(backend, "power"));
        QCOMPARE(backend.power()->value("profiles").toMap().value("active").toString(), QString("balanced"));
        QCOMPARE(backend.power()->value("profiles").toMap().value("available").toStringList().size(), 3);
        QCOMPARE(backend.power()->value("screensaver").toBool(), true);

        QVERIFY(loaded(backend, "appearance"));
        const QVariantList themes = backend.appearance()->value("themes").toList();
        QCOMPARE(themes.size(), 3);
        QCOMPARE(themes.first().toMap().value("name").toString(), QString("Catppuccin Latte"));
        QCOMPARE(themes.first().toMap().value("light").toBool(), true);
        QCOMPARE(themes.last().toMap().value("accent").toString(), QString("#7aa2f7"));

        QVERIFY(loaded(backend, "apps"));
        QCOMPARE(backend.apps()->value("installed").toMap().value("chromium").toBool(), true);
        QCOMPARE(backend.apps()->value("installed").toMap().value("chrome").toBool(), false);

        QVERIFY(loaded(backend, "input"));
        QCOMPARE(backend.input()->value("touchpad").toBool(), true);
        QCOMPARE(backend.input()->value("layout").toString(), QString("us,dk"));

        QVERIFY(loaded(backend, "region"));
        QCOMPARE(backend.region()->value("languages").toList().size(), 6);
        QCOMPARE(backend.region()->value("timezone").toString(), QString("Europe/Copenhagen"));

        QVERIFY(loaded(backend, "about"));
        QCOMPARE(backend.about()->value("machine").toMap().value("hostname").toString(), QString("workshop"));
        QCOMPARE(backend.about()->value("channel").toString(), QString("stable"));

        QVERIFY(loaded(backend, "desktop"));
        QCOMPARE(backend.desktop()->value("silenced").toBool(), false);
        QVERIFY(loaded(backend, "security"));
        QCOMPARE(backend.security()->value("fingerprint").toBool(), true);
        QCOMPARE(backend.security()->value("sshd").toBool(), false);
        QCOMPARE(backend.security()->value("sshAgent").toBool(), true);

        QCOMPARE(backend.network()->value("band").toMap().value("available").toStringList(), QStringList({"2.4", "5"}));
        QCOMPARE(backend.sound()->value("tunable").toBool(), true);
        QCOMPARE(backend.input()->value("backlight").toInt(), 33);
        QCOMPARE(backend.power()->value("chargeLimit").toString(), QString("on"));
        QCOMPARE(backend.apps()->value("agent").toString(), QString("claude"));
    }

    void anUpdateCheckSaysWhatItFound_data() {
        QTest::addColumn<QByteArray>("answer");
        QTest::addColumn<QString>("state");
        QTest::addColumn<QString>("detail");
        QTest::newRow("waiting") << QByteArray("0") << "available" << "omarchy 4.6.3-1 -> 4.6.4-1";
        QTest::newRow("none") << QByteArray("1") << "current" << "";
        // Offline is not the same as up to date.
        QTest::newRow("could not check") << QByteArray("2") << "unknown" << "";
    }
    void anUpdateCheckSaysWhatItFound() {
        QFETCH(QByteArray, answer);
        System system;
        QVERIFY(system.set("update", answer));
        Backend backend(system.options);
        // Opening About is what asks.
        backend.refresh("about");
        QTRY_VERIFY(backend.updates()->value("loaded").toBool());
        const QVariantMap update = backend.updates()->value("update").toMap();
        QTEST(update.value("state").toString(), "state");
        QTEST(update.value("detail").toString(), "detail");
    }

    void quickClicksEndWhereTheyWereLeft_data() {
        // The commands behind these only flip, so a click that is dropped
        // while another runs would leave the opposite of what is shown.
        QTest::addColumn<QString>("section");
        QTest::addColumn<QString>("key");
        QTest::addColumn<int>("clicks");
        for (int clicks = 1; clicks <= 5; ++clicks) {
            for (const auto &[section, key] : {std::pair("display", "nightlight"), {"power", "screensaver"},
                                               {"desktop", "silenced"}})
                QTest::addRow("%s %d", key, clicks) << section << key << clicks;
        }
    }
    void quickClicksEndWhereTheyWereLeft() {
        QFETCH(QString, section);
        QFETCH(QString, key);
        QFETCH(int, clicks);
        System system;
        Backend backend(system.options);
        QVERIFY(loaded(backend, section));
        bool wanted = backend.section(section)->value(key).toBool();
        for (int i = 0; i < clicks; ++i) {
            wanted = !wanted;
            QVERIFY(backend.run(section + '.' + key, {wanted}));
        }
        QTRY_VERIFY_WITH_TIMEOUT(backend.busy().isEmpty(), 10000);
        // What the system says, read by a backend that was never told.
        Backend fresh(system.options);
        QVERIFY(loaded(fresh, section));
        QCOMPARE(fresh.section(section)->value(key).toBool(), wanted);
        QVERIFY(backend.error().isEmpty());
    }

    void changesRunTheirCommands_data() {
        QTest::addColumn<QString>("action");
        QTest::addColumn<QVariantList>("arguments");
        QTest::addColumn<QString>("command");
        const QString terminal = "omarchy launch floating terminal with presentation ";
        const auto row = [](const char *action, const QVariantList &arguments, const QString &command) {
            QTest::addRow("%s %s", action, qPrintable(arguments.value(0).toString())) << action << arguments << command;
        };
        row("network.dns", {"Cloudflare"}, "omarchy dns Cloudflare");
        row("network.dns", {"Custom"}, terminal + "omarchy dns Custom");
        row("network.band", {"5"}, "omarchy network wifi band 5");
        row("network.qr", {}, "omarchy-shell shell summon omarchy.wifiqr");
        row("display.textSize", {9}, "omarchy display text size 9");
        row("display.textSize", {20}, "omarchy display text size 20");
        row("sound.tuning", {false}, "omarchy audio tuning off");
        row("input.touchscreen", {false}, "omarchy device touchscreen off");
        row("input.backlight", {"up"}, "omarchy brightness keyboard --no-osd up");
        row("input.layouts", {}, "omarchy setup keyboard");
        row("appearance.gaps", {false}, "omarchy hyprland toggle window-no-gaps on");
        row("appearance.gaps", {true}, "omarchy hyprland toggle window-no-gaps off");
        row("appearance.animations", {false}, "omarchy toggle animations off");
        row("appearance.intros", {false}, "omarchy theme bg intro disable");
        row("desktop.square", {true}, "omarchy hyprland toggle single-window-aspect-ratio on");
        row("power.chargeLimit", {"once"}, "omarchy battery limit once");
        row("apps.agent", {"codex"}, "omarchy default agent --select codex");
        row("apps.agent", {"hermes"}, "omarchy default agent hermes");
        row("apps.dictation", {"voxtype"}, "omarchy default dictation voxtype");
        row("region.cjk", {"jp"}, "omarchy font cjk jp");
        row("security.password", {}, terminal + "omarchy drive password --login");
        row("security.sshd", {true}, terminal + "omarchy setup security sshd");
        row("security.sshd", {false}, terminal + "omarchy remove security sshd");
        row("about.channel", {"edge"}, terminal + "omarchy channel set edge");
        row("about.firmware", {}, terminal + "omarchy update firmware");
    }
    void changesRunTheirCommands() {
        QFETCH(QString, action);
        QFETCH(QVariantList, arguments);
        QFETCH(QString, command);
        System system;
        Backend backend(system.options);
        QVERIFY(backend.run(action, arguments));
        QTRY_VERIFY_WITH_TIMEOUT(backend.busy().isEmpty(), 10000);
        QVERIFY2(system.log().contains(command), qPrintable(system.log().join('\n')));
        QVERIFY2(backend.error().isEmpty(), qPrintable(backend.error()));
    }

    void aBackgroundIsOneOfThoseOnOffer() {
        System system;
        Backend::Options options = system.options;
        // The stand-in system's own theme, with its backgrounds.
        options.home = options.binDirectory;
        Backend backend(options);
        QVERIFY(loaded(backend, "appearance"));
        const QVariantList offered = backend.appearance()->value("backgrounds").toList();
        QCOMPARE(offered.size(), 4);
        const QString path = offered.last().toMap().value("path").toString();
        QVERIFY(!backend.run("appearance.background", {"/etc/passwd"}));
        QVERIFY(!backend.run("appearance.background", {QString()}));
        QVERIFY(backend.run("appearance.background", {path}));
        QTRY_VERIFY(system.log().contains("omarchy theme bg set " + path));
        QTRY_VERIFY(backend.busy().isEmpty());
        QTRY_COMPARE(backend.appearance()->value("backgroundPath").toString(), path);
    }

    void aTimeZoneNeedsNoPasswordUnlessItMust() {
        System system;
        Backend backend(system.options);
        QVERIFY(backend.run("region.timezone", {"Asia/Tokyo"}));
        QTRY_VERIFY(backend.busy().isEmpty());
        QVERIFY(system.log().contains("sudo -n timedatectl set-timezone Asia/Tokyo"));
        QCOMPARE(system.log().count("timedatectl set-timezone Asia/Tokyo"), 1);
        // The bar's clock not being there to refresh is no failure.
        QVERIFY(backend.error().isEmpty());
        QTRY_COMPARE(backend.region()->value("timezone").toString(), QString("Asia/Tokyo"));

        // Refused without a password: timedatectl asks for one itself.
        QVERIFY(system.set("sudo-refuses", ""));
        QVERIFY(backend.run("region.timezone", {"UTC"}));
        QTRY_VERIFY(backend.busy().isEmpty());
        QVERIFY(system.log().contains("timedatectl set-timezone UTC"));
        QVERIFY(backend.error().isEmpty());
        QTRY_COMPARE(backend.region()->value("timezone").toString(), QString("UTC"));
    }

    void aChangeRunsItsCommandAndReadsBack() {
        System system;
        Backend backend(system.options);
        QVERIFY(loaded(backend, "desktop"));
        QCOMPARE(backend.desktop()->value("barPosition").toString(), QString("top"));

        QSignalSpy settled(&backend, &Backend::settled);
        QVERIFY(backend.run("desktop.barPosition", {"bottom"}));
        // Shown at once, before the command has answered.
        QCOMPARE(backend.desktop()->value("barPosition").toString(), QString("bottom"));
        QVERIFY(backend.busy().contains("desktop.barPosition"));
        QVERIFY(settled.wait(10000));
        QVERIFY(backend.busy().isEmpty());
        QVERIFY(system.log().contains("omarchy bar position bottom"));
        QCOMPARE(backend.desktop()->value("barPosition").toString(), QString("bottom"));
        QVERIFY(backend.error().isEmpty());
    }

    void refusesWhatItDoesNotKnow() {
        System system;
        Backend backend(system.options);
        QVERIFY(!backend.run("nothing.real"));
        QVERIFY(!backend.run("desktop.barPosition", {"sideways"}));
        QVERIFY(!backend.run("bluetooth.connect", {"--help"}));
        QVERIFY(!backend.run("appearance.theme", {"--force"}));
        // The time zone ends up on a shell line, so it is held to a strict shape.
        QVERIFY(!backend.run("region.timezone", {"UTC; touch /tmp/owned"}));
        QVERIFY(!backend.run("display.mode", {"DP-1", "huge"}));
        QVERIFY(!backend.run("display.textSize", {8}));
        QVERIFY(!backend.run("display.textSize", {21}));
        QVERIFY(!backend.run("network.dns", {"Custom; reboot"}));
        QVERIFY(!backend.run("network.band", {"--help"}));
        QVERIFY(!backend.run("power.chargeLimit", {true}));
        QVERIFY(!backend.run("apps.agent", {"rm"}));
        QVERIFY(!backend.run("about.channel", {"dev"}));
        QTest::qWait(200);
        QVERIFY(system.log().isEmpty());
        QVERIFY(backend.busy().isEmpty());
    }

    void aPasswordGoesInOnStandardInput() {
        System system;
        Backend backend(system.options);
        QSignalSpy settled(&backend, &Backend::settled);
        QVERIFY(backend.run("network.connect", {"Library", "opensesame"}));
        QVERIFY(settled.wait(10000));
        QVERIFY(backend.error().isEmpty());
        QVERIFY(system.log().contains("omarchy network wifi connect --password-stdin -- Library"));
        QVERIFY(system.log().contains("password opensesame"));

        // A refusal is said in the window, in the command's own words.
        QVERIFY(backend.run("network.connect", {"Library", "guess"}));
        QTRY_COMPARE(backend.error(), QString("Wrong password for Library"));
        backend.clearError();
        QVERIFY(backend.error().isEmpty());
    }

    void aDraggedSliderSendsOnlyItsLatestValue() {
        System system;
        Backend backend(system.options);
        QVERIFY(loaded(backend, "sound"));
        QSignalSpy settled(&backend, &Backend::settled);
        for (int volume : {10, 20, 30, 40})
            QVERIFY(backend.run("sound.volume", {"speakers", volume}));
        QTRY_COMPARE_WITH_TIMEOUT(backend.sound()->value("outputs").toList().first().toMap().value("volume").toInt(), 40,
                                  10000);
        QTRY_VERIFY(backend.busy().isEmpty());
        const QStringList log = system.log();
        QVERIFY(log.contains("pactl set-sink-volume speakers 10%"));
        QVERIFY(log.contains("pactl set-sink-volume speakers 40%"));
        QVERIFY(!log.contains("pactl set-sink-volume speakers 20%"));
        QVERIFY(!log.contains("pactl set-sink-volume speakers 30%"));
    }

    void aMissingCommandIsSaidNotHidden() {
        QTemporaryDir empty;
        Backend::Options options;
        options.binDirectory = empty.path();
        options.home = empty.path();
        Backend backend(options);
        QVERIFY(loaded(backend, "network"));
        QVERIFY(backend.network()->value("networks").toList().isEmpty());
        QVERIFY(backend.run("network.wifi", {true}));
        QTRY_COMPARE(backend.error(), QString("omarchy is not installed"));
    }

    void themeFallsBack() {
        QTemporaryDir dir;
        Theme theme(dir.path());
        QCOMPARE(theme.accent(), QColor("#FFD60A"));
        QCOMPARE(theme.accentForeground(), QColor("black"));
        QVERIFY(!theme.light());
        QCOMPARE(theme.radius(), 0);
    }

    void themeReadsThePalette() {
        QTemporaryDir dir;
        QVERIFY(QDir(dir.path()).mkpath("theme"));
        QVERIFY(write(dir.path() + "/theme/colors.toml", "mode = \"light\"\n"
                                                         "theme_type = \"dark\"\n"
                                                         "accent = \"#112233\"\n"
                                                         "bg = #fafafa # paper\n"
                                                         "foreground = '#202020'\n"
                                                         "color1 = \"#aa0000\"\n"));

        Theme theme(dir.path());
        QCOMPARE(theme.accent(), QColor("#112233"));
        QCOMPARE(theme.accentForeground(), QColor("white"));
        QCOMPARE(theme.background(), QColor("#fafafa"));
        QCOMPARE(theme.foreground(), QColor("#202020"));
        QCOMPARE(theme.colors().value("red").value<QColor>(), QColor("#aa0000"));
        QVERIFY(theme.light());
    }

    void themeFollowsTheTextSize() {
        QTemporaryDir dir, config;
        const QString shell = config.path() + "/shell.toml";
        QVERIFY(QDir(dir.path()).mkpath("theme"));
        Theme theme(dir.path(), nullptr, {}, {}, shell);
        QCOMPARE(theme.textSize(), 12);
        QVERIFY(write(dir.path() + "/theme/shell.toml", "[font]\nbase-size = 13\n"));
        QTRY_COMPARE(theme.textSize(), 13);
        // The user's own wins over the theme's, and only [font] counts.
        QVERIFY(write(shell, "[bar]\nbase-size = 18\n[font]\nfamily = \"Inter\"\nbase-size = 16 # px\n"));
        QTRY_COMPARE(theme.textSize(), 16);
        QVERIFY(write(shell, "[font]\nbase-size = 400\n"));
        QTRY_COMPARE(theme.textSize(), 20);
    }

    void themeAsksHyprlandAgainOnlyWhenItReloads() {
        // The fake Hyprland lives outside the theme directory, whose changes
        // the Theme also follows.
        QTemporaryDir dir, hypr;
        const QString command = fakeHyprctl(hypr.path());
        QVERIFY(write(hypr.filePath("response.json"), "{\"int\":4}"));
        QLocalServer events;
        QVERIFY(events.listen(hypr.filePath("events.sock")));

        // Once on start, and once more when the event socket connects.
        Theme theme(dir.path(), nullptr, command, events.fullServerName());
        QTRY_VERIFY(events.hasPendingConnections());
        QLocalSocket *hyprland = events.nextPendingConnection();
        QTRY_COMPARE(lines(hypr.filePath("calls")), 2);
        QTRY_COMPARE(theme.radius(), 4);

        QVERIFY(write(hypr.filePath("response.json"), "{\"int\":10}"));
        QTest::qWait(300);
        QCOMPARE(lines(hypr.filePath("calls")), 2);
        // Events arrive in pieces; only a whole configreloaded line counts.
        hyprland->write("activewindow>>kitty,~\nconfigrel");
        hyprland->flush();
        QTest::qWait(100);
        QCOMPARE(lines(hypr.filePath("calls")), 2);
        hyprland->write("oaded>>\n");
        QTRY_COMPARE(theme.radius(), 10);
        QCOMPARE(lines(hypr.filePath("calls")), 3);
    }

    void themeReachesHyprlandOnceItListens() {
        QTemporaryDir dir, hypr;
        const QString command = fakeHyprctl(hypr.path());
        QVERIFY(write(hypr.filePath("response.json"), "{\"int\":4}"));
        Theme theme(dir.path(), nullptr, command, hypr.filePath("events.sock"));
        QTRY_COMPARE(theme.radius(), 4);

        QVERIFY(write(hypr.filePath("response.json"), "{\"int\":8}"));
        QLocalServer events;
        QVERIFY(events.listen(hypr.filePath("events.sock")));
        QTRY_VERIFY_WITH_TIMEOUT(events.hasPendingConnections(), 5000);
        QTRY_COMPARE(theme.radius(), 8);
    }

    void translatorFallsBackToEnglish() {
        QTemporaryDir dir;
        Translator translator(dir.path() + "/language", dir.path());
        QCOMPARE(translator.language(), QString("en"));
        QVERIFY(translator.translate("Main", "Save").isNull());
    }

    void translatorFollowsTheLanguageFile() {
        QTemporaryDir dir;
        QVERIFY(write(dir.path() + "/language", "pt-BR\n"));
        QVERIFY(write(dir.path() + "/pt.json", R"({"Save": "Guardar", "Open": "Abrir"})"));
        QVERIFY(write(dir.path() + "/pt-BR.json", R"({"Save": "Salvar"})"));

        Translator translator(dir.path() + "/language", dir.path());
        QCOMPARE(translator.language(), QString("pt-BR"));
        QCOMPARE(translator.translate("Main", "Save"), QString("Salvar"));
        QCOMPARE(translator.translate("Main", "Open"), QString("Abrir"));
        QVERIFY(translator.translate("Main", "Quit").isNull());
    }

    void translatorSeesAFirstPick() {
        // Before the first pick there is no ~/.config/omarchy to watch.
        QTemporaryDir dir;
        QVERIFY(write(dir.path() + "/da.json", R"({"Save": "Gem"})"));
        Translator translator(dir.path() + "/omarchy/language", dir.path());
        QVERIFY(QDir(dir.path()).mkpath("omarchy"));
        QVERIFY(write(dir.path() + "/omarchy/language", "da\n"));
        QTRY_COMPARE(translator.translate("Main", "Save"), QString("Gem"));
    }

    void translatorPicksPluralForms() {
        QTemporaryDir dir;
        QVERIFY(write(dir.path() + "/language", "ru\n"));
        QVERIFY(write(dir.path() + "/en.json", R"({"%n clips": {"one": "%n clip", "other": "%n clips"},
                                                   "%n files": {"one": "%n file", "other": "%n files"}})"));
        QVERIFY(write(dir.path() + "/ru.json", R"({"%n clips": {"one": "%n клип", "few": "%n клипа", "many": "%n клипов", "other": "%n клипа"}})"));

        Translator translator(dir.path() + "/language", dir.path());
        QCOMPARE(translator.translate("Main", "%n clips", nullptr, 21), QString("%n клип"));
        QCOMPARE(translator.translate("Main", "%n clips", nullptr, 22), QString("%n клипа"));
        QCOMPARE(translator.translate("Main", "%n clips", nullptr, 25), QString("%n клипов"));
        // An untranslated counted string falls back to English, with English rules.
        QCOMPARE(translator.translate("Main", "%n files", nullptr, 21), QString("%n files"));
    }

    void englishCatalogListsEveryString() {
        // en.json is what translators work from: every text the sources
        // translate is in it, as itself or, when counted, as its English
        // plural forms, and nothing else is.
        const QString sources = QFileInfo(QFINDTESTDATA("../src/Main.qml")).absolutePath();
        QStringList problems;
        const QMap<QString, bool> used = translatables(sources, &problems);
        const QJsonObject english = readCatalog(sources + "/i18n/en.json");
        for (auto it = used.begin(); it != used.end(); ++it) {
            const QJsonValue value = english.value(it.key());
            if (value.isUndefined())
                problems << "missing from en.json: " + it.key();
            else if (it.value() && (value.toObject().keys() != QStringList{"one", "other"}
                                    || value.toObject().value("other").toString() != it.key()))
                problems << "counted, so needs its one and other forms: " + it.key();
            else if (!it.value() && value.toString() != it.key())
                problems << "should be itself: " + it.key();
        }
        for (const QString &key : english.keys())
            if (!used.contains(key))
                problems << "in en.json but no source translates it: " + key;
        QVERIFY2(problems.isEmpty(), qPrintable(problems.join('\n')));
    }

    void catalogsMatchTheEnglishOne() {
        // A catalog may lack a string (it shows in English meanwhile), but what
        // it has translates something in en.json, with the same placeholders,
        // and a counted string has every form its language uses.
        const QString folder = QFileInfo(QFINDTESTDATA("../src/i18n/en.json")).absolutePath();
        const QJsonObject english = readCatalog(folder + "/en.json");
        QStringList problems;
        for (const QFileInfo &file : QDir(folder).entryInfoList({"*.json"}, QDir::Files)) {
            const QString code = file.completeBaseName();
            const QJsonObject catalog = readCatalog(file.filePath());
            if (catalog.isEmpty())
                problems << code + ": not a JSON object, or empty";
            // Some languages reach a form only at a million ("many" in French).
            QSet<QString> categories{"other", Translator::pluralCategory(code, 1000000)};
            for (long long n = 0; n <= 1000; ++n)
                categories << Translator::pluralCategory(code, n);
            for (auto it = catalog.begin(); it != catalog.end(); ++it) {
                const QString where = code + ": " + it.key() + ": ";
                const QJsonValue source = english.value(it.key());
                if (source.isUndefined()) {
                    problems << where + "not in en.json";
                } else if (source.isString()) {
                    if (!it.value().isString() || it.value().toString().isEmpty())
                        problems << where + "needs a translation";
                    else if (placeholders(it.value().toString()) != placeholders(it.key()))
                        problems << where + "has other placeholders than the English";
                } else {
                    const QJsonObject forms = it.value().toObject();
                    const QStringList wanted = placeholders(source.toObject().value("other").toString());
                    for (const QString &category : categories)
                        if (forms.value(category).toString().isEmpty())
                            problems << where + "needs its " + category + " form";
                    // A form other than "other" may say its number in words.
                    for (auto form = forms.begin(); form != forms.end(); ++form) {
                        const QStringList has = placeholders(form.value().toString());
                        QStringList needed = wanted;
                        if (form.key() != "other")
                            needed.removeIf([&](const QString &p) { return p.endsWith('n') && !has.contains(p); });
                        if (has != needed)
                            problems << where + form.key() + " has other placeholders than the English";
                    }
                }
            }
        }
        QVERIFY2(problems.isEmpty(), qPrintable(problems.join('\n')));
    }

    void windowLoadsAndAnswersTheKeyboard() {
        App app;
        QVERIFY(app.open());
        auto *window = app.window;
        Backend &backend = app.backend;
        System &system = app.system;

        // Every page is in the sidebar, and the first one is read on opening.
        auto *menu = item(window->contentItem(), "menu");
        QVERIFY(menu);
        QCOMPARE(menu->property("count").toInt(), 12);
        QCOMPARE(window->property("current").toString(), QString("network"));
        QTRY_VERIFY(backend.network()->value("loaded").toBool());

        // The switch on the page turns Wi-Fi off for real, and shows what the system then says.
        auto *toggle = item(window->contentItem(), "wifiToggle");
        QVERIFY(toggle);
        QTRY_COMPARE(toggle->property("checked").toBool(), true);
        QTest::mouseClick(window, Qt::LeftButton, {}, toggle->mapToScene(QPointF(toggle->width() / 2, toggle->height() / 2)).toPoint());
        QCOMPARE(toggle->property("shown").toBool(), false);
        QTRY_VERIFY(system.log().contains("omarchy network wifi off"));
        QTRY_COMPARE(toggle->property("checked").toBool(), false);

        // Arrows move between pages, each read as it is shown.
        QTest::keyClick(window, Qt::Key_Down);
        QCOMPARE(window->property("current").toString(), QString("bluetooth"));
        QTRY_VERIFY(backend.bluetooth()->value("loaded").toBool());
        QTRY_VERIFY(item(window->contentItem(), "bluetoothToggle"));
        QTest::keyClick(window, Qt::Key_Up);
        QCOMPARE(window->property("current").toString(), QString("network"));

        // Searching narrows the sidebar and lands on what is left; single keys
        // type into the field instead of quitting or switching pages.
        QTest::keyClick(window, '/');
        auto *search = item(window->contentItem(), "search");
        QVERIFY(search);
        QTRY_VERIFY(search->hasActiveFocus());
        for (const char key : QByteArray("volume"))
            QTest::keyClick(window, key);
        QCOMPARE(search->property("text").toString(), QString("volume"));
        QCOMPARE(menu->property("count").toInt(), 1);
        QCOMPARE(window->property("current").toString(), QString("sound"));
        QTRY_VERIFY(item(window->contentItem(), "volume"));
        QTest::keyClick(window, Qt::Key_Escape);
        QCOMPARE(search->property("text").toString(), QString());
        QCOMPARE(menu->property("count").toInt(), 12);

        // Every page loads without a warning.
        for (int i = 0; i < 12; ++i) {
            QTest::keyClick(window, Qt::Key_Down);
            QTest::qWait(150);
        }
        QCOMPARE(window->property("current").toString(), QString("about"));
        QTRY_VERIFY(item(window->contentItem(), "hostname"));
        QTRY_COMPARE(item(window->contentItem(), "hostname")->property("text").toString(), QString("workshop"));

        // A long list is searched from its own field, and the pick is applied.
        QTest::keyClick(window, Qt::Key_Up);
        QCOMPARE(window->property("current").toString(), QString("security"));
        QTest::keyClick(window, Qt::Key_Up);
        QCOMPARE(window->property("current").toString(), QString("region"));
        QTRY_VERIFY(item(window->contentItem(), "languageChoice"));
        auto *language = item(window->contentItem(), "languageChoice");
        QTRY_VERIFY(backend.region()->value("loaded").toBool());
        QTest::mouseClick(window, Qt::LeftButton, {}, language->mapToScene(QPointF(20, 10)).toPoint());
        QTRY_VERIFY(language->property("opened").toBool());
        QTRY_VERIFY(item(window->contentItem(), "choiceEntry-ja"));
        // Six languages need no search field; the time zones do.
        QTRY_VERIFY(item(window->contentItem(), "choiceEntry-da"));
        auto *danish = item(window->contentItem(), "choiceEntry-da");
        if (const QString shot = qEnvironmentVariable("OMASETTINGS_TEST_SHOT"); !shot.isEmpty()) {
            QTest::qWait(400);
            window->grabWindow().save(shot);
        }
        QTest::mouseClick(window, Qt::LeftButton, {}, danish->mapToScene(QPointF(20, 10)).toPoint());
        QTRY_VERIFY(system.log().contains("omarchy language da"));
        QTRY_COMPARE(backend.region()->value("language").toString(), QString("da"));
        QTRY_VERIFY(!language->property("showing").toBool());

        auto *help = window->findChild<QObject *>("help");
        QTest::keyClick(window, '?');
        QTRY_VERIFY(help->property("opened").toBool());
        // A Material popup animates out: `opened` drops at once, `visible` after.
        QTest::keyClick(window, Qt::Key_Escape);
        QTRY_VERIFY(!help->property("visible").toBool());

        QTRY_VERIFY(backend.busy().isEmpty());
        QVERIFY2(app.warnings.isEmpty(), qPrintable(app.warnings.join('\n')));
    }

    void searchListsSettingsThatExist() {
        // The search offers settings by name before their page has loaded, so
        // each name has to be the title of a row on that page.
        App app;
        QVERIFY(app.open());
        const QVariantList sections = app.window->property("sections").value<QJSValue>().toVariant().toList();
        QCOMPARE(sections.size(), 12);
        QStringList problems;
        for (const QVariant &section : sections) {
            const QString id = section.toMap().value("id").toString();
            QVERIFY(app.show(id));
            QTRY_VERIFY(!titles(app.find("page")).isEmpty());
            const QStringList shown = titles(app.find("page"));
            for (const QVariant &setting : section.toMap().value("settings").toList())
                if (!shown.contains(setting.toString()))
                    problems << id + " has no " + setting.toString();
        }
        QVERIFY2(problems.isEmpty(), qPrintable(problems.join('\n')));
        QVERIFY2(app.warnings.isEmpty(), qPrintable(app.warnings.join('\n')));
    }

    void quickClicksOnASwitch() {
        App app;
        QVERIFY(app.open());
        QVERIFY(app.show("display"));
        for (int i = 0; i < 3; ++i)
            QVERIFY(app.click("nightlight"));
        QVERIFY(app.find("nightlight"));
        QCOMPARE(app.find("nightlight")->property("shown").toBool(), true);
        QVERIFY(app.settled());
        QTRY_COMPARE(app.find("nightlight")->property("checked").toBool(), true);
        QCOMPARE(app.find("nightlight")->property("shown").toBool(), true);
    }

    void aFailedUpdateCheckIsSaid() {
        App app;
        QVERIFY(app.system.set("update", "2"));
        QVERIFY(app.open());
        QVERIFY(app.show("about"));
        QTRY_VERIFY(app.find("checkUpdates") && app.find("update"));
        QTRY_COMPARE(app.find("checkUpdates")->property("text").toString(), QString("Try again"));
        QVERIFY(!app.find("update")->property("primary").toBool());
        // Trying again finds one.
        QVERIFY(app.system.set("update", "0"));
        QVERIFY(app.click("checkUpdates"));
        QTRY_VERIFY(app.find("update")->property("primary").toBool());
        QVERIFY(!app.find("checkUpdates")->isVisible());
    }

    void theCurrentDeviceIsTicked() {
        App app;
        QVERIFY(app.open());
        QVERIFY(app.show("sound"));
        QTRY_VERIFY(app.find("currentOutput"));
        QTRY_VERIFY(app.find("currentOutput")->isVisible());
        QVERIFY(app.find("currentOutput")->width() > 0);
    }

    void controlsAnswerTheKeyboard() {
        App app;
        QVERIFY(app.open());
        QVERIFY(app.show("power"));
        // Tab reaches every control on the page, in order.
        QStringList reached;
        for (int i = 0; i < 12 && !reached.contains("screensaver"); ++i) {
            QTest::keyClick(app.window, Qt::Key_Tab);
            if (app.window->activeFocusItem())
                reached << app.window->activeFocusItem()->objectName();
        }
        reached.removeAll(QString());
        QCOMPARE(reached.mid(reached.indexOf("profile")),
                 QStringList({"profile", "chargeLimit", "stayAwake", "screensaver"}));
        QTest::keyClick(app.window, Qt::Key_Space);
        QTRY_VERIFY(app.system.log().contains("omarchy toggle screensaver"));

        // The arrows move the choice, not the page.
        app.find("profile")->forceActiveFocus(Qt::TabFocusReason);
        QTest::keyClick(app.window, Qt::Key_Right);
        QTRY_VERIFY(app.system.log().contains("omarchy powerprofiles set autodetect performance"));
        QCOMPARE(app.current(), QString("power"));
        QVERIFY(app.settled());

        // A list opened from the keyboard gives it back when it closes.
        QVERIFY(app.show("apps"));
        QTRY_VERIFY(app.find("browserChoice"));
        auto *browser = app.find("browserChoice");
        browser->forceActiveFocus(Qt::TabFocusReason);
        QTest::keyClick(app.window, Qt::Key_Return);
        QTRY_VERIFY(browser->property("opened").toBool());
        QTest::keyClick(app.window, Qt::Key_Escape);
        QTRY_VERIFY(!browser->property("showing").toBool());
        QTRY_VERIFY(browser->hasActiveFocus());
        QVERIFY2(app.warnings.isEmpty(), qPrintable(app.warnings.join('\n')));
    }

    void aDisplayChangeIsTakenBackUnlessKept() {
        App app;
        QVERIFY(app.open());
        QVERIFY(app.show("display"));
        QTRY_VERIFY(app.find("rotation-DP-1"));
        const QString turned = "omarchy hyprland monitor rotate --monitor DP-1 180";
        const QString back = "omarchy hyprland monitor rotate --monitor DP-1 90";
        QObject *keep = app.dialog("keepDisplay");
        QVERIFY(keep);
        auto turn = [&] { app.find("rotation-DP-1")->forceActiveFocus(Qt::TabFocusReason); QTest::keyClick(app.window, Qt::Key_Right); };

        // Kept.
        turn();
        QTRY_VERIFY(keep->property("opened").toBool());
        QTRY_COMPARE(app.system.log().count(turned), 1);
        QVERIFY(app.click("sheetYes"));
        QTRY_VERIFY(!keep->property("visible").toBool());
        QVERIFY(app.settled());
        QCOMPARE(app.system.log().count(back), 0);

        // Escape takes it back.
        turn();
        QTRY_VERIFY(keep->property("opened").toBool());
        QTest::keyClick(app.window, Qt::Key_Escape);
        QTRY_COMPARE(app.system.log().count(back), 1);
        QTRY_VERIFY(!keep->property("visible").toBool());
        QVERIFY(app.settled());

        // So does nobody answering, as when the display went black.
        turn();
        QTRY_VERIFY(keep->property("opened").toBool());
        QCOMPARE(keep->property("left").toInt(), 15);
        keep->setProperty("left", 1);
        QTRY_COMPARE(app.system.log().count(back), 2);
        QTRY_VERIFY(!keep->property("visible").toBool());
        QVERIFY2(app.warnings.isEmpty(), qPrintable(app.warnings.join('\n')));
    }

    void forgettingAsksFirst() {
        App app;
        QVERIFY(app.open());
        QVERIFY(app.show("bluetooth"));
        const QString forget = "omarchy bluetooth forget AA:BB:CC:00:11:22";
        QVERIFY(app.click("forgetDevice"));
        QTRY_VERIFY(app.find("sheetNo"));
        // Return, on opening, is the answer that keeps it.
        QTRY_VERIFY(app.find("sheetNo")->hasActiveFocus());
        QTest::keyClick(app.window, Qt::Key_Return);
        QTRY_VERIFY(!app.find("sheetNo") || !app.find("sheetNo")->isVisible());
        QVERIFY(!app.system.log().contains(forget));

        QVERIFY(app.click("forgetDevice"));
        QTRY_VERIFY(app.find("sheetYes") && app.find("sheetYes")->isVisible());
        QTRY_VERIFY(app.find("sheetNo")->hasActiveFocus());
        QVERIFY(app.click("sheetYes"));
        QTRY_VERIFY(app.system.log().contains(forget));
        QVERIFY2(app.warnings.isEmpty(), qPrintable(app.warnings.join('\n')));
    }

    void everyPageFitsTheSmallestWindow_data() {
        QTest::addColumn<int>("textSize");
        for (int size : {9, 12, 16, 20})
            QTest::addRow("%d px", size) << size;
    }
    void everyPageFitsTheSmallestWindow() {
        // Whatever the text size, no control runs past the edge of its page.
        QFETCH(int, textSize);
        App app;
        QVERIFY(QDir(app.dir.path()).mkpath("theme"));
        QVERIFY(write(app.dir.path() + "/theme/shell.toml", "[font]\nbase-size = " + QByteArray::number(textSize) + "\n"));
        QVERIFY(app.open());
        QTRY_COMPARE(app.theme.textSize(), textSize);
        app.window->resize(app.window->minimumSize());
        QStringList problems;
        for (const QVariant &section : app.window->property("sections").value<QJSValue>().toVariant().toList()) {
            const QString id = section.toMap().value("id").toString();
            QVERIFY(app.show(id));
            QTest::qWait(100);
            auto *page = app.find("page");
            const auto check = [&](auto &&self, QQuickItem *from) -> void {
                for (auto *child : from->childItems()) {
                    if (!child->isVisible() || child->width() <= 0)
                        continue;
                    const double right = child->mapToItem(page, QPointF(child->width(), 0)).x();
                    if (right > page->width() + 1)
                        problems << QString("%1: %2 %3 ends at %4 of %5")
                                        .arg(id, child->metaObject()->className(), child->objectName())
                                        .arg(right).arg(page->width());
                    else if (!child->clip())
                        self(self, child);
                }
            };
            check(check, page->property("item").value<QQuickItem *>()->property("contentItem").value<QQuickItem *>());
        }
        QVERIFY2(problems.isEmpty(), qPrintable(problems.join('\n')));
        QVERIFY2(app.warnings.isEmpty(), qPrintable(app.warnings.join('\n')));
    }
};

QTEST_MAIN(SettingsTests)
#include "omasettings_tests.moc"
