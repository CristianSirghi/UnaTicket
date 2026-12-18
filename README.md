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
| `src/payment/fiscal/` | bonul fiscal: `FiscalController` (în QML `fiscal`), `PendingFiscalStore` (bonul neterminat, pe disc), `FiscalSettings` (litera TVA, departamentul, contorul), `FiscalPayload` (rândurile și corpul bonului), `FiscalText` (textul în ASCII) |
| `src/payment/smartone/` | bridge-urile de pe terminal, din UnaWaiter: `SmartOneFiscal` (8080), `SmartOnePos` (8888, cardul, încă nefolosit), `SmartOneResponse` (citirea răspunsurilor) |
| `src/printing/` | `SmartOnePrinter`: imprimanta nefiscală prin SDK-ul `PosSdkXzy` (JNI → `PrintHelper.java`) |
| `src/core/` | `AppLog` (jurnal pe disc), `TranslationManager`, `appversion.h` (versiunea, o singură linie) |
| `src/platform/` | `SafeArea`, `SystemTheme`, `Haptics` |
| `qml/start/WelcomePage.qml` | ecranul de start (tiparul UnaWaiter): logo, roata dințată → setările serverului, „Autentificare” |
| `qml/start/LoginPage.qml` | logarea casierului: utilizator și parolă, cu ochiul care arată parola |
| `qml/settings/MainSetting.qml` | ecranul de setări (roata de pe start): doar lista de rânduri |
| `qml/settings/pages/` | câte un fișier pe setare: `LanguageSheet`, `ThemeSheet`, `TextSizeSheet` (liste care urcă de jos, pe `OptionSheet`), `ServerPage` (adresa serverului, numele aparatului), `FiscalPage` (litera TVA, departamentul, numărul următor de document), `TestTicket` (bilet de probă) |
| `qml/settings/components/` | `SettingsGroup`, `SettingsRow`, `SettingsDivider`: cardurile și rândurile ecranului de setări |
| `qml/sale/pages/DestinationsPage.qml` | primul pas al vânzării: căutarea destinației, plăcile cu destinațiile frecvente pe aparat (`FrequentDestinations`, ținute local), lista cu ora următoarei plecări; piesele în `qml/sale/components/` |
| `qml/sale/pages/TripsPage.qml` | cursele spre stația aleasă: orar pe 2 coloane (`components/TripTile`) cu ora, prețul, ruta și locurile; cursele plecate azi strânse sus |
| `qml/sale/pages/SeatsPage.qml` | locurile: schema 2+2 (`components/SeatMap`, `SeatButton`) cu libere, ocupate și nevândabile, locurile în picioare separat, „Primul liber” |
| `qml/sale/pages/SalePage.qml` | biletele (un rând pe loc; peste 3 locuri cele fără date strânse într-un rând), reducerea și datele pasagerului într-un panou de jos, suma calculată de server, numerarul primit („Exact” din start) și restul; butoanele Numerar și Card (cardul încă inactiv). Pagina doar leagă piesele: cererile în `SaleOrder.qml`, regulile în `Passengers.js` |
| `qml/sale/pages/CashPage.qml` | încasarea în numerar: suma primită (calculator, bancnote rapide), restul, „Plată exactă” și „Confirmă” |
| `qml/sale/pages/ResultPage.qml` | rezultatul vânzării: restul, bonul fiscal, apoi biletele pe imprimanta nefiscală |
| `qml/sale/components/` | piesele paginilor de vânzare: capul cu casierul, calendarul, plăcile, rândurile, schema locurilor, capul cursei (locuri și vânzare), lista biletelor, panoul pasagerului, suma, numerarul primit, butonul de plată, biletul netipărit |
| `qml/sale/Gara.js`, `FrequentDestinations.qml` | ajutoare comune ale vânzării (zile, nume, bani) și memoria destinațiilor frecvente pe aparat |
| `qml/sale/SaleOrder.qml`, `Passengers.js` | vânzarea față de server (reduceri, calcul, încasare, verificare, bilet netipărit); regulile locurilor (date lipsă, rânduri, sume) |
| `resources/icons/` | logo-ul și roata din UnaWaiter; PNG-urile proprii (autobuz, utilizator, lacăt, ochi) sunt randate din `src/*.svg` |
| `android/` | pachet `md.una.unaticket`, `UnaTicketActivity` (WifiLock), Gradle 6.5 / AGP 4.1.3 |

## Bonul fiscal

Ordinea din ghidul Gara (6.1): `COMMIT` în bază, apoi bonul fiscal (8080 `/sale` +
`/print_check`), apoi biletele. Invers față de UnaWaiter, pentru că locul poate fi luat între
timp, iar un bon fără vânzare ar cere un bon de retur. De aceea, din clipa bonului, vânzarea
există: `FiscalController` scrie `pending_fiscal.json` înainte de serviciul fiscal, îl reia la
pornire și îl șterge doar după tipărirea confirmată (sau la 409 în recuperare). Cât există un
bon neterminat, pagina de vânzare nu lasă o vânzare nouă.

- `docNumber` e contorul aplicației (`fiscal/nextDocNumber`), nu id-ul vânzării: aparatul
  refuză numerele din afara seriei lui (vezi `D:\UnaWaiter\docs\smartone-fiscal`). Se reglează
  din Setări → Terminal fiscal.
- Un rând pe bilet („Bilet <cod> <destinație>, loc N”), cu litera TVA din setări. Aparatul
  tipărește cota programată în el pentru literă.
- Pe alt aparat decât terminalul SmartOne (PC, telefon) se vinde fără bon, doar pentru teste.
- Retipărirea unui bilet nu emite bon (ghid 6.6).
- **De stabilit cu Gheorghe:** litera TVA a biletelor și departamentul; dacă tariful și
  comisionul au cote diferite, bonul trebuie să primească componentele din PHP.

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
