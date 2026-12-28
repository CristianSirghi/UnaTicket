QT += quick qml gui core network
CONFIG += release

# Același tipar ca UnaWaiter (Qt 5.15.2, qmake): terminalul SmartOne Bank Pro are
# Android 9 și procesor de 32 de biți, iar stratul SmartOne e luat de acolo.

INCLUDEPATH += \
    src \
    src/core \
    src/licensing \
    src/network \
    src/payment/card \
    src/payment/fiscal \
    src/payment/smartone \
    src/platform \
    src/printing

HEADERS += \
    src/core/applog.h \
    src/core/salehistory.h \
    src/core/appversion.h \
    src/core/translationmanager.h \
    src/licensing/deviceid.h \
    src/licensing/licenseguard.h \
    src/network/garaclient.h \
    src/payment/card/cardpayment.h \
    src/payment/card/pendingcardstore.h \
    src/payment/fiscal/fiscalcontroller.h \
    src/payment/fiscal/fiscalreceipt.h \
    src/payment/fiscal/fiscalreprint.h \
    src/payment/fiscal/fiscalsettings.h \
    src/payment/fiscal/fiscaltext.h \
    src/payment/fiscal/pendingfiscalstore.h \
    src/payment/smartone/smartonefiscal.h \
    src/payment/smartone/smartonepos.h \
    src/payment/smartone/smartoneresponse.h \
    src/platform/haptics.h \
    src/platform/keyboarddismiss.h \
    src/platform/networkwatch.h \
    src/platform/safearea.h \
    src/platform/systemtheme.h \
    src/printing/smartoneprinter.h

SOURCES += \
    src/main.cpp \
    src/core/applog.cpp \
    src/core/salehistory.cpp \
    src/core/translationmanager.cpp \
    src/licensing/deviceid.cpp \
    src/licensing/licenseguard.cpp \
    src/network/garaclient.cpp \
    src/payment/card/cardpayment.cpp \
    src/payment/card/pendingcardstore.cpp \
    src/payment/fiscal/fiscalcontroller.cpp \
    src/payment/fiscal/fiscalreceipt.cpp \
    src/payment/fiscal/fiscalreprint.cpp \
    src/payment/fiscal/fiscalsettings.cpp \
    src/payment/fiscal/fiscaltext.cpp \
    src/payment/fiscal/pendingfiscalstore.cpp \
    src/payment/smartone/smartonefiscal.cpp \
    src/payment/smartone/smartonepos.cpp \
    src/payment/smartone/smartoneresponse.cpp \
    src/platform/haptics.cpp \
    src/platform/keyboarddismiss.cpp \
    src/platform/networkwatch.cpp \
    src/platform/safearea.cpp \
    src/platform/safearea_stub.cpp \
    src/platform/systemtheme.cpp \
    src/printing/smartoneprinter.cpp

# Sursa unica a versiunii afisate (src/core/appversion.h) - de-acolo se
# completeaza automat versionName/versionCode in AndroidManifest.xml.
# Bumpuiesti versiunea intr-un singur loc: linia "const char VERSION[]".
APP_VERSION_HEADER = $$PWD/src/core/appversion.h
APP_VERSION_HEADER_LINES = $$cat($$APP_VERSION_HEADER, lines)

for(line, APP_VERSION_HEADER_LINES) {
    contains(line, "^const char VERSION\\[\\] = \".*\";$") {
        APP_DISPLAY_VERSION = $$replace(line, "^const char VERSION\\[\\] = \"([^\"]+)\";$", "\\1")
    }
}

isEmpty(APP_DISPLAY_VERSION): error("Could not read VERSION from src/core/appversion.h")

# versionCode = major·10000 + minor·100 + patch (0.1.0 -> 100, 1.4.1 -> 10401).
# Android refuza instalarea unui cod mai mic decat cel instalat.
defineReplace(androidVersionCode) {
    parts = $$split(1, ".")
    !count(parts, 2):!count(parts, 3): error("Versiunea $$1 trebuie sa fie X.Y sau X.Y.Z")
    major = $$member(parts, 0)
    minor = $$member(parts, 1)
    patch = 0
    count(parts, 3): patch = $$member(parts, 2)
    minorLen = $$str_size($$minor)
    patchLen = $$str_size($$patch)
    greaterThan(minorLen, 2)|greaterThan(patchLen, 2): error("Versiunea $$1: minor/patch peste 99")
    equals(minorLen, 1): minor = 0$$minor
    equals(patchLen, 1): patch = 0$$patch
    return($$major$$minor$$patch)
}

VERSION = $$APP_DISPLAY_VERSION
ANDROID_VERSION_NAME = $$APP_DISPLAY_VERSION
ANDROID_VERSION_CODE = $$androidVersionCode($$APP_DISPLAY_VERSION)

RESOURCES += resources/qml.qrc

TRANSLATIONS += \
    translations/ticket_ro.ts \
    translations/ticket_ru.ts

android {
    ANDROID_PACKAGE_SOURCE_DIR = $$PWD/android
    QT += androidextras

    # Doar 32 de biti: SmartOne Bank Pro are numai armeabi-v7a (verificat prin
    # adb pe 16.12.2026). Un ABI in plus doar ar ingrasa APK-ul.
    ANDROID_ABIS = armeabi-v7a

    # OpenSSL 1.1, impachetat in APK: Qt nu-l aduce pe Android, iar fara el
    # orice cerere https esueaza cu o eroare identica cu "nu e internet".
    # Copiat in proiect, nu luat de pe masina cuiva.
    ANDROID_EXTRA_LIBS += \
        $$PWD/android/openssl/armeabi-v7a/libcrypto_1_1.so \
        $$PWD/android/openssl/armeabi-v7a/libssl_1_1.so
}

DISTFILES += \
    android/AndroidManifest.xml \
    android/build.gradle \
    android/gradle.properties \
    android/gradle/wrapper/gradle-wrapper.jar \
    android/gradle/wrapper/gradle-wrapper.properties \
    android/gradlew \
    android/gradlew.bat \
    android/res/values/libs.xml \
    android/src/md/una/unaticket/UnaTicketActivity.java \
    android/src/md/una/unaticket/PrintHelper.java \
    android/src/md/una/unaticket/Haptics.java \
    android/libs/PosSdkXzy1.2.3.1.aar
