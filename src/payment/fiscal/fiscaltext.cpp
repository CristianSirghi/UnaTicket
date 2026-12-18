#include "fiscaltext.h"

#include <QHash>

QString FiscalText::toAscii(const QString &text)
{
    static const QHash<QChar, QString> cyrillic = [] {
        const char *pairs[][2] = {
            { "а", "a" }, { "б", "b" }, { "в", "v" }, { "г", "g" }, { "д", "d" },
            { "е", "e" }, { "ё", "e" }, { "ж", "zh" }, { "з", "z" }, { "и", "i" },
            { "й", "i" }, { "к", "k" }, { "л", "l" }, { "м", "m" }, { "н", "n" },
            { "о", "o" }, { "п", "p" }, { "р", "r" }, { "с", "s" }, { "т", "t" },
            { "у", "u" }, { "ф", "f" }, { "х", "h" }, { "ц", "ts" }, { "ч", "ch" },
            { "ш", "sh" }, { "щ", "shch" }, { "ъ", "" }, { "ы", "y" }, { "ь", "" },
            { "э", "e" }, { "ю", "iu" }, { "я", "ia" },
            { "і", "i" }, { "ї", "i" }, { "є", "ie" }, { "ґ", "g" },
        };
        QHash<QChar, QString> map;
        for (const auto &p : pairs)
            map.insert(QString::fromUtf8(p[0]).at(0), QString::fromLatin1(p[1]));
        return map;
    }();
    static const QHash<QChar, QChar> latin = [] {
        const char *pairs[][2] = {
            { "ß", "s" }, { "æ", "a" }, { "Æ", "A" }, { "œ", "o" }, { "Œ", "O" },
            { "ø", "o" }, { "Ø", "O" }, { "đ", "d" }, { "Đ", "D" }, { "ð", "d" },
            { "Ð", "D" }, { "ħ", "h" }, { "Ħ", "H" }, { "ı", "i" }, { "ł", "l" },
            { "Ł", "L" }, { "ŧ", "t" }, { "Ŧ", "T" }, { "þ", "t" }, { "Þ", "T" },
        };
        QHash<QChar, QChar> map;
        for (const auto &p : pairs)
            map.insert(QString::fromUtf8(p[0]).at(0), QString::fromUtf8(p[1]).at(0));
        return map;
    }();
    static const QHash<QChar, QString> punctuation = [] {
        const char *pairs[][2] = {
            { "„", "\"" }, { "“", "\"" }, { "”", "\"" }, { "«", "\"" }, { "»", "\"" },
            { "‘", "'" }, { "’", "'" }, { "‚", "'" }, { "–", "-" }, { "—", "-" },
            { "…", "..." }, { "№", "N" }, { "\xC2\xA0", " " }, { "·", "." },
        };
        QHash<QChar, QString> map;
        for (const auto &p : pairs)
            map.insert(QString::fromUtf8(p[0]).at(0), QString::fromUtf8(p[1]));
        return map;
    }();

    QString out;
    out.reserve(text.size());
    for (const QChar c : text) {
        if (c.unicode() < 0x80) {
            out.append(c);
            continue;
        }
        const QChar lower = c.toLower();
        const auto cyr = cyrillic.constFind(lower);
        if (cyr != cyrillic.constEnd()) {
            QString t = cyr.value();
            if (c != lower && !t.isEmpty())
                t[0] = t.at(0).toUpper();
            out.append(t);
            continue;
        }
        const auto lat = latin.constFind(c);
        if (lat != latin.constEnd()) {
            out.append(lat.value());
            continue;
        }
        const auto punct = punctuation.constFind(c);
        if (punct != punctuation.constEnd()) {
            out.append(punct.value());
            continue;
        }
        for (const QChar d : QString(c).normalized(QString::NormalizationForm_KD)) {
            if (d.unicode() < 0x80)
                out.append(d);
        }
    }
    return out;
}
