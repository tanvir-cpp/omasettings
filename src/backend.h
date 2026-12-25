#pragma once

#include <QHash>
#include <QObject>
#include <QQmlPropertyMap>
#include <QStringList>
#include <QVariant>

#include <functional>

// One section's values. QML binds to each key on its own, so a page only
// redraws what changed.
class Section : public QQmlPropertyMap {
public:
    explicit Section(QObject *parent) : QQmlPropertyMap(this, parent) {}
};

// Reads and changes the system's settings by running the same commands the
// Omarchy menu runs. Every section is a map QML binds to key by key, filled by
// that section's probes; every change is a named action that runs one command
// and then reads the section again, so the window always shows what the system
// answered rather than what was asked for.
class Backend : public QObject {
    Q_OBJECT
    Q_PROPERTY(QQmlPropertyMap *network READ network CONSTANT)
    Q_PROPERTY(QQmlPropertyMap *bluetooth READ bluetooth CONSTANT)
    Q_PROPERTY(QQmlPropertyMap *display READ display CONSTANT)
    Q_PROPERTY(QQmlPropertyMap *sound READ sound CONSTANT)
    Q_PROPERTY(QQmlPropertyMap *appearance READ appearance CONSTANT)
    Q_PROPERTY(QQmlPropertyMap *desktop READ desktop CONSTANT)
    Q_PROPERTY(QQmlPropertyMap *power READ power CONSTANT)
    Q_PROPERTY(QQmlPropertyMap *input READ input CONSTANT)
    Q_PROPERTY(QQmlPropertyMap *apps READ apps CONSTANT)
    Q_PROPERTY(QQmlPropertyMap *region READ region CONSTANT)
    Q_PROPERTY(QQmlPropertyMap *security READ security CONSTANT)
    Q_PROPERTY(QQmlPropertyMap *about READ about CONSTANT)
    Q_PROPERTY(QQmlPropertyMap *updates READ updates CONSTANT)
    Q_PROPERTY(QStringList busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(QString error READ error NOTIFY errorChanged)

public:
    // Tests and screenshots point the backend at a directory of stand-in
    // commands and a made-up home, so nothing they do reaches the real system.
    // With binDirectory set, only commands found there are ever run.
    struct Options {
        QString binDirectory;
        QString home;
        QStringList themeRoots;
    };

    explicit Backend(QObject *parent = nullptr);
    explicit Backend(const Options &options, QObject *parent = nullptr);

    QQmlPropertyMap *network() { return section("network"); }
    QQmlPropertyMap *bluetooth() { return section("bluetooth"); }
    QQmlPropertyMap *display() { return section("display"); }
    QQmlPropertyMap *sound() { return section("sound"); }
    QQmlPropertyMap *appearance() { return section("appearance"); }
    QQmlPropertyMap *desktop() { return section("desktop"); }
    QQmlPropertyMap *power() { return section("power"); }
    QQmlPropertyMap *input() { return section("input"); }
    QQmlPropertyMap *apps() { return section("apps"); }
    QQmlPropertyMap *region() { return section("region"); }
    QQmlPropertyMap *security() { return section("security"); }
    QQmlPropertyMap *about() { return section("about"); }
    // Whether an update is waiting. It asks the package mirrors, which takes
    // seconds, so it is a section of its own that no page waits for.
    QQmlPropertyMap *updates() { return section("updates"); }

    QStringList busy() const { return m_busy; }
    QString error() const { return m_error; }

    // Reads a section again. A call made while one is in flight runs once more
    // when it lands, so the last answer is never older than the last request.
    Q_INVOKABLE void refresh(const QString &section);
    // Runs a named change, such as run("sound.volume", ["sink", 40]). Unknown
    // names and malformed arguments are refused rather than passed on.
    Q_INVOKABLE bool run(const QString &action, const QVariantList &arguments = {});
    Q_INVOKABLE void clearError();

    QQmlPropertyMap *section(const QString &name) const { return m_sections.value(name); }

signals:
    void busyChanged();
    void errorChanged();
    // An action finished and its section has been read again: controls showing
    // the value the user asked for go back to showing the system's.
    void settled();

private:
    using Parser = std::function<QVariant(const QByteArray &output, int exitCode)>;
    struct Probe {
        QString section;
        QString key;
        QVariant fallback;
        QStringList command;
        Parser parse;
        // Read without running anything, for what lives in a file.
        std::function<QVariant()> local;
    };
    struct Command {
        QStringList argv;
        QByteArray input = {};
        // Some of Omarchy's commands only flip a setting. Those carry a
        // question to ask first, and run only when the answer isn't already
        // what was asked for. The answer is the system's at that moment, so
        // changes that queue up or replace each other still end up right.
        QStringList question = {};
        std::function<bool(const QByteArray &output, int exitCode)> alreadyDone = {};
        // Tried when the first way is refused.
        QStringList otherwise = {};
        // Nice to have: a failure is not the change's failure.
        bool optional = false;
    };
    struct Spec {
        QString key;
        QList<Command> commands;
        QStringList refresh;
        // Zero waits for as long as it takes, for a change the user finishes
        // in a terminal.
        int timeout = 20000;
        // A value shown at once, before the command has answered.
        QString optimisticKey;
        QVariant optimisticValue;
    };
    using Done = std::function<void(int exitCode, const QByteArray &output, const QByteArray &errors)>;

    void addProbes();
    void probe(const QString &section, const QString &key, const QVariant &fallback, const QStringList &command,
               Parser parse);
    void local(const QString &section, const QString &key, const QVariant &fallback, std::function<QVariant()> read);
    void execute(const Command &command, int timeout, bool hold, Done done);
    QString resolve(const QString &program) const;
    bool specFor(const QString &action, const QVariantList &arguments, Spec &spec) const;
    void start(const Spec &spec);
    void step(const Spec &spec, int index);
    void perform(const Spec &spec, int index, const QStringList &argv, const QStringList &otherwise);
    void finish(const Spec &spec, const QString &failure);
    void setError(const QString &message);
    void settleIfIdle();
    QVariant themes(const QByteArray &folders) const;
    QVariant installed() const;
    QVariantMap machine() const;
    QVariantList backgrounds() const;
    QVariant keyboardLight() const;
    bool touchDeviceOn(const QString &kind) const;

    Options m_options;
    QHash<QString, QQmlPropertyMap *> m_sections;
    QList<Probe> m_probes;
    QHash<QString, int> m_pending;
    QHash<QString, bool> m_again;
    // Something ran that may have changed whether an update is waiting.
    bool m_updatesStale = true;
    QStringList m_busy;
    QHash<QString, Spec> m_queued;
    QString m_error;
};
