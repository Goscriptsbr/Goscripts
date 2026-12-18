# Servidor do GoVila v0.3 (separado do Sinucou)

Serviço próprio no Render. Não usa nada do serviço, da branch nem dos dados do "sinucou".

## Subir no Render
1. Crie um repositório novo no GitHub da GoScripts (ex.: `Goscriptsbr/govila-server`)
   ou uma branch nova `govila` — nunca a branch `sinucou`.
2. Envie `server.js` e `package.json`.
3. Render: New > Web Service > escolha o repositório/branch.
   - Name: `govila` (endereço wss://govila.onrender.com, que já é o padrão do app)
   - Runtime: Node · Build: `npm install` · Start: `npm start`
4. Abra https://govila.onrender.com: deve aparecer "GoVila online".

## IMPORTANTE: disco para não perder contas
Agora moedas, itens e lugares ficam no servidor. Sem disco, tudo zera quando o
Render reinicia ou quando você publica uma versão nova.
- Para testar rapidinho: plano Free funciona, mas pode zerar.
- Para valer: plano Starter + Disk (1 GB) montado em /data e a variável DATA_DIR=/data.
  Esse disco é só do GoVila.

## Regras que o servidor aplica
- 1 lugar por conta. Moedas iniciais 500, +50 por dia, +5 a cada 2 min online.
- Lotes: anel 1 (colado na Praça) 2000, anel 2 1000, anel 3 500, depois 300.
- IPTU semanal: 100 / 60 / 30 / 15 conforme o anel, descontado automaticamente.
- 60 dias de IPTU atrasado ou 60 dias sem jogar: o lote volta pra cidade e os móveis
  vão para o inventário do dono.
- A cidade abre um anel novo quando 80% dos lotes estão ocupados.
- Devolver o lote ao jogo devolve metade do valor pago. Móveis não são revendidos pro jogo.

## Conta de teste do dono (moedas)
No Render, em govila > Environment, adicione a variável ADMIN_IDS com o seu ID
(aparece em "Meu lugar" no jogo). Essa conta entra sempre com pelo menos 50.000 moedas
e pode usar no chat: /moedas 100000
