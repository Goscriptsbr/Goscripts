package br.com.goscripts.gopedidoloja;

import android.app.PendingIntent;
import android.content.Intent;
import android.net.Uri;

import androidx.annotation.NonNull;
import androidx.core.app.NotificationCompat;
import androidx.core.app.NotificationManagerCompat;

import com.google.firebase.messaging.FirebaseMessagingService;
import com.google.firebase.messaging.RemoteMessage;

import java.util.Map;

/** Recebe os avisos do servidor (pedido novo, entrega, orçamento aprovado) e mostra a notificação com som alto. */
public class Avisos extends FirebaseMessagingService {
    @Override public void onNewToken(@NonNull String token) { /* o painel renova o cadastro toda vez que abre */ }

    @Override public void onMessageReceived(@NonNull RemoteMessage m) {
        Map<String, String> d = m.getData();
        String titulo = d.get("titulo"), corpo = d.get("corpo"), url = d.get("url"), tag = d.get("tag");
        if (titulo == null || titulo.isEmpty()) return;
        NotificationManagerCompat nm = NotificationManagerCompat.from(this);
        if (!nm.areNotificationsEnabled()) return;
        Intent i = new Intent(this, TelaPrincipal.class).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_SINGLE_TOP);
        if (url != null && App.doSite(Uri.parse(url))) i.putExtra("url", url);
        String chave = tag == null || tag.isEmpty() ? "aviso-" + System.currentTimeMillis() : tag;
        PendingIntent pi = PendingIntent.getActivity(this, chave.hashCode(), i, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
        NotificationCompat.Builder b = new NotificationCompat.Builder(this, App.CANAL)
                .setSmallIcon(R.drawable.ic_aviso).setColor(0xFFF2451C)
                .setContentTitle(titulo).setContentText(corpo)
                .setStyle(new NotificationCompat.BigTextStyle().bigText(corpo))
                .setPriority(NotificationCompat.PRIORITY_MAX).setCategory(NotificationCompat.CATEGORY_MESSAGE)
                .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
                .setSound(App.som(this)).setVibrate(App.VIBRA)
                .setAutoCancel(true).setContentIntent(pi);
        try { nm.notify(chave, 1, b.build()); } catch (SecurityException ignored) { }
    }
}
