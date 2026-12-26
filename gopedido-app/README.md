# GoPedido Loja (Android)

App do lojista, do prestador de serviço e do entregador. Mostra o painel de `goscripts.com.br/delivery` e acrescenta:
aviso com som alto (Firebase), impressora térmica Bluetooth, foto pela câmera, localização, PDF e login com Google pelo navegador.

O GitHub gera o app sozinho a cada mudança nesta pasta: aba **Actions → App GoPedido Loja (Android)** → último resultado → **Artifacts**.

## O que falta configurar (uma vez)

1. **Banco:** rodar `delivery/supabase-v42.sql` no SQL Editor do Supabase.
2. **Função:** publicar de novo `delivery/supabase/functions/ff-email/index.ts`, com "Verify JWT" desligado, como já é hoje.
3. **Login com Google:** em Supabase → Authentication → URL Configuration → Redirect URLs, incluir `https://goscripts.com.br/delivery/app-login.html`.
4. **Avisos:** no Firebase, criar um app Android com o pacote `br.com.goscripts.gopedidoloja`.
   - Baixar o `google-services.json` e colocar em `gopedido-app/app/`.
   - Em Contas de serviço, gerar a chave privada e guardar o conteúdo no segredo `FCM_CONTA` das Edge Functions do Supabase. **Nunca** colocar essa chave no GitHub.
5. **Play Store:** guardar a chave de assinatura nos segredos do repositório: `GOPEDIDO_CHAVE_BASE64` e `GOPEDIDO_CHAVE_SENHA`.

A venda dos planos do GoPedido fica fora do app, por causa das regras de cobrança da Play Store.
