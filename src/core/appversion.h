#pragma once

#include <QString>

// UnaTicket.pro parses this exact line (regex) for the AndroidManifest versionName.
const char VERSION[] = "0.1.0";

inline QString appVersionText()
{
    return QString::fromLatin1(VERSION);
}
