package md.una.unaticket;

import android.os.RemoteException;
import android.util.Log;

import com.xzy.pos.sdk.print.PrinterManager;
import com.xzy.posprintservice.IPinterListener;

import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;

// Throwable: pe Android fara serviciul SmartOne pica cu NoClassDefFoundError/NPE din binder.
// Format: linii "stil|text", stil T titlu, C centrat, L stanga, B ingrosat, S subsol.
public class PrintHelper {

    private static final String TAG = "UnaTicketPrint";

    private static boolean sOpened = false;

    private static synchronized boolean ensureOpen() {
        if (sOpened)
            return true;
        try {
            PrinterManager.open();
            sOpened = true;
        } catch (Throwable t) {
            Log.e(TAG, "open failed: " + t);
            sOpened = false;
        }
        return sOpened;
    }

    public static synchronized boolean isAvailable() {
        return ensureOpen();
    }

    public static synchronized boolean hasPaper() {
        if (!ensureOpen())
            return false;
        try {
            return new PrinterManager().queryIfHavePaper();
        } catch (Throwable t) {
            Log.e(TAG, "queryIfHavePaper failed: " + t);
            return false;
        }
    }

    // Fisiere din /system/fonts/. Serviciul (com.pos.posservice, verificat pe SmartOne 17.12.2026):
    // setFontsType(nume) cauta /system/fonts/<nume> si intoarce 1 = pus, -1 = lipseste;
    // setFontsTypePath(cale) intoarce MEREU -1, chiar cand pune fontul, deci nu spune nimic.
    // Fontul ramane pus pentru aplicatia noastra pana la urmatorul apel.
    private static final String[] MONO_FONTS = {
        "DroidSansMono.ttf",
        "CutiveMono.ttf",
    };

    private static void useMonospace(PrinterManager pm) {
        for (String name : MONO_FONTS) {
            try {
                int rc = pm.setFontsType(name);
                Log.i(TAG, "setFontsType " + name + " -> " + rc);
                if (rc == 1)
                    return;
            } catch (Throwable t) {
                Log.e(TAG, "setFontsType " + name + " failed: " + t);
            }
        }
        Log.w(TAG, "niciun font monospace gasit");
    }

    // Hartie de 58 mm: 384 de puncte pe rand. Marimea fontului e in puncte, iar in Droid Sans Mono
    // fiecare caracter are 0,6 din marime: la FONT_NORMAL (24) incap 26-27 de caractere
    // (verificat pe hartie 17.12.2026), deci biletul CECU de 30 se rupea pe doua randuri.
    private static final int PAPER_DOTS = 384;
    private static final int MIN_MONO_SIZE = 16;   // FONT_SMALL: mai mic nu se mai citeste

    // Cea mai mare marime (pana la FONT_NORMAL) la care cel mai lung rand M incape intreg.
    private static int monoFontSize(String[] lines) {
        int longest = 0;
        for (String line : lines) {
            if (line.startsWith("M|")) {
                int n = line.replaceAll("\\s+$", "").length() - 2;
                if (n > longest)
                    longest = n;
            }
        }
        if (longest == 0)
            return PrinterManager.FONT_NORMAL;
        // 2% rezerva pentru marginile imprimantei
        int size = (int) (PAPER_DOTS * 0.98 / (longest * 0.6));
        size = Math.max(MIN_MONO_SIZE, Math.min(PrinterManager.FONT_NORMAL, size));
        Log.i(TAG, "rand maxim " + longest + " caractere -> font " + size);
        return size;
    }

    // 0 = ok, -1 fara imprimanta, -2 fara hartie, -3 exceptie, >0 cod SDK. Rezultatul vine prin
    // listener, nu din beginPrint().
    public static synchronized int printDocument(String document) {
        if (!ensureOpen())
            return -1;
        if (document == null || document.length() == 0)
            return 0;

        try {
            if (!new PrinterManager().queryIfHavePaper())
                return -2;

            PrinterManager pm = new PrinterManager();
            pm.cleanCache();

            String[] lines = document.split("\n", -1);

            // Biletul din baza (CECU) e aranjat pe coloane: are nevoie de font cu latime fixa.
            // Fontul se pune pentru tot documentul; incercam fonturile monospace ale sistemului.
            int monoSize = PrinterManager.FONT_NORMAL;
            if (document.startsWith("M|") || document.contains("\nM|")) {
                useMonospace(pm);
                monoSize = monoFontSize(lines);
            }
            for (int i = 0; i < lines.length; i++) {
                String line = lines[i];
                char style = 'L';
                String text = line;
                if (line.length() >= 2 && line.charAt(1) == '|') {
                    style = line.charAt(0);
                    text = line.substring(2);
                }

                switch (style) {
                    case 'T':
                        pm.addLine(text, true, false, false,
                                   PrinterManager.FONT_LARGE, PrinterManager.CENTER);
                        break;
                    case 'C':
                        pm.addLine(text, false, false, false,
                                   PrinterManager.FONT_NORMAL, PrinterManager.CENTER);
                        break;
                    case 'B':
                        pm.addLine(text, true, false, false,
                                   PrinterManager.FONT_NORMAL, PrinterManager.LEFT);
                        break;
                    case 'M':
                        pm.addLine(text, false, false, false,
                                   monoSize, PrinterManager.LEFT);
                        break;
                    case 'S':
                        pm.addLine(text, false, false, false,
                                   PrinterManager.FONT_SMALL, PrinterManager.CENTER);
                        break;
                    default:
                        pm.addLine(text, false, false, false,
                                   PrinterManager.FONT_NORMAL, PrinterManager.LEFT);
                        break;
                }
            }

            // Loc sub ultimul rand: hartia se rupe cu mana.
            pm.addLine("\n\n\n");

            final int[] result = { 0 };
            final CountDownLatch done = new CountDownLatch(1);
            PrinterManager.setPrintListener(new IPinterListener.Stub() {
                @Override
                public void PrintReceive(String data) throws RemoteException {
                }

                @Override
                public void onFinish() throws RemoteException {
                    result[0] = 0;
                    done.countDown();
                }

                @Override
                public void onError(int code, String message) throws RemoteException {
                    Log.e(TAG, "print error " + code + ": " + message);
                    result[0] = code;
                    done.countDown();
                }
            });

            pm.beginPrint();

            // Fara raspuns la timp consideram bonul tiparit, ca sa nu aratam eroare peste un bon
            // iesit.
            if (!done.await(20, TimeUnit.SECONDS)) {
                Log.e(TAG, "print listener timeout - presupunem ca a iesit");
                return 0;
            }
            return result[0];
        } catch (Throwable t) {
            Log.e(TAG, "printDocument failed: " + t);
            return -3;
        }
    }
}
