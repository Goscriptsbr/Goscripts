// GoPedido — gera o PDF do orçamento e do recibo no próprio aparelho (sem biblioteca e sem internet)
(function () {
  // Larguras das fontes padrão do PDF (Helvetica e Helvetica-Bold), caracteres 32 a 126
  const L1 = [278,278,355,556,556,889,667,191,333,333,389,584,278,333,278,278,556,556,556,556,556,556,556,556,556,556,278,278,584,584,584,556,1015,667,667,722,722,667,611,778,722,278,500,667,556,833,722,778,667,778,722,667,611,722,667,944,667,667,611,278,278,278,469,556,333,556,556,500,556,556,278,556,556,222,222,500,222,833,556,556,556,556,333,500,278,556,500,722,500,500,500,334,260,334,584];
  const L2 = [278,333,474,556,556,889,722,238,333,333,389,584,278,333,278,278,556,556,556,556,556,556,556,556,556,556,333,333,584,584,584,611,975,722,722,722,722,667,611,778,722,278,556,722,611,833,722,778,667,778,722,667,611,722,667,944,667,667,611,333,278,333,584,556,333,556,611,556,611,556,333,611,611,278,278,556,278,889,611,611,611,611,389,556,333,611,556,778,556,556,500,389,280,389,584];
  const ESPECIAIS = { '€': 128, '…': 133, '‘': 145, '’': 146, '“': 147, '”': 148, '•': 149, '–': 150, '—': 151, '™': 153 };
  const codigo = (ch) => { const c = ch.codePointAt(0); return ESPECIAIS[ch] || (c === 160 ? 32 : (c >= 32 && c < 127) || (c > 160 && c < 256) ? c : c === 0x2011 || c === 0x2212 ? 45 : 63); };
  // Troca o que a fonte não tem (emoji vira nada; o resto vira "?")
  const limpar = (s) => String(s == null ? '' : s).normalize('NFC').replace(/[\u{1F000}-\u{1FFFF}\u{2600}-\u{27BF}\u{FE00}-\u{FE0F}\u{200B}-\u{200D}]/gu, '').replace(/[\t\r]/g, ' ');
  const largCar = (ch, neg) => {
    const c = codigo(ch), T = neg ? L2 : L1;
    if (c < 127) return T[c - 32];
    if (c === 149) return 350; if (c === 150) return 556; if (c === 151 || c === 133 || c === 153) return 1000;
    if (c === 145 || c === 146) return neg ? 278 : 222; if (c === 147 || c === 148) return neg ? 500 : 333;
    if (c === 170) return 370; if (c === 186) return 365; if (c === 176) return 400; if (c === 178 || c === 179 || c === 185) return 333; if (c === 183) return 278;
    const b = ch.normalize('NFD').charCodeAt(0);   // letra acentuada tem a largura da letra sem acento
    return b >= 32 && b < 127 ? T[b - 32] : 556;
  };
  const largura = (s, tam, neg) => { let w = 0; for (const ch of s) w += largCar(ch, neg); return w * tam / 1000; };
  const quebrar = (s, max, tam, neg) => {
    const out = [];
    for (const par of limpar(s).split('\n')) {
      let lin = '';
      for (let p of par.split(/ +/)) {
        while (largura(p, tam, neg) > max) {      // palavra maior que a linha
          let i = p.length; while (i > 1 && largura(p.slice(0, i), tam, neg) > max) i--;
          if (lin) { out.push(lin); lin = ''; }
          out.push(p.slice(0, i)); p = p.slice(i);
        }
        const t = lin ? lin + ' ' + p : p;
        if (largura(t, tam, neg) > max) { out.push(lin); lin = p; } else lin = t;
      }
      out.push(lin);
    }
    return out;
  };
  const rgb = (h) => [1, 3, 5].map(i => (parseInt(h.slice(i, i + 2), 16) / 255).toFixed(3)).join(' ');
  const n2 = (v) => (Math.round(v * 100) / 100).toString();

  class Pdf {
    constructor() { this.W = 595.28; this.H = 841.89; this.pags = []; this.imgs = []; this.nova(); }
    nova() { this.ops = []; this.pags.push(this.ops); }
    // y conta de cima para baixo
    texto(s, x, y, { tam = 10, neg = false, cor = '#16161B', dir = false, meio = false } = {}) {
      s = limpar(s); if (!s) return;
      const w = largura(s, tam, neg); if (dir) x -= w; else if (meio) x -= w / 2;
      let e = ''; for (const ch of s) { const c = codigo(ch); e += c === 40 || c === 41 || c === 92 ? '\\' + String.fromCharCode(c) : String.fromCharCode(c); }
      this.ops.push(`BT /${neg ? 'F2' : 'F1'} ${tam} Tf ${rgb(cor)} rg ${n2(x)} ${n2(this.H - y)} Td (${e}) Tj ET`);
    }
    caixa(x, y, w, h, cor) { this.ops.push(`${rgb(cor)} rg ${n2(x)} ${n2(this.H - y - h)} ${n2(w)} ${n2(h)} re f`); }
    linha(x1, y1, x2, y2, cor = '#E8E6E1', esp = 0.8) { this.ops.push(`${rgb(cor)} RG ${esp} w ${n2(x1)} ${n2(this.H - y1)} m ${n2(x2)} ${n2(this.H - y2)} l S`); }
    imagem(img, x, y, w, h) {
      let i = this.imgs.indexOf(img); if (i < 0) i = this.imgs.push(img) - 1;
      this.ops.push(`q ${n2(w)} 0 0 ${n2(h)} ${n2(x)} ${n2(this.H - y - h)} cm /I${i} Do Q`);
    }
    bytes(titulo) {
      const partes = [], pos = []; let tam = 0;
      const add = (s) => { const b = typeof s === 'string' ? Uint8Array.from(s, c => c.charCodeAt(0) & 255) : s; partes.push(b); tam += b.length; };
      const obj = (n, corpo, dados) => { pos[n] = tam; add(`${n} 0 obj\n${corpo}\n`); if (dados !== undefined) { add('stream\n'); add(dados); add('\nendstream\n'); } add('endobj\n'); };
      const hex = 'FEFF' + [...limpar(titulo)].map(c => c.charCodeAt(0).toString(16).padStart(4, '0')).join('').toUpperCase();
      const nImg = 6, nPag = nImg + this.imgs.length;
      add('%PDF-1.4\n%\xE2\xE3\xCF\xD3\n');
      obj(1, '<< /Type /Catalog /Pages 2 0 R /Lang (pt-BR) /ViewerPreferences << /DisplayDocTitle true >> >>');
      obj(2, `<< /Type /Pages /Count ${this.pags.length} /Kids [${this.pags.map((_, i) => `${nPag + i * 2} 0 R`).join(' ')}] >>`);
      obj(3, '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>');
      obj(4, '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>');
      obj(5, `<< /Title <${hex}> /Creator (GoPedido) >>`);
      this.imgs.forEach((im, i) => obj(nImg + i, `<< /Type /XObject /Subtype /Image /Width ${im.w} /Height ${im.h} /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode /Length ${im.dados.length} >>`, im.dados));
      const xo = this.imgs.length ? `/XObject << ${this.imgs.map((_, i) => `/I${i} ${nImg + i} 0 R`).join(' ')} >>` : '';
      this.pags.forEach((ops, i) => {
        const c = ops.join('\n');
        obj(nPag + i * 2, `<< /Type /Page /Parent 2 0 R /MediaBox [0 0 ${this.W} ${this.H}] /Resources << /Font << /F1 3 0 R /F2 4 0 R >> ${xo} >> /Contents ${nPag + i * 2 + 1} 0 R >>`);
        obj(nPag + i * 2 + 1, `<< /Length ${c.length} >>`, c);
      });
      const total = nPag + this.pags.length * 2, x = tam;
      add(`xref\n0 ${total}\n0000000000 65535 f \n${pos.slice(1).map(p => String(p).padStart(10, '0') + ' 00000 n \n').join('')}trailer\n<< /Size ${total} /Root 1 0 R /Info 5 0 R >>\nstartxref\n${x}\n%%EOF`);
      const out = new Uint8Array(tam); let i = 0; for (const p of partes) { out.set(p, i); i += p.length; } return out;
    }
  }

  // Qualquer imagem vira JPEG com fundo branco (o PDF entende JPEG direto). Se falhar, o PDF sai sem ela.
  async function jpeg(url, max = 400) {
    if (!url) return null;
    try {
      const im = new Image(); if (!url.startsWith('data:')) im.crossOrigin = 'anonymous';
      const espera = new Promise((_, f) => setTimeout(() => f(new Error('demorou')), 6000));
      im.src = url; await Promise.race([im.decode(), espera]);
      const k = Math.min(1, max / Math.max(im.naturalWidth, im.naturalHeight));
      const c = document.createElement('canvas'); c.width = Math.max(1, Math.round(im.naturalWidth * k)); c.height = Math.max(1, Math.round(im.naturalHeight * k));
      const g = c.getContext('2d'); g.fillStyle = '#fff'; g.fillRect(0, 0, c.width, c.height); g.drawImage(im, 0, 0, c.width, c.height);
      return { w: c.width, h: c.height, dados: Uint8Array.from(atob(c.toDataURL('image/jpeg', 0.9).split(',')[1]), x => x.charCodeAt(0)) };
    } catch (_) { return null; }
  }

  const brl = (v) => 'R$ ' + (Number(v) || 0).toLocaleString('pt-BR', { minimumFractionDigits: 2, maximumFractionDigits: 2 });
  const dBR = (d) => d ? String(d).slice(0, 10).split('-').reverse().join('/') : '';
  const dataHora = (d) => new Date(d).toLocaleString('pt-BR', { timeZone: 'America/Sao_Paulo', day: '2-digit', month: '2-digit', year: 'numeric', hour: '2-digit', minute: '2-digit' });
  const soData = (d) => new Date(d).toLocaleDateString('pt-BR', { timeZone: 'America/Sao_Paulo' });
  const cnpj = (c) => { const d = String(c || '').replace(/\D/g, ''); return d.length === 14 ? d.replace(/(..)(...)(...)(....)(..)/, '$1.$2.$3/$4-$5') : ''; };
  const FORMA = { pix: 'Pix', dinheiro: 'dinheiro', credito: 'cartão de crédito', debito: 'cartão de débito', outro: 'outra forma' };

  // d = { tipo:'orcamento'|'recibo', conteudo, criado_em, loja:{cor,imagem_url,endereco}, assinatura, aprovado_em, aprovado_por, pago_em, pago_forma }
  async function gerar(d) {
    const c = d.conteudo, l = d.loja || {}, rec = d.tipo === 'recibo', p = new Pdf();
    const cor = GP.paletaCor(l.cor).cor, M = 44, R = p.W - M, LG = R - M, CINZA = '#71717F';
    const [logo, ass] = await Promise.all([jpeg(l.imagem_url), d.assinatura ? jpeg(d.assinatura.desenho, 900) : null]);
    let y = 0;
    const abrir = () => { p.caixa(0, 0, p.W, 7, cor); y = 44; };
    const cabe = (h) => { if (y + h > p.H - 56) { p.nova(); abrir(); return false; } return true; };
    abrir();

    // cabeçalho: quem faz o serviço (esquerda) e o documento (direita)
    const direita = 175; let x = M;
    if (logo) { const k = 56 / Math.max(logo.w, logo.h); p.imagem(logo, M, y - 10, logo.w * k, logo.h * k); x = M + logo.w * k + 14; }
    const topo = y; const nomeL = quebrar(c.loja, R - direita - x, 15, true).slice(0, 2);
    let yl = y + 5; nomeL.forEach(t => { p.texto(t, x, yl, { tam: 15, neg: true }); yl += 18; });
    [cnpj(c.loja_cnpj) && 'CNPJ ' + cnpj(c.loja_cnpj), c.loja_telefone, ...(l.endereco ? quebrar(l.endereco, R - direita - x, 9).slice(0, 2) : [])].filter(Boolean)
      .forEach(t => { p.texto(t, x, yl, { tam: 9, cor: CINZA }); yl += 12; });
    p.texto(rec ? 'RECIBO' : 'ORÇAMENTO', R, topo + 5, { tam: 15, neg: true, cor, dir: true });
    let yr = topo + 23;
    [c.numero ? 'nº ' + c.numero : 'Rascunho', soData(rec && d.pago_em ? d.pago_em : d.criado_em || new Date()), !rec && c.validade ? 'Válido até ' + dBR(c.validade) : ''].filter(Boolean)
      .forEach(t => { p.texto(t, R, yr, { tam: 9.5, cor: CINZA, dir: true }); yr += 13; });
    y = Math.max(yl, yr, topo + 56) + 8; p.linha(M, y, R, y); y += 22;

    if (rec) {
      const frase = `Recebi de ${c.cliente} a quantia de ${brl(c.total)}, em ${FORMA[d.pago_forma] || 'pagamento'}, referente ao orçamento nº ${c.numero}${c.titulo ? ' (' + c.titulo + ')' : ''}, com os itens abaixo.`;
      quebrar(frase, LG, 11).forEach(t => { p.texto(t, M, y, { tam: 11 }); y += 16; }); y += 8;
    } else {
      p.texto('CLIENTE', M, y, { tam: 8, neg: true, cor: CINZA }); y += 15;
      quebrar(c.cliente, LG, 12, true).forEach(t => { p.texto(t, M, y, { tam: 12, neg: true }); y += 15; });
      quebrar([c.cliente_telefone, c.cliente_endereco].filter(Boolean).join(' · '), LG, 9.5).filter(Boolean).forEach(t => { p.texto(t, M, y, { tam: 9.5, cor: CINZA }); y += 13; });
      y += 8;
      if (c.titulo) { quebrar(c.titulo, LG, 12, true).forEach(t => { p.texto(t, M, y + 4, { tam: 12, neg: true }); y += 16; }); y += 6; }
    }

    // itens
    const cQ = R - 190, cU = R - 88;
    const cab = () => {
      p.caixa(M, y, LG, 21, '#F7F6F3'); const o = { tam: 8, neg: true, cor: CINZA };
      p.texto('DESCRIÇÃO', M + 8, y + 14, o); p.texto('QTD', cQ, y + 14, { ...o, dir: true }); p.texto('VALOR UNIT.', cU, y + 14, { ...o, dir: true }); p.texto('TOTAL', R - 8, y + 14, { ...o, dir: true });
      y += 21;
    };
    cabe(60); cab();
    for (const i of c.itens) {
      const ls = quebrar(i.nome, cQ - M - 72, 10), h = ls.length * 13 + 11;
      if (!cabe(h)) cab();
      ls.forEach((t, k) => p.texto(t, M + 8, y + 16 + k * 13));
      p.texto(`${Number(i.qtd).toLocaleString('pt-BR', { maximumFractionDigits: 3 })} ${i.un}`, cQ, y + 16, { dir: true });
      p.texto(brl(i.preco), cU, y + 16, { dir: true }); p.texto(brl(i.total), R - 8, y + 16, { dir: true, neg: true });
      y += h; p.linha(M, y, R, y);
    }

    // totais
    cabe(74); y += 20;
    if (Number(c.desconto)) {
      p.texto('Subtotal', cU, y, { cor: CINZA, dir: true }); p.texto(brl(c.subtotal), R - 8, y, { dir: true }); y += 16;
      p.texto('Desconto', cU, y, { cor: CINZA, dir: true }); p.texto('- ' + brl(c.desconto), R - 8, y, { dir: true }); y += 12;
    }
    const tt = brl(c.total), wT = Math.max(210, largura(tt, 15, true) + 90);
    p.caixa(R - wT, y, wT, 32, cor);
    const corT = '#FFFFFF';
    p.texto('TOTAL', R - wT + 12, y + 21, { tam: 10, neg: true, cor: corT }); p.texto(tt, R - 10, y + 22, { tam: 15, neg: true, cor: corT, dir: true }); y += 54;

    if (!rec) for (const [t, v] of [['PRAZO', c.prazo], ['PAGAMENTO', c.pagamento], ['OBSERVAÇÕES', c.obs]]) {
      if (!v) continue;
      const ls = quebrar(v, LG, 10); cabe(30);
      p.texto(t, M, y, { tam: 8, neg: true, cor: CINZA }); y += 14;
      ls.forEach(s => { cabe(14); p.texto(s, M, y); y += 13.5; }); y += 9;
    }

    // assinatura do cliente
    const a = d.assinatura;
    if (a && !rec) {
      cabe(170); y += 4; const y0 = y;
      p.caixa(M, y0, LG, 146, '#F7F6F3');
      p.texto('ASSINADO ELETRONICAMENTE', M + 14, y0 + 20, { tam: 8, neg: true, cor: '#14945A' });
      if (ass) { const k = Math.min(190 / ass.w, 66 / ass.h); p.caixa(M + 14, y0 + 30, 202, 74, '#FFFFFF'); p.imagem(ass, M + 20, y0 + 34, ass.w * k, ass.h * k); }
      const xa = M + 232;
      quebrar(a.nome, R - xa - 10, 11, true).slice(0, 2).forEach((t, k) => p.texto(t, xa, y0 + 42 + k * 14, { tam: 11, neg: true }));
      p.texto(`Em ${dataHora(a.assinado_em)} (horário de Brasília)`, xa, y0 + 74, { tam: 9, cor: CINZA });
      p.texto(`Código confirmado em ${a.email}`, xa, y0 + 88, { tam: 9, cor: CINZA });
      p.texto('Código de verificação do conteúdo (SHA-256)', M + 14, y0 + 122, { tam: 7.5, cor: CINZA });
      p.texto(a.hash, M + 14, y0 + 134, { tam: 7.5, cor: CINZA });
      y = y0 + 160;
    } else if (!rec && d.aprovado_por === 'loja' && d.aprovado_em) {
      cabe(20); p.texto(`Aprovado em ${soData(d.aprovado_em)}, registrado pelo profissional.`, M, y, { tam: 9.5, cor: CINZA }); y += 16;
    } else if (rec) {
      cabe(80); y += 46; p.linha(p.W / 2 - 120, y, p.W / 2 + 120, y, '#16161B'); p.texto(c.loja, p.W / 2, y + 15, { meio: true });
      y += 38; p.texto('Este recibo não é documento fiscal.', p.W / 2, y, { tam: 8.5, cor: CINZA, meio: true });
    }
    p.pags.forEach((ops, i) => { p.ops = ops; p.texto('Feito com GoPedido · goscripts.com.br/delivery', M, p.H - 26, { tam: 8, cor: '#9A9AA5' }); p.texto(`${i + 1} de ${p.pags.length}`, R, p.H - 26, { tam: 8, cor: '#9A9AA5', dir: true }); });
    const nome = `${rec ? 'Recibo' : 'Orcamento'}${c.numero ? '-' + c.numero : ''}-${GP.slugify(c.cliente || 'cliente').slice(0, 40)}.pdf`;
    return { bytes: p.bytes(`${rec ? 'Recibo' : 'Orçamento'}${c.numero ? ' nº ' + c.numero : ''} · ${c.loja}`), nome };
  }

  // Entrega o arquivo: app Android, compartilhar do celular ou baixar
  async function entregar(pdf, compartilhar) {
    if (GP.nativo) { GP.nativo.enviar('pdf', { nome: pdf.nome, dados: GP.nativo.b64(pdf.bytes), compartilhar: !!compartilhar }); return; }
    const arq = new File([pdf.bytes], pdf.nome, { type: 'application/pdf' });
    if (compartilhar && navigator.canShare && navigator.canShare({ files: [arq] })) {
      try { await navigator.share({ files: [arq] }); return; } catch (e) { if (e && e.name === 'AbortError') return; }
    }
    const u = URL.createObjectURL(arq), a = document.createElement('a');
    a.href = u; a.download = pdf.nome; document.body.appendChild(a); a.click(); a.remove(); setTimeout(() => URL.revokeObjectURL(u), 60000);
  }
  window.OrcPdf = { gerar, entregar };
})();
