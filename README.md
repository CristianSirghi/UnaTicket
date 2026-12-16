# UnaTicket

Vânzarea biletelor pe terminalul fiscal **SmartOne Bank Pro**. Aplicație nouă, de la zero,
pe același tipar ca UnaWaiter: Qt 5.15.2, qmake, QML.

## De ce Qt 5

Terminalul (verificat prin adb, 16.12.2026): Android 9 (API 28), **doar armeabi-v7a**,
1,8 GB RAM, PowerVR GE8300. UnaWaiter și UNARetail rulează deja pe el cu Qt 5.15, iar stratul
SmartOne de aici e luat din UnaWaiter.

## Ce e în schelet

| folder | ce |
|---|---|
| `src/payment/` | `SmartOneClient` (fiscal pe 8080, card pe 8888, bridge-uri pe loopback) și `PendingFiscalStore` (copiate din UnaWaiter) |
| `src/printing/` | `SmartOnePrinter`: imprimanta nefiscală prin SDK-ul `PosSdkXzy` (JNI → `PrintHelper.java`) |
| `src/core/` | `AppLog` (jurnal pe disc), `TranslationManager`, `appversion.h` (versiunea, o singură linie) |
| `src/platform/` | `SafeArea`, `SystemTheme`, `Haptics` |
| `qml/start/HomePage.qml` | ecranul de start; „Vinde bilete” e dezactivat până se stabilește ce se vinde |
| `qml/settings/TerminalPage.qml` | verifică serviciul fiscal, POS-ul și imprimanta; tipărește un bilet de test (nefiscal) |
| `android/` | pachet `md.una.unaticket`, `UnaTicketActivity` (WifiLock), Gradle 6.5 / AGP 4.1.3 |

`PendingFiscalStore` e încă cel de la comenzile UnaWaiter (`nrComand`, `oficiant`); se
adaptează la bilete odată cu fluxul de plată, după modelul `PaymentController` din UnaWaiter.

## Build

- Kit-uri: Desktop Qt 5.15.2 MSVC2019 64bit și Qt 5.15.2 for Android (NDK 21.3).
- Android cere **JDK 8**: `android/gradlew.bat` îl ia din variabila `JAVA8_HOME` (ca la UnaWaiter).
  Nicio cale de pe o mașină anume în proiect.
- Versiunea se schimbă doar în `src/core/appversion.h`.
- Traduceri: sursa `qsTr()` e în engleză; `translations/ticket_ro.ts`, `ticket_ru.ts`
  (`lupdate UnaTicket.pro`, apoi `lrelease UnaTicket.pro`).

## Încă nedecis

Ce bilete se vând, locuri numerotate sau nu, validarea la intrare, unde stau datele
(back-office UNA?), online/offline, licențierea (registrul central Unisim, produs nou).
