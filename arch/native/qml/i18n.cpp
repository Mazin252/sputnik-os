// Sputnik.Native: loads a Qt translation (.qm) into the running QML engine and switches it live.
// QML has qsTr() but no way to install a translator; that needs a few lines of C++.
#include <QCoreApplication>
#include <QGuiApplication>
#include <QLocale>
#include <QQmlEngine>
#include <QQmlExtensionPlugin>
#include <QTranslator>
#include <qqml.h>

class I18n : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString language READ language WRITE setLanguage NOTIFY languageChanged)
    Q_PROPERTY(QString directory MEMBER m_dir)
    Q_PROPERTY(bool loaded READ loaded NOTIFY languageChanged)
public:
    using QObject::QObject;
    ~I18n() override { QCoreApplication::removeTranslator(&m_tr); }
    QString language() const { return m_lang; }
    bool loaded() const { return m_loaded; }
    void setLanguage(const QString &l)
    {
        if (l == m_lang) return;
        m_lang = l;
        QCoreApplication::removeTranslator(&m_tr);
        m_loaded = l != QLatin1String("en") && m_tr.load(m_dir + "/sputnik_" + l + ".qm");
        if (m_loaded) QCoreApplication::installTranslator(&m_tr);
        const bool rtl = l == QLatin1String("ar");
        QLocale::setDefault(QLocale(rtl ? QStringLiteral("ar_BH") : QStringLiteral("en_GB")));
        QGuiApplication::setLayoutDirection(rtl ? Qt::RightToLeft : Qt::LeftToRight);
        if (auto *e = qmlEngine(this)) e->retranslate();
        emit languageChanged();
    }
signals:
    void languageChanged();
private:
    QTranslator m_tr;
    QString m_lang, m_dir = QStringLiteral("/usr/share/sputnik/i18n");
    bool m_loaded = false;
};

class NativePlugin : public QQmlExtensionPlugin {
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QQmlExtensionInterface_iid)
public:
    void registerTypes(const char *uri) override { qmlRegisterType<I18n>(uri, 1, 0, "I18n"); }
};
#include "i18n.moc"
