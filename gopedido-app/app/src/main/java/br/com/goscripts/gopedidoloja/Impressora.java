package br.com.goscripts.gopedidoloja;

import android.annotation.SuppressLint;
import android.app.AlertDialog;
import android.bluetooth.BluetoothAdapter;
import android.bluetooth.BluetoothDevice;
import android.bluetooth.BluetoothManager;
import android.bluetooth.BluetoothSocket;
import android.content.Context;
import android.content.SharedPreferences;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.Color;
import android.print.PrintAttributes;
import android.print.PrintManager;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.FrameLayout;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.OutputStream;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/**
 * Imprime os cupons do GoPedido. Com impressora térmica Bluetooth escolhida, o cupom vira imagem e vai direto
 * para ela (ESC/POS). Sem impressora escolhida, abre a impressão normal do Android.
 */
@SuppressLint("MissingPermission") // a tela principal só chama aqui depois de ter a permissão de Bluetooth
class Impressora {
    private static final UUID SERIAL = UUID.fromString("00001101-0000-1000-8000-00805F9B34FB");
    private final TelaPrincipal tela;
    private final SharedPreferences prefs;
    private final ExecutorService fila = Executors.newSingleThreadExecutor();
    private WebView impressaoAndroid; // precisa continuar viva enquanto o Android prepara a impressão

    Impressora(TelaPrincipal t) { tela = t; prefs = t.getSharedPreferences("app", Context.MODE_PRIVATE); }

    boolean escolhida() { return !prefs.getString("imp_mac", "").isEmpty(); }
    private int pontos() { return prefs.getInt("imp_pontos", 384); }

    private BluetoothAdapter adaptador() {
        BluetoothManager m = tela.getSystemService(BluetoothManager.class);
        return m == null ? null : m.getAdapter();
    }

    void escolher() {
        BluetoothAdapter a = adaptador();
        if (a == null) { tela.aviso("Este celular não tem Bluetooth.", "err"); return; }
        if (!a.isEnabled()) { tela.aviso("Ligue o Bluetooth do celular e tente de novo.", "err"); return; }
        List<BluetoothDevice> ds = new ArrayList<>(a.getBondedDevices());
        List<String> nomes = new ArrayList<>();
        for (BluetoothDevice d : ds) nomes.add((d.getAddress().equals(prefs.getString("imp_mac", "")) ? "✓ " : "") + (d.getName() == null ? d.getAddress() : d.getName()));
        nomes.add("Não usar impressora Bluetooth");
        new AlertDialog.Builder(tela)
                .setTitle(ds.isEmpty() ? "Pareie a impressora primeiro, nas configurações de Bluetooth do celular" : "Qual é a sua impressora?")
                .setItems(nomes.toArray(new String[0]), (x, i) -> {
                    if (i == ds.size()) { prefs.edit().remove("imp_mac").apply(); tela.aviso("Impressora desligada. A impressão usa o Android.", ""); return; }
                    largura(ds.get(i));
                }).setNegativeButton("Fechar", null).show();
    }

    private void largura(BluetoothDevice d) {
        new AlertDialog.Builder(tela).setTitle("Qual a largura do papel?")
                .setItems(new String[]{"58 mm (a pequena, mais comum)", "80 mm"}, (x, i) -> {
                    prefs.edit().putString("imp_mac", d.getAddress()).putInt("imp_pontos", i == 0 ? 384 : 576).apply();
                    imprimir("<html><body style='font-family:monospace;font-size:13px;font-weight:700;text-align:center'><div style='font-size:20px'>GoPedido</div>Impressora pronta!<br>Teste: ação, maçã, R$ 10,00</body></html>");
                }).show();
    }

    void imprimir(String html) {
        if (html.length() > 2_000_000) return;
        if (escolhida()) termica(html); else peloAndroid(html);
    }

    private void peloAndroid(String html) {
        WebView w = new WebView(tela);
        w.setWebViewClient(new WebViewClient() {
            @Override public void onPageFinished(WebView v, String url) {
                PrintManager pm = tela.getSystemService(PrintManager.class);
                if (pm != null) pm.print("GoPedido", v.createPrintDocumentAdapter("GoPedido"), new PrintAttributes.Builder().build());
            }
        });
        impressaoAndroid = w;
        w.loadDataWithBaseURL(null, html, "text/html", "utf-8", null);
    }

    private void termica(String html) {
        final int larg = pontos();
        final int escala = 212; // 1 mm de papel = 8 pontos; 1 mm de CSS = 3,78 px
        String ajuste = "<style>html,body{background:#fff!important;color:#000!important}body{width:auto!important;margin:0!important;padding:0 1mm!important;box-shadow:none!important}</style>";
        WebView w = new WebView(tela);
        w.setBackgroundColor(Color.WHITE);
        w.setVerticalScrollBarEnabled(false);
        w.setHorizontalScrollBarEnabled(false);
        w.getSettings().setTextZoom(100);
        w.getSettings().setUseWideViewPort(false);
        w.setInitialScale(escala);
        tela.raiz().addView(w, 0, new FrameLayout.LayoutParams(larg, 400)); // fica atrás do site, sem aparecer
        w.setWebViewClient(new WebViewClient() {
            boolean foi;
            @Override public void onPageFinished(WebView v, String url) {
                if (foi) return;
                foi = true;
                v.postDelayed(() -> {
                    int alt = Math.max(40, Math.min(12000, (int) Math.ceil(v.getContentHeight() * escala / 100.0)));
                    v.setLayoutParams(new FrameLayout.LayoutParams(larg, alt));
                    v.postDelayed(() -> {
                        Bitmap b = null;
                        try {
                            b = Bitmap.createBitmap(larg, alt, Bitmap.Config.ARGB_8888);
                            b.eraseColor(Color.WHITE);
                            v.draw(new Canvas(b));
                        } catch (OutOfMemoryError e) { tela.aviso("O cupom é grande demais para imprimir.", "err"); }
                        tela.raiz().removeView(v);
                        v.destroy();
                        if (b != null) mandar(b);
                    }, 450);
                }, 250);
            }
        });
        w.loadDataWithBaseURL(null, html + ajuste, "text/html", "utf-8", null);
    }

    private void mandar(Bitmap b) {
        final String mac = prefs.getString("imp_mac", "");
        fila.execute(() -> {
            byte[] dados = escpos(b);
            b.recycle();
            IOException erro = null;
            for (int t = 0; t < 2; t++) {
                try { enviar(mac, dados); tela.aviso("Impresso", "ok"); return; }
                catch (ConexaoFalhou e) { erro = e; } // ainda não mandou nada: pode tentar de novo sem sair duplicado
                catch (IOException | RuntimeException e) { tela.aviso("A impressora parou no meio. Confira o papel e tente de novo.", "err"); return; }
                try { Thread.sleep(700); } catch (InterruptedException e) { return; }
            }
            if (erro != null) tela.aviso("Não achei a impressora. Veja se ela está ligada e perto do celular.", "err");
        });
    }

    private static class ConexaoFalhou extends IOException { ConexaoFalhou(Throwable c) { super(c); } }

    private void enviar(String mac, byte[] dados) throws IOException {
        BluetoothAdapter a = adaptador();
        BluetoothSocket s;
        try {
            if (a == null || !a.isEnabled()) throw new IOException("bluetooth desligado");
            s = a.getRemoteDevice(mac).createRfcommSocketToServiceRecord(SERIAL);
        } catch (IOException | RuntimeException e) { throw new ConexaoFalhou(e); }
        try {
            try { s.connect(); } catch (IOException | RuntimeException e) { throw new ConexaoFalhou(e); }
            OutputStream o = s.getOutputStream();
            for (int i = 0; i < dados.length; i += 1024) {
                o.write(dados, i, Math.min(1024, dados.length - i));
                o.flush();
                Thread.sleep(12); // impressoras simples têm pouca memória
            }
            Thread.sleep(1200);
        } catch (InterruptedException e) { Thread.currentThread().interrupt(); }
        finally { try { s.close(); } catch (IOException ignored) { } }
    }

    /** Imagem em preto e branco no formato das impressoras térmicas (GS v 0), em faixas de 128 linhas. */
    static byte[] escpos(Bitmap b) {
        int w = b.getWidth(), bytes = w / 8, h = b.getHeight();
        int[] px = new int[w];
        // corta o branco que sobra no final
        fim:
        for (; h > 1; h--) {
            b.getPixels(px, 0, w, 0, h - 1, w, 1);
            for (int p : px) if (escuro(p)) break fim;
        }
        ByteArrayOutputStream o = new ByteArrayOutputStream(bytes * h + 1024);
        o.write(0x1B); o.write('@');
        for (int y = 0; y < h; y += 128) {
            int n = Math.min(128, h - y);
            o.write(0x1D); o.write('v'); o.write('0'); o.write(0);
            o.write(bytes & 255); o.write(bytes >> 8); o.write(n & 255); o.write(n >> 8);
            for (int k = 0; k < n; k++) {
                b.getPixels(px, 0, w, 0, y + k, w, 1);
                for (int x = 0; x < bytes; x++) {
                    int v = 0;
                    for (int i = 0; i < 8; i++) if (escuro(px[x * 8 + i])) v |= 0x80 >> i;
                    o.write(v);
                }
            }
        }
        o.write(0x1B); o.write('d'); o.write(4);           // avança o papel
        o.write(0x1D); o.write('V'); o.write(66); o.write(0); // corta (as que não têm guilhotina ignoram)
        return o.toByteArray();
    }

    private static boolean escuro(int p) { return Color.red(p) * 299 + Color.green(p) * 587 + Color.blue(p) * 114 < 150_000; }

    void fechar() { fila.shutdown(); impressaoAndroid = null; }
}
