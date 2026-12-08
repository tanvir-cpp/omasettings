#include "backend.h"

#include "theme.h"

#include <QCoreApplication>
#include <QDir>
#include <QEventLoopLocker>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>
#include <QRegularExpression>
#include <QSet>
#include <QStandardPaths>
#include <QStorageInfo>
#include <QSysInfo>
#include <QTimer>
#include <QUrl>

#include <memory>

namespace {

const QStringList sectionNames = {"network", "bluetooth", "display", "sound",  "appearance", "desktop",
                                  "power",   "input",     "apps",    "region", "about"};

// The commands behind each choice of default app, to tell which are installed.
const QList<QPair<QString, QString>> appCommands = {
    {"chromium", "chromium"},   {"chrome", "google-chrome-stable"}, {"brave", "brave"},
    {"brave-origin", "brave-origin"}, {"edge", "microsoft-edge-stable"}, {"firefox", "firefox"},
    {"zen", "zen-browser"},     {"ladybird", "ladybird"},           {"alacritty", "alacritty"},
    {"foot", "foot"},           {"ghostty", "ghostty"},             {"kitty", "kitty"},
    {"plain", "plain"},         {"code", "code"},                   {"cursor", "cursor"},
    {"zed", "zeditor"},         {"sublime_text", "subl"},           {"helix", "helix"},
    {"vim", "vim"},             {"emacs", "emacs"},                 {"nvim", "nvim"}};

QString text(const QByteArray &output) { return QString::fromUtf8(output).trimmed(); }

QStringList lines(const QByteArray &output) {
    QStringList result;
    for (const QString &line : QString::fromUtf8(output).split('\n')) {
        if (!line.trimmed().isEmpty())
            result << line.trimmed();
    }
    return result;
}

QVariant parseText(const QByteArray &output, int exitCode) { return exitCode == 0 ? text(output) : QString(); }
QVariant parseLines(const QByteArray &output, int exitCode) { return exitCode == 0 ? lines(output) : QStringList(); }
QVariant parseSucceeded(const QByteArray &, int exitCode) { return exitCode == 0; }

QVariant parseJsonMap(const QByteArray &output, int) { return QJsonDocument::fromJson(output).object().toVariantMap(); }
QVariant parseJsonList(const QByteArray &output, int) { return QJsonDocument::fromJson(output).array().toVariantList(); }

// {"enabled": true} from the toggles that report their state as JSON.
QVariant parseEnabled(const QByteArray &output, int) {
    return QJsonDocument::fromJson(output).object().value("enabled").toBool();
}

// Tab-separated columns, one row a line, named in order.
std::function<QVariant(const QByteArray &, int)> parseTable(const QStringList &columns) {
    return [columns](const QByteArray &output, int exitCode) {
        QVariantList rows;
        if (exitCode != 0)
            return QVariant(rows);
        for (const QString &line : lines(output)) {
            const QStringList cells = line.split('\t');
            QVariantMap row;
            for (int i = 0; i < columns.size(); ++i)
                row.insert(columns[i], cells.value(i).trimmed());
            rows << row;
        }
        return QVariant(rows);
    };
}

// PulseAudio's sinks and sources, cut down to what the window shows. A
// monitor is a recording of an output, not a microphone, so it is left out.
QVariant parseAudio(const QByteArray &output, int) {
    QVariantList devices;
    for (const QJsonValue &value : QJsonDocument::fromJson(output).array()) {
        const QJsonObject device = value.toObject();
        const QString name = device.value("name").toString();
        if (name.endsWith(".monitor") || device.value("properties").toObject().value("device.class").toString() == "monitor")
            continue;
        int volume = 0;
        const QJsonObject channels = device.value("volume").toObject();
        for (const QJsonValue &channel : channels) {
            QString percent = channel.toObject().value("value_percent").toString();
            percent.chop(1);
            volume = qMax(volume, percent.trimmed().toInt());
        }
        QString port;
        const QString active = device.value("active_port").toString();
        for (const QJsonValue &candidate : device.value("ports").toArray()) {
            if (candidate.toObject().value("name").toString() == active)
                port = candidate.toObject().value("description").toString();
        }
        devices << QVariantMap{{"id", device.value("index").toInt()},
                               {"name", name},
                               {"label", device.value("description").toString()},
                               {"port", port},
                               {"volume", volume},
                               {"muted", device.value("mute").toBool()}};
    }
    return devices;
}

QVariant parseMonitors(const QByteArray &output, int) {
    QVariantList monitors;
    for (const QJsonValue &value : QJsonDocument::fromJson(output).array()) {
        const QJsonObject monitor = value.toObject();
        QStringList modes;
        for (const QJsonValue &mode : monitor.value("availableModes").toArray()) {
            if (!modes.contains(mode.toString()))
                modes << mode.toString();
        }
        const QString mode = QString("%1x%2@%3Hz")
                                 .arg(monitor.value("width").toInt())
                                 .arg(monitor.value("height").toInt())
                                 .arg(monitor.value("refreshRate").toDouble(), 0, 'f', 2);
        QString label = (monitor.value("make").toString() + ' ' + monitor.value("model").toString()).trimmed();
        if (label.isEmpty())
            label = monitor.value("description").toString();
        monitors << QVariantMap{{"name", monitor.value("name").toString()},
                                {"label", label},
                                {"width", monitor.value("width").toInt()},
                                {"height", monitor.value("height").toInt()},
                                {"rate", monitor.value("refreshRate").toDouble()},
                                {"scale", monitor.value("scale").toDouble()},
                                {"rotation", (monitor.value("transform").toInt() % 4) * 90},
                                {"disabled", monitor.value("disabled").toBool()},
                                {"mode", mode},
                                {"modes", modes}};
    }
    return monitors;
}

// "text size: 12 px" on the first line.
QVariant parseTextSize(const QByteArray &output, int exitCode) {
    const auto match = QRegularExpression("text size:\\s*(\\d+)").match(QString::fromUtf8(output));
    return exitCode == 0 && match.hasMatch() ? match.captured(1).toInt() : 0;
}

QVariant parseBrightness(const QByteArray &output, int exitCode) {
    bool ok = false;
    const int value = text(output).toInt(&ok);
    return exitCode == 0 && ok ? value : -1;
}

// "balanced<TAB>1" a line: every profile this machine has, and the one in use.
QVariant parseProfiles(const QByteArray &output, int exitCode) {
    QStringList available;
    QString active;
    if (exitCode == 0) {
        for (const QString &line : lines(output)) {
            const QStringList cells = line.split('\t');
            available << cells.value(0);
            if (cells.value(1) == "1")
                active = cells.value(0);
        }
    }
    return QVariantMap{{"available", available}, {"active", active}};
}

QVariant parseEditor(const QByteArray &output, int exitCode) {
    const QString editor = exitCode == 0 ? text(output) : QString();
    if (editor == "zeditor")
        return QString("zed");
    if (editor == "subl")
        return QString("sublime_text");
    return editor;
}

QVariant parseLayout(const QByteArray &output, int) {
    return QJsonDocument::fromJson(output).object().value("str").toString();
}

// The last thing a failed command said, without the colors it said it in.
QString failureText(const QByteArray &errors, const QByteArray &output) {
    QString message = QString::fromUtf8(errors.trimmed().isEmpty() ? output : errors);
    message.remove(QRegularExpression("\x1b\\[[0-9;?]*[A-Za-z]"));
    const QStringList all = lines(message.toUtf8());
    return all.isEmpty() ? QString() : all.last();
}

QString titleCase(const QString &folder) {
    QStringList words = folder.split('-', Qt::SkipEmptyParts);
    for (QString &word : words)
        word[0] = word[0].toUpper();
    return words.join(' ');
}

} // namespace

Backend::Backend(QObject *parent) : Backend(Options{}, parent) {}

Backend::Backend(const Options &options, QObject *parent) : QObject(parent), m_options(options) {
    if (m_options.home.isEmpty())
        m_options.home = QDir::homePath();
    if (m_options.themeRoots.isEmpty()) {
        m_options.themeRoots << m_options.home + "/.config/omarchy/themes";
        if (const QString path = qEnvironmentVariable("OMARCHY_PATH"); !path.isEmpty())
            m_options.themeRoots << path + "/themes";
        m_options.themeRoots << "/usr/share/omarchy/themes";
    }
    for (const QString &name : sectionNames) {
        auto *map = new Section(this);
        map->insert("loaded", false);
        m_sections.insert(name, map);
    }
    addProbes();
}

void Backend::probe(const QString &section, const QString &key, const QVariant &fallback, const QStringList &command,
                    Parser parse) {
    m_probes.append({section, key, fallback, command, std::move(parse), {}});
    m_sections.value(section)->insert(key, fallback);
}

void Backend::local(const QString &section, const QString &key, const QVariant &fallback,
                    std::function<QVariant()> read) {
    m_probes.append({section, key, fallback, {}, {}, std::move(read)});
    m_sections.value(section)->insert(key, fallback);
}

void Backend::addProbes() {
    const QVariant none = QString();
    const QVariant list = QVariantList();
    const QVariant map = QVariantMap();

    probe("network", "wifi", map, {"omarchy", "network", "wifi", "status", "--json"}, parseJsonMap);
    probe("network", "networks", list, {"omarchy", "network", "wifi", "list", "--json"}, parseJsonList);
    probe("network", "ethernet", list, {"omarchy", "network", "ethernet", "status", "--json"},
          [](const QByteArray &output, int) {
              return QVariant(QJsonDocument::fromJson(output).object().value("interfaces").toArray().toVariantList());
          });
    probe("network", "dns", none, {"omarchy", "dns"}, parseText);

    probe("bluetooth", "status", map, {"omarchy", "bluetooth", "status", "--json"}, parseJsonMap);
    probe("bluetooth", "devices", list, {"omarchy", "bluetooth", "list", "--all", "--json"}, parseJsonList);

    probe("display", "monitors", list, {"hyprctl", "monitors", "all", "-j"}, parseMonitors);
    probe("display", "brightness", -1, {"omarchy", "brightness", "display"}, parseBrightness);
    probe("display", "textSize", 0, {"omarchy", "display", "text", "size"}, parseTextSize);
    probe("display", "nightlight", false, {"omarchy", "toggle", "nightlight", "--status"}, parseEnabled);

    probe("sound", "outputs", list, {"pactl", "-f", "json", "list", "sinks"}, parseAudio);
    probe("sound", "inputs", list, {"pactl", "-f", "json", "list", "sources"}, parseAudio);
    probe("sound", "output", none, {"pactl", "get-default-sink"}, parseText);
    probe("sound", "input", none, {"pactl", "get-default-source"}, parseText);

    probe("appearance", "theme", none, {"omarchy", "theme", "current"}, parseText);
    probe("appearance", "themes", list, {"omarchy", "theme", "list", "--folders"},
          [this](const QByteArray &output, int exitCode) { return exitCode == 0 ? themes(output) : QVariantList(); });
    probe("appearance", "font", none, {"omarchy", "font", "current"}, parseText);
    probe("appearance", "fonts", QStringList(), {"omarchy", "font", "list"}, parseLines);
    probe("appearance", "icons", none, {"omarchy", "icons", "current"}, parseText);
    probe("appearance", "iconSets", QStringList(), {"omarchy", "icons", "list"}, parseLines);
    probe("appearance", "background", none, {"omarchy", "theme", "bg", "current"}, parseText);
    probe("appearance", "corners", none, {"omarchy", "hyprland", "corners"}, parseText);
    probe("appearance", "transparency", none, {"omarchy", "hyprland", "window", "transparency"}, parseText);

    probe("desktop", "barPosition", none, {"omarchy", "bar", "position"}, parseText);
    probe("desktop", "barBackground", none, {"omarchy", "bar", "background"}, parseText);
    probe("desktop", "dockPosition", none, {"omarchy", "dock", "position"}, parseText);
    probe("desktop", "dockVisibility", none, {"omarchy", "dock", "visibility"}, parseText);
    probe("desktop", "dockBackground", none, {"omarchy", "dock", "background"}, parseText);
    probe("desktop", "layout", none, {"omarchy", "hyprland", "workspace", "layout", "default"}, parseText);

    probe("power", "profiles", QVariantMap{{"available", QStringList()}, {"active", QString()}},
          {"omarchy", "powerprofiles", "list", "--active-state"}, parseProfiles);
    probe("power", "hasBattery", false, {"omarchy", "battery", "present"}, parseSucceeded);
    probe("power", "battery", none, {"omarchy", "battery", "status"}, parseText);
    probe("power", "chargeLimit", none, {"omarchy", "battery", "limit", "status"}, parseText);
    probe("power", "stayAwake", false, {"omarchy", "toggle", "idle", "status"}, parseEnabled);
    // The toggle is "screensaver off", so the screensaver is on when it fails.
    probe("power", "screensaver", true, {"omarchy-toggle-enabled", "screensaver-off"},
          [](const QByteArray &, int exitCode) { return QVariant(exitCode != 0); });

    probe("input", "touchpadDevice", none, {"omarchy-hw-touchpad"}, parseText);
    // A touchpad turned off is remembered as its name in this file.
    local("input", "touchpad", true, [this] {
        return QVariant(!QFile::exists(m_options.home + "/.local/state/omarchy/toggles/hypr/touchpad-disabled-name"));
    });
    probe("input", "topRow", none, {"omarchy", "device", "keyboard", "toprow"}, parseText);
    probe("input", "layout", none, {"hyprctl", "getoption", "input:kb_layout", "-j"}, parseLayout);

    probe("apps", "browser", none, {"omarchy", "default", "browser"}, parseText);
    probe("apps", "terminal", none, {"omarchy", "default", "terminal"}, parseText);
    probe("apps", "editor", none, {"omarchy", "default", "editor"}, parseEditor);
    local("apps", "installed", map, [this] { return installed(); });

    probe("region", "language", none, {"omarchy", "language"}, parseText);
    probe("region", "languages", list, {"omarchy", "language", "list"}, parseTable({"name", "code", "english"}));
    probe("region", "formats", none, {"omarchy", "region", "formats"}, parseText);
    probe("region", "formatList", list, {"omarchy", "region", "formats", "list"},
          parseTable({"code", "name", "sample"}));
    probe("region", "timezone", none, {"timedatectl", "show", "-p", "Timezone", "--value"}, parseText);
    probe("region", "timezones", QStringList(), {"timedatectl", "list-timezones"}, parseLines);

    local("about", "machine", map, [this] { return QVariant(machine()); });
    probe("about", "version", none, {"omarchy", "version"}, parseText);
    probe("about", "channel", none, {"omarchy", "channel", "current"}, parseText);
    probe("about", "updated", none, {"omarchy", "version", "pkgs"}, parseText);
    // Asks the package mirrors, so it lands seconds after the rest.
    probe("about", "updateAvailable", false, {"omarchy", "update", "available"}, parseSucceeded);
    probe("about", "updateChecked", false, {"omarchy", "update", "available"},
          [](const QByteArray &, int) { return QVariant(true); });
}

QVariant Backend::themes(const QByteArray &folders) const {
    QVariantList result;
    for (const QString &folder : lines(folders)) {
        QString directory;
        for (const QString &root : m_options.themeRoots) {
            if (QFileInfo(root + '/' + folder).isDir()) {
                directory = root + '/' + folder;
                break;
            }
        }
        QVariantMap theme{{"name", titleCase(folder)}, {"folder", folder}};
        if (!directory.isEmpty()) {
            const Theme::Palette palette = Theme::readThemeColors(directory + "/colors.toml");
            for (const char *key : {"background", "foreground", "accent", "red", "yellow", "green", "blue", "magenta"}) {
                if (palette.colors.contains(key))
                    theme.insert(key, palette.colors.value(key).name());
            }
            theme.insert("light", palette.light);
            if (QFile::exists(directory + "/preview.png"))
                theme.insert("preview", QUrl::fromLocalFile(directory + "/preview.png").toString());
        }
        result << theme;
    }
    return result;
}

QVariant Backend::installed() const {
    QVariantMap result;
    for (const auto &[id, command] : appCommands) {
        const bool found = m_options.binDirectory.isEmpty()
                               ? !QStandardPaths::findExecutable(command).isEmpty()
                               : QFile::exists(m_options.binDirectory + '/' + command);
        result.insert(id, found);
    }
    return result;
}

QVariantMap Backend::machine() const {
    // A stand-in machine, so a screenshot or a test never shows the real one.
    if (!m_options.binDirectory.isEmpty()) {
        return {{"hostname", "workshop"},       {"system", "Omarchy"},
                {"kernel", "7.0.0-omarchy"},    {"processor", "Example Processor 8-Core"},
                {"memory", 16.0 * 1024 * 1024 * 1024}, {"diskTotal", 512.0 * 1000 * 1000 * 1000},
                {"diskUsed", 128.0 * 1000 * 1000 * 1000}};
    }
    QVariantMap result{{"hostname", QSysInfo::machineHostName()},
                       {"system", QSysInfo::prettyProductName()},
                       {"kernel", QSysInfo::kernelVersion()}};
    if (QFile file("/proc/cpuinfo"); file.open(QIODevice::ReadOnly)) {
        const auto match = QRegularExpression("model name\\s*:\\s*(.+)").match(QString::fromUtf8(file.readAll()));
        if (match.hasMatch())
            result.insert("processor", match.captured(1).trimmed());
    }
    if (QFile file("/proc/meminfo"); file.open(QIODevice::ReadOnly)) {
        const auto match = QRegularExpression("MemTotal:\\s*(\\d+) kB").match(QString::fromUtf8(file.readAll()));
        if (match.hasMatch())
            result.insert("memory", match.captured(1).toDouble() * 1024);
    }
    const QStorageInfo root = QStorageInfo::root();
    result.insert("diskTotal", double(root.bytesTotal()));
    result.insert("diskUsed", double(root.bytesTotal() - root.bytesFree()));
    return result;
}

QString Backend::resolve(const QString &program) const {
    if (!m_options.binDirectory.isEmpty())
        return m_options.binDirectory + '/' + program;
    if (const QString found = QStandardPaths::findExecutable(program); !found.isEmpty())
        return found;
    // A session started without Omarchy's own directory on its PATH.
    if (const QString bundled = "/usr/share/omarchy/bin/" + program; QFile::exists(bundled))
        return bundled;
    return program;
}

void Backend::execute(const Command &command, int timeout, bool hold, Done done) {
    auto *process = new QProcess(this);
    // A change keeps the app alive until it has landed, even when the window
    // closes under it.
    auto locker = hold ? std::make_shared<QEventLoopLocker>() : nullptr;
    auto finished = std::make_shared<bool>(false);
    auto complete = [process, finished, locker, done = std::move(done)](int exitCode) {
        if (*finished)
            return;
        *finished = true;
        done(exitCode, process->readAllStandardOutput(), process->readAllStandardError());
        process->deleteLater();
    };
    connect(process, &QProcess::finished, this, [complete](int exitCode, QProcess::ExitStatus status) {
        complete(status == QProcess::NormalExit ? exitCode : -1);
    });
    connect(process, &QProcess::errorOccurred, this, [complete](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart)
            complete(-2);
    });
    if (timeout > 0) {
        QTimer::singleShot(timeout, process, [process] {
            if (process->state() != QProcess::NotRunning)
                process->kill();
        });
    }
    process->start(resolve(command.argv.first()), command.argv.mid(1));
    if (!command.input.isEmpty())
        process->write(command.input);
    process->closeWriteChannel();
}

void Backend::refresh(const QString &name) {
    QQmlPropertyMap *map = m_sections.value(name);
    if (!map)
        return;
    if (m_pending.value(name) > 0) {
        m_again[name] = true;
        return;
    }
    int count = 0;
    for (const Probe &probe : std::as_const(m_probes)) {
        if (probe.section == name && !probe.local)
            ++count;
    }
    // Counted before the first one starts, so one that fails to start at once
    // can't bring the count to zero early.
    m_pending[name] = count + 1;
    auto landed = [this, name, map] {
        if (--m_pending[name] > 0)
            return;
        map->insert("loaded", true);
        if (m_again.take(name))
            refresh(name);
        else
            settleIfIdle();
    };
    for (const Probe &probe : std::as_const(m_probes)) {
        if (probe.section != name)
            continue;
        if (probe.local) {
            map->insert(probe.key, probe.local());
            continue;
        }
        const QString key = probe.key;
        const Parser parse = probe.parse;
        const QVariant fallback = probe.fallback;
        execute({probe.command, {}}, 30000, false,
                [map, key, parse, fallback, landed](int exitCode, const QByteArray &output, const QByteArray &) {
                    // A command that isn't there leaves the fallback, which
                    // each page reads as "this machine doesn't have it".
                    map->insert(key, exitCode == -2 ? fallback : parse(output, exitCode));
                    landed();
                });
    }
    landed();
}

void Backend::settleIfIdle() {
    if (!m_busy.isEmpty())
        return;
    for (int pending : std::as_const(m_pending)) {
        if (pending > 0)
            return;
    }
    emit settled();
}

bool Backend::specFor(const QString &action, const QVariantList &arguments, Spec &spec) const {
    const QString first = arguments.value(0).toString();
    const QString second = arguments.value(1).toString();
    // A value handed to a command as a plain word: never empty, and never
    // something the command would read as an option.
    const auto word = [](const QString &value) { return !value.isEmpty() && !value.startsWith('-'); };
    const auto oneOf = [](const QString &value, const QStringList &allowed) { return allowed.contains(value); };
    const auto onOff = [&arguments](int index = 0) { return arguments.value(index).toBool() ? "on" : "off"; };
    const QStringList positions = {"top", "bottom", "left", "right"};
    // A change that needs the administrator's password is finished in a
    // terminal. Its words are joined into a shell line there, so only fixed
    // words and checked values ever go into one.
    const QStringList terminal = {"omarchy", "launch", "floating", "terminal", "with", "presentation"};
    spec.key = action;
    spec.refresh = {action.section('.', 0, 0)};

    if (action == "network.wifi") {
        spec.commands = {{{"omarchy", "network", "wifi", onOff()}, {}}};
    } else if (action == "network.scan") {
        spec.commands = {{{"omarchy", "network", "wifi", "scan"}, {}}};
        spec.timeout = 30000;
    } else if (action == "network.connect") {
        if (first.isEmpty())
            return false;
        spec.key = action + ':' + first;
        // The password goes in on standard input, where no other process can read it.
        if (second.isEmpty())
            spec.commands = {{{"omarchy", "network", "wifi", "connect", "--", first}, {}}};
        else
            spec.commands = {{{"omarchy", "network", "wifi", "connect", "--password-stdin", "--", first},
                              second.toUtf8() + '\n'}};
        spec.timeout = 60000;
    } else if (action == "network.disconnect") {
        spec.commands = {{{"omarchy", "network", "wifi", "disconnect"}, {}}};
    } else if (action == "network.forget") {
        if (first.isEmpty())
            return false;
        spec.key = action + ':' + first;
        spec.commands = {{{"omarchy", "network", "wifi", "forget", "--", first}, {}}};
    } else if (action == "network.dns") {
        if (!oneOf(first, {"Cloudflare", "Google", "AliDNS", "DHCP"}))
            return false;
        spec.commands = {{terminal + QStringList{"omarchy", "dns", first}, {}}};
        spec.timeout = 0;
    } else if (action == "bluetooth.power") {
        spec.commands = {{{"omarchy", "bluetooth", onOff()}, {}}};
    } else if (action == "bluetooth.scan") {
        spec.commands = {{{"omarchy", "bluetooth", "scan", "--timeout", "6", "--all"}, {}}};
        spec.timeout = 30000;
    } else if (oneOf(action, {"bluetooth.pair", "bluetooth.connect", "bluetooth.disconnect", "bluetooth.forget"})) {
        if (!QRegularExpression("^([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}$").match(first).hasMatch())
            return false;
        spec.key = action + ':' + first;
        spec.commands = {{{"omarchy", "bluetooth", action.section('.', 1), first}, {}}};
        spec.timeout = 60000;
    } else if (action == "display.brightness") {
        const int percent = qBound(1, arguments.value(0).toInt(), 100);
        spec.commands = {{{"omarchy", "brightness", "display", "--no-osd", QString::number(percent) + '%'}, {}}};
    } else if (action == "display.textSize") {
        const int size = arguments.value(0).toInt();
        if (size < 8 || size > 32)
            return false;
        spec.commands = {{{"omarchy", "display", "text", "size", QString::number(size)}, {}}};
        spec.optimisticKey = "textSize";
        spec.optimisticValue = size;
    } else if (action == "display.nightlight") {
        spec.commands = {{{"omarchy", "toggle", "nightlight"}, {}}};
        spec.optimisticKey = "nightlight";
        spec.optimisticValue = arguments.value(0).toBool();
    } else if (action == "display.scale") {
        bool ok = false;
        const double scale = second.toDouble(&ok);
        if (!word(first) || !ok || scale < 0.5 || scale > 4)
            return false;
        spec.key = action + ':' + first;
        spec.commands = {{{"omarchy", "hyprland", "monitor", "scaling", "--monitor", first, QString::number(scale)}, {}}};
    } else if (action == "display.mode") {
        const auto match = QRegularExpression("^(\\d+x\\d+@[\\d.]+)(Hz)?$").match(second);
        if (!word(first) || !match.hasMatch())
            return false;
        spec.key = action + ':' + first;
        spec.commands = {{{"omarchy", "hyprland", "monitor", "resolution", "--monitor", first, match.captured(1)}, {}}};
    } else if (action == "display.rotate") {
        if (!word(first) || !oneOf(second, {"0", "90", "180", "270"}))
            return false;
        spec.key = action + ':' + first;
        spec.commands = {{{"omarchy", "hyprland", "monitor", "rotate", "--monitor", first, second}, {}}};
    } else if (oneOf(action, {"sound.volume", "sound.inputVolume"})) {
        if (!word(first))
            return false;
        const int percent = qBound(0, arguments.value(1).toInt(), 100);
        spec.key = action + ':' + first;
        spec.commands = {{{"pactl", action == "sound.volume" ? "set-sink-volume" : "set-source-volume", first,
                           QString::number(percent) + '%'},
                          {}}};
    } else if (oneOf(action, {"sound.mute", "sound.inputMute"})) {
        if (!word(first))
            return false;
        spec.key = action + ':' + first;
        spec.commands = {{{"pactl", action == "sound.mute" ? "set-sink-mute" : "set-source-mute", first,
                           arguments.value(1).toBool() ? "1" : "0"},
                          {}}};
    } else if (oneOf(action, {"sound.output", "sound.input"})) {
        // The device's id and its name, as the command moving the streams asks.
        if (arguments.value(0).toInt() <= 0 || !word(second))
            return false;
        spec.commands = {{{"omarchy", "audio", action.section('.', 1), "set", "default", first, second}, {}}};
        spec.optimisticKey = action.section('.', 1);
        spec.optimisticValue = second;
    } else if (action == "appearance.theme") {
        if (!word(first))
            return false;
        spec.commands = {{{"omarchy", "theme", "set", first}, {}}};
        spec.timeout = 60000;
        spec.optimisticKey = "theme";
        spec.optimisticValue = first;
    } else if (action == "appearance.font") {
        if (!word(first))
            return false;
        spec.commands = {{{"omarchy", "font", "set", first}, {}}};
        spec.timeout = 60000;
        spec.optimisticKey = "font";
        spec.optimisticValue = first;
    } else if (action == "appearance.icons") {
        if (!word(first))
            return false;
        spec.commands = {{{"omarchy", "icons", "set", first}, {}}};
        spec.timeout = 60000;
        spec.optimisticKey = "icons";
        spec.optimisticValue = first;
    } else if (action == "appearance.nextBackground") {
        spec.commands = {{{"omarchy", "theme", "bg", "next"}, {}}};
    } else if (action == "appearance.corners") {
        if (!oneOf(first, {"theme", "sharp", "rounded"}))
            return false;
        spec.commands = {{{"omarchy", "hyprland", "corners", first}, {}}};
        spec.optimisticKey = "corners";
        spec.optimisticValue = first;
    } else if (action == "appearance.transparency") {
        if (!oneOf(first, {"opaque", "transparent", "glassy"}))
            return false;
        spec.commands = {{{"omarchy", "hyprland", "window", "transparency", first}, {}}};
        spec.optimisticKey = "transparency";
        spec.optimisticValue = first;
    } else if (oneOf(action, {"desktop.barPosition", "desktop.dockPosition"})) {
        if (!oneOf(first, positions))
            return false;
        spec.commands = {{{"omarchy", action == "desktop.barPosition" ? "bar" : "dock", "position", first}, {}}};
        spec.optimisticKey = action.section('.', 1);
        spec.optimisticValue = first;
    } else if (action == "desktop.barBackground") {
        if (!oneOf(first, {"opaque", "glassy", "none"}))
            return false;
        spec.commands = {{{"omarchy", "bar", "background", first}, {}}};
        spec.optimisticKey = "barBackground";
        spec.optimisticValue = first;
    } else if (action == "desktop.dockVisibility") {
        if (!oneOf(first, {"always", "first-app", "hidden", "off"}))
            return false;
        spec.commands = {{{"omarchy", "dock", "visibility", first}, {}}};
        spec.optimisticKey = "dockVisibility";
        spec.optimisticValue = first;
    } else if (action == "desktop.dockBackground") {
        if (!oneOf(first, {"auto", "glassy", "none"}))
            return false;
        spec.commands = {{{"omarchy", "dock", "background", first}, {}}};
        spec.optimisticKey = "dockBackground";
        spec.optimisticValue = first;
    } else if (action == "desktop.layout") {
        if (!oneOf(first, {"dwindle", "floating", "scrolling"}))
            return false;
        spec.commands = {{{"omarchy", "hyprland", "workspace", "layout", "default", first}, {}}};
        spec.optimisticKey = "layout";
        spec.optimisticValue = first;
    } else if (action == "power.profile") {
        if (!oneOf(first, {"power-saver", "balanced", "performance"}))
            return false;
        spec.commands = {{{"omarchy", "powerprofiles", "set", "autodetect", first}, {}}};
    } else if (action == "power.chargeLimit") {
        spec.commands = {{{"omarchy", "battery", "limit", onOff()}, {}}};
        spec.optimisticKey = "chargeLimit";
        spec.optimisticValue = QString(onOff());
    } else if (action == "power.stayAwake") {
        spec.commands = {{{"omarchy", "toggle", "idle", arguments.value(0).toBool() ? "stay-awake" : "allow-idle"}, {}}};
        spec.optimisticKey = "stayAwake";
        spec.optimisticValue = arguments.value(0).toBool();
    } else if (action == "power.screensaver") {
        spec.commands = {{{"omarchy", "toggle", "screensaver"}, {}}};
        spec.optimisticKey = "screensaver";
        spec.optimisticValue = arguments.value(0).toBool();
    } else if (action == "input.touchpad") {
        spec.commands = {{{"omarchy", "device", "touchpad", onOff()}, {}}};
        spec.optimisticKey = "touchpad";
        spec.optimisticValue = arguments.value(0).toBool();
    } else if (action == "input.topRow") {
        if (!oneOf(first, {"mediakeys", "fnkeys"}))
            return false;
        spec.commands = {{terminal + QStringList{"omarchy", "device", "keyboard", "toprow", first}, {}}};
        spec.timeout = 0;
    } else if (action == "input.layouts") {
        spec.commands = {{terminal + QStringList{"omarchy", "setup", "keyboard"}, {}}};
        spec.timeout = 0;
    } else if (oneOf(action, {"apps.browser", "apps.terminal", "apps.editor"})) {
        bool known = false;
        for (const auto &[id, command] : appCommands)
            known = known || id == first;
        if (!known)
            return false;
        // Picking an app that isn't installed opens its installer, which can take a while.
        spec.commands = {{{"omarchy", "default", action.section('.', 1), first}, {}}};
        spec.timeout = 0;
        spec.optimisticKey = action.section('.', 1);
        spec.optimisticValue = first;
    } else if (action == "region.language") {
        if (!QRegularExpression("^[A-Za-z]{2,3}(-[A-Za-z0-9]{2,8})*$").match(first).hasMatch())
            return false;
        spec.commands = {{{"omarchy", "language", first}, {}}};
        spec.optimisticKey = "language";
        spec.optimisticValue = first;
    } else if (action == "region.formats") {
        if (first != "default" && !QRegularExpression("^[A-Za-z]{2,3}(-[A-Za-z0-9]{2,8})*$").match(first).hasMatch())
            return false;
        spec.commands = {{{"omarchy", "region", "formats", first}, {}}};
        spec.optimisticKey = "formats";
        spec.optimisticValue = first;
    } else if (action == "region.timezone") {
        if (!QRegularExpression("^[A-Za-z0-9_+/-]+$").match(first).hasMatch() || !word(first))
            return false;
        spec.commands = {{terminal + QStringList{"sudo", "timedatectl", "set-timezone", first}, {}}};
        spec.timeout = 0;
    } else if (action == "about.hostname") {
        spec.commands = {{terminal + QStringList{"omarchy", "setup", "hostname"}, {}}};
        spec.timeout = 0;
    } else if (action == "about.update") {
        spec.commands = {{terminal + QStringList{"omarchy", "update"}, {}}};
        spec.timeout = 0;
    } else {
        return false;
    }
    return true;
}

bool Backend::run(const QString &action, const QVariantList &arguments) {
    Spec spec;
    if (!specFor(action, arguments, spec))
        return false;
    // A slider sends changes faster than a command answers: while one is
    // running, only the latest of the same kind waits its turn.
    if (m_busy.contains(spec.key)) {
        m_queued.insert(spec.key, spec);
        return true;
    }
    start(spec);
    return true;
}

void Backend::start(const Spec &spec) {
    // What went wrong last time is old news once something new is tried.
    clearError();
    m_busy << spec.key;
    emit busyChanged();
    if (!spec.optimisticKey.isEmpty())
        m_sections.value(spec.refresh.value(0))->insert(spec.optimisticKey, spec.optimisticValue);
    step(spec, 0);
}

void Backend::step(const Spec &spec, int index) {
    if (index >= spec.commands.size()) {
        finish(spec, {});
        return;
    }
    const Command command = spec.commands.at(index);
    execute(command, spec.timeout, true,
            [this, spec, index, command](int exitCode, const QByteArray &output, const QByteArray &errors) {
                if (exitCode == 0) {
                    step(spec, index + 1);
                    return;
                }
                QString failure = failureText(errors, output);
                if (exitCode == -2)
                    failure = tr("%1 is not installed").arg(command.argv.first());
                else if (failure.isEmpty())
                    failure = tr("%1 failed").arg(command.argv.join(' '));
                finish(spec, failure);
            });
}

void Backend::finish(const Spec &spec, const QString &failure) {
    m_busy.removeAll(spec.key);
    emit busyChanged();
    if (!failure.isEmpty())
        setError(failure);
    if (m_queued.contains(spec.key)) {
        start(m_queued.take(spec.key));
        return;
    }
    // Read again either way: after a failure, so the window shows what is
    // still set rather than what was asked for.
    for (const QString &section : spec.refresh)
        refresh(section);
    if (spec.refresh.isEmpty())
        settleIfIdle();
}

void Backend::setError(const QString &message) {
    m_error = message;
    emit errorChanged();
}

void Backend::clearError() {
    if (!m_error.isEmpty())
        setError({});
}
