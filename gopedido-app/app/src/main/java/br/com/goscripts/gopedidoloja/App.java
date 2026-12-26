package br.com.goscripts.gopedidoloja;

import android.app.Application;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.media.AudioAttributes;
import android.net.Uri;
import android.os.Build;

public class App extends Application {
    static final String BASE = "https://goscripts.com.br/delivery/";
    static final String CANAL = "pedidos_v1";
    static final long[] VIBRA = {0, 400, 200, 400, 200, 400, 200, 800};

    static Uri som(android.content.Context c) {
        return Uri.parse("android.resource://" + c.getPackageName() + "/" + R.raw.pedido_novo);
    }

    /** Só abre dentro do app o que é do GoPedido. */
    static boolean doSite(Uri u) {
        return u != null && "https".equals(u.getScheme()) && "goscripts.com.br".equals(u.getHost())
                && u.getPath() != null && u.getPath().startsWith("/delivery/") && u.getPort() == -1;
    }

    @Override public void onCreate() {
        super.onCreate();
        if (Build.VERSION.SDK_INT < 26) return;
        NotificationChannel c = new NotificationChannel(CANAL, "Pedidos e avisos", NotificationManager.IMPORTANCE_HIGH);
        c.setDescription("Toca alto quando chega pedido, entrega ou aprovação de orçamento");
        c.setSound(som(this), new AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_NOTIFICATION_RINGTONE)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build());
        c.enableVibration(true);
        c.setVibrationPattern(VIBRA);
        getSystemService(NotificationManager.class).createNotificationChannel(c);
    }
}
