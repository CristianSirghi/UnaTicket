package md.una.unaticket;

import android.content.Context;
import android.os.Build;
import android.os.VibrationEffect;
import android.os.Vibrator;
import android.util.Log;

import org.qtproject.qt5.android.QtNative;

public class Haptics
{
    private static final String TAG = "UnaTicketHaptics";

    private static Vibrator vibrator()
    {
        Context ctx = QtNative.activity();
        if (ctx == null) {
            return null;
        }
        Vibrator v = (Vibrator) ctx.getSystemService(Context.VIBRATOR_SERVICE);
        return (v != null && v.hasVibrator()) ? v : null;
    }

    public static void vibrate(int millis)
    {
        try {
            Vibrator v = vibrator();
            if (v == null) {
                return;
            }
            if (Build.VERSION.SDK_INT >= 26) {
                v.vibrate(VibrationEffect.createOneShot(millis, VibrationEffect.DEFAULT_AMPLITUDE));
            } else {
                v.vibrate(millis);
            }
        } catch (Exception e) {
            Log.e(TAG, "vibratia a esuat", e);
        }
    }

    // Doua impulsuri lungi: eroare, diferita de refuzul scurt.
    public static void doubleBuzz()
    {
        try {
            Vibrator v = vibrator();
            if (v == null) {
                return;
            }
            long[] pattern = {0, 250, 150, 250};
            if (Build.VERSION.SDK_INT >= 26) {
                v.vibrate(VibrationEffect.createWaveform(pattern, -1));
            } else {
                v.vibrate(pattern, -1);
            }
        } catch (Exception e) {
            Log.e(TAG, "vibratia a esuat", e);
        }
    }
}
