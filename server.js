// GoVila - servidor (cidade, propriedades, contas, moedas, chat).
// Servico SEPARADO do Sinucou: repositorio/branch, servico e dados proprios no Render.
"use strict";
const http = require("http");
const fs = require("fs");
const path = require("path");
const crypto = require("crypto");
const { WebSocketServer } = require("ws");

const PORT = process.env.PORT || 10000;
const DATA_DIR = process.env.DATA_DIR || __dirname;
const DATA_FILE = path.join(DATA_DIR, "govila-data.json");
const DAY = 24 * 3600 * 1000;
const WEEK = 7 * DAY;
const ABANDON_DAYS = 60;          // sem jogar ou com IPTU atrasado por 60 dias -> lote volta pro jogo
const WARN_DAYS = 14;             // placa de "abandonado" depois de 14 dias sem aparecer

// ---------- regras da cidade ----------
const CELL = 6;                   // cada quadra: lote 4x4 + rua de 2 tiles
const START_RINGS = 3;            // aneis abertos no comeco (8 + 16 + 24 lotes)
const EXPAND_AT = 0.8;            // abre novo anel quando 80% dos lotes estao ocupados
const START_COINS = 0;            // moedas so compradas (nada de graca: evita contas falsas passando moedas)
const DAILY_BONUS = 0;
const ONLINE_BONUS = 0;
const SIZES = { P: { n: 8, extra: 0 }, M: { n: 10, extra: 200 }, G: { n: 14, extra: 600 } };
const STYLES = ["casa", "loja", "balada", "predio"];
const ACCESS = ["aberto", "campainha", "trancado"];
const SHOP = {
  cadeira: 10, mesa: 15, sofa: 30, planta: 8, luminaria: 12, tapete: 10, cama: 40, tv: 35, estante: 25,
  geladeira: 30, aquario: 60, jukebox: 45, fliperama: 50, trono: 200, banco: 20, barraca: 80,
  refri: 40, flores: 12, arbusto: 10, poste: 25, pinheiro: 30, gramado: 3,
  banco2: 35, sofa2: 55, cama_casal: 80, tv_grande: 70, barraca_frutas: 90, suco: 90, arbusto_flor: 14, cerca_viva: 12, mato: 4, samambaia: 16, cacto: 12,
  moeda1: 1, moeda5: 5, moeda10: 10, moeda20: 20, moeda50: 50, moeda100: 100,
};
const OWNER_IDS = []; // IDs fixos do dono (preenchidos depois do /dono)
const ADMIN_IDS = [...OWNER_IDS, ...String(process.env.ADMIN_IDS || "").split(",").map((x) => x.trim()).filter(Boolean)];
const LOOK_MAX = { body: 2, skin: 6, hair: 14, shirt: 16, pants: 12, shoes: 8, face: 8, makeup: 5, hair_style: 14, hat: 7, glasses: 4, acc: 7, shirt_style: 10, pants_style: 7, shoes_style: 4 };
const TRADE_MIN_ONLINE = 0;   // sem moedas de graca nao precisa travar troca de conta nova
const TRADE_MIN_AGE = 0;
function canTrade(acc) {
  if (!acc) return false;
  if (acc.owner || ADMIN_IDS.includes(acc.id)) return true;
  return (acc.onlineSecs || 0) >= TRADE_MIN_ONLINE && Date.now() - (acc.createdAt || 0) >= TRADE_MIN_AGE;
}
const TRADE_RULE_MSG = "Para negociar, a conta precisa ter 2 dias e 1 hora de jogo (proteção contra contas falsas).";
const COIN_VALUE = { moeda1: 1, moeda5: 5, moeda10: 10, moeda20: 20, moeda50: 50, moeda100: 100 };
function cleanLook(L) {
  const o = {};
  for (const k of Object.keys(LOOK_MAX)) o[k] = Math.max(0, Math.min(LOOK_MAX[k] - 1, (L && +L[k]) | 0));
  return o;
}
const USE = { tv_grande: "toggle", tv: "toggle", luminaria: "toggle", poste: "toggle", jukebox: "toggle", fonte: "toggle", fontegrande: "toggle", refri: "drink", geladeira: "drink", fliperama: "play", aquario: "look", barraca_frutas: "eat", barraca: "eat", suco: "juice" };
const FRUITS = ["maca", "laranja", "banana", "uva", "melancia", "morango", "abacaxi", "manga"];
const FOOT = { banco2: [2, 1], sofa2: [2, 1], cama: [1, 2], cama_casal: [2, 2], tv_grande: [2, 1] };
const ROT4 = ["cadeira", "sofa", "banco", "banco2", "sofa2", "trono"];
function foot(kind, x, y, rot) {
  const f = FOOT[kind] || [1, 1];
  const nu = rot % 2 === 1 ? f[1] : f[0], nv = rot % 2 === 1 ? f[0] : f[1];
  const out = [];
  for (let i = 0; i < nu; i++) for (let j = 0; j < nv; j++) out.push((x + i) + "," + (y + j));
  return out;
}
const EMOTES = ["", "wave", "kiss", "jump", "laugh", "dance1", "dance2", "dance3", "dance4"];
const PRACA_N = 26;
const VERSION_TXT = "v1.1";
const OWNER_HASH = "f68d730312fabec3cdf0f6208dccfed2e4f0d91539b76965dec4f78245414af3"; // codigo do dono (so o dono sabe o codigo)
const ring = (cx, cy) => Math.max(Math.abs(cx), Math.abs(cy));
const lotPrice = (r) => (r <= 1 ? 2000 : r === 2 ? 1000 : r === 3 ? 500 : 300);
const lotIptu = (r) => (r <= 1 ? 40 : r === 2 ? 30 : 20); // IPTU por mes (30 dias)
const IPTU_PERIOD = 30 * DAY;
const key = (cx, cy) => cx + "," + cy;

// ---------- filtro de texto ----------
const BLOCKED = ["porra", "caralho", "puta", "viado", "buceta", "cuzao", "arrombado", "fdp", "vagabunda", "piranha"];
function filterText(t, max = 100) {
  let s = String(t || "").replace(/[\u0000-\u001f]/g, "").slice(0, max).trim();
  for (const w of BLOCKED) s = s.replace(new RegExp(w.split("").join("[^a-z0-9]?"), "gi"), (m) => "*".repeat(m.length));
  return s;
}
const cleanName = (n, max = 16, def = "Visitante") => filterText(n, 40).replace(/[^\p{L}\p{N} _.!'-]/gu, "").slice(0, max).trim() || def;
const hash = (s) => crypto.createHash("sha256").update(String(s)).digest("hex");

// ---------- dados ----------
let db = { version: 2, rings: START_RINGS, itemN: 0, accounts: {}, lots: {}, pracaStates: {} };
try {
  const raw = JSON.parse(fs.readFileSync(DATA_FILE, "utf8"));
  if (raw.version === 2) db = Object.assign(db, raw);
  console.log("dados carregados:", Object.keys(db.accounts).length, "contas,", Object.keys(db.lots).length, "lotes");
} catch (e) { console.log("sem dados salvos ainda"); }
let dirty = false;
function persist() {
  if (!dirty) return;
  dirty = false;
  const tmp = DATA_FILE + ".tmp";
  fs.writeFile(tmp, JSON.stringify(db), (err) => { if (!err) fs.rename(tmp, DATA_FILE, () => {}); });
}
setInterval(persist, 10000);
process.on("SIGTERM", () => { dirty = true; try { fs.writeFileSync(DATA_FILE, JSON.stringify(db)); } catch (e) {} process.exit(0); });

const newItem = (kind) => ({ uid: "i" + (++db.itemN), kind });
function lotSummary(k) {
  const L = db.lots[k];
  const [cx, cy] = k.split(",").map(Number);
  const r = ring(cx, cy);
  if (!L) return { k, cx, cy, sale: true, price: lotPrice(r), iptu: lotIptu(r) };
  const acc = db.accounts[L.owner];
  const now = Date.now();
  const inactive = acc ? now - acc.lastSeen > WARN_DAYS * DAY : true;
  const room = rooms.get("lot:" + k);
  return {
    k, cx, cy, sale: false, name: L.name, owner: acc ? acc.name : "?", ownerId: L.owner, style: L.style, color: L.color,
    access: L.access, size: L.size, aband: inactive || !!L.debtSince, debt: !!L.debtSince, count: room ? room.players.size : 0,
    iptu: lotIptu(r), price: lotPrice(r),
  };
}
function allLots() {
  const out = [];
  for (let cx = -db.rings; cx <= db.rings; cx++)
    for (let cy = -db.rings; cy <= db.rings; cy++)
      if (cx !== 0 || cy !== 0) out.push(lotSummary(key(cx, cy)));
  return out;
}
function maybeExpand() {
  let total = 0, owned = 0;
  for (let cx = -db.rings; cx <= db.rings; cx++)
    for (let cy = -db.rings; cy <= db.rings; cy++) {
      if (cx === 0 && cy === 0) continue;
      total++;
      if (db.lots[key(cx, cy)]) owned++;
    }
  if (owned / total >= EXPAND_AT) {
    db.rings++;
    dirty = true;
    broadcastRoom(rooms.get("city"), { t: "city", rings: db.rings, lots: allLots() });
    broadcastAll({ t: "toast", msg: "A cidade cresceu! Novas ruas abriram na borda." });
  }
}

// ---------- salas (cidade e interiores) ----------
const rooms = new Map(); // id -> {id, players:Set<ws>}
function getRoom(id) { let r = rooms.get(id); if (!r) { r = { id, players: new Set() }; rooms.set(id, r); } return r; }
getRoom("city");
const clients = new Map(); // ws -> sessao
function send(ws, o) { if (ws && ws.readyState === 1) ws.send(JSON.stringify(o)); }
function broadcastRoom(r, o, except) { if (!r) return; const s = JSON.stringify(o); for (const ws of r.players) if (ws !== except && ws.readyState === 1) ws.send(s); }
function broadcastAll(o) { const s = JSON.stringify(o); for (const ws of clients.keys()) if (ws.readyState === 1) ws.send(s); }
function pub(p) { return { id: p.id, name: p.acc.name, look: p.acc.look, x: p.x, y: p.y }; }
function me(p) {
  const a = p.acc;
  return { t: "me", id: a.id, name: a.name, coins: a.coins, inv: a.inv, lot: a.lot, pioneer: !!a.pioneer };
}
function lotUpdate(k) {
  const s = lotSummary(k);
  broadcastRoom(rooms.get("city"), { t: "lot", lot: s });
  return s;
}
function leaveRoom(ws) {
  const p = clients.get(ws);
  if (!p || !p.room) return;
  const tr = p.id && tradeOf(p.id);
  if (tr) endTrade(tr, "Alguém saiu do lugar. Troca cancelada.");
  const r = rooms.get(p.room);
  if (r) {
    r.players.delete(ws);
    broadcastRoom(r, { t: "pleave", id: p.id });
    if (p.room.startsWith("lot:")) lotUpdate(p.room.slice(4));
    if (r.id !== "city" && r.players.size === 0) rooms.delete(r.id);
  }
  p.room = null;
}
function joinCity(ws, x, y) {
  const p = clients.get(ws);
  leaveRoom(ws);
  const r = getRoom("city");
  p.room = "city"; p.x = x; p.y = y;
  r.players.add(ws);
  const players = [];
  for (const o of r.players) { const op = clients.get(o); if (op && o !== ws) players.push(pub(op)); }
  send(ws, { t: "city", rings: db.rings, cell: CELL, lots: allLots(), players, you: pub(p) });
  broadcastRoom(r, { t: "pjoin", p: pub(p) }, ws);
}
function joinLot(ws, k) {
  const p = clients.get(ws);
  const L = db.lots[k];
  if (!L) return;
  leaveRoom(ws);
  const r = getRoom("lot:" + k);
  const n = SIZES[L.size].n;
  p.room = r.id; p.x = 0; p.y = 3;
  r.players.add(ws);
  const players = [];
  for (const o of r.players) { const op = clients.get(o); if (op && o !== ws) players.push(pub(op)); }
  const oacc = db.accounts[L.owner];
  send(ws, { t: "room", id: r.id, lot: k, name: L.name, owner: L.owner, ownerName: oacc ? oacc.name : "?", access: L.access, w: n, h: n, floor: "madeira", items: L.items, players, you: pub(p) });
  broadcastRoom(r, { t: "pjoin", p: pub(p) }, ws);
  lotUpdate(k);
}
const doorOfLot = (k) => { const [cx, cy] = k.split(",").map(Number); return { x: cx * CELL + 1, y: cy * CELL + 3 }; };
function inCity(x, y) { const lo = -db.rings * CELL - 2, hi = db.rings * CELL + 5; return x >= lo && y >= lo && x <= hi && y <= hi; }
function lotSessionsOwner(k) { const L = db.lots[k]; if (!L) return null; for (const [ws, p] of clients) if (p.id === L.owner) return ws; return null; }

// devolve o lote ao jogo: moveis voltam pro inventario do dono
function reclaimLot(k, reason) {
  const L = db.lots[k];
  if (!L) return;
  const acc = db.accounts[L.owner];
  if (acc) {
    for (const it of L.items) acc.inv.push({ uid: it.uid, kind: it.kind });
    acc.lot = null;
    acc.notice = reason;
  }
  const r = rooms.get("lot:" + k);
  if (r) for (const ws of [...r.players]) { const d = doorOfLot(k); joinCity(ws, d.x, d.y); send(ws, { t: "toast", msg: "Este lugar foi fechado." }); }
  delete db.lots[k];
  dirty = true;
  if (acc) for (const [ws, p] of clients) if (p.id === acc.id) send(ws, me(p));
  lotUpdate(k);
}

// IPTU mensal e regra dos 60 dias (roda de hora em hora)
function rulesTick() {
  const now = Date.now();
  for (const k of Object.keys(db.lots)) {
    const L = db.lots[k];
    const acc = db.accounts[L.owner];
    if (!acc) { reclaimLot(k, "sem dono"); continue; }
    const [cx, cy] = k.split(",").map(Number);
    const tax = lotIptu(ring(cx, cy));
    while (now >= L.iptuDue) {
      if (acc.coins >= tax) { acc.coins -= tax; L.iptuDue += IPTU_PERIOD; L.debtSince = null; dirty = true; }
      else { if (!L.debtSince) { L.debtSince = L.iptuDue; dirty = true; lotUpdate(k); } break; }
    }
    if (now - acc.lastSeen > ABANDON_DAYS * DAY) reclaimLot(k, `Seu lugar "${L.name}" voltou para a cidade depois de ${ABANDON_DAYS} dias sem jogar. Os móveis estão no seu inventário.`);
    else if (L.debtSince && now - L.debtSince > ABANDON_DAYS * DAY) reclaimLot(k, `Seu lugar "${L.name}" voltou para a cidade por ${ABANDON_DAYS} dias de IPTU atrasado. Os móveis estão no seu inventário.`);
  }
}
setInterval(rulesTick, 3600 * 1000);
setTimeout(rulesTick, 5000);

// moedas por estar online
setInterval(() => {
  for (const [ws, p] of clients) if (p.acc) { p.acc.onlineSecs = (p.acc.onlineSecs || 0) + 120; dirty = true; if (ONLINE_BONUS > 0) { p.acc.coins += ONLINE_BONUS; send(ws, me(p)); } }
}, 120000);

// ---------- trocas entre jogadores ----------
const trades = new Map(); // id da troca -> {a, b, offer: {[pid]: [uid]}, acc: {}, conf: {}}
let tradeN = 0;
function sessionOf(pid) { for (const [ws, p] of clients) if (p.id === pid) return { ws, p }; return null; }
function tradeOf(pid) { for (const t of trades.values()) if (t.a === pid || t.b === pid) return t; return null; }
function tradeState(t) {
  for (const pid of [t.a, t.b]) {
    const s = sessionOf(pid);
    if (!s) continue;
    const other = pid === t.a ? t.b : t.a;
    const accMe = db.accounts[pid], accOt = db.accounts[other];
    const items = (who, acc) => t.offer[who].map((uid) => acc.inv.find((i) => i.uid === uid)).filter(Boolean);
    send(s.ws, { t: "trade_state", other: other, otherName: accOt ? accOt.name : "?", mine: items(pid, accMe), theirs: items(other, accOt),
      myAcc: !!t.acc[pid], theirAcc: !!t.acc[other], stage: t.acc[t.a] && t.acc[t.b] ? "confirm" : "offer", myConf: !!t.conf[pid], theirConf: !!t.conf[other] });
  }
}
function endTrade(t, msg) {
  trades.delete(t.id);
  for (const pid of [t.a, t.b]) { const s = sessionOf(pid); if (s) send(s.ws, { t: "trade_close", msg }); }
}
function doTrade(t) {
  const A = db.accounts[t.a], B = db.accounts[t.b];
  if (!A || !B) return endTrade(t, "Troca cancelada");
  const take = (acc, uids) => {
    const out = [];
    for (const uid of uids) { const i = acc.inv.findIndex((x) => x.uid === uid); if (i < 0) return null; out.push(i); }
    return out;
  };
  const ia = take(A, t.offer[t.a]), ib = take(B, t.offer[t.b]);
  if (!ia || !ib) return endTrade(t, "Algum item não está mais no inventário. Troca cancelada.");
  if (B.inv.length - ib.length + ia.length > 500 || A.inv.length - ia.length + ib.length > 500) return endTrade(t, "Inventário cheio");
  const itemsA = A.inv.filter((x) => t.offer[t.a].includes(x.uid));
  const itemsB = B.inv.filter((x) => t.offer[t.b].includes(x.uid));
  A.inv = A.inv.filter((x) => !t.offer[t.a].includes(x.uid)).concat(itemsB);
  B.inv = B.inv.filter((x) => !t.offer[t.b].includes(x.uid)).concat(itemsA);
  dirty = true;
  console.log("troca", A.id, "<->", B.id, itemsA.length, itemsB.length);
  for (const pid of [t.a, t.b]) { const s = sessionOf(pid); if (s) send(s.ws, me(s.p)); }
  endTrade(t, "Troca feita!");
}

// ---------- HTTP + WebSocket ----------
const server = http.createServer((req, res) => {
  res.writeHead(200, { "Content-Type": "text/plain; charset=utf-8" });
  res.end(`GoVila online ${VERSION_TXT} - jogadores: ${clients.size} - lugares: ${Object.keys(db.lots).length} - aneis: ${db.rings}`);
});
const wss = new WebSocketServer({ server, maxPayload: 64 * 1024 });

wss.on("connection", (ws) => {
  const p = { id: null, acc: null, room: null, x: 0, y: 0, lastChat: 0, msgs: 0 };
  clients.set(ws, p);
  ws.isAlive = true;
  ws.on("pong", () => (ws.isAlive = true));
  const err = (msg) => send(ws, { t: "error", msg });

  ws.on("message", (data) => {
    let m;
    try { m = JSON.parse(data); } catch { return; }
    if (!m || typeof m.t !== "string") return;
    if (++p.msgs > 80) return;
    if (m.t !== "hello" && !p.acc) return;
    const a = p.acc;

    switch (m.t) {
      case "hello": {
        const id = String(m.id || "").replace(/[^a-zA-Z0-9]/g, "").slice(0, 24);
        const tok = String(m.token || "");
        if (id.length < 8 || tok.length < 16) return err("Conta inválida");
        let acc = db.accounts[id];
        if (acc && acc.tokenHash !== hash(tok)) return send(ws, { t: "fatal", msg: "Essa conta já está em uso em outro aparelho." });
        if (!acc) {
          acc = db.accounts[id] = {
            id, tokenHash: hash(tok), name: "", look: {}, coins: START_COINS, lot: null, lastDaily: "", createdAt: Date.now(),
            pioneer: Object.keys(db.accounts).length < 500, inv: ["cadeira", "cadeira", "mesa", "planta", "tapete"].map(newItem),
          };
        }
        for (const [ows, op] of clients) if (ows !== ws && op.id === id) { leaveRoom(ows); clients.delete(ows); ows.terminate(); }
        p.id = id; p.acc = acc;
        acc.name = cleanName(m.name);
        acc.look = cleanLook(m.look);
        if (ADMIN_IDS.includes(id)) acc.owner = true;
        if (acc.owner) acc.coins = 50000; // conta do dono: sempre 50.000 fixas
        acc.lastSeen = Date.now();
        const today = new Date(Date.now() - 3 * 3600 * 1000).toISOString().slice(0, 10); // dia em Brasilia
        let bonus = 0;
        if (DAILY_BONUS > 0 && acc.lastDaily !== today) { acc.lastDaily = today; acc.coins += DAILY_BONUS; bonus = DAILY_BONUS; }
        dirty = true;
        send(ws, { t: "welcome", id, online: clients.size, bonus, notice: acc.notice || "" });
        acc.notice = "";
        send(ws, me(p));
        joinCity(ws, 4, 4);
        break;
      }
      case "city": { // sair de um interior / voltar pra rua
        let pos = { x: 4, y: 4 };
        if (p.room && p.room.startsWith("lot:")) pos = doorOfLot(p.room.slice(4));
        if (p.room === "praca") pos = { x: 1, y: 3 };
        joinCity(ws, pos.x, pos.y);
        break;
      }
      case "goto": { // teletransporte pela busca: vai pra porta do lugar (ou pra praca)
        const k = String(m.lot || "");
        const [gx, gy] = k.split(",").map(Number);
        const ok = Number.isInteger(gx) && Number.isInteger(gy) && ring(gx, gy) > 0 && ring(gx, gy) <= db.rings;
        const pos = ok ? doorOfLot(k) : { x: 4, y: 4 };
        joinCity(ws, pos.x, pos.y);
        break;
      }
      case "enter": {
        const k = String(m.lot || "");
        if (k === "praca") {
          leaveRoom(ws);
          const r = getRoom("praca");
          if (r.players.size >= 80) return err("A praça está lotada");
          p.room = "praca"; p.x = 0; p.y = 13;
          r.players.add(ws);
          const players = [];
          for (const o of r.players) { const op = clients.get(o); if (op && o !== ws) players.push(pub(op)); }
          send(ws, { t: "room", id: "praca", lot: "praca", name: "Praça Central", owner: "", access: "aberto", w: PRACA_N, h: PRACA_N, floor: "praca", items: [], states: db.pracaStates, players, you: pub(p) });
          broadcastRoom(r, { t: "pjoin", p: pub(p) }, ws);
          return;
        }
        const L = db.lots[k];
        if (!L) return err("Esse lote está à venda");
        const r = rooms.get("lot:" + k);
        if (r && r.players.size >= 30) return err("Lugar lotado");
        if (L.owner === p.id || L.access === "aberto") return joinLot(ws, k);
        if (L.access === "trancado") return err(`${L.name} está fechado`);
        // campainha
        const ow = lotSessionsOwner(k);
        const op = ow && clients.get(ow);
        if (!op || op.room !== "lot:" + k) return err("Tocou a campainha, mas ninguém atendeu.");
        send(ow, { t: "knock", from: p.id, name: a.name, lot: k });
        send(ws, { t: "toast", msg: "Tocou a campainha… aguardando o dono." });
        break;
      }
      case "answer": { // dono responde a campainha
        if (!a.lot) return;
        for (const [ows, op] of clients) if (op.id === String(m.id)) {
          if (m.ok) joinLot(ows, a.lot); else send(ows, { t: "toast", msg: "O dono não deixou entrar agora." });
        }
        break;
      }
      case "move": {
        if (!p.room) return;
        const x = m.x | 0, y = m.y | 0;
        if (p.room === "city" ? !inCity(x, y) : (x < 0 || y < 0 || x > 30 || y > 30)) return;
        p.x = x; p.y = y;
        broadcastRoom(rooms.get(p.room), { t: "pmove", id: p.id, x, y }, ws);
        break;
      }
      case "chat": {
        const now = Date.now();
        if (!p.room || now - p.lastChat < 700) return;
        p.lastChat = now;
        const raw = String(m.text || "");
        if (raw.trim().toLowerCase().startsWith("/dono")) { // vira dono (conta de teste) com o codigo secreto
          if (hash(raw.trim().slice(5).trim().toLowerCase()) === OWNER_HASH) {
            a.owner = true;
            if (a.coins < 50000) a.coins = 50000;
            dirty = true;
            send(ws, me(p));
            return send(ws, { t: "toast", msg: `Conta de dono ativada: 50.000 moedas! Seu ID: ${a.id}` });
          }
          return send(ws, { t: "toast", msg: "Código inválido" });
        }
        if ((ADMIN_IDS.includes(p.id) || a.owner) && raw.startsWith("/moedas ")) { // comando de teste do dono
          a.coins = Math.max(0, Math.min(10000000, parseInt(raw.slice(8)) || 0));
          dirty = true;
          send(ws, me(p));
          return send(ws, { t: "toast", msg: "Moedas ajustadas" });
        }
        const text = filterText(raw);
        if (text) broadcastRoom(rooms.get(p.room), { t: "chat", id: p.id, text });
        break;
      }
      case "emote": {
        const e = EMOTES.includes(m.e) ? m.e : null;
        if (e !== null && p.room) broadcastRoom(rooms.get(p.room), { t: "emote", id: p.id, e }, ws);
        break;
      }
      case "look": {
        a.look = cleanLook(m.look);
        dirty = true;
        if (p.room) broadcastRoom(rooms.get(p.room), { t: "plook", id: p.id, look: a.look }, ws);
        break;
      }
      case "use": {
        if (!p.room) return;
        const uid = String(m.uid || "");
        let kind = null, item = null;
        if (p.room === "praca") {
          if (!/^(pc|dc)\d+$/.test(uid)) return;
          kind = String(m.kind || "");
        } else if (p.room.startsWith("lot:")) {
          const L = db.lots[p.room.slice(4)];
          item = L && L.items.find((i) => i.uid === uid);
          if (!item) return;
          kind = item.kind;
        } else return;
        const u = USE[kind];
        if (!u) return;
        if (u === "toggle") {
          let st;
          if (item) { st = item.state === 0 ? 1 : 0; item.state = st; }
          else { st = db.pracaStates[uid] === 0 ? 1 : 0; db.pracaStates[uid] = st; }
          dirty = true;
          broadcastRoom(rooms.get(p.room), { t: "state", uid, state: st });
        } else {
          broadcastRoom(rooms.get(p.room), { t: "used", id: p.id, uid, act: u, score: Math.floor(Math.random() * 9000) + 500,
            what: FRUITS[Math.floor(Math.random() * FRUITS.length)] });
        }
        break;
      }
      case "trade_req": {
        const to = String(m.to || "");
        const s2 = sessionOf(to);
        if (!s2 || s2.p.room !== p.room || to === p.id) return err("A pessoa precisa estar no mesmo lugar que você");
        if (!canTrade(a)) return err(TRADE_RULE_MSG);
        if (!canTrade(s2.p.acc)) return err("Essa pessoa ainda não pode negociar (conta muito nova).");
        if (tradeOf(p.id) || tradeOf(to)) return err("Alguém já está numa troca");
        send(s2.ws, { t: "trade_ask", from: p.id, name: a.name });
        send(ws, { t: "toast", msg: "Pedido de troca enviado…" });
        break;
      }
      case "trade_answer": {
        const from = String(m.from || "");
        const s2 = sessionOf(from);
        if (!s2) return;
        if (!m.ok) return send(s2.ws, { t: "toast", msg: `${a.name} recusou a troca` });
        if (!canTrade(a) || !canTrade(s2.p.acc)) return err(TRADE_RULE_MSG);
        if (tradeOf(p.id) || tradeOf(from)) return err("Alguém já está numa troca");
        const t = { id: ++tradeN, a: from, b: p.id, offer: { [from]: [], [p.id]: [] }, acc: {}, conf: {} };
        trades.set(t.id, t);
        tradeState(t);
        break;
      }
      case "trade_add": case "trade_remove": {
        const t = tradeOf(p.id);
        if (!t) return;
        const uid = String(m.uid || "");
        const list = t.offer[p.id];
        if (m.t === "trade_add") {
          if (list.length >= 30 || list.includes(uid) || !a.inv.some((i) => i.uid === uid)) return;
          list.push(uid);
        } else {
          const i = list.indexOf(uid); if (i >= 0) list.splice(i, 1);
        }
        t.acc = {}; t.conf = {};
        tradeState(t);
        break;
      }
      case "trade_accept": {
        const t = tradeOf(p.id);
        if (!t) return;
        t.acc[p.id] = !!m.on;
        t.conf = {};
        tradeState(t);
        break;
      }
      case "trade_confirm": {
        const t = tradeOf(p.id);
        if (!t || !(t.acc[t.a] && t.acc[t.b])) return;
        t.conf[p.id] = true;
        if (t.conf[t.a] && t.conf[t.b]) doTrade(t); else tradeState(t);
        break;
      }
      case "trade_cancel": {
        const t = tradeOf(p.id);
        if (t) endTrade(t, `${a.name} cancelou a troca`);
        break;
      }
      case "redeem": { // troca a moeda-movel do inventario por moedas de verdade
        const uid = String(m.uid || "");
        if (tradeOf(p.id) && tradeOf(p.id).offer[p.id].includes(uid)) return err("Esse item está numa troca");
        const i = a.inv.findIndex((x) => x.uid === uid);
        if (i < 0 || !COIN_VALUE[a.inv[i].kind]) return;
        const v = COIN_VALUE[a.inv[i].kind];
        a.inv.splice(i, 1);
        a.coins += v;
        dirty = true;
        send(ws, me(p));
        send(ws, { t: "toast", msg: `+${v} moedas no seu saldo` });
        break;
      }
      case "search": {
        const q = String(m.q || "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").trim();
        const norm = (s) => String(s || "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "");
        const res = [];
        for (const k of Object.keys(db.lots)) {
          const s = lotSummary(k);
          if (!q || norm(s.name).includes(q) || norm(s.owner).includes(q)) res.push(s);
        }
        res.sort((x, y) => (y.count - x.count) || (ring(x.cx, x.cy) - ring(y.cx, y.cy)));
        send(ws, { t: "search", q: m.q || "", list: res.slice(0, 40), online: clients.size });
        break;
      }
      // ----- loja (compra do jogo; nao tem revenda pro jogo) -----
      case "buy": {
        const price = SHOP[m.kind];
        if (!price) return;
        if (COIN_VALUE[m.kind] && !canTrade(a)) return err("Moedas colecionáveis liberam depois de 2 dias e 1 hora de jogo.");
        if (a.coins < price) return err("Moedas insuficientes");
        if (a.inv.length >= 500) return err("Inventário cheio");
        a.coins -= price;
        a.inv.push(newItem(m.kind));
        dirty = true;
        send(ws, me(p));
        send(ws, { t: "toast", msg: "Comprado! Está no seu inventário." });
        break;
      }
      // ----- propriedade -----
      case "buy_lot": {
        const cx = m.cx | 0, cy = m.cy | 0, k = key(cx, cy), r = ring(cx, cy);
        if (r === 0 || r > db.rings) return err("Esse terreno ainda não existe");
        if (db.lots[k]) return err("Esse lote já tem dono");
        if (a.lot) return err("Você já tem um lugar. Por enquanto é só um por pessoa.");
        if (!m.accept) return err("Aceite as regras para comprar");
        const size = SIZES[m.size] ? m.size : "P";
        const total = lotPrice(r) + SIZES[size].extra;
        if (a.coins < total) return err(`Faltam ${total - a.coins} moedas`);
        a.coins -= total;
        db.lots[k] = {
          owner: a.id, name: cleanName(m.name, 24, "Casa de " + a.name), style: STYLES.includes(m.style) ? m.style : "casa",
          color: Math.max(0, Math.min(5, m.color | 0)), size, access: "aberto", items: [], boughtAt: Date.now(),
          paid: total, iptuDue: Date.now() + IPTU_PERIOD, debtSince: null,
        };
        a.lot = k;
        dirty = true;
        send(ws, me(p));
        lotUpdate(k);
        send(ws, { t: "toast", msg: "Parabéns! O lugar é seu. Toque na porta para entrar." });
        maybeExpand();
        break;
      }
      case "lot_settings": {
        const L = a.lot && db.lots[a.lot];
        if (!L) return;
        if (m.name !== undefined) L.name = cleanName(m.name, 24, L.name);
        if (ACCESS.includes(m.access)) L.access = m.access;
        if (STYLES.includes(m.style)) L.style = m.style;
        if (m.color !== undefined) L.color = Math.max(0, Math.min(5, m.color | 0));
        dirty = true;
        lotUpdate(a.lot);
        send(ws, { t: "toast", msg: "Lugar atualizado" });
        break;
      }
      case "resize": {
        const L = a.lot && db.lots[a.lot];
        if (!L || !SIZES[m.size]) return;
        const cost = SIZES[m.size].extra - SIZES[L.size].extra;
        if (cost < 0) return err("Por enquanto só dá pra aumentar");
        if (cost === 0) return;
        if (a.coins < cost) return err(`Faltam ${cost - a.coins} moedas`);
        a.coins -= cost;
        L.size = m.size;
        dirty = true;
        send(ws, me(p));
        const r = rooms.get("lot:" + a.lot);
        if (r) for (const o of [...r.players]) joinLot(o, a.lot);
        lotUpdate(a.lot);
        break;
      }
      case "pay_iptu": {
        const L = a.lot && db.lots[a.lot];
        if (!L) return;
        rulesTick();
        send(ws, me(p));
        send(ws, { t: "toast", msg: L.debtSince ? "Ainda faltam moedas para o IPTU" : "IPTU em dia" });
        lotUpdate(a.lot);
        break;
      }
      case "lot_info": {
        const L = a.lot && db.lots[a.lot];
        if (!L) return send(ws, { t: "lot_info", has: false });
        const [cx, cy] = a.lot.split(",").map(Number);
        send(ws, { t: "lot_info", has: true, lot: lotSummary(a.lot), iptuDue: L.iptuDue, debtSince: L.debtSince, now: Date.now(),
          refund: Math.floor(L.paid / 2), sizes: SIZES, ring: ring(cx, cy) });
        break;
      }
      case "release_lot": { // devolve o lote pro jogo por metade do que pagou (mercado entre jogadores vem depois)
        const L = a.lot && db.lots[a.lot];
        if (!L) return;
        const refund = Math.floor(L.paid / 2);
        const k = a.lot;
        reclaimLot(k, "");
        a.coins += refund;
        send(ws, me(p));
        send(ws, { t: "toast", msg: `Lote devolvido. +${refund} moedas e os móveis voltaram pro inventário.` });
        break;
      }
      // ----- moveis dentro do proprio lugar -----
      case "place": {
        const L = a.lot && db.lots[a.lot];
        if (!L || p.room !== "lot:" + a.lot) return;
        const n = SIZES[L.size].n;
        const x = m.x | 0, y = m.y | 0;
        let rot = [0, 1, 2, 3].includes(m.rot) ? m.rot : 0;
        let it = L.items.find((i) => i.uid === m.uid);
        const kindP = it ? it.kind : String(m.kind || "");
        if (rot >= 2 && !ROT4.includes(kindP)) rot = rot % 2;
        const tiles = foot(kindP, x, y, rot);
        for (const tk of tiles) {
          const [tx, ty] = tk.split(",").map(Number);
          if (tx < 0 || ty < 0 || tx >= n || ty >= n || (tx === 0 && ty === 3)) return err("Não dá pra colocar aí");
        }
        const busy = new Set();
        for (const o of L.items) if (o !== it) for (const tk of foot(o.kind, o.x, o.y, o.rot || 0)) busy.add(tk);
        if (tiles.some((tk) => busy.has(tk))) return err("Já tem um móvel aí");
        if (!it) { // vindo do inventario
          const tr = tradeOf(p.id);
          const idx = a.inv.findIndex((i) => i.kind === m.kind && !(tr && tr.offer[p.id].includes(i.uid)));
          if (idx < 0) return err("Você não tem esse móvel");
          if (L.items.length >= 200) return err("Limite de móveis do lugar");
          const inv = a.inv.splice(idx, 1)[0];
          it = { uid: inv.uid, kind: inv.kind, x, y, rot, state: 1 };
          L.items.push(it);
          send(ws, me(p));
        } else { it.x = x; it.y = y; it.rot = rot; }
        dirty = true;
        broadcastRoom(rooms.get(p.room), { t: "place", item: it });
        break;
      }
      case "pick": {
        const L = a.lot && db.lots[a.lot];
        if (!L || p.room !== "lot:" + a.lot) return;
        const idx = L.items.findIndex((i) => i.uid === m.uid);
        if (idx < 0) return;
        const it = L.items.splice(idx, 1)[0];
        a.inv.push({ uid: it.uid, kind: it.kind });
        dirty = true;
        send(ws, me(p));
        broadcastRoom(rooms.get(p.room), { t: "pick", uid: it.uid });
        break;
      }
      case "ping": send(ws, { t: "pong", online: clients.size }); break;
    }
  });

  ws.on("close", () => {
    if (p.acc) { p.acc.lastSeen = Date.now(); dirty = true; }
    const t = p.id && tradeOf(p.id);
    leaveRoom(ws); clients.delete(ws);
    if (t) endTrade(t, "A outra pessoa saiu. Troca cancelada.");
  });
  ws.on("error", () => {});
});

setInterval(() => { for (const p of clients.values()) p.msgs = 0; }, 10000);
setInterval(() => {
  for (const ws of wss.clients) { if (!ws.isAlive) { ws.terminate(); continue; } ws.isAlive = false; ws.ping(); }
}, 30000);

server.listen(PORT, () => console.log("GoVila servidor v2 na porta", PORT));
