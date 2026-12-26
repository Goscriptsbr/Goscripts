package br.com.goscripts.gopedidoloja;

import android.Manifest;
import android.annotation.SuppressLint;
import android.app.AlertDialog;
import android.content.ActivityNotFoundException;
import android.content.ClipData;
import android.content.ContentResolver;
import android.content.ContentValues;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.graphics.Bitmap;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Message;
import android.provider.MediaStore;
import android.util.Base64;
import android.view.ViewGroup;
import android.webkit.CookieManager;
import android.webkit.GeolocationPermissions;
import android.webkit.RenderProcessGoneDetail;
import android.webkit.ValueCallback;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceError;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.FrameLayout;
import android.widget.Toast;

import androidx.activity.ComponentActivity;
import androidx.activity.OnBackPressedCallback;
import androidx.activity.result.ActivityResultLauncher;
import androidx.activity.result.contract.ActivityResultContracts;
import androidx.annotation.NonNull;
import androidx.browser.customtabs.CustomTabsIntent;
import androidx.core.app.NotificationManagerCompat;
import androidx.core.content.ContextCompat;
import androidx.core.content.FileProvider;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.webkit.JavaScriptReplyProxy;
import androidx.webkit.WebViewCompat;
import androidx.webkit.WebViewFeature;

import com.google.firebase.FirebaseApp;
import com.google.firebase.messaging.FirebaseMessaging;

import org.json.JSONException;
import org.json.JSONObject;

import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.OutputStream;
import java.util.Collections;
import java.util.Map;

public class TelaPrincipal extends ComponentActivity {
    private FrameLayout raiz;
    private WebView web;
    private SharedPreferences prefs;
    private Impressora impressora;
    private JavaScriptReplyProxy site;           // canal com a página aberta
    private ValueCallback<Uri[]> escolhaArquivo;
    private Uri foto;
    private Runnable depoisAvisos, depoisBluetooth;
    private GeolocationPermissions.Callback pedidoLocal;
    private String origemLocal;

    private final ActivityResultLauncher<Intent> arquivos = registerForActivityResult(new ActivityResultContracts.StartActivityForResult(), r -> {
        if (escolhaArquivo == null) return;
        Uri[] us = null;
        if (r.getResultCode() == RESULT_OK) {
            Intent d = r.getData();
            if (d != null && d.getClipData() != null && d.getClipData().getItemCount() > 0) {
                us = new Uri[d.getClipData().getItemCount()];
                for (int i = 0; i < us.length; i++) us[i] = d.getClipData().getItemAt(i).getUri();
            } else if (d != null && d.getData() != null) us = new Uri[]{d.getData()};
            else if (foto != null) us = new Uri[]{foto};
        }
        escolhaArquivo.onReceiveValue(us);
        escolhaArquivo = null;
        foto = null;
    });
    private final ActivityResultLauncher<String> permAvisos = registerForActivityResult(new ActivityResultContracts.RequestPermission(), ok -> {
        prefs.edit().putBoolean("pediu_avisos", true).apply();
        if (depoisAvisos != null) depoisAvisos.run();
        depoisAvisos = null;
    });
    private final ActivityResultLauncher<String> permBluetooth = registerForActivityResult(new ActivityResultContracts.RequestPermission(), ok -> {
        if (ok && depoisBluetooth != null) depoisBluetooth.run();
        else if (!ok) aviso("Sem a permissão de Bluetooth não dá para usar a impressora.", "err");
        depoisBluetooth = null;
    });
    private final ActivityResultLauncher<String[]> permLocal = registerForActivityResult(new ActivityResultContracts.RequestMultiplePermissions(), (Map<String, Boolean> r) -> {
        if (pedidoLocal != null) pedidoLocal.invoke(origemLocal, r.containsValue(true), false);
        pedidoLocal = null;
    });

    FrameLayout raiz() { return raiz; }

    @Override protected void onCreate(Bundle salvo) {
        super.onCreate(salvo);
        prefs = getSharedPreferences("app", MODE_PRIVATE);
        impressora = new Impressora(this);
        raiz = new FrameLayout(this);
        raiz.setBackgroundColor(ContextCompat.getColor(this, R.color.fundo));
        setContentView(raiz);
        ViewCompat.setOnApplyWindowInsetsListener(raiz, (v, in) -> {
            Insets i = in.getInsets(WindowInsetsCompat.Type.systemBars() | WindowInsetsCompat.Type.displayCutout() | WindowInsetsCompat.Type.ime());
            v.setPadding(i.left, i.top, i.right, i.bottom);
            return WindowInsetsCompat.CONSUMED;
        });
        criarWeb();
        getOnBackPressedDispatcher().addCallback(this, new OnBackPressedCallback(true) {
            @Override public void handleOnBackPressed() { voltar(); }
        });
        boolean restaurou = salvo != null && web.restoreState(salvo) != null;
        if (!restaurou && !abrirDe(getIntent())) inicio();
    }

    @Override protected void onNewIntent(@NonNull Intent i) { super.onNewIntent(i); setIntent(i); abrirDe(i); }
    @Override protected void onSaveInstanceState(@NonNull Bundle b) { super.onSaveInstanceState(b); if (web != null) web.saveState(b); }
    @Override protected void onPause() { super.onPause(); CookieManager.getInstance().flush(); }
    @Override protected void onDestroy() { impressora.fechar(); if (web != null) { raiz.removeView(web); web.destroy(); web = null; } super.onDestroy(); }

    private void inicio() {
        String pg = prefs.getString("inicio", "");
        if (!pg.isEmpty()) { web.loadUrl(App.BASE + ("entregador".equals(pg) ? "entregador.html" : "painel.html?app=1")); return; }
        new AlertDialog.Builder(this).setTitle("Como você vai usar o app?").setCancelable(false)
                .setItems(new String[]{"Tenho uma loja ou presto serviço", "Sou entregador"}, (d, i) -> {
                    prefs.edit().putString("inicio", i == 0 ? "painel" : "entregador").apply();
                    inicio();
                }).show();
    }

    /** Aberto por aviso, atalho do ícone ou volta do login. Só aceita endereços do GoPedido. */
    private boolean abrirDe(Intent i) {
        if (i == null) return false;
        String ini = i.getStringExtra("inicio"), url = i.getStringExtra("url");
        i.removeExtra("inicio"); i.removeExtra("url");
        if ("painel".equals(ini) || "entregador".equals(ini)) { prefs.edit().putString("inicio", ini).apply(); inicio(); return true; }
        if (url != null && App.doSite(Uri.parse(url))) { web.loadUrl(url); return true; }
        Uri u = i.getData();
        if (u != null && "gopedidoloja".equals(u.getScheme()) && "login".equals(u.getHost())) {
            i.setData(null);
            String c = u.getQueryParameter("code");
            if (c != null && c.matches("[A-Za-z0-9._~-]{8,300}")) {
                web.loadUrl(App.BASE + ("entregador".equals(prefs.getString("inicio", "")) ? "entregador" : "painel") + ".html?app_code=" + Uri.encode(c));
                return true;
            }
        }
        return false;
    }

    private void voltar() {
        // primeiro fecha a janela aberta na página; depois volta a página; por último minimiza
        web.evaluateJavascript("(function(){var x=document.querySelector('.cfm-wrap [data-r=\"0\"],.sheet.on [data-x]');if(x){x.click();return 1}return 0})()", r -> {
            if ("1".equals(r) || web == null) return;
            if (web.canGoBack()) web.goBack(); else moveTaskToBack(true);
        });
    }

    @SuppressLint("SetJavaScriptEnabled")
    private void criarWeb() {
        web = new WebView(this);
        web.setBackgroundColor(ContextCompat.getColor(this, R.color.fundo));
        raiz.addView(web, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setGeolocationEnabled(true);
        s.setSupportMultipleWindows(true);
        s.setJavaScriptCanOpenWindowsAutomatically(true);
        s.setMediaPlaybackRequiresUserGesture(false);
        s.setAllowFileAccess(false);
        s.setAllowContentAccess(false);
        s.setMixedContentMode(WebSettings.MIXED_CONTENT_NEVER_ALLOW);
        s.setUserAgentString(s.getUserAgentString() + " GoPedidoLoja");
        if (WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_LISTENER)) {
            WebViewCompat.addWebMessageListener(web, "GPApp", Collections.singleton("https://goscripts.com.br"),
                    (v, m, origem, principal, canal) -> { if (principal && m.getData() != null) { site = canal; receber(m.getData()); } });
        } else Toast.makeText(this, "Atualize o \"Android System WebView\" na Play Store para usar avisos e impressora.", Toast.LENGTH_LONG).show();
        web.setWebViewClient(new Navegacao());
        web.setWebChromeClient(new Janelas());
        web.setDownloadListener((url, ua, disp, tipo, tam) -> abrirFora(Uri.parse(url)));
    }

    // ---------------- navegação ----------------
    private static boolean parceiro(String h) { // telas de conexão que voltam para o painel
        for (String d : new String[]{"mercadopago.com.br", "mercadopago.com", "mercadolivre.com.br", "mercadolivre.com", "mercadolibre.com", "melhorenvio.com.br"})
            if (h.equals(d) || h.endsWith("." + d)) return true;
        return false;
    }

    private void abrirFora(Uri u) {
        String e = u.getScheme() == null ? "" : u.getScheme();
        if (!e.matches("https?|tel|mailto|whatsapp|geo")) return;
        try {
            // WhatsApp, mapas e outros apps abrem direto; o resto abre no navegador
            startActivity(new Intent(Intent.ACTION_VIEW, u).addCategory(Intent.CATEGORY_BROWSABLE));
        } catch (ActivityNotFoundException | SecurityException x) { aviso("Não achei um aplicativo para abrir isso.", "err"); }
    }

    private class Navegacao extends WebViewClient {
        @Override public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest r) {
            Uri u = r.getUrl();
            if (!r.isForMainFrame()) return false;
            if (App.doSite(u) || ("https".equals(u.getScheme()) && u.getHost() != null && parceiro(u.getHost()))) return false;
            // a função do Supabase que conecta o Mercado Pago e o Melhor Envio volta para o painel
            if (u.getHost() != null && u.getHost().equals("ypmtdhcgjyxigkuijmje.supabase.co") && String.valueOf(u.getPath()).startsWith("/functions/")) return false;
            abrirFora(u);
            return true;
        }
        @Override public void onReceivedError(WebView v, WebResourceRequest r, WebResourceError e) {
            // o caixa e o garçom têm cópia guardada e abrem sem internet; as outras telas mostram o aviso
            if (r.isForMainFrame()) v.loadUrl("file:///android_asset/sem-internet.html");
        }
        @Override public void onPageStarted(WebView v, String url, Bitmap b) { site = null; }
        @Override public boolean onRenderProcessGone(WebView v, RenderProcessGoneDetail d) { recreate(); return true; }
    }

    private class Janelas extends WebChromeClient {
        /** Links que abrem em outra aba vão para o navegador ou para o app certo (WhatsApp, mapa). */
        @Override public boolean onCreateWindow(WebView v, boolean dialogo, boolean gesto, Message m) {
            WebView j = new WebView(TelaPrincipal.this);
            j.getSettings().setJavaScriptEnabled(true); // a página que abriu escreve o endereço depois
            j.setWebViewClient(new WebViewClient() {
                boolean foi;
                private void ir(WebView x, Uri u) {
                    if (foi) return;
                    foi = true;
                    x.stopLoading();
                    if ("https".equals(u.getScheme()) && App.doSite(u)) navegador(u); else abrirFora(u);
                    x.post(x::destroy);
                }
                @Override public boolean shouldOverrideUrlLoading(WebView x, WebResourceRequest r) { ir(x, r.getUrl()); return true; }
                @Override public void onPageStarted(WebView x, String url, Bitmap b) { if (url != null && url.startsWith("http")) ir(x, Uri.parse(url)); }
            });
            j.setWebChromeClient(new WebChromeClient() { @Override public void onCloseWindow(WebView x) { x.post(x::destroy); } });
            ((WebView.WebViewTransport) m.obj).setWebView(j);
            m.sendToTarget();
            return true;
        }

        @Override public boolean onShowFileChooser(WebView v, ValueCallback<Uri[]> cb, FileChooserParams p) {
            if (escolhaArquivo != null) escolhaArquivo.onReceiveValue(null);
            escolhaArquivo = cb;
            String[] tipos = p.getAcceptTypes();
            boolean imagem = tipos == null || tipos.length == 0;
            if (tipos != null) for (String t : tipos) if (t.isEmpty() || t.startsWith("image/")) imagem = true;
            Intent galeria = new Intent(Intent.ACTION_GET_CONTENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*");
            if (tipos != null && tipos.length > 0 && !tipos[0].isEmpty() && tipos[0].contains("/")) galeria.putExtra(Intent.EXTRA_MIME_TYPES, tipos);
            galeria.putExtra(Intent.EXTRA_ALLOW_MULTIPLE, p.getMode() == FileChooserParams.MODE_OPEN_MULTIPLE);
            Intent escolha = Intent.createChooser(galeria, "Escolher arquivo");
            foto = null;
            if (imagem) try {
                File f = new File(pasta("fotos"), "foto-" + System.currentTimeMillis() + ".jpg");
                foto = FileProvider.getUriForFile(TelaPrincipal.this, getPackageName() + ".arquivos", f);
                Intent camera = new Intent(MediaStore.ACTION_IMAGE_CAPTURE).putExtra(MediaStore.EXTRA_OUTPUT, foto)
                        .addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION | Intent.FLAG_GRANT_READ_URI_PERMISSION);
                camera.setClipData(ClipData.newRawUri("", foto));
                escolha.putExtra(Intent.EXTRA_INITIAL_INTENTS, new Intent[]{camera});
            } catch (IOException e) { foto = null; }
            try { arquivos.launch(escolha); }
            catch (ActivityNotFoundException e) { escolhaArquivo.onReceiveValue(null); escolhaArquivo = null; }
            return true;
        }

        @Override public void onGeolocationPermissionsShowPrompt(String origem, GeolocationPermissions.Callback cb) {
            if (!origem.matches("https://goscripts\\.com\\.br/?")) { cb.invoke(origem, false, false); return; }
            if (tem(Manifest.permission.ACCESS_FINE_LOCATION) || tem(Manifest.permission.ACCESS_COARSE_LOCATION)) { cb.invoke(origem, true, false); return; }
            pedidoLocal = cb;
            origemLocal = origem;
            permLocal.launch(new String[]{Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION});
        }
    }

    private boolean tem(String p) { return ContextCompat.checkSelfPermission(this, p) == PackageManager.PERMISSION_GRANTED; }
    private File pasta(String n) throws IOException {
        File d = new File(getCacheDir(), n);
        if (!d.isDirectory() && !d.mkdirs()) throw new IOException("pasta");
        File[] velhos = d.listFiles();
        if (velhos != null) for (File f : velhos) if (f.lastModified() < System.currentTimeMillis() - 86_400_000L) //noinspection ResultOfMethodCallIgnored
            f.delete();
        return d;
    }
    private void navegador(Uri u) {
        try { new CustomTabsIntent.Builder().setShowTitle(true).build().launchUrl(this, u); }
        catch (ActivityNotFoundException e) { abrirFora(u); }
    }

    // ---------------- conversa com o site ----------------
    void aviso(String texto, String tipo) {
        runOnUiThread(() -> {
            try { if (site != null) { site.postMessage(new JSONObject().put("toast", texto).put("tipo", tipo).toString()); return; } } catch (JSONException | RuntimeException ignored) { }
            if (!isFinishing()) Toast.makeText(this, texto, Toast.LENGTH_LONG).show();
        });
    }

    private void responder(JavaScriptReplyProxy canal, String id, JSONObject r) {
        try { canal.postMessage(new JSONObject().put("id", id).put("r", r).toString()); } catch (JSONException | RuntimeException ignored) { }
    }

    private void receber(String texto) {
        final JavaScriptReplyProxy canal = site;
        try {
            JSONObject m = new JSONObject(texto);
            String id = m.optString("id");
            switch (m.optString("acao")) {
                case "avisos_estado": responder(canal, id, estadoAvisos()); break;
                case "avisos_ligar":
                    Runnable ligar = () -> ligarAvisos(canal, id);
                    if (Build.VERSION.SDK_INT >= 33 && !tem(Manifest.permission.POST_NOTIFICATIONS)) { depoisAvisos = ligar; permAvisos.launch(Manifest.permission.POST_NOTIFICATIONS); }
                    else ligar.run();
                    break;
                case "imprimir":
                    String html = m.optString("html");
                    if (impressora.escolhida()) comBluetooth(() -> impressora.imprimir(html)); else impressora.imprimir(html);
                    break;
                case "impressora": comBluetooth(() -> impressora.escolher()); break;
                case "navegador":
                    Uri u = Uri.parse(m.optString("url"));
                    if ("https".equals(u.getScheme())) navegador(u);
                    break;
                case "pdf": arquivo(m.getString("nome"), m.getString("dados"), m.optBoolean("compartilhar")); break;
                default: break;
            }
        } catch (JSONException e) { aviso("Não deu para concluir. Tente de novo.", "err"); }
    }

    private void comBluetooth(Runnable f) {
        if (Build.VERSION.SDK_INT >= 31 && !tem(Manifest.permission.BLUETOOTH_CONNECT)) { depoisBluetooth = f; permBluetooth.launch(Manifest.permission.BLUETOOTH_CONNECT); }
        else f.run();
    }

    private boolean temFirebase() { return !FirebaseApp.getApps(this).isEmpty(); }

    private JSONObject estadoAvisos() throws JSONException {
        boolean ok = NotificationManagerCompat.from(this).areNotificationsEnabled();
        boolean pediu = Build.VERSION.SDK_INT < 33 || prefs.getBoolean("pediu_avisos", false);
        boolean podePedir = Build.VERSION.SDK_INT >= 33 && shouldShowRequestPermissionRationale(Manifest.permission.POST_NOTIFICATIONS);
        return new JSONObject().put("firebase", temFirebase()).put("permitido", ok).put("negado", !ok && pediu && !podePedir);
    }

    private void ligarAvisos(JavaScriptReplyProxy canal, String id) {
        try {
            JSONObject r = estadoAvisos().put("aparelho", Build.MANUFACTURER + " " + Build.MODEL);
            if (!temFirebase() || !r.getBoolean("permitido")) { responder(canal, id, r); return; }
            FirebaseMessaging.getInstance().getToken().addOnCompleteListener(this, t -> {
                try { if (t.isSuccessful()) r.put("token", t.getResult()); } catch (JSONException ignored) { }
                responder(canal, id, r);
            });
        } catch (JSONException ignored) { }
    }

    private void arquivo(String nome, String dados, boolean compartilhar) {
        String limpo = nome.replaceAll("[^A-Za-z0-9._-]", "-");
        boolean csv = limpo.endsWith(".csv");
        if (!csv && !limpo.endsWith(".pdf")) limpo += ".pdf";
        String tipo = csv ? "text/csv" : "application/pdf";
        try {
            byte[] b = Base64.decode(dados, Base64.DEFAULT);
            if (!compartilhar && Build.VERSION.SDK_INT >= 29) {
                ContentResolver cr = getContentResolver();
                ContentValues v = new ContentValues();
                v.put(MediaStore.MediaColumns.DISPLAY_NAME, limpo);
                v.put(MediaStore.MediaColumns.MIME_TYPE, tipo);
                Uri u = cr.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, v);
                if (u == null) throw new IOException("downloads");
                try (OutputStream o = cr.openOutputStream(u)) { if (o == null) throw new IOException("downloads"); o.write(b); }
                aviso("Arquivo salvo na pasta Downloads", "ok");
                return;
            }
            File f = new File(pasta("docs"), limpo);
            try (FileOutputStream o = new FileOutputStream(f)) { o.write(b); }
            Uri u = FileProvider.getUriForFile(this, getPackageName() + ".arquivos", f);
            Intent i = new Intent(Intent.ACTION_SEND).setType(tipo).putExtra(Intent.EXTRA_STREAM, u).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
            i.setClipData(ClipData.newRawUri(limpo, u));
            startActivity(Intent.createChooser(i, "Enviar arquivo"));
        } catch (IOException | IllegalArgumentException e) { aviso("Não deu para salvar o arquivo.", "err"); }
    }
}
