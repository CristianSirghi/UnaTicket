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
