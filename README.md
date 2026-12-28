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
| `src/payment/card/` | plata cu cardul: `CardPayment` (în QML `card`), `PendingCardStore` (plata nelămurită, pe disc) |
| `src/payment/fiscal/` | bonul fiscal: `FiscalController` (în QML `fiscal`), `FiscalReprint` (în QML `fiscalReprint`, retipărirea unui bon deja ieșit), `PendingFiscalStore` (bonul neterminat, pe disc), `FiscalSettings` (litera TVA, departamentul, contorul), `FiscalPayload` (rândurile și corpul bonului), `FiscalText` (textul în ASCII) |
| `src/payment/smartone/` | bridge-urile de pe terminal, din UnaWaiter: `SmartOneFiscal` (8080), `SmartOnePos` (8888, Payment Core: plata, verificarea, anularea cu cardul), `SmartOneResponse` (citirea răspunsurilor) |
| `src/printing/` | `SmartOnePrinter`: imprimanta nefiscală prin SDK-ul `PosSdkXzy` (JNI → `PrintHelper.java`) |
| `src/core/` | `AppLog` (jurnal pe disc), `SaleHistory` (jurnalul local al vânzărilor, `saleLog` în QML), `TranslationManager`, `appversion.h` (versiunea, o singură linie) |
| `src/platform/` | `SafeArea`, `SystemTheme`, `Haptics`, `NetworkWatch` (rețeaua aparatului, `network` în QML) |
| `qml/start/WelcomePage.qml` | ecranul de start (tiparul UnaWaiter): logo, roata dințată → setările serverului, „Autentificare” |
| `qml/start/LoginPage.qml` | logarea casierului: utilizator și parolă, cu ochiul care arată parola |
| `qml/settings/MainSetting.qml` | ecranul de setări (roata de pe start): doar lista de rânduri |
| `qml/settings/pages/` | câte un fișier pe setare: `LanguageSheet`, `ThemeSheet`, `TextSizeSheet` (liste care urcă de jos, pe `OptionSheet`), `ServerPage` (adresa serverului, numele aparatului), `FiscalPage` (litera TVA, departamentul, numărul următor de document), `TestTicket` (bilet de probă) |
| `qml/settings/components/` | `SettingsGroup`, `SettingsRow`, `SettingsDivider`: cardurile și rândurile ecranului de setări |
| `qml/sale/pages/DestinationsPage.qml` | primul pas al vânzării: căutarea destinației, plăcile cu destinațiile frecvente pe aparat (`FrequentDestinations`, ținute local), lista cu ora următoarei plecări; piesele în `qml/sale/components/` |
| `qml/sale/pages/TripsPage.qml` | cursele spre stația aleasă: orar pe 2 coloane (`components/TripTile`) cu ora, prețul, ruta și locurile; cursele plecate strânse sus. O cursă căreia i-a trecut ora se vinde mai departe, cu „Întârzie”, până când dispecerul o marchează plecată (`P`) sau suspendată (`C`), cel mult o oră după orar (`DATIVINZSTOP` în bază). Dacă e ultima din zi, și lista destinațiilor o arată cu „Întârzie” (`intarzie` din `destinatii`). Tras în jos (`components/controls/PullRefresh`, cercul cu săgeată ca în Android) se reîncarcă fără să se golească; la fel destinațiile, locurile și „Vânzările mele”. Cursele și destinațiile se actualizează și singure, pe tăcute (`components/controls/AutoRefresh`): la 5 minute cât sunt pe ecran și la întoarcerea pe ele. Terminalul rămas pornit peste noapte trece singur la ziua de azi |
| `qml/sale/pages/SeatsPage.qml` | locurile: schema 2+2 (`components/SeatMap`, `SeatButton`) cu libere, rezervate, ocupate și nevândabile, locurile în picioare separat, „Primul liber”. „Rezervat” (roșu deschis) e doar afișaj: locul ținut de o rezervare neplătită (`T1RUTABRONI.STAREA=0`, practic site-ul cât clientul plătește); nu se vinde și nu se rezervă din aplicație (decis cu Gheorghe, 19.12.2026). Culorile stărilor sunt ale lui Gheorghe, în `Theme` (`seat*`). Trasă în jos, schema se reîncarcă (casa de la birou vinde în paralel); locurile alese care între timp s-au vândut ies din selecție, cu un mesaj |
| `qml/sale/pages/SalePage.qml` | biletele (un rând pe loc; peste 3 locuri cele fără date strânse într-un rând), reducerea și datele pasagerului într-un panou de jos, suma calculată de server, numerarul primit („Exact” din start) și restul; butoanele Numerar și Card; fără hârtie în imprimantă nu pornesc (dialog, `notices/PaperDialog.qml`). Pagina doar leagă piesele: cererile în `SaleOrder.qml`, regulile în `Passengers.js` |
| `qml/sale/pages/CashPage.qml` | încasarea în numerar: suma primită (calculator, bancnote rapide), restul, „Plată exactă” (doar scrie suma) și „Confirmă” (vinde) |
| `qml/sale/pages/CardPage.qml` | plata cu cardul: pașii (terminal, server, bon), anularea pe terminal când serverul refuză vânzarea |
| `qml/sale/pages/ResultPage.qml`, `qml/sale/SalePrinting.qml` | rezultatul vânzării: restul sau plata cu cardul, apoi tipărirea (în `SalePrinting`): bonul fiscal, apoi biletele pe imprimanta nefiscală. La primul bilet care nu iese se oprește; un singur panou (`notices/PrintTroublePanel.qml`) spune ce a rămas („S-a terminat hârtia” când imprimanta n-are hârtie) și reia în ordine: bonul (retipărit dacă e deja emis), apoi biletele rămase |
| `qml/sale/components/` | piesele paginilor de vânzare, pe subfoldere după fel: `card/` (pașii, mesajul, butoanele și plata rămasă), `cash/` (calculatorul de numerar), `buttons/` (plata, locul), `sheets/` (calendarul, pasagerul, meniul casierului `ProfileSheet`), `headers/` (casierul, cursa), `notices/` (bonul fiscal, biletul netipărit, hârtia), `tickets/` (lista, rândul, biletul tipărit, suma), `trips/` (destinațiile, cursele, schema locurilor). Paginile le importă pe toate cu același prefix, `SaleUi` |
| `qml/history/` | „Vânzările mele” (atingerea casierului din capul paginii → meniul `ProfileSheet` → Vânzările mele): `pages/HistoryPage` (căutare în zi după destinație, cod de bilet, bon fiscal, loc sau sumă; ziua: azi, ieri sau din calendar, până la 30 de zile; filtrul după stare, `components/KindTabs`; încasat), `pages/SaleDetailPage` (cursa, plata, bonul fiscal, biletele cu câte un buton „Tipărește”/„Retipărește”), `HistoryData` (lista serverului + jurnalul local), `History.js` (unirea după `op_id` și starea fiecăreia), `HistoryText.js` (textele), `TicketReprint` (un bilet: `bilet` → imprimantă → `vanzare_tiparit`) |
| `qml/sale/Gara.js`, `FrequentDestinations.qml` | ajutoare comune ale vânzării (zile, nume, bani) și memoria destinațiilor frecvente pe aparat |
| `qml/sale/SaleOrder.qml`, `Passengers.js` | vânzarea față de server (reduceri, calcul, încasare, verificare, bilet netipărit); regulile locurilor (date lipsă, rânduri, sume) |
| `resources/icons/` | logo-ul și roata din UnaWaiter; PNG-urile proprii (autobuz, utilizator, lacăt, ochi) sunt randate din `src/*.svg` |
| `android/` | pachet `md.una.unaticket`, `UnaTicketActivity` (WifiLock), Gradle 6.5 / AGP 4.1.3 |

## Rutele terminalului

Terminalul stă la șofer, în autobuz, și vinde doar pe rutele casei lui (decis cu Gheorghe, 24.12.2026):

- `T0CASSA_RUTA` (casa, ruta principală) în schema `gara`; scriptul e `sql/t0cassa_ruta.sql` și se
  rulează înainte de a pune pe server `oracle_gara.php`. O casă poate avea mai multe rute; fără
  niciuna, terminalul nu vinde („Casa nu este legată de nicio rută”).
- Se leagă doar ruta principală. Secundarele (același autobuz, urcare din altă gară, alt preț) au
  `T0RUTA.CODUBAZA` = ruta principală și intră singure. Au aceeași denumire ca principala, de aceea
  cursa arată „Urcare: …” (`urcare` din `curse`).
- Serverul verifică ruta și la calcul, și la vânzare. Căutarea nu mai ține cont de gara casei
  (`CASAGROUP`): secundarele țin de alte gări.
- Aplicația doar vinde bilete: fără retur, fără marcarea plecării sau a sosirii.

## Bonul fiscal

Ordinea din ghidul Gara (6.1): `COMMIT` în bază, apoi bonul fiscal (8080 `/sale` +
`/print_check`), apoi biletele. Invers față de UnaWaiter, pentru că locul poate fi luat între
timp, iar un bon fără vânzare ar cere un bon de retur. De aceea, din clipa bonului, vânzarea
există: `FiscalController` scrie `pending_fiscal.json` înainte de serviciul fiscal, îl reia la
pornire și îl șterge doar după tipărirea confirmată. Cât există un bon neterminat, pagina de
vânzare nu lasă o vânzare nouă.

409 la `/sale` = există deja un document cu acest `docNumber`. Dacă numărul a mai fost trimis
pentru aceeași vânzare (`sentNumber`), bonul e al ei și se tipărește, și după o repornire. Dacă nu,
numărul e al altui bon (contorul a luat-o de la capăt după o reinstalare): cererea se oprește, iar
casierul pune un număr mai mare în Setări și reia bonul. De încercat pe terminal: dacă 409 aduce
`document_number`; fără el bonul nu se poate tipări de aici și rămâne „netipărit” în istoric.

- `docNumber` e contorul aplicației (`fiscal/nextDocNumber`), nu id-ul vânzării: aparatul
  refuză numerele din afara seriei lui (vezi `D:\UnaWaiter\docs\smartone-fiscal`). Se reglează
  din Setări → Terminal fiscal; un bon refuzat de aparat ia numărul nou la reluare. Nu e numărul
  documentului fiscal (`document_number`), pe care îl dă aparatul.
- **Înainte de dezinstalarea aplicației** se notează „Următorul număr de document”: reinstalată,
  pornește de la 1.
- Un rând pe bilet („Bilet <cod> <destinație>, loc N”), cu litera TVA din setări. Aparatul
  tipărește cota programată în el pentru literă.
- Pe alt aparat decât terminalul SmartOne (PC, telefon) se vinde fără bon, doar pentru teste.
- Retipărirea unui bilet nu emite bon (ghid 6.6).
- **De stabilit cu Gheorghe:** litera TVA a biletelor și departamentul; dacă tariful și
  comisionul au cote diferite, bonul trebuie să primească componentele din PHP.

## Fără internet

Nu se vinde offline: locurile sunt comune cu ghișeul și celelalte aparate (aceeași bază), iar
cardul are nevoie de bancă. Terminalul de test are doar Wi-Fi (fără SIM).

- `NetworkWatch` citește interfețele la 3 s (Wi-Fi sau cablu cu adresă). Fără rețea, paginile de
  vânzare arată banda „Fără internet” (`notices/OfflineBanner.qml`), iar Numerar și Card sunt
  inactive.
- Wi-Fi fără internet arată „conectat”; de aceea plata cu cardul întreabă întâi serverul
  (`gara.ping()` = `sesiune`, 5 s) și pornește doar dacă răspunde. Altfel banii s-ar lua, iar
  vânzarea n-ar avea cum să ajungă în bază.
- Dacă legătura cade după ce s-a trimis vânzarea, aplicația nu presupune nimic: „Verifică
  vânzarea” după `op_id`; plata cu cardul rămâne salvată și nu se anulează fără răspunsul serverului.

- Cât serverul vinde sau ies bonul și biletele, pagina nu se închide nici cu butonul „Înapoi” al
  terminalului (`locked`, citit de `main.qml`); altfel el face ce face săgeata paginii (`goBack`).

## Istoricul vânzărilor

Lista unește două surse, după `op_id`:

- **Serverul** (`istoric?zi=`): jurnalul `op` al vânzărilor casierului pe **acest aparat** (și cele
  refuzate), cu biletele din `V0_BILETS` (de câte ori s-a tipărit fiecare, `PRINTS`, și dacă mai
  e valabil). Jurnalul de pe server nu se șterge, deci orice zi de când există aplicația.
- **Aparatul** (`SaleHistory`, `sale_history.json`, 40 de zile): ce serverul n-are cum să știe —
  plata cu cardul refuzată, anulată sau debitată fără vânzare, vânzarea trimisă fără legătură și
  **numărul bonului fiscal** (memoria fiscală a acestui aparat; baza gării n-are coloană pentru el).

**Vânzarea fără bon** („fără bon fiscal”, la „Incomplete”): pe terminalul fiscal, o vânzare gata,
de pe acest aparat, fără nicio urmă de bon în jurnalul aparatului: aplicația s-a oprit între vânzare
și bon. Orice bon terminat, cerut sau reluat singur la pornire (`FiscalController::settled`), intră
în jurnal. Se socotesc doar vânzările de după prima pornire a versiunii care face asta
(`fiscal/trackedSince`), ca cele vechi să nu apară false. În
detaliu, „Emite bonul fiscal” (`components/FiscalActions`, după o confirmare) emite bonul cu
biletele și suma vânzării, prin același `FiscalController`.

**Jurnalul aplicației, fără cablu:** Setări → „Trimite jurnalul” urcă ultimii ~300 KB din
`unaticket.log` (`jurnal_aplicatie`) în folderul de date al serverului (`jurnale/`, închis pentru
browser), pe numele aparatului; rămân ultimele 20 de fișiere pe aparat.

Fără server se văd doar cele de pe aparat. Biletele se retipăresc câte unul (`bilet?cod=` → textul,
doar al casei acestui aparat); `PRINTS` crește la fiecare. Un bilet care nu iese la retipărire nu e
raportat ca eroare (un bilet deja tipărit nu devine „netipărit”).

**Bonul fiscal nu se retipărește din istoric pe alt aparat**: acolo ar ieși un bon nou, adică
vânzarea declarată de două ori. Pe aparatul care l-a emis se poate tipări doar un bon care n-a ieșit
(FiscalController îl mai ține, același număr). Un bon deja ieșit se **retipărește** din detaliu („Retipărește bonul fiscal”, `FiscalReprint`, `fiscalReprint` în
QML): `/print_check` cu numărul lui, ca la UNARetail, tot doar pe aparatul care l-a emis. Nu face document nou
(raportul Z nu se schimbă), dar iese identic, fără „COPIE”: Fiscal Core 1.4.6-md n-are `/check_copy` (404,
verificat pe terminal la 19.12.2026). Copia marcată: de întrebat SmartOne/Gheorghe.

## Plata cu cardul

Cardul îl încasează Payment Core, aplicația SmartOne de pe terminal (127.0.0.1:8888, documentată
pe docs.smartoneclub.com → RETAIL → POS APPLICATIONS → CORES → PAYMENT CORE). Aplicația
noastră pornește plata, Payment Core trece în față cu ecranul ei (cardul, PIN-ul) și ne
readuce după `package_name`; rezultatul îl spune doar `/check` după `pay_id`.

1. `vanzare_calcul` dă suma.
2. `CardPayment` scrie `pending_card.json` (cu cererea `vanzare` gata făcută), apoi `/sale` cu
   `pay_id` = `op_id`-ul vânzării (o legătură între terminal și jurnalul PHP; id nou la fiecare
   încercare).
3. Aprobată (`/check` → `APPROVED`, cu `rrn`, `auth`): `vanzare` cu `pay_type` 2, `primit` =
   suma, `rrn` și `auth` (PHP le ține în jurnalul lui, ghid 6.5).
4. Bonul fiscal cu plata „Card” (`V`), apoi biletele, ca la numerar.

Dacă serverul refuză vânzarea, refuzul se verifică o dată cu `operatie` (poate a ajuns totuși în
bază), apoi plata se anulează pe terminal (`/cancel` cu RRN-ul, `pay_id` `<op_id>-A<n>`). Fără
răspuns de la server cardul nu se anulează: se întreabă serverul, iar dacă el n-are vânzarea și
nici n-a refuzat-o (cererea s-a pierdut pe drum), se retrimite, cu același `op_id`. O plată rămasă nelămurită
după repornire apare pe pagina de vânzare și oprește următoarea plată cu cardul până se
lămurește: aprobată, vânzarea se termină cu cererea salvată și același `op_id` (dacă serverul o
făcuse deja, răspunde cu ea), apoi bon și bilete; anularea doar dacă serverul o refuză.

- Returul biletelor plătite cu cardul e încă doar din numerar (ghid 7.4, de hotărât cu Gheorghe).
- Anularea (`/cancel`) n-a fost încercată încă pe un card real.
- Cât Payment Core e pe ecran, Android poate opri serviciul fiscal (8080) din lipsă de memorie
  și îl repornește după ~30 s. De aceea verificarea turei reîncearcă la 2 s, până la ~2 minute,
  cât portul refuză conexiunea (serviciul n-a primit nimic, deci nu poate ieși bon dublu).

## Licența

Aparatele se numără și se pot opri din registrul central Unisim, același ca la UnaWaiter
(ghidul: `UnaWaiter/docs/licentiere/README.md`). Produsul este `UNATICKET`, codul în `src/licensing/`.

- Clientul îl spune serverul PHP: `$gara_registry_client` din fișierul de configurare al mediului.
  Gol = aplicația nu întreabă nimic. `$gara_registry_enforce = false` = aparatul doar se numără.
- Întâi se fac produsul și licența în registru (`sql/licenta_unaticket.sql`), apoi se completează
  clientul pe server. Invers, răspunsul e `NO_ACTIVE_LICENSE`.
- Se verifică la pornire, la revenirea în aplicație, la începutul fiecărei vânzări (alegerea
  destinației) și la 15 minute cât stă deschisă; un aparat oprit, la 5 minute.
- Oprește doar un „nu” explicit, ținut minte și după repornire. Fără internet aplicația merge.
- Oprirea nu acoperă o vânzare începută, un card sau un bon neîncheiat: apare după ele.
- ID-ul dispozitivului se vede în Setări, jos. Depinde de cheia cu care e semnat APK-ul: același
  terminal apare de două ori în registru dacă trece de la Debug la Release.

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
