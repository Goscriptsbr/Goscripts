// GoPedido — painel das lojas de Mão de obra e serviços: orçamentos, assinatura do cliente, recibo e Pix.
// Aba "Orçamentos" do painel.html. Precisa do SQL v42 e da função ff-email publicada de novo.
(function () {
  const { $, esc, brl, ic } = GP;
  let sb = null, loja = null, lista = [], servicos = [], filtro = 'abertos', busca = '', timer = null, assinaturas = {};
  const num = (v) => { const n = parseFloat(String(v || '').replace(/\./g, '').replace(',', '.')); return isNaN(n) ? 0 : n; };
  const r2 = (v) => Math.round((v + Number.EPSILON) * 100) / 100;
  const dataBR = (d) => d ? String(d).slice(0, 10).split('-').reverse().join('/') : '';
  const link = (o) => GP.cfg.siteUrl + 'orcamento.html?t=' + o.token;
  const linkLoja = () => GP.cfg.siteUrl + 'orcamento.html?l=' + loja.slug;
  const erro = (e) => /ff_orc|relation|schema cache|does not exist/i.test((e && e.message) || '') ? 'Falta rodar o SQL v42 no Supabase.' : GP.err(e);
  const SIT = { pedido: ['Pedido novo', 'b-brand'], rascunho: ['Rascunho', 'b-off'], enviado: ['Aguardando o cliente', 'b-warn'], aprovado: ['Aprovado', 'b-ok'], recusado: ['Recusado', 'b-bad'], pago: ['Pago', 'b-ok'], cancelado: ['Cancelado', 'b-off'] };
  const FILTROS = [['abertos', 'Em aberto', ['pedido', 'rascunho', 'enviado']], ['aprovados', 'Aprovados', ['aprovado']], ['pagos', 'Pagos', ['pago']], ['outros', 'Encerrados', ['recusado', 'cancelado']]];
  const FORMAS = [['pix', 'Pix'], ['dinheiro', 'Dinheiro'], ['credito', 'Crédito'], ['debito', 'Débito'], ['outro', 'Outro']];
  const UN = ['un', 'm²', 'm', 'hora', 'dia', 'ponto', 'visita', 'kg', 'saco', 'lata', 'caixa'];
  // Serviços mais comuns de cada profissão. Os preços ficam em branco: cada um cobra o seu.
  const MODELOS = {
    'Pintor': [['Pintura de parede (mão de obra)', 'm²'], ['Pintura de teto (mão de obra)', 'm²'], ['Aplicação de massa corrida', 'm²'], ['Pintura de porta', 'un'], ['Tinta', 'lata']],
    'Pedreiro': [['Assentamento de piso', 'm²'], ['Assentamento de azulejo', 'm²'], ['Reboco', 'm²'], ['Parede de alvenaria', 'm²'], ['Contrapiso', 'm²'], ['Diária de pedreiro', 'dia'], ['Diária de ajudante', 'dia']],
    'Ar-condicionado': [['Instalação de ar-condicionado split', 'un'], ['Limpeza e higienização', 'un'], ['Recarga de gás', 'un'], ['Tubulação extra', 'm'], ['Visita técnica', 'visita']],
    'Eletricista': [['Instalação de tomada', 'ponto'], ['Instalação de luminária', 'ponto'], ['Instalação de chuveiro', 'un'], ['Troca de disjuntor', 'un'], ['Visita técnica', 'visita']],
    'Encanador': [['Conserto de vazamento', 'un'], ['Troca de torneira', 'un'], ['Desentupimento', 'un'], ['Ponto de água', 'ponto'], ['Visita técnica', 'visita']],
    'Montador de móveis': [['Montagem de guarda-roupa', 'un'], ['Montagem de cozinha', 'un'], ['Desmontagem', 'un'], ['Instalação de prateleira', 'un']],
    'Jardineiro': [['Corte de grama', 'm²'], ['Poda', 'un'], ['Limpeza de terreno', 'm²'], ['Diária', 'dia']],
    'Limpeza': [['Diária de limpeza', 'dia'], ['Limpeza pós-obra', 'm²'], ['Limpeza de vidros', 'm²']]
  };

  // ---------- janela ----------
  function janela(titulo, corpo, rodape) {
    fechar();
    const w = document.createElement('div');
    w.className = 'sheet modal on'; w.id = 'or-mod'; w.setAttribute('role', 'dialog'); w.setAttribute('aria-modal', 'true');
    w.innerHTML = `<div class="sheet-head"><h3>${esc(titulo)}</h3><button class="icon-btn" type="button" data-x aria-label="Fechar">${ic('x')}</button></div><div class="sheet-body">${corpo}</div>${rodape ? `<div class="sheet-foot">${rodape}</div>` : ''}`;
    document.body.appendChild(w); $('ov').classList.add('on'); w.querySelector('[data-x]').onclick = fechar;
    return w;
  }
  function fechar() { const w = $('or-mod'); if (w) { w.remove(); $('ov').classList.remove('on'); } }
  document.addEventListener('click', (e) => { if (e.target && e.target.id === 'ov' && $('or-mod')) fechar(); });
  async function ocupar(b, f) { const t = b.innerHTML; b.disabled = true; b.innerHTML = '<span class="spin"></span>'; try { return await f(); } catch (e) { GP.toast(erro(e), 'err'); } finally { if (b.isConnected) { b.disabled = false; b.innerHTML = t; } } }
  async function rpc(n, a) { const { data, error } = await sb.rpc(n, a); if (error) throw error; return Array.isArray(data) ? data[0] : data; }
  async function funcao(body) {
    const { data, error } = await sb.functions.invoke('ff-email', { body });
    if (error) { let j = null; try { j = await error.context.json(); } catch (_) {} throw new Error((j && j.error) || error.message); }
    return data;
  }
  const guardar = (o) => { const i = lista.findIndex(x => x.id === o.id); if (i < 0) lista.unshift(o); else lista[i] = o; render(); return o; };

  // ---------- lista ----------
  async function carregar() {
    const id = loja.id;
    const [a, b] = await Promise.all([
      sb.from('ff_orcamentos').select('*').eq('loja_id', id).order('criado_em', { ascending: false }).limit(1000),
      sb.from('ff_orc_servicos').select('*').eq('loja_id', id).order('nome')
    ]);
    if (!loja || loja.id !== id) return;
    if (a.error || b.error) { $('orc-lista').innerHTML = `<div class="card empty"><h4>Não foi possível carregar</h4><p>${esc(erro(a.error || b.error))}</p></div>`; return; }
    lista = a.data || []; servicos = b.data || []; render();
  }
  function render() {
    const cont = (f) => lista.filter(o => f[2].includes(o.status)).length, mes = GP.dataSP().slice(0, 7);
    const soma = (s, campo) => lista.filter(o => s.includes(o.status) && (!campo || (o[campo] && GP.dataSP(new Date(o[campo])).startsWith(mes)))).reduce((t, o) => t + Number(o.total), 0);
    $('orc-resumo').innerHTML = `<div><span>Aguardando o cliente</span><b>${brl(soma(['enviado']))}</b></div><div><span>Aprovado, a receber</span><b>${brl(soma(['aprovado']))}</b></div><div><span>Recebido no mês</span><b>${brl(soma(['pago'], 'pago_em'))}</b></div>`;
    $('orc-filtro').innerHTML = FILTROS.map(f => `<button type="button" data-f="${f[0]}" class="${filtro === f[0] ? 'on' : ''}">${f[1]}${cont(f) ? ` (${cont(f)})` : ''}</button>`).join('');
    const f = FILTROS.find(x => x[0] === filtro);
    const arr = lista.filter(o => busca ? GP.acha(GP.semAcento([o.cliente_nome, o.titulo, o.numero, o.cliente_telefone, o.pedido_texto].join(' ')), busca) : f[2].includes(o.status));
    arr.sort((x, y) => (y.status === 'pedido') - (x.status === 'pedido') || (x.criado_em < y.criado_em ? 1 : -1));
    $('orc-lista').innerHTML = arr.length ? arr.map(o => {
      const venc = o.status === 'enviado' && o.validade && o.validade < GP.dataSP(), s = venc ? ['Vencido', 'b-bad'] : SIT[o.status];
      return `<button type="button" class="card orc-it" data-o="${o.id}"><div class="row between"><b class="ellipsis">${esc(o.cliente_nome)}</b><span class="badge ${s[1]}" style="flex:none">${s[0]}</span></div>
        <div class="small muted clamp2">nº ${o.numero} · ${esc(o.titulo || o.pedido_texto || (o.itens[0] || {}).nome || '')}</div>
        <div class="row between" style="margin-top:6px"><b class="orc-v">${o.status === 'pedido' ? 'Fazer orçamento' : brl(o.total)}</b><span class="small muted">${o.status === 'enviado' ? (o.visto_em ? 'O cliente já abriu' : 'Ainda não abriu') : dataBR(GP.dataSP(new Date(o.criado_em)))}</span></div></button>`;
    }).join('') : `<div class="card empty" style="grid-column:1/-1"><div class="big">${ic('receipt')}</div><h4>${busca ? 'Nada encontrado' : filtro === 'abertos' ? 'Nenhum orçamento em aberto' : 'Nada por aqui ainda'}</h4><p>${filtro === 'abertos' && !busca ? 'Toque em “Novo orçamento” ou divulgue o link da sua página para receber pedidos.' : ''}</p></div>`;
  }

  // ---------- criar e editar ----------
  const kRasc = () => 'gp_orc_rasc_' + loja.id;
  function editar(o, copia) {
    const salvo = !o && GP.ls.get(kRasc());
    const d = o ? { ...o, itens: (o.itens || []).map(i => ({ ...i })) } : salvo || {};
    if (!d.itens || !d.itens.length) d.itens = [{ nome: '', un: 'un', qtd: 1, preco: 0 }];
    if (!o && !salvo) { const v = new Date(Date.now() + 15 * 864e5); d.validade = GP.dataSP(v); }
    if (o && !o.validade && o.status === 'pedido') d.validade = GP.dataSP(new Date(Date.now() + 15 * 864e5));
    const id = o && !copia ? o.id : null;
    let itens = d.itens;
    const cli = [...new Map(lista.map(x => [x.cliente_nome.toLowerCase(), x])).values()].slice(0, 300);
    const w = janela(id ? `Orçamento nº ${o.numero}` : 'Novo orçamento', `
      ${o && o.pedido_texto && !copia ? `<div class="orc-ped"><b>O que o cliente pediu</b><p>${esc(o.pedido_texto)}</p></div>` : ''}
      ${o && o.status === 'enviado' ? '<div class="warnline" style="margin-bottom:12px">Este orçamento já foi enviado. Ao salvar, o cliente passa a ver a versão nova no mesmo link.</div>' : ''}
      ${salvo ? '<p class="small muted" style="margin-bottom:12px">Continuando o orçamento que você não salvou. <button type="button" id="oe-zero" style="text-decoration:underline;font-weight:700">Começar do zero</button></p>' : ''}
      <label class="field"><span>Nome do cliente</span><input class="input" id="oe-nome" maxlength="100" list="oe-clis" autocomplete="off" value="${esc(d.cliente_nome || '')}"></label>
      <datalist id="oe-clis">${cli.map(x => `<option value="${esc(x.cliente_nome)}">`).join('')}</datalist>
      <div class="grid2"><label class="field"><span>WhatsApp</span><input class="input" id="oe-tel" inputmode="tel" maxlength="20" value="${esc(d.cliente_telefone || '')}"></label>
        <label class="field"><span>E-mail</span><input class="input" id="oe-email" type="email" maxlength="160" value="${esc(d.cliente_email || '')}"><small>O código para assinar vai para este e-mail.</small></label></div>
      <label class="field"><span>Endereço do serviço</span><input class="input" id="oe-end" maxlength="300" value="${esc(d.cliente_endereco || '')}"></label>
      <label class="field"><span>Título</span><input class="input" id="oe-tit" maxlength="120" placeholder="Ex.: Instalação de ar-condicionado na sala" value="${esc(d.titulo || '')}"></label>
      <div class="row between" style="margin:18px 0 8px;flex-wrap:wrap"><b>Serviços e materiais</b><div class="row" style="gap:6px"><button type="button" class="btn btn-ghost btn-sm" id="oe-cat">${ic('list')}Lista pronta</button><button type="button" class="btn btn-ghost btn-sm" id="oe-calc">${ic('grid')}Calcular</button></div></div>
      <div id="oe-extra"></div><div id="oe-itens"></div>
      <button type="button" class="btn btn-soft btn-block" id="oe-add">${ic('plus')}Adicionar item</button>
      <div class="grid2" style="margin-top:16px"><label class="field"><span>Desconto</span><div class="prefix"><i>R$</i><input class="input" id="oe-desc" inputmode="numeric" placeholder="0,00" value="${Number(d.desconto) ? GP.fmtMoeda(d.desconto) : ''}"></div></label>
        <label class="field"><span>Válido até</span><input class="input" type="date" id="oe-val" value="${esc(d.validade || '')}"></label></div>
      <div class="grid2"><label class="field"><span>Prazo do serviço</span><input class="input" id="oe-prazo" maxlength="120" placeholder="Ex.: 3 dias úteis" value="${esc(d.prazo || '')}"></label>
        <label class="field"><span>Forma de pagamento</span><input class="input" id="oe-pag" maxlength="300" placeholder="Ex.: 50% na entrada e 50% no final" value="${esc(d.pagamento || '')}"></label></div>
      <label class="field"><span>Observações</span><textarea class="input" id="oe-obs" maxlength="2000" placeholder="Garantia, o que não está incluso…">${esc(d.obs || '')}</textarea></label>`,
      `<div class="row between" style="width:100%;gap:10px"><div><span class="small muted">Total</span><br><b id="oe-tot" style="font-size:1.2rem"></b></div><button type="button" class="btn btn-primary" id="oe-ok">Salvar e continuar</button></div>`);
    if ($('oe-zero')) $('oe-zero').onclick = () => { GP.ls.del(kRasc()); editar(null); };
    GP.phoneMask($('oe-tel')); GP.moneyMask($('oe-desc'));
    const subtotal = () => r2(itens.reduce((t, i) => t + r2((Number(i.qtd) || 0) * (Number(i.preco) || 0)), 0));
    const ler = () => ({ cliente_nome: $('oe-nome').value.trim(), cliente_telefone: $('oe-tel').value.trim(), cliente_email: $('oe-email').value.trim().toLowerCase(), cliente_endereco: $('oe-end').value.trim(), titulo: $('oe-tit').value.trim(),
      desconto: num($('oe-desc').value), validade: $('oe-val').value, prazo: $('oe-prazo').value.trim(), pagamento: $('oe-pag').value.trim(), obs: $('oe-obs').value.trim(), itens });
    const somar = () => { $('oe-tot').textContent = brl(Math.max(0, subtotal() - num($('oe-desc').value))); if (!id) GP.ls.set(kRasc(), ler()); };
    const qtdTxt = (q) => Number(q) ? Number(q).toLocaleString('pt-BR', { maximumFractionDigits: 3, useGrouping: false }) : '';
    function desenhar(foco) {
      $('oe-itens').innerHTML = itens.map((i, k) => `<div class="orc-li" data-k="${k}">
        <div class="row" style="gap:8px"><input class="input grow" data-c="nome" list="oe-srv" maxlength="200" placeholder="Serviço ou material" aria-label="Serviço ou material" value="${esc(i.nome)}"><button type="button" class="icon-btn" data-del aria-label="Remover item">${ic('trash')}</button></div>
        <div class="orc-n"><label><span>Qtd</span><input class="input" data-c="qtd" inputmode="decimal" value="${qtdTxt(i.qtd)}"></label>
          <label><span>Unidade</span><select class="input" data-c="un">${[...new Set([...UN, i.un])].map(u => `<option ${u === i.un ? 'selected' : ''}>${esc(u)}</option>`).join('')}</select></label>
          <label><span>Preço</span><input class="input" data-c="preco" inputmode="numeric" placeholder="0,00" value="${Number(i.preco) ? GP.fmtMoeda(i.preco) : ''}"></label><b data-tot>${brl(r2(i.qtd * i.preco))}</b></div></div>`).join('')
        + `<datalist id="oe-srv">${servicos.map(s => `<option value="${esc(s.nome)}">`).join('')}</datalist>`;
      $('oe-itens').querySelectorAll('[data-c="preco"]').forEach(GP.moneyMask);
      if (foco) { const e = $('oe-itens').querySelectorAll('[data-c="nome"]'); e[e.length - 1].focus(); }
      somar();
    }
    const juntar = (novos) => { itens = itens.filter(i => i.nome.trim() || Number(i.preco)).concat(novos); $('oe-extra').innerHTML = ''; desenhar(); };
    $('oe-itens').oninput = (e) => {
      const el = e.target, li = el.closest('[data-k]'); if (!li) return; const i = itens[li.dataset.k], c = el.dataset.c;
      i[c] = c === 'qtd' ? num(el.value) : c === 'preco' ? num(el.value) : el.value;
      if (c === 'nome') { const s = servicos.find(x => x.nome === el.value); if (s && !Number(i.preco)) { i.un = s.un; i.preco = Number(s.preco); li.querySelector('[data-c="un"]').value = s.un; li.querySelector('[data-c="preco"]').value = GP.fmtMoeda(s.preco); } }
      li.querySelector('[data-tot]').textContent = brl(r2(i.qtd * i.preco)); somar();
    };
    $('oe-itens').onclick = (e) => { const b = e.target.closest('[data-del]'); if (!b) return; itens.splice(b.closest('[data-k]').dataset.k, 1); if (!itens.length) itens.push({ nome: '', un: 'un', qtd: 1, preco: 0 }); desenhar(); };
    $('oe-add').onclick = () => { itens.push({ nome: '', un: 'un', qtd: 1, preco: 0 }); desenhar(true); };
    w.querySelector('.sheet-body').addEventListener('input', somar);
    $('oe-nome').onchange = () => { const x = cli.find(y => y.cliente_nome === $('oe-nome').value); if (x) [['oe-tel', 'cliente_telefone'], ['oe-email', 'cliente_email'], ['oe-end', 'cliente_endereco']].forEach(([a, b]) => { if (!$(a).value) $(a).value = x[b] || ''; }); somar(); };
    $('oe-cat').onclick = () => {
      if ($('oe-extra').dataset.q === 'cat' && $('oe-extra').innerHTML) { $('oe-extra').innerHTML = ''; return; }
      $('oe-extra').dataset.q = 'cat'; let prof = servicos.length ? 'Meus serviços' : GP.ls.get('gp_orc_prof') || 'Pintor';
      const ver = () => {
        const it = prof === 'Meus serviços' ? servicos.map(s => [s.nome, s.un, Number(s.preco), s.id]) : MODELOS[prof];
        $('oe-extra').innerHTML = `<div class="orc-cat"><select class="input" id="oc-p" aria-label="Profissão">${[...(servicos.length ? ['Meus serviços'] : []), ...Object.keys(MODELOS)].map(p => `<option ${p === prof ? 'selected' : ''}>${p}</option>`).join('')}</select>
          <div class="orc-chips">${it.map((s, k) => `<button type="button" class="chip" data-s="${k}">${ic('plus')}${esc(s[0])}${s[2] ? ' · ' + brl(s[2]) : ''}</button>`).join('')}</div></div>`;
        $('oc-p').onchange = (e) => { prof = e.target.value; if (prof !== 'Meus serviços') GP.ls.set('gp_orc_prof', prof); ver(); };
        $('oe-extra').onclick = (e) => { const b = e.target.closest('[data-s]'); if (!b) return; const s = it[b.dataset.s]; itens = itens.filter(i => i.nome.trim() || Number(i.preco)); itens.push({ nome: s[0], un: s[1], qtd: 1, preco: s[2] || 0 }); desenhar(); GP.toast('Adicionado. Confira a quantidade e o preço.', 'ok'); };
      };
      ver();
    };
    $('oe-calc').onclick = () => {
      if ($('oe-extra').dataset.q === 'calc' && $('oe-extra').innerHTML) { $('oe-extra').innerHTML = ''; return; }
      $('oe-extra').dataset.q = 'calc'; let q = GP.ls.get('gp_orc_calc') || 'pintura'; $('oe-extra').onclick = null;
      const cp = (i, r, v) => `<label class="field"><span>${r}</span><input class="input" id="${i}" inputmode="decimal" value="${v}"></label>`;
      const ver = () => {
        $('oe-extra').innerHTML = `<div class="orc-cat"><div class="seg3" style="grid-template-columns:1fr 1fr;margin-bottom:10px"><button type="button" data-q="pintura" class="${q === 'pintura' ? 'on' : ''}">Pintura</button><button type="button" data-q="piso" class="${q === 'piso' ? 'on' : ''}">Piso e azulejo</button></div>
          <div class="grid2">${q === 'pintura' ? cp('cc-a', 'Soma da largura das paredes (m)', '') + cp('cc-b', 'Altura (m)', '2,70') + cp('cc-c', 'Portas e janelas para descontar (m²)', '0') + cp('cc-d', 'Demãos', '2') + cp('cc-e', 'Rendimento da tinta (m² por litro, por demão)', '10') + cp('cc-f', 'Litros por lata', '18')
            : cp('cc-a', 'Comprimento (m)', '') + cp('cc-b', 'Largura (m)', '') + cp('cc-c', 'Sobra para recortes (%)', '10') + cp('cc-d', 'm² por caixa', '2')}</div>
          <p class="small" id="cc-r" style="margin:0 0 10px"></p><button type="button" class="btn btn-dark btn-sm" id="cc-ok" disabled>Colocar no orçamento</button><p class="small muted" style="margin-top:8px">É uma estimativa. Confira o rendimento na embalagem do produto.</p></div>`;
        const calc = () => {
          const v = (i) => num($(i).value); let r = null;
          if (q === 'pintura') {
            const area = r2(v('cc-a') * v('cc-b') - v('cc-c')), litros = v('cc-e') > 0 ? r2(area * v('cc-d') / v('cc-e')) : 0, latas = v('cc-f') > 0 ? Math.ceil(litros / v('cc-f') - 1e-9) : 0;
            if (area > 0 && latas > 0) r = { t: `<b>${area.toLocaleString('pt-BR')} m²</b> de parede · cerca de <b>${litros.toLocaleString('pt-BR')} litros</b> de tinta · <b>${latas}</b> lata${latas > 1 ? 's' : ''}`, i: [{ nome: 'Pintura de parede (mão de obra)', un: 'm²', qtd: area, preco: 0 }, { nome: `Tinta (lata de ${v('cc-f').toLocaleString('pt-BR')} litros)`, un: 'lata', qtd: latas, preco: 0 }] };
          } else {
            const area = r2(v('cc-a') * v('cc-b')), com = r2(area * (1 + v('cc-c') / 100)), cx = v('cc-d') > 0 ? Math.ceil(com / v('cc-d') - 1e-9) : 0;
            if (area > 0 && cx > 0) r = { t: `<b>${area.toLocaleString('pt-BR')} m²</b> · com a sobra, <b>${com.toLocaleString('pt-BR')} m²</b> · <b>${cx}</b> caixa${cx > 1 ? 's' : ''}`, i: [{ nome: 'Assentamento de piso (mão de obra)', un: 'm²', qtd: area, preco: 0 }, { nome: 'Piso', un: 'caixa', qtd: cx, preco: 0 }] };
          }
          $('cc-r').innerHTML = r ? r.t : 'Preencha as medidas para ver o resultado.'; $('cc-ok').disabled = !r;
          $('cc-ok').onclick = () => { r.i.forEach(i => { const s = servicos.find(x => x.nome === i.nome); if (s) i.preco = Number(s.preco); }); juntar(r.i); GP.toast('Pronto. Agora coloque o seu preço em cada item.', 'ok'); };
        };
        $('oe-extra').querySelectorAll('[data-q]').forEach(b => { b.onclick = () => { q = b.dataset.q; GP.ls.set('gp_orc_calc', q); ver(); }; });
        $('oe-extra').querySelectorAll('input').forEach(i => { i.oninput = calc; }); calc();
      };
      ver();
    };
    $('oe-ok').onclick = async (e) => {
      const v = ler(); v.itens = itens.filter(i => i.nome.trim() || Number(i.preco));
      if (v.cliente_nome.length < 2) { $('oe-nome').focus(); return GP.toast('Digite o nome do cliente.', 'err'); }
      if (v.cliente_email && !/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(v.cliente_email)) { $('oe-email').focus(); return GP.toast('Confira o e-mail do cliente.', 'err'); }
      if (!v.itens.length) return GP.toast('Coloque pelo menos um item.', 'err');
      if (v.itens.some(i => !i.nome.trim())) return GP.toast('Tem um item sem nome.', 'err');
      if (v.itens.some(i => !(i.qtd > 0))) return GP.toast('Confira as quantidades: precisam ser maiores que zero.', 'err');
      if (v.desconto > subtotal()) return GP.toast('O desconto é maior que o total.', 'err');
      if (v.itens.some(i => !Number(i.preco)) && !(await GP.confirmar('Tem item sem preço', { texto: 'Ele vai aparecer como R$ 0,00 para o cliente. Continuar assim?', ok: 'Continuar', cancelar: 'Voltar', icone: 'receipt' }))) return;
      await ocupar(e.target.closest('button'), async () => {
        const n = guardar(await rpc('ff_orc_salvar', { p_loja: loja.id, p_id: id, p_dados: v }));
        if (!id) GP.ls.del(kRasc());
        // guarda os serviços com preço para o próximo orçamento
        const novos = v.itens.filter(i => i.preco > 0 && i.nome.length <= 120 && !servicos.some(s => s.nome.toLowerCase() === i.nome.trim().toLowerCase()));
        const muda = v.itens.map(i => [servicos.find(s => s.nome === i.nome.trim()), i]).filter(([s, i]) => s && i.preco > 0 && Number(s.preco) !== i.preco);
        const unicos = [...new Map(novos.map(i => [i.nome.trim().toLowerCase(), i])).values()];
        if (unicos.length) { const r = await sb.from('ff_orc_servicos').insert(unicos.map(i => ({ loja_id: loja.id, nome: i.nome.trim(), un: i.un, preco: i.preco }))).select(); if (r.data) servicos = servicos.concat(r.data); }
        for (const [s, i] of muda) { const r = await sb.from('ff_orc_servicos').update({ preco: i.preco, un: i.un }).eq('id', s.id); if (!r.error) { s.preco = i.preco; s.un = i.un; } }
        abrir(n);
      });
    };
    desenhar();
  }

  // ---------- ver um orçamento ----------
  async function dadosPdf(o, tipo) {
    if (['aprovado', 'pago'].includes(o.status) && o.aprovado_por === 'cliente' && !assinaturas[o.id]) {
      const { data, error } = await sb.from('ff_orc_assinaturas').select('*').eq('orcamento_id', o.id).maybeSingle();
      if (error) throw error; if (data) assinaturas[o.id] = data;
    }
    const a = assinaturas[o.id];
    const c = a ? a.conteudo : { loja: loja.nome, loja_cnpj: loja.cnpj, loja_telefone: loja.telefone, numero: o.numero, titulo: o.titulo, cliente: o.cliente_nome, cliente_telefone: o.cliente_telefone, cliente_endereco: o.cliente_endereco,
      itens: o.itens, subtotal: o.subtotal, desconto: o.desconto, total: o.total, prazo: o.prazo, pagamento: o.pagamento, obs: o.obs, validade: o.validade };
    return { tipo, conteudo: c, criado_em: o.criado_em, loja: { cor: loja.cor, imagem_url: loja.imagem_url, endereco: loja.endereco }, assinatura: a, aprovado_em: o.aprovado_em, aprovado_por: o.aprovado_por, pago_em: o.pago_em, pago_forma: o.pago_forma };
  }
  const pdf = async (o, tipo, comp) => OrcPdf.entregar(await OrcPdf.gerar(await dadosPdf(o, tipo)), comp);
  function abrir(o) {
    if (o.status === 'pedido') return editar(o);
    const ed = ['rascunho', 'enviado', 'recusado'].includes(o.status), ap = o.status === 'aprovado', pg = o.status === 'pago', s = SIT[o.status];
    const bt = (id, i, t, cls = 'btn-ghost') => `<button type="button" class="btn ${cls} btn-block" id="${id}">${ic(i)}${t}</button>`;
    const w = janela(`Orçamento nº ${o.numero}`, `
      <div class="row between" style="align-items:flex-start"><div style="min-width:0"><b style="font-size:1.1rem">${esc(o.cliente_nome)}</b><div class="small muted">${esc(o.titulo)}</div></div><span class="badge ${s[1]}" style="flex:none">${s[0]}</span></div>
      <div class="orc-tot">${brl(o.total)}</div>
      <div class="orc-res">${o.itens.map(i => `<div><span>${Number(i.qtd).toLocaleString('pt-BR', { maximumFractionDigits: 3 })} ${esc(i.un)} · ${esc(i.nome)}</span><b>${brl(i.total)}</b></div>`).join('')}${Number(o.desconto) ? `<div><span>Desconto</span><b>- ${brl(o.desconto)}</b></div>` : ''}</div>
      ${o.status === 'enviado' ? `<p class="small muted" style="margin:10px 0">${o.visto_em ? 'O cliente abriu o link em ' + dataBR(GP.dataSP(new Date(o.visto_em))) + '.' : 'O cliente ainda não abriu o link.'}${o.validade ? ' Válido até ' + dataBR(o.validade) + '.' : ''}</p>` : ''}
      ${o.status === 'recusado' ? `<div class="warnline" style="margin:10px 0">O cliente não aprovou${o.recusado_motivo ? ': ' + esc(o.recusado_motivo) : '.'}</div>` : ''}
      ${ap || pg ? `<p class="small" style="margin:10px 0;color:var(--ok);font-weight:700">${ic('shield')} ${o.aprovado_por === 'cliente' ? 'Assinado pelo cliente' : 'Aprovado por fora, registrado por você'} em ${dataBR(GP.dataSP(new Date(o.aprovado_em)))}</p>` : ''}
      <div class="orc-ac">
        ${ed ? bt('oa-wa', 'chat', 'Enviar pelo WhatsApp', 'btn-ok') + bt('oa-em', 'mail', 'Enviar por e-mail', 'btn-primary') : ''}
        ${ap ? bt('oa-pg', 'cash', 'Marcar como pago', 'btn-primary') + (loja.aceita_pix && loja.pix_chave ? bt('oa-px', 'pix', 'Copiar Pix com o valor') : '') : ''}
        ${pg ? bt('oa-rc', 'receipt', 'Enviar recibo em PDF', 'btn-primary') : ''}
        ${bt('oa-pdf', 'upload', 'Compartilhar PDF')}${bt('oa-bx', 'download', 'Baixar PDF')}
        ${o.status !== 'rascunho' && o.status !== 'cancelado' ? bt('oa-lk', 'copy', 'Copiar link do cliente') : ''}
        ${ed ? bt('oa-ed', 'edit', 'Editar') + bt('oa-ap', 'check', 'Cliente aprovou por fora') : ''}
        ${pg ? bt('oa-des', 'refresh', 'Desfazer pagamento') : ''}
        ${bt('oa-dup', 'copy', 'Fazer um igual')}
        ${!pg && o.status !== 'cancelado' ? bt('oa-can', 'x', 'Cancelar orçamento', 'btn-bad') : ''}</div>
      ${ap || pg ? `<div class="orc-cat" style="margin-top:14px"><label class="field" style="margin:0"><span>Lembrar o cliente de chamar de novo</span><select class="input" id="oa-ret" ${o.cliente_email ? '' : 'disabled'}><option value="0">Não lembrar</option>${[1, 3, 6, 12].map(m => `<option value="${m}">Daqui a ${m} ${m > 1 ? 'meses' : 'mês'}</option>`).join('')}</select>
        <small>${!o.cliente_email ? 'Este cliente não tem e-mail cadastrado.' : o.retorno_em ? (o.retorno_aviso_em ? 'O lembrete já foi enviado.' : `Vamos mandar um e-mail em ${dataBR(o.retorno_em)}.`) : 'Bom para limpeza, revisão e manutenção.'}</small></label></div>` : ''}`);
    const ao = (id, f) => { const b = $(id); if (b) b.onclick = () => ocupar(b, f); };
    const sit = async (st, forma) => abrir(guardar(await rpc('ff_orc_situacao', { p_id: o.id, p_status: st, p_forma: forma || 'pix' })));
    ao('oa-wa', async () => {
      // a janela abre antes de falar com o servidor, senão o navegador bloqueia
      const j = GP.nativo ? null : window.open('', '_blank');
      try {
        const n = guardar(await rpc('ff_orc_enviar', { p_id: o.id }));
        const msg = `Olá, ${n.cliente_nome.split(' ')[0]}! Aqui está o seu orçamento nº ${n.numero}, no valor de ${brl(n.total)}. Pelo link você vê os itens, baixa o PDF e aprova: ${link(n)}`;
        const u = n.cliente_telefone ? GP.wa(n.cliente_telefone, msg) : 'https://wa.me/?text=' + encodeURIComponent(msg);
        if (j) j.location = u; else location.href = u; abrir(n);
      } catch (e) { if (j) j.close(); throw e; }
    });
    ao('oa-em', async () => {
      if (!o.cliente_email) { GP.toast('Coloque o e-mail do cliente primeiro.', 'err'); return editar(o); }
      const n = guardar(await rpc('ff_orc_enviar', { p_id: o.id })); await funcao({ acao: 'orc_email', id: o.id }); GP.toast('E-mail enviado para ' + n.cliente_email, 'ok'); abrir(n);
    });
    ao('oa-pdf', () => pdf(o, 'orcamento', true)); ao('oa-bx', () => pdf(o, 'orcamento', false)); ao('oa-rc', () => pdf(o, 'recibo', true));
    ao('oa-lk', () => GP.copy(link(o), 'Link copiado')); ao('oa-px', () => GP.copy(GP.pixPayload(loja, Number(o.total)), 'Pix copiado. Cole na conversa com o cliente.'));
    if ($('oa-ed')) $('oa-ed').onclick = () => editar(o);
    $('oa-dup').onclick = () => editar({ ...o, status: 'rascunho', validade: '' }, true);
    ao('oa-ap', async () => { if (await GP.confirmar('O cliente aprovou por fora?', { texto: 'Fica registrado que foi você que marcou, sem a assinatura dele. Depois disso, o orçamento não pode mais ser editado.', ok: 'Marcar aprovado', cancelar: 'Voltar', icone: 'check' })) await sit('aprovado'); });
    ao('oa-can', async () => { if (await GP.confirmar('Cancelar este orçamento?', { texto: 'O cliente não vai mais conseguir aprovar pelo link.', ok: 'Cancelar orçamento', cancelar: 'Voltar', icone: 'x', perigo: true })) await sit('cancelado'); });
    ao('oa-des', async () => { if (await GP.confirmar('Desfazer o pagamento?', { texto: 'O valor sai do Financeiro e o orçamento volta para Aprovado.', ok: 'Desfazer', cancelar: 'Voltar', icone: 'refresh' })) await sit('aprovado'); });
    if ($('oa-pg')) $('oa-pg').onclick = () => {
      const x = janela('Como o cliente pagou?', `<p class="small muted" style="margin-bottom:12px">Confira no seu banco antes de marcar. ${brl(o.total)} entram no Financeiro de hoje.</p><div class="orc-ac">${FORMAS.map(f => `<button type="button" class="btn btn-ghost btn-block" data-fm="${f[0]}">${f[1]}</button>`).join('')}</div>`);
      x.querySelectorAll('[data-fm]').forEach(b => { b.onclick = () => ocupar(b, async () => { await sit('pago', b.dataset.fm); GP.toast('Pagamento registrado', 'ok'); }); });
    };
    if ($('oa-ret')) $('oa-ret').onchange = async (e) => { try { const m = Number(e.target.value); abrir(guardar(await rpc('ff_orc_retorno', { p_id: o.id, p_meses: m }))); GP.toast(m ? 'Lembrete marcado' : 'Lembrete desligado', 'ok'); } catch (er) { GP.toast(erro(er), 'err'); } };
    return w;
  }

  window.OrcPainel = {
    async abrir(cliente, l) {
      sb = cliente; loja = l; lista = []; assinaturas = {}; busca = ''; filtro = 'abertos'; $('orc-busca').value = '';
      $('orc-novo').innerHTML = ic('plus') + 'Novo orçamento'; $('orc-novo').onclick = () => editar(null);
      $('orc-link').onclick = () => GP.copy(linkLoja(), 'Link da sua página copiado');
      $('orc-busca').oninput = (e) => { busca = e.target.value.trim(); render(); };
      $('orc-filtro').onclick = (e) => { const b = e.target.closest('[data-f]'); if (b) { filtro = b.dataset.f; busca = $('orc-busca').value = ''; render(); } };
      $('orc-lista').onclick = (e) => { const b = e.target.closest('[data-o]'); if (b) abrir(lista.find(o => o.id === b.dataset.o)); };
      $('orc-lista').innerHTML = '<div class="sk" style="height:110px;border-radius:16px"></div>';
      await carregar(); clearInterval(timer); timer = setInterval(() => { if (!document.hidden && !$('or-mod')) carregar(); }, 60000);
    },
    recarregar: () => { if (loja && !$('or-mod')) carregar(); },
    parar: () => { clearInterval(timer); loja = null; }
  };
})();
