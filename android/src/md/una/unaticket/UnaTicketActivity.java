package md.una.unaticket;

import android.content.Context;
import android.net.wifi.WifiManager;
import android.os.Bundle;
import org.qtproject.qt5.android.bindings.QtActivity;

public class UnaTicketActivity extends QtActivity {

    // Fara WifiLock, primul request dupa ecran inactiv poate esua cu "host not found".
    private WifiManager.WifiLock wifiLock;

    @Override
    public void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        WifiManager wifiManager =
                (WifiManager) getApplicationContext().getSystemService(Context.WIFI_SERVICE);
        if (wifiManager != null) {
            wifiLock = wifiManager.createWifiLock(WifiManager.WIFI_MODE_FULL_HIGH_PERF,
                    "UnaTicket:networkLock");
            wifiLock.setReferenceCounted(false);
        }
    }

    @Override
    public void onResume() {
        super.onResume();
        if (wifiLock != null && !wifiLock.isHeld())
            wifiLock.acquire();
    }

    @Override
    public void onPause() {
        if (wifiLock != null && wifiLock.isHeld())
            wifiLock.release();
        super.onPause();
    }
}
