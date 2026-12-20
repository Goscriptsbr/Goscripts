extends Node2D
# Sinuca (bola 8): lisas (1-7) x listradas (9-15) + preta (8).
# Quem derruba a primeira bola define o grupo. A preta só no final.

const UIScript := preload("res://ui.gd")
const FxScript := preload("res://fx.gd")

const R := 13.0
const HW := 500.0
const HH := 250.0
var splash_node: Node = null
var chat: CanvasLayer
var replay: Node
var tutorial: Node
var trade: Node
var gift: Node
var news: Node
var safety: Node
# baralhos do truco (estilo das cartas); o "classico" é de graça
const DECKS := [
	{"id": "dk_classico", "deck": "classico", "name": "Clássico", "price": 0, "tag": "O baralho azul de sempre"},
	{"id": "dk_esmeralda", "deck": "esmeralda", "name": "Esmeralda", "price": 900, "tag": "Verde com detalhes em ouro"},
	{"id": "dk_neon", "deck": "neon", "name": "Neon", "price": 1000, "tag": "Cartas escuras com brilho neon"},
	{"id": "dk_preto", "deck": "preto", "name": "Black Edition", "price": 1200, "tag": "Preto e prata com listras vermelhas"},
	{"id": "dk_ouro", "deck": "ouro", "name": "Baralho de Ouro", "price": 1500, "tag": "Todo dourado, para quem é rei da mesa"},
	{"id": "dk_noel", "deck": "noel", "name": "Baralho Noel", "price": 0, "event": "natal26", "missao": true, "tag": "Prêmio das Missões de Natal"},
]
# efeitos de vitória (aparecem para quem ganha a partida)
const WFX := [
	{"id": "wf_confete", "wfx": "confete", "name": "Confete", "price": 0, "tag": "Chuva de confete colorido"},
	{"id": "wf_coracoes", "wfx": "coracoes", "name": "Corações", "price": 700, "tag": "Corações subindo pela tela"},
	{"id": "wf_fogos", "wfx": "fogos", "name": "Fogos de Artifício", "price": 900, "tag": "Fogos estourando no céu"},
	{"id": "wf_estrelas", "wfx": "estrelas", "name": "Estrelas", "price": 900, "tag": "Brilhos piscando por toda a tela"},
	{"id": "wf_moedas", "wfx": "moedas", "name": "Chuva de Moedas", "price": 1100, "tag": "Moedas de ouro caindo"},
	{"id": "wf_raios", "wfx": "raios", "name": "Tempestade", "price": 1300, "tag": "Raios e clarões na tela"},
	{"id": "wf_bolhas", "wfx": "bolhas", "name": "Bolhas de Sabão", "price": 1000, "tag": "Bolhas furta-cor subindo"},
	{"id": "wf_petalas", "wfx": "petalas", "name": "Pétalas de Cerejeira", "price": 1200, "tag": "Pétalas cor-de-rosa dançando no vento"},
	{"id": "wf_cartas", "wfx": "cartas", "name": "Chuva de Cartas", "price": 1400, "tag": "Cartas de truco girando e caindo"},
	{"id": "wf_bolas", "wfx": "bolas", "name": "Chuva de Bolas", "price": 1600, "tag": "Bolas de sinuca quicando na tela"},
	{"id": "wf_cadentes", "wfx": "cadentes", "name": "Estrelas Cadentes", "price": 1800, "tag": "Estrelas riscando o céu"},
	{"id": "wf_neon", "wfx": "neon", "name": "Pulso Neon", "price": 2000, "tag": "Ondas de neon saindo do centro"},
	{"id": "wf_aurora", "wfx": "aurora", "name": "Aurora Boreal", "price": 2400, "tag": "Cortinas de luz no céu"},
	{"id": "wf_diamantes", "wfx": "diamantes", "name": "Explosão de Diamantes", "price": 2800, "tag": "Diamantes estourando e brilhando"},
	{"id": "wf_dragao", "wfx": "dragao", "name": "Dragão de Fogo", "price": 3500, "tag": "Um dragão de fogo cruza a tela"},
	{"id": "wf_natal", "wfx": "natal", "name": "Trenó do Papai Noel", "price": 3500, "event": "natal26", "tag": "Neve, presentes e o trenó voando"},
	{"id": "wf_trofeu", "wfx": "trofeu", "name": "Troféu de Campeão", "price": 4000, "tag": "Troféu dourado com raios de luz"},
]
# pacotes surpresa
const PACKS := [
	{"id": "pk_bronze", "name": "Pacote Bronze", "price": 400, "grana": 0, "tier": 0, "tag": "Moedas ou um item simples", "col": Color("c27c3a")},
	{"id": "pk_prata", "name": "Pacote Prata", "price": 1200, "grana": 0, "tier": 1, "tag": "Chance de item raro", "col": Color("c9d3dd")},
	{"id": "pk_ouro", "name": "Pacote Ouro", "price": 0, "grana": 25, "tier": 2, "tag": "Item garantido (os melhores são raros)", "col": Color("ffd34a")},
]
# evento por tempo limitado: itens só podem ser comprados enquanto ele está ativo (moedas ou Grana)
const EVENT := {"id": "natal26", "name": "NATAL MÁGICO", "start": "2026-11-29", "end": "2027-01-06",
	"items": ["ev_bengala", "ev_noite_feliz", "rb_natal", "wf_natal"], "kit": 15000, "kit_grana": 150,
	"col": Color("e8343c"), "col2": Color("2fae5a")}
const NET_AWAY_S := 30  # segundos que a vaga fica guardada quando alguém cai (igual ao servidor)
const APP_VERSION := 118  # sobe a cada APK novo (igual ao versao.json do servidor)
const DT := 1.0 / 240.0
const MAXV := 1750.0
const PAIR_FAR2 := (2.0 * R + 80.0) * (2.0 * R + 80.0)
const BLACK := 8
const PR_CORNER := 23.0
const HOLE_C := 25.0
const HOLE_S := 21.0
const PR_SIDE := 19.0
const PAD := 1.45

enum St { MENU, AIM, STRIKE, ROLL, OVER, REPLAY }
enum Mode { AI, TWO, TRAIN, ONLINE }

const BALL_COL := {
	1: Color("f2c200"), 2: Color("1a4fb4"), 3: Color("d12a1e"), 4: Color("5a2a82"),
	5: Color("f26a1b"), 6: Color("12823f"), 7: Color("7a1d1d"), 8: Color("0b0b0b"),
}

const FELTS := [
	{"id": "verde", "name": "Verde Clássico", "price": 0, "light": Color("22a553"), "dark": Color("06512b"), "pat": 0, "tag": "Liso"},
	{"id": "azul", "name": "Azul Royal", "price": 250, "light": Color("3a7bd5"), "dark": Color("0d2f6b"), "pat": 0, "tag": "Liso"},
	{"id": "vinho", "name": "Vinho", "price": 250, "light": Color("b8405a"), "dark": Color("5a1226"), "pat": 0, "tag": "Liso"},
	{"id": "grafite", "name": "Grafite", "price": 400, "light": Color("6f7a88"), "dark": Color("23282f"), "pat": 0, "tag": "Liso"},
	{"id": "vermelha", "name": "Vermelha Clássica", "price": 1500, "light": Color("c9252d"), "dark": Color("5c0a10"), "pat": 0, "tag": "Pano vermelho, cantos de prata"},
	{"id": "camuflagem", "name": "Camuflada", "price": 450, "light": Color("5b6b3a"), "dark": Color("2e3a1e"), "pat": 4, "accent": Color("8a7a4a"), "accent2": Color("1f2a14"), "tag": "Estampa militar"},
	{"id": "brasil", "name": "Brasil", "price": 500, "light": Color("22a553"), "dark": Color("06512b"), "pat": 3, "accent": Color("f2c200"), "accent2": Color("1a4fb4"), "tag": "Losango e esfera"},
	{"id": "neon", "name": "Neon Cyber", "price": 600, "light": Color("1c2f5e"), "dark": Color("050918"), "pat": 11, "accent": Color("18e6ff"), "accent2": Color("ffffff"), "edge": "neon", "tag": "Luz neon na madeira"},
	{"id": "gelo", "name": "Gelo Polar", "price": 700, "light": Color("86d3f2"), "dark": Color("2a6fa0"), "pat": 6, "accent": Color("effcff"), "accent2": Color("ffffff"), "tag": "Cristais de gelo"},
	{"id": "galaxia", "name": "Galáxia", "price": 750, "light": Color("34196a"), "dark": Color("090519"), "pat": 2, "accent": Color("b06bff"), "accent2": Color("3de0ff"), "tag": "Nebulosa e estrelas"},
	{"id": "fogo", "name": "Inferno", "price": 800, "light": Color("5a1208"), "dark": Color("1a0605"), "pat": 12, "accent": Color("ffa31a"), "accent2": Color("c4200c"), "edge": "fire", "tag": "Chamas na madeira"},
	{"id": "campeao", "name": "Campeão", "price": 0, "pass": 10, "light": Color("16323a"), "dark": Color("04090c"), "pat": 7, "accent": Color("37e0ff"), "accent2": Color("ffd34a"), "tag": "Exclusiva do Passe"},
	{"id": "esmeralda", "name": "Esmeralda", "price": 0, "pass": 40, "light": Color("0f5a3c"), "dark": Color("03170f"), "pat": 7, "accent": Color("d4af37"), "accent2": Color("ffffff"), "tag": "Exclusiva do Passe"},
	{"id": "ametista", "name": "Cristal Ametista", "price": 0, "pass": 70, "light": Color("8a63e0"), "dark": Color("2a1260"), "pat": 6, "accent": Color("f3e8ff"), "accent2": Color("ffd6ff"), "tag": "Exclusiva do Passe"},
	{"id": "bordo_real", "name": "Bordô Real", "price": 0, "pass": 35, "light": Color("7a1830"), "dark": Color("2a0610"), "pat": 7, "accent": Color("d4af37"), "accent2": Color("fff2c0"), "tag": "Exclusiva do Passe"},
	{"id": "petroleo", "name": "Azul Petróleo", "price": 0, "pass": 65, "light": Color("0f4a5a"), "dark": Color("03161c"), "pat": 7, "accent": Color("7fe3ff"), "accent2": Color("ffffff"), "tag": "Exclusiva do Passe"},
	{"id": "galaxia_profunda", "name": "Galáxia Profunda", "price": 0, "pass": 105, "light": Color("1a1240"), "dark": Color("05030f"), "pat": 9, "accent": Color("7fe3ff"), "accent2": Color("ff6ad5"), "edge": "neon", "tag": "Exclusiva do Passe"},
	{"id": "rubi_imperial", "name": "Rubi Imperial", "price": 0, "pass": 125, "light": Color("6a0a1a"), "dark": Color("1f0207"), "pat": 7, "accent": Color("ffd34a"), "accent2": Color("ffb3c0"), "rail": "rb_ouro", "edge": "gold", "tag": "Exclusiva do Passe"},
	{"id": "ouro_negro", "name": "Ouro Negro", "price": 0, "pass": 145, "light": Color("1c1a16"), "dark": Color("050404"), "pat": 5, "accent": Color("ffc93c"), "accent2": Color("fff2a6"), "rail": "rb_obsidiana", "edge": "gold", "tag": "Exclusiva do Passe"},
	{"id": "realeza", "name": "Realeza Dourada", "price": 0, "pass": 95, "light": Color("3a0f5a"), "dark": Color("12031f"), "pat": 7, "accent": Color("ffd34a"), "accent2": Color("fff2a6"), "rail": "rb_ouro", "tag": "Exclusiva do Passe"},
	{"id": "pordosol", "name": "Pôr do Sol", "price": 850, "light": Color("3a1a3c"), "dark": Color("140818"), "pat": 8, "accent": Color("ff8a3d"), "accent2": Color("7b2f7a"), "tag": "Céu laranja e sol na água"},
	{"id": "oceano_m", "name": "Oceano Profundo", "price": 900, "light": Color("0d5f86"), "dark": Color("031a2e"), "pat": 9, "accent": Color("9ff6ff"), "accent2": Color("0a3f66"), "tag": "Luz dançando na água"},
	{"id": "carbono_m", "name": "Fibra de Carbono", "price": 650, "light": Color("3a3f47"), "dark": Color("101216"), "pat": 10, "accent": Color("e63946"), "accent2": Color("ffffff"), "tag": "Trama de carbono e borda vermelha"},
	{"id": "arcoiris", "name": "Arco-Íris Neon", "price": 1500, "light": Color("1c1236"), "dark": Color("06040f"), "pat": 11, "accent": Color("ff4fd8"), "accent2": Color("ffffff"), "edge": "rainbow", "tag": "Luzes coloridas na madeira"},
	{"id": "royal", "name": "Ouro Real", "price": 1200, "light": Color("2a1540"), "dark": Color("0b0614"), "pat": 7, "accent": Color("e3b341"), "accent2": Color("ffffff"), "tag": "Treliça dourada"},
	{"id": "estrelas_m", "name": "Céu Estrelado", "price": 1800, "light": Color("16205a"), "dark": Color("03051a"), "pat": 2, "accent": Color("ffe9a0"), "accent2": Color("9fc0ff"), "anim": "stars", "rail": "rb_azul", "tag": "Estrelas piscando e cadentes"},
	{"id": "aurora_m", "name": "Aurora Boreal", "price": 2000, "light": Color("0f3a40"), "dark": Color("020c14"), "pat": 2, "accent": Color("6affc8"), "accent2": Color("8a7aff"), "anim": "aurora", "rail": "rb_piano", "tag": "Luzes do norte dançando"},
	{"id": "matrix_m", "name": "Matrix", "price": 2000, "light": Color("06200e"), "dark": Color("010603"), "pat": 1, "accent": Color("1aff6a"), "accent2": Color("caffd8"), "anim": "matrix", "rail": "rb_piano", "tag": "Chuva de código verde"},
	{"id": "lava_m", "name": "Lava Viva", "price": 2200, "light": Color("3a0c06"), "dark": Color("0c0302"), "pat": 12, "accent": Color("ff7a1a"), "accent2": Color("c4200c"), "rail": "rb_fogo", "tag": "Pano de brasa, madeira em chamas"},
	{"id": "ev_noite_feliz", "name": "Noite Feliz", "price": 6500, "event": "natal26", "light": Color("a01428"), "dark": Color("32040c"), "pat": 13, "accent": Color("ffffff"), "accent2": Color("ffd34a"), "anim": "snow", "rail": "rb_natal", "rare": "EVENTO", "tag": "Neve caindo na mesa de Natal"},
	{"id": "sakura_m", "name": "Sakura", "price": 2200, "light": Color("d9809a"), "dark": Color("6a2440"), "pat": 0, "anim": "sakura", "rail": "rb_marfim", "tag": "Pétalas de cerejeira caindo"},
	{"id": "mar_m", "name": "Fundo do Mar", "price": 2400, "light": Color("0a6a8a"), "dark": Color("02203a"), "pat": 9, "accent": Color("9ff6ff"), "accent2": Color("0a3f66"), "anim": "sea", "rail": "rb_azul", "tag": "Bolhas e luz do mar"},
	{"id": "tempest_m", "name": "Tempestade", "price": 2600, "light": Color("2a3040"), "dark": Color("080a10"), "pat": 0, "rail": "rb_raio", "tag": "Raios correndo na madeira"},
	{"id": "diamante_m", "name": "Diamante Real", "price": 3500, "light": Color("c8d2e6"), "dark": Color("5a6a8a"), "pat": 6, "accent": Color("ffffff"), "accent2": Color("e8f0ff"), "anim": "glints", "rail": "rb_ouro", "tag": "Brilhos de diamante e ouro"},
]
# Bordas (tabela de madeira em volta da mesa). "rb_padrao" usa a borda de cada mesa.
# mat: 0 madeira, 1 laca brilhante, 2 metal escovado, 3 fibra de carbono | edge: luz animada na borda
const RAILS := [
	{"id": "rb_padrao", "name": "Borda da Mesa", "price": 0, "tag": "Cada mesa com a sua borda"},
	{"id": "rb_nogueira", "name": "Nogueira", "price": 300, "c1": Color("7a5636"), "c2": Color("2e1d10"), "trim": Color("d9b36a"), "mat": 0, "tag": "Madeira escura"},
	{"id": "rb_mogno", "name": "Mogno", "price": 400, "c1": Color("9a3a22"), "c2": Color("3a0f08"), "trim": Color("e0b25a"), "mat": 0, "tag": "Madeira avermelhada"},
	{"id": "rb_marfim", "name": "Marfim e Ouro", "price": 800, "c1": Color("f4efe2"), "c2": Color("c9bfa6"), "trim": Color("e3b341"), "mat": 1, "tag": "Laca branca, friso dourado"},
	{"id": "rb_piano", "name": "Piano Preto", "price": 900, "c1": Color("1c1c22"), "c2": Color("040406"), "trim": Color("d8dde6"), "mat": 1, "tag": "Laca preta, friso cromado"},
	{"id": "rb_azul", "name": "Azul Safira", "price": 1000, "c1": Color("3466e0"), "c2": Color("0a1a50"), "trim": Color("c8d6ff"), "mat": 1, "tag": "Laca azul brilhante"},
	{"id": "rb_carbono", "name": "Carbono", "price": 1200, "c1": Color("42454c"), "c2": Color("0c0d10"), "trim": Color("e63946"), "mat": 3, "tag": "Fibra de carbono, friso vermelho"},
	{"id": "rb_rosa", "name": "Ouro Rosé", "price": 1200, "c1": Color("f2c6b8"), "c2": Color("a0605a"), "trim": Color("fff0e6"), "mat": 2, "tag": "Metal rosé escovado"},
	{"id": "rb_ouro", "name": "Ouro Maciço", "price": 1800, "c1": Color("ffd86a"), "c2": Color("8a5c0c"), "trim": Color("fff4c0"), "mat": 2, "tag": "Metal dourado", "edge": "gold"},
	{"id": "rb_fogo", "name": "Chamas", "price": 2500, "c1": Color("3a0e06"), "c2": Color("0a0302"), "trim": Color("ff8a1a"), "mat": 1, "edge": "fire", "tag": "Fogo correndo na borda"},
	{"id": "rb_gelo", "name": "Gelo Eterno", "price": 2500, "c1": Color("d8f3ff"), "c2": Color("5a9ccc"), "trim": Color("ffffff"), "mat": 1, "edge": "ice", "tag": "Brilho gelado na borda"},
	{"id": "rb_neon", "name": "Neon Arco-Íris", "price": 2500, "c1": Color("1e1e2a"), "c2": Color("050508"), "trim": Color("ff4fd8"), "mat": 1, "edge": "rainbow", "tag": "Luzes coloridas correndo"},
	{"id": "rb_raio", "name": "Elétrica", "price": 3000, "c1": Color("18223e"), "c2": Color("04060e"), "trim": Color("6fe3ff"), "mat": 3, "edge": "electric", "tag": "Raios estalando na borda"},
	{"id": "rb_natal", "name": "Pisca-Pisca", "price": 2500, "event": "natal26", "c1": Color("1f5a2c"), "c2": Color("0a2a12"), "trim": Color("ffd34a"), "mat": 1, "edge": "natal", "tag": "Luzinhas de Natal piscando na madeira"},
	{"id": "rb_bronze", "name": "Bronze Antigo", "price": 0, "pass": 15, "c1": Color("c88a4a"), "c2": Color("5a3412"), "trim": Color("ffd9a0"), "mat": 2, "tag": "Exclusiva do Passe"},
	{"id": "rb_esmeralda", "name": "Esmeralda e Ouro", "price": 0, "pass": 45, "c1": Color("1f7a4c"), "c2": Color("06301c"), "trim": Color("e3b341"), "mat": 1, "tag": "Exclusiva do Passe"},
	{"id": "rb_obsidiana", "name": "Obsidiana", "price": 0, "pass": 115, "c1": Color("1a1424"), "c2": Color("050308"), "trim": Color("b07cff"), "mat": 2, "edge": "electric", "tag": "Exclusiva do Passe"},
	{"id": "rb_neon_roxo", "name": "Neon Roxo", "price": 0, "pass": 135, "c1": Color("2a0a4a"), "c2": Color("0e0418"), "trim": Color("ff6ad5"), "mat": 2, "edge": "neon", "tag": "Exclusiva do Passe"},
	{"id": "rb_platina", "name": "Platina", "price": 0, "pass": 75, "c1": Color("e6e9ee"), "c2": Color("7d8590"), "trim": Color("ffffff"), "mat": 2, "edge": "ice", "tag": "Exclusiva do Passe"},
]
# aim = tamanho da projeção da mira | pow = força máxima | prec = precisão | spin = controle de efeito
const CUES := [
	{"id": "classico", "name": "Clássico", "price": 0, "shaft": Color("ecd29c"), "butt": Color("5a2e14"), "accent": Color("eadbb0"), "ring": Color("c9a24a"), "wrap": Color("1b1410"), "pat": 0, "aim": 1, "pow": 1, "prec": 1, "spin": 1},
	{"id": "ebano", "name": "Ébano", "price": 200, "shaft": Color("d9c7a3"), "butt": Color("17171b"), "accent": Color("d0d0d8"), "ring": Color("b8b8c4"), "wrap": Color("0d0d0f"), "pat": 0, "aim": 2, "pow": 1, "prec": 2, "spin": 1},
	{"id": "rubi", "name": "Rubi", "price": 300, "shaft": Color("ecd29c"), "butt": Color("a31c26"), "accent": Color("f2d27a"), "ring": Color("d4b24a"), "wrap": Color("140a0a"), "pat": 0, "aim": 2, "pow": 2, "prec": 2, "spin": 2},
	{"id": "oceano", "name": "Oceano", "price": 350, "shaft": Color("e9d6a8"), "butt": Color("1d4f9e"), "accent": Color("f2f6ff"), "ring": Color("c0c8d6"), "wrap": Color("0c1626"), "pat": 0, "aim": 3, "pow": 2, "prec": 3, "spin": 2},
	{"id": "ouro", "name": "Dourado", "price": 500, "shaft": Color("f4e3b5"), "butt": Color("d9a521"), "accent": Color("2a1c08"), "ring": Color("8a5a10"), "wrap": Color("1a1206"), "pat": 0, "aim": 3, "pow": 3, "prec": 3, "spin": 3},
	{"id": "tigre", "name": "Tigre", "price": 650, "shaft": Color("f0dcae"), "butt": Color("f2701b"), "butt2": Color("111111"), "accent": Color("141414"), "ring": Color("d9d9d9"), "wrap": Color("120d08"), "pat": 1, "aim": 3, "pow": 4, "prec": 3, "spin": 3, "fx": "eyes"},
	{"id": "carbono", "name": "Carbono Pro", "price": 800, "shaft": Color("e8e8ea"), "butt": Color("141519"), "butt2": Color("565a63"), "accent": Color("ffffff"), "ring": Color("9aa0ab"), "wrap": Color("0b0b0d"), "pat": 3, "aim": 4, "pow": 3, "prec": 5, "spin": 3, "fx": "arc"},
	{"id": "dragao", "name": "Dragão", "price": 1000, "shaft": Color("f0d9a8"), "butt": Color("4a0808"), "butt2": Color("ff3d1f"), "accent": Color("ffd26a"), "ring": Color("d6a93c"), "wrap": Color("1a0808"), "pat": 2, "aim": 4, "pow": 5, "prec": 4, "spin": 4, "fx": "dragon"},
	{"id": "cristal", "name": "Cristal", "price": 1300, "shaft": Color("f6f6f2"), "butt": Color("2a8fd6"), "butt2": Color("eafaff"), "accent": Color("9fe3ff"), "ring": Color("dff6ff"), "wrap": Color("0c1c2a"), "pat": 2, "aim": 5, "pow": 4, "prec": 5, "spin": 4, "fx": "ice"},
	{"id": "lenda", "name": "Raio Dourado", "price": 0, "pass": 30, "shaft": Color("fbf1d0"), "butt": Color("1a1206"), "butt2": Color("ffcf3a"), "accent": Color("fff2a6"), "ring": Color("ffd34a"), "wrap": Color("120c04"), "pat": 5, "shine": 1, "aim": 4, "pow": 3, "prec": 3, "spin": 3, "fx": "storm"},
	{"id": "cometa", "name": "Cometa", "price": 0, "pass": 50, "theme": 9, "glow": Color("5fb4ff"), "shaft": Color("eef4ff"), "butt": Color("0a1c3a"), "butt2": Color("3de0ff"), "accent": Color("ffffff"), "ring": Color("bfe9ff"), "wrap": Color("06101e"), "pat": 2, "shine": 1, "aim": 5, "pow": 4, "prec": 5, "spin": 5, "fx": "comet", "rare": "LENDÁRIO"},
	{"id": "imperador", "name": "Imperador", "price": 0, "pass": 100, "theme": 10, "glow": Color("ffc93c"), "shaft": Color("fbf3dc"), "butt": Color("2a0a3a"), "butt2": Color("e3b341"), "accent": Color("fff2a6"), "ring": Color("ffd34a"), "wrap": Color("140620"), "pat": 5, "shine": 1, "aim": 5, "pow": 5, "prec": 5, "spin": 5, "fx": "crown", "rare": "MÍTICO"},
	{"id": "safira", "name": "Safira", "price": 0, "pass": 25, "shaft": Color("eef2fa"), "butt": Color("0b2a6e"), "butt2": Color("3d7bff"), "accent": Color("ffffff"), "ring": Color("c8d6ff"), "wrap": Color("061433"), "pat": 2, "aim": 3, "pow": 3, "prec": 4, "spin": 3, "fx": "ice"},
	{"id": "fenix", "name": "Fênix", "price": 0, "pass": 55, "shaft": Color("f6e7c8"), "butt": Color("5a0a00"), "butt2": Color("ff7a1a"), "accent": Color("ffe08a"), "ring": Color("ffb347"), "wrap": Color("1c0602"), "pat": 2, "shine": 1, "aim": 4, "pow": 5, "prec": 4, "spin": 4, "fx": "dragon", "rare": "ÉPICO"},
	{"id": "t1_bronze", "name": "T1 Bronze", "price": 0, "season": 1, "tier": 0, "shaft": Color("f0e2c8"), "butt": Color("4a2a12"), "butt2": Color("c27c3a"), "accent": Color("ffd9a0"), "ring": Color("c27c3a"), "wrap": Color("1e1208"), "pat": 11, "shine": 1, "aim": 3, "pow": 3, "prec": 3, "spin": 3, "rare": "TEMPORADA"},
	{"id": "t1_prata", "name": "T1 Prata", "price": 0, "season": 1, "tier": 1, "shaft": Color("f4f6f8"), "butt": Color("dfe5ec"), "butt2": Color("6c7682"), "accent": Color("ffffff"), "ring": Color("c9d3dd"), "wrap": Color("15181c"), "pat": 9, "shine": 1, "aim": 3.5, "pow": 3.5, "prec": 3.5, "spin": 3.5, "rare": "TEMPORADA"},
	{"id": "t1_ouro", "name": "T1 Ouro", "price": 0, "season": 1, "tier": 2, "shaft": Color("fff4d8"), "butt": Color("6a4a08"), "butt2": Color("ffd34a"), "accent": Color("fff2b0"), "ring": Color("ffd34a"), "wrap": Color("1e1404"), "pat": 6, "shine": 1, "aim": 4, "pow": 4, "prec": 4, "spin": 4, "fx": "arc", "rare": "TEMPORADA"},
	{"id": "t1_platina", "name": "T1 Platina", "price": 0, "season": 1, "tier": 3, "shaft": Color("effffb"), "butt": Color("0a3a36"), "butt2": Color("3fe0c5"), "accent": Color("ffffff"), "ring": Color("9ff5e6"), "wrap": Color("041614"), "pat": 2, "shine": 1, "aim": 4.5, "pow": 4.5, "prec": 4.5, "spin": 4.5, "fx": "arc", "rare": "TEMPORADA"},
	{"id": "t1_diamante", "name": "T1 Diamante", "price": 0, "season": 1, "tier": 4, "shaft": Color("f2f8ff"), "butt": Color("0c2a5a"), "butt2": Color("6fb8ff"), "accent": Color("ffffff"), "ring": Color("cfe6ff"), "wrap": Color("040c1c"), "pat": 6, "shine": 1, "aim": 5, "pow": 5, "prec": 5, "spin": 5, "fx": "ice", "rare": "TEMPORADA"},
	{"id": "t1_mestre", "name": "T1 Mestre", "price": 0, "season": 1, "tier": 5, "shaft": Color("f8f0ff"), "butt": Color("2a0a4a"), "butt2": Color("c46aff"), "accent": Color("ffd9ff"), "ring": Color("e0b0ff"), "wrap": Color("0e0418"), "pat": 8, "shine": 1, "aim": 5.5, "pow": 5.5, "prec": 5.5, "spin": 5.5, "fx": "galaxy", "rare": "TEMPORADA"},
	{"id": "t1_grao", "name": "T1 Grão-Mestre", "price": 0, "season": 1, "tier": 6, "shaft": Color("fff0f0"), "butt": Color("3a0408"), "butt2": Color("ff4a5a"), "accent": Color("ffd34a"), "ring": Color("ffb0b0"), "wrap": Color("140204"), "pat": 7, "shine": 1, "aim": 6, "pow": 6, "prec": 6, "spin": 6, "fx": "dragon", "rare": "TEMPORADA"},
	{"id": "t1_lenda", "name": "T1 Lenda", "price": 0, "season": 1, "tier": 7, "shaft": Color("fffbe8"), "butt": Color("1a1206"), "butt2": Color("ffcf3a"), "accent": Color("ffffff"), "ring": Color("ffe08a"), "wrap": Color("0c0802"), "pat": 2, "shine": 1, "aim": 6.5, "pow": 6.5, "prec": 6.5, "spin": 6.5, "fx": "infinity", "rare": "TEMPORADA"},
	{"id": "gelo_eterno", "name": "Gelo Eterno", "price": 0, "pass": 80, "shaft": Color("f2fbff"), "butt": Color("0c3a6a"), "butt2": Color("bff0ff"), "accent": Color("ffffff"), "ring": Color("dff6ff"), "wrap": Color("041424"), "pat": 6, "shine": 1, "aim": 5, "pow": 5, "prec": 5, "spin": 4, "fx": "ice", "rare": "LENDÁRIO"},
	{"id": "nebulosa", "name": "Nebulosa", "price": 0, "pass": 90, "shaft": Color("f6f0ff"), "butt": Color("2a0a4a"), "butt2": Color("ff6ad5"), "accent": Color("7fe3ff"), "ring": Color("e0c8ff"), "wrap": Color("0e0418"), "pat": 8, "shine": 1, "aim": 5, "pow": 5, "prec": 5, "spin": 5, "fx": "galaxy", "rare": "MÍTICO"},
	{"id": "tempestade", "name": "Tempestade", "price": 0, "pass": 110, "theme": 25, "glow": Color("8fc8ff"), "shaft": Color("eef6ff"), "butt": Color("0a1a3a"), "butt2": Color("5fb4ff"), "accent": Color("ffffff"), "ring": Color("bfe6ff"), "wrap": Color("040a18"), "pat": 10, "shine": 1, "aim": 5.5, "pow": 5.5, "prec": 5, "spin": 5, "fx": "raincloud", "rare": "LENDÁRIO"},
	{"id": "cristal_rubi", "name": "Cristal Rubi", "price": 0, "pass": 120, "theme": 26, "glow": Color("ff3b4f"), "shaft": Color("fff0f0"), "butt": Color("2a0408"), "butt2": Color("ff3b4f"), "accent": Color("ffd0d6"), "ring": Color("ffc2ca"), "wrap": Color("120204"), "pat": 5, "shine": 1, "aim": 5.5, "pow": 6, "prec": 5.5, "spin": 5.5, "fx": "prism", "rare": "MÍTICO"},
	{"id": "circuito", "name": "Circuito Quântico", "price": 0, "pass": 130, "theme": 27, "glow": Color("2fffc0"), "shaft": Color("effff8"), "butt": Color("021414"), "butt2": Color("2fffc0"), "accent": Color("c8fff0"), "ring": Color("e8d27a"), "wrap": Color("010a0a"), "pat": 8, "shine": 1, "aim": 6, "pow": 5.5, "prec": 6, "spin": 5.5, "fx": "circuit", "rare": "MÍTICO"},
	{"id": "eclipse", "name": "Eclipse", "price": 0, "pass": 140, "theme": 28, "glow": Color("ff8a2a"), "shaft": Color("fff6ee"), "butt": Color("050205"), "butt2": Color("ff8a2a"), "accent": Color("ffe0b0"), "ring": Color("ffd08a"), "wrap": Color("030103"), "pat": 6, "shine": 1, "aim": 6, "pow": 6.5, "prec": 6, "spin": 6, "fx": "corona", "rare": "MÍTICO"},
	{"id": "supremo", "name": "Supremo", "price": 0, "pass": 150, "theme": 29, "glow": Color("9fdcff"), "shaft": Color("f8fbff"), "butt": Color("0b1630"), "butt2": Color("dfe9f5"), "accent": Color("ffffff"), "ring": Color("e8eef6"), "wrap": Color("050a18"), "pat": 5, "shine": 1, "aim": 6.5, "pow": 6.5, "prec": 6.5, "spin": 6.5, "fx": "laurel", "rare": "SUPREMO"},
	{"id": "obsidiana", "name": "Obsidiana", "price": 0, "pass": 85, "shaft": Color("ece8e0"), "butt": Color("0a0a0c"), "butt2": Color("7a3dff"), "accent": Color("e6d8ff"), "ring": Color("b48cff"), "wrap": Color("050508"), "pat": 3, "shine": 1, "aim": 5, "pow": 4, "prec": 5, "spin": 5, "fx": "arc", "rare": "LENDÁRIO"},
	{"id": "pedro", "name": "Taco do Pedro", "price": 900, "theme": 8, "glow": Color("3df0ff"), "shaft": Color("f3efe2"), "butt": Color("0d2a24"), "accent": Color("ffffff"), "ring": Color("ffd34a"), "wrap": Color("0d2a24"), "pat": 0, "aim": 3, "pow": 3, "prec": 3, "spin": 3, "fx": "math", "impact": "math"},
	{"id": "nobre", "name": "Madeira Nobre", "price": 250, "shaft": Color("f0dcb0"), "butt": Color("b07a3c"), "accent": Color("3a1e0c"), "ring": Color("e8d4a0"), "wrap": Color("2a1a0c"), "pat": 0, "aim": 2, "pow": 2, "prec": 1, "spin": 2},
	{"id": "esmeralda_c", "name": "Esmeralda", "price": 450, "shaft": Color("f1e6c4"), "butt": Color("0e5a34"), "butt2": Color("2fa866"), "accent": Color("f2d27a"), "ring": Color("d4b24a"), "wrap": Color("08200f"), "pat": 2, "aim": 3, "pow": 2, "prec": 3, "spin": 2},
	{"id": "coral", "name": "Coral", "price": 550, "shaft": Color("f4e6cc"), "butt": Color("ff6b5a"), "butt2": Color("1fb5a8"), "accent": Color("ffffff"), "ring": Color("e8e0d0"), "wrap": Color("10201e"), "pat": 5, "aim": 3, "pow": 3, "prec": 2, "spin": 3},
	{"id": "camuflado", "name": "Camuflado", "price": 600, "shaft": Color("e6dcc0"), "butt": Color("4a5a2a"), "butt2": Color("2a3418"), "accent": Color("8a7a4a"), "ring": Color("2a2a22"), "wrap": Color("1a1c12"), "pat": 10, "aim": 3, "pow": 4, "prec": 2, "spin": 3},
	{"id": "marmore", "name": "Mármore Branco", "price": 700, "shaft": Color("f6f2ea"), "butt": Color("f2efe8"), "butt2": Color("6a6a72"), "accent": Color("d8b04a"), "ring": Color("d8b04a"), "wrap": Color("1c1c20"), "pat": 9, "shine": 1, "aim": 4, "pow": 3, "prec": 3, "spin": 3},
	{"id": "por_do_sol", "name": "Pôr do Sol", "price": 750, "shaft": Color("f8e8cc"), "butt": Color("ff8a2a"), "butt2": Color("6a1a8a"), "accent": Color("ffe08a"), "ring": Color("ffd08a"), "wrap": Color("1a0a1e"), "pat": 2, "shine": 1, "aim": 3, "pow": 4, "prec": 3, "spin": 4},
	{"id": "ametista_taco", "name": "Ametista", "price": 900, "shaft": Color("f2ecf8"), "butt": Color("4a1a7a"), "butt2": Color("b87aff"), "accent": Color("ffffff"), "ring": Color("d8c0ff"), "wrap": Color("12081e"), "pat": 6, "shine": 1, "aim": 4, "pow": 4, "prec": 4, "spin": 3, "fx": "arc"},
	{"id": "fibra_vermelha", "name": "Fibra Vermelha", "price": 1100, "shaft": Color("eeeeee"), "butt": Color("1a0608"), "butt2": Color("d81e2a"), "accent": Color("ffffff"), "ring": Color("c8ccd4"), "wrap": Color("0c0c0e"), "pat": 11, "shine": 1, "aim": 4, "pow": 5, "prec": 4, "spin": 4, "fx": "arc"},
	{"id": "floresta_c", "name": "Raiz da Mata", "price": 1200, "shaft": Color("efe6cc"), "butt": Color("1a120a"), "butt2": Color("3dff8a"), "accent": Color("3dff8a"), "ring": Color("8adf9a"), "wrap": Color("0a120a"), "pat": 7, "aim": 5, "pow": 4, "prec": 4, "spin": 5},
	{"id": "galaxia_taco", "name": "Galáxia", "price": 2000, "shaft": Color("f2eef8"), "butt": Color("1a0b3a"), "butt2": Color("8f3dff"), "accent": Color("ffffff"), "ring": Color("c9a8ff"), "wrap": Color("0a0618"), "pat": 4, "aim": 4, "pow": 4, "prec": 4, "spin": 4, "fx": "galaxy"},
]

# Tacos raros: um por mês (rodízio automático), com 30% de desconto durante o mês.
const MONTHLY := [
	{"id": "m_fenix", "theme": 0, "glow": Color("ff7a1a"), "name": "Fênix", "price": 6000, "shaft": Color("f6e3b0"), "butt": Color("7a0c05"), "butt2": Color("ffb21a"), "accent": Color("ffe08a"), "ring": Color("ffcf5a"), "wrap": Color("1a0805"), "pat": 2, "shine": 1, "fx": "phoenix", "aim": 5.5, "pow": 5.5, "prec": 5.0, "spin": 5.0, "rare": "LENDÁRIO"},
	{"id": "m_trovao", "theme": 1, "glow": Color("6f8cff"), "name": "Trovão", "price": 6000, "shaft": Color("e9ecff"), "butt": Color("1b1a52"), "butt2": Color("6c7bff"), "accent": Color("fff2a6"), "ring": Color("d9c25a"), "wrap": Color("0b0a22"), "pat": 5, "shine": 1, "fx": "storm", "aim": 5.0, "pow": 5.5, "prec": 5.5, "spin": 5.0, "rare": "LENDÁRIO"},
	{"id": "m_samurai", "theme": 2, "glow": Color("ff5a8a"), "name": "Primavera", "price": 5500, "shaft": Color("f1e2c0"), "butt": Color("8a0a16"), "butt2": Color("0c0c0c"), "accent": Color("0c0c0c"), "ring": Color("cfa63a"), "wrap": Color("100606"), "pat": 1, "shine": 1, "fx": "blade", "aim": 5.0, "pow": 5.0, "prec": 5.5, "spin": 5.0, "rare": "ÉPICO"},
	{"id": "m_lobo", "theme": 3, "glow": Color("9fc0ff"), "name": "Lobo da Lua", "price": 5500, "shaft": Color("eaf0ff"), "butt": Color("0e1a3d"), "butt2": Color("9fb4e6"), "accent": Color("ffffff"), "ring": Color("c0cde8"), "wrap": Color("080c1c"), "pat": 4, "shine": 1, "fx": "moon", "aim": 5.5, "pow": 5.0, "prec": 5.0, "spin": 5.0, "rare": "ÉPICO"},
	{"id": "m_tsunami", "theme": 4, "glow": Color("3ad8ff"), "name": "Tsunami", "price": 5000, "shaft": Color("e8fbff"), "butt": Color("0a4a8a"), "butt2": Color("33d6e0"), "accent": Color("ffffff"), "ring": Color("bdeaf2"), "wrap": Color("06202e"), "pat": 5, "shine": 1, "fx": "wave", "aim": 5.0, "pow": 5.0, "prec": 5.0, "spin": 5.0, "rare": "ÉPICO"},
	{"id": "m_esmeralda", "theme": 5, "glow": Color("3dff9a"), "name": "Esmeralda Real", "price": 6500, "shaft": Color("f3f0d8"), "butt": Color("0b5a35"), "butt2": Color("d4af37"), "accent": Color("f6e27a"), "ring": Color("d4af37"), "wrap": Color("06180e"), "pat": 6, "shine": 1, "fx": "gems", "aim": 5.5, "pow": 5.0, "prec": 5.5, "spin": 5.5, "rare": "LENDÁRIO"},
	{"id": "m_vulcao", "theme": 6, "glow": Color("ff5a10"), "name": "Vulcão", "price": 6000, "shaft": Color("eadfce"), "butt": Color("160805"), "butt2": Color("ff6a00"), "accent": Color("ffd24a"), "ring": Color("8a3a10"), "wrap": Color("0d0503"), "pat": 7, "shine": 0, "fx": "lava", "aim": 5.0, "pow": 5.5, "prec": 5.0, "spin": 5.5, "rare": "LENDÁRIO"},
	{"id": "m_aurora", "theme": 7, "glow": Color("7affd0"), "name": "Aurora Boreal", "price": 7000, "shaft": Color("f4f7ff"), "butt": Color("12203f"), "butt2": Color("2ee6a6"), "accent": Color("ffffff"), "ring": Color("d8c8ff"), "wrap": Color("080b1a"), "pat": 8, "shine": 1, "fx": "aurora", "aim": 5.5, "pow": 5.5, "prec": 5.5, "spin": 5.0, "rare": "MÍTICO"},
]
# Tacos ELITE: passam de 100% (cada ponto = 20%, então 7.5 = 150%). Arte animada no taco inteiro,
# efeito no cabo e efeito na hora que o taco bate na bola branca ("impact").
const ELITE := [
	{"id": "e_neon", "name": "Neon Cyber", "price": 10000, "theme": 11, "glow": Color("ff3df0"), "shaft": Color("f2ecff"), "butt": Color("1a0630"), "butt2": Color("3df0ff"), "accent": Color("ffffff"), "ring": Color("3df0ff"), "wrap": Color("0a0418"), "pat": 2, "shine": 1, "aim": 5.5, "pow": 5.5, "prec": 5.5, "spin": 5.5, "fx": "neon", "impact": "neon", "rare": "ÉPICO"},
	{"id": "e_jade", "name": "Serpente de Jade", "price": 12500, "theme": 12, "glow": Color("3dffa0"), "shaft": Color("f1f3e2"), "butt": Color("0b4a30"), "butt2": Color("e3b341"), "accent": Color("f6e27a"), "ring": Color("e3b341"), "wrap": Color("06180e"), "pat": 2, "shine": 1, "aim": 5.75, "pow": 5.5, "prec": 6.0, "spin": 5.75, "fx": "jade", "impact": "jade", "rare": "ÉPICO"},
	{"id": "e_nova", "name": "Supernova", "price": 15000, "theme": 13, "glow": Color("ff9a3d"), "shaft": Color("fff2e0"), "butt": Color("2a0838"), "butt2": Color("ff8a1a"), "accent": Color("ffffff"), "ring": Color("ffd08a"), "wrap": Color("120418"), "pat": 2, "shine": 1, "aim": 6.0, "pow": 6.25, "prec": 5.75, "spin": 6.0, "fx": "nova", "impact": "nova", "rare": "LENDÁRIO"},
	{"id": "e_rosa", "name": "Rosa Negra", "price": 18000, "theme": 14, "glow": Color("ff2a4a"), "shaft": Color("f3e6e6"), "butt": Color("120306"), "butt2": Color("c0102a"), "accent": Color("ff6a80"), "ring": Color("c9a24a"), "wrap": Color("0a0204"), "pat": 2, "shine": 1, "aim": 6.25, "pow": 6.0, "prec": 6.5, "spin": 6.25, "fx": "rose", "impact": "rose", "rare": "LENDÁRIO"},
	{"id": "e_anjo", "name": "Anjo Celestial", "price": 22000, "theme": 15, "glow": Color("ffe9a0"), "shaft": Color("fffdf6"), "butt": Color("f2efe6"), "butt2": Color("e3b341"), "accent": Color("ffffff"), "ring": Color("ffd34a"), "wrap": Color("d8d2c0"), "pat": 2, "shine": 1, "aim": 6.75, "pow": 6.25, "prec": 6.75, "spin": 6.25, "fx": "angel", "impact": "angel", "rare": "LENDÁRIO"},
	{"id": "e_void", "name": "Buraco Negro", "price": 26000, "theme": 16, "glow": Color("a35aff"), "shaft": Color("ece6f6"), "butt": Color("06020e"), "butt2": Color("ff8a2a"), "accent": Color("ffffff"), "ring": Color("b68aff"), "wrap": Color("040108"), "pat": 2, "shine": 1, "aim": 6.75, "pow": 7.0, "prec": 6.5, "spin": 6.75, "fx": "void", "impact": "void", "rare": "MÍTICO"},
	{"id": "e_zeus", "name": "Fúria de Zeus", "price": 32000, "theme": 17, "glow": Color("ffe45a"), "shaft": Color("fbf8ee"), "butt": Color("e8e4da"), "butt2": Color("ffd34a"), "accent": Color("ffffff"), "ring": Color("ffd34a"), "wrap": Color("2a2418"), "pat": 2, "shine": 1, "aim": 7.0, "pow": 7.25, "prec": 7.0, "spin": 6.75, "fx": "zeus", "impact": "zeus", "rare": "MÍTICO"},
	{"id": "e_oceano", "name": "Oceano Abissal", "price": 11000, "theme": 21, "glow": Color("3de8ff"), "shaft": Color("e8f8ff"), "butt": Color("001228"), "butt2": Color("3de8ff"), "accent": Color("ffffff"), "ring": Color("8adcff"), "wrap": Color("00080f"), "pat": 2, "shine": 1, "aim": 5.6, "pow": 5.5, "prec": 5.75, "spin": 5.65, "fx": "wave", "impact": "abyss", "rare": "ÉPICO"},
	{"id": "e_floresta", "name": "Floresta Encantada", "price": 16500, "theme": 22, "glow": Color("9aff5a"), "shaft": Color("f2f6e0"), "butt": Color("06200c"), "butt2": Color("9aff5a"), "accent": Color("fff6a0"), "ring": Color("b8e070"), "wrap": Color("040e06"), "pat": 2, "shine": 1, "aim": 6.1, "pow": 5.9, "prec": 6.3, "spin": 6.05, "fx": "jade", "impact": "forest", "rare": "LENDÁRIO"},
	{"id": "e_chama_azul", "name": "Chama Azul", "price": 20000, "theme": 23, "glow": Color("3d8aff"), "shaft": Color("eef4ff"), "butt": Color("020818"), "butt2": Color("3d8aff"), "accent": Color("ffffff"), "ring": Color("9ac8ff"), "wrap": Color("01040c"), "pat": 2, "shine": 1, "aim": 6.35, "pow": 6.55, "prec": 6.2, "spin": 6.4, "fx": "bluefire", "impact": "bluefire", "rare": "LENDÁRIO"},
	{"id": "e_deto", "name": "Alvinegro do Deto", "price": 30000, "theme": 20, "glow": Color("ffffff"), "shaft": Color("f6f6f6"), "butt": Color("080808"), "butt2": Color("ffffff"), "accent": Color("ffffff"), "ring": Color("d8d8d8"), "wrap": Color("050505"), "pat": 2, "shine": 1, "aim": 7.0, "pow": 7.25, "prec": 6.9, "spin": 7.1, "fx": "soccer", "impact": "soccer", "rare": "MÍTICO"},
	{"id": "e_infinito", "name": "Infinito", "price": 40000, "theme": 18, "glow": Color("ff6af0"), "shaft": Color("ffffff"), "butt": Color("101018"), "butt2": Color("6af0ff"), "accent": Color("ffffff"), "ring": Color("e8e8ff"), "wrap": Color("08080c"), "pat": 2, "shine": 1, "aim": 7.5, "pow": 7.5, "prec": 7.5, "spin": 7.5, "fx": "infinity", "impact": "infinity", "rare": "DIVINO"},
	# evento de Natal: um pouco melhor que os tacos do mês (que ficam em 100-110%)
	{"id": "ev_bengala", "name": "Bengala de Natal", "price": 9000, "event": "natal26", "theme": 24, "glow": Color("ff4a4a"), "shaft": Color("fff6f0"), "butt": Color("b0101e"), "butt2": Color("ffffff"), "accent": Color("ffd34a"), "ring": Color("ffd34a"), "wrap": Color("1a3a1f"), "pat": 2, "shine": 1, "aim": 6.0, "pow": 5.9, "prec": 6.1, "spin": 6.0, "fx": "natal", "impact": "natal", "rare": "EVENTO"},
	# homenagem à Jaque: o melhor taco do jogo (passa do Infinito, mas nunca de 165%)
	{"id": "e_jaque", "name": "Coração da Jaque", "price": 50000, "theme": 19, "glow": Color("ff5a9a"), "shaft": Color("fff4f4"), "butt": Color("5a0a2a"), "butt2": Color("ffb0c0"), "accent": Color("ffffff"), "ring": Color("f6c27a"), "wrap": Color("2a0414"), "pat": 2, "shine": 1, "aim": 8.05, "pow": 7.85, "prec": 8.15, "spin": 7.95, "fx": "heart", "impact": "heart", "rare": "DIVINO"},
]
const MONTH_NAMES := ["JANEIRO", "FEVEREIRO", "MARÇO", "ABRIL", "MAIO", "JUNHO", "JULHO", "AGOSTO", "SETEMBRO", "OUTUBRO", "NOVEMBRO", "DEZEMBRO"]

var POCK: Array = [
	Vector2(-505, -255), Vector2(505, -255), Vector2(-505, 255), Vector2(505, 255),
	Vector2(0, -268), Vector2(0, 268),
]
var dial_rot := 0.0
var ccd_on := true
var music_p: AudioStreamPlayer
var music_ok := false
var music_db := -60.0
var cue_fx_n: Node2D
var cue_fx_a: Node2D
var fx_t := 0.0
var spin := Vector2.ZERO
var spin_open := false  # painel grande de efeito aberto no meio da tela
const SPIN_BR := 150.0
var duel := false
var turn_left := 30.0
var banner_turn := -1
var banner_ms := -10000
# tempo de cada jogada (segundos). No online quem manda é o anfitrião (vem no estado da partida);
# anfitrião em versão antiga não manda nada e lá ainda eram 20 s.
var turn_time := 30
var tick_last := -1
var eval_budget := 1
var hard_cands: Array = []
var hard_i := 0
var hard_best := {}
var hard_sb: Array = []
var cue_layer: Node2D
var cue_s: Sprite2D
var cue_sh: Sprite2D
var cue_applied := ""
var strike_t := 0.0
var strike_dur := 0.1
var strike_pull := 0.0
var strike_pw := 0.0
var wrong_first := false
var AIMP: Array = [
	Vector2(-488, -238), Vector2(488, -238), Vector2(-488, 238), Vector2(488, 238),
	Vector2(0, -252), Vector2(0, 252),
]

var st := St.MENU
var mode := Mode.AI
var diff := 1
var paused := false
var balls: Array = []
var turn := 0
var groups := [-1, -1]  # 0 = lisas, 1 = listradas
var ai := [false, false]
var ball_in_hand := false
var break_shot := true
var aim_angle := 0.0
var power := 0.0
var msg := ""
var msg_t := 0.0
var winner := -1
var sim_t := 0.0
var first_hit := -1
var pocketed: Array = []
var cue_pocketed := false
var rem_before := 0
var shot_by := 0
# ---- regras da sinuca: "classic" (oficial), "bar" (regra de bar), "cantada" (bola cantada)
const RULES := ["classic", "bar", "cantada"]
var regra := "classic"
var net_rule := "classic"   # regra da partida online (vem do servidor)
var rail_after := false    # alguma bola bateu na tabela depois do 1º toque (regra oficial)
var chance_team := -1       # Regra de Bar: time que está na "chance" de matar todas
var chance_owner := -1      # Regra de Bar: quem derrubou a preta (ganha se o outro errar)
var bonus_visit := false    # Regra de Bar: falta dá 2 tacadas para o adversário
var called_pocket := -1     # Bola Cantada: caçapa cantada para a preta nesta tacada
var user_call := -1         # Bola Cantada: caçapa que o jogador tocou (senão vale a da mira)
var net_call := -1
var cue_ids: Array = ["", ""]
var felt_override := ""
var net_peer_cue := "classico"
var launch_pre := {}
var net_peer_name := "Adversário"
var self_away := false        # minha internet caiu no meio da partida (tentando voltar)
var opp_away_t := 0.0         # o adversário caiu: segundos que faltam da vaga guardada dele
var opp_away_name := ""
var net_game := "sinuca"
var net_team := false            # online 2x2
var net4 := false                # partida online de sinuca com 4 jogadores
var seat_names: Array = []
var bot_seats: Array = []
var tm_member := [1, 1]
var last_team := -1
var net: Node
var net_seat := 0
var net_wait := false
var net_wait_t := 0.0
var net_shot_q := {}
var shot_ang := 0.0
var shot_spv := Vector2.ZERO
var net_pending: Dictionary = {}
var net_aim_t := 0.0
var net_auto := false
var net_auto_t := 0.0
var drop_test_t := 0.0
var drop_done := false
var net_dbg_t := 0.0
var rm_t := 0.0
var rm_n := 0
var net_tgt: Dictionary = {}
var impacts: Array = []
var shot_pow := 3.0
var shot_spin := 3.0
var touches := {}
var vw := 1280.0
var hud: Control
var font: Font
var snd := {}
var players: Array = ["Jogador 1", "Jogador 2"]
var ai_phase := 0
var ai_t := 0.0
var ai_plan := {}
var bot := false
var bot_shots := 0
var acc := 0.0
var pool: Array = []
var pool_i := 0
var reward_txt := ""
var xp_before := 0
var xp_raw_before := 0
var lvl_before := 1
# temporada do passe: a cada temporada o passe muda (itens novos)
const SEASON := {"n": 1, "name": "TEMPORADA 1", "end": "2027-01-31"}


func season_days_left() -> int:
	var a := Time.get_unix_time_from_datetime_string(today_str() + "T00:00:00")
	var b := Time.get_unix_time_from_datetime_string(str(SEASON.end) + "T23:59:59")
	return maxi(0, int(ceil(float(b - a) / 86400.0)))
var rot_count := 0

var ui: CanvasLayer
var save := {
	"gfx_lite": false, "show_fps": false,
	"coins": 150, "wins": 0, "losses": 0, "played": 0, "sfx": true, "vib": true,
	"felt": "verde", "rail": "rb_padrao", "cue": "classico", "deck": "classico", "voice_hear": true, "voice_mic": true, "chats": {}, "owned": ["verde", "classico"], "timer": 20, "grana": 0, "spin_day": "", "pass_got": [], "spins": 0, "name": "", "truco_wins": 0, "truco_losses": 0, "pcode": "", "friends": [], "f_out": [], "f_in": [], "f_dec": [],
}
var white_tex: ImageTexture
var atlas_vp: SubViewport
var atlas_ctrl: Control
var wood_s: Sprite2D
var wood_vp: SubViewport
var wood_rect: ColorRect
var rails_vp: SubViewport
var rails_s: Sprite2D
const RAILS_TEX := Vector2i(1144, 644)  # metade do tamanho da textura das tabelas (mesa + folga)
var _fx_frame := 0
var felt_s: Sprite2D
var felt_vp: SubViewport
var felt_rect: ColorRect
var rails: CanvasItem
var felt_fx: Node2D
var edge_node: CanvasItem
var pv_felt := {}  # usados só ao desenhar a miniatura da loja/inventário/troca
var pv_rail := {}
var pv_boost := 1.0
# avisos (Boa!, Falta...): no pano logo abaixo da caçapa do meio, não em cima dela
const MSG_Y := 172.0
var tray: Array = []  # bolas encaçapadas na ordem em que caíram (canaleta do lado da mesa)
var tray_y := {}
var tray_v := {}
var _tray_ms := 0
var ball_layer: Node2D
var overlay: Node2D
var ball_shader: Shader


func _ready() -> void:
	randomize()
	get_tree().quit_on_go_back = false
	DisplayServer.screen_set_keep_on(true)
	font = ThemeDB.fallback_font
	bot = OS.get_cmdline_user_args().has("--bot")
	duel = OS.get_cmdline_user_args().has("--duel")
	load_save()
	net = load("res://net.gd").new()
	net.name = "Net"
	net.game = self
	add_child(net)
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	white_tex = ImageTexture.create_from_image(img)
	ball_shader = load("res://shaders/ball.gdshader")
	_make_atlas()
	_make_sounds()
	# madeira da mesa: o shader roda UMA vez numa textura (2x) e depois é só uma imagem na tela
	# (antes rodava a cada quadro na mesa inteira, o que pesava a GPU do celular)
	wood_vp = SubViewport.new()
	wood_vp.size = Vector2i(2208, 1208)
	wood_vp.disable_3d = true
	wood_vp.transparent_bg = true
	wood_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(wood_vp)
	wood_rect = ColorRect.new()
	wood_rect.size = Vector2(2208, 1208)
	var wm := ShaderMaterial.new()
	wm.shader = load("res://shaders/wood.gdshader")
	wood_rect.material = wm
	wood_vp.add_child(wood_rect)
	wood_s = Sprite2D.new()
	wood_s.texture = wood_vp.get_texture()
	wood_s.scale = Vector2(0.5, 0.5)
	add_child(wood_s)
	# o pano é desenhado uma vez numa textura (2x) e só refeito quando troca a mesa:
	# fica nítido e não pesa no celular
	felt_vp = SubViewport.new()
	felt_vp.size = Vector2i(2024, 1024)
	felt_vp.disable_3d = true
	felt_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(felt_vp)
	felt_rect = ColorRect.new()
	felt_rect.size = Vector2(2024, 1024)
	var fm := ShaderMaterial.new()
	fm.shader = load("res://shaders/felt.gdshader")
	felt_rect.material = fm
	felt_vp.add_child(felt_rect)
	felt_s = Sprite2D.new()
	felt_s.texture = felt_vp.get_texture()
	felt_s.scale = Vector2(0.5, 0.5)
	add_child(felt_s)
	# animação por cima do pano (mesas especiais): fica embaixo das bolas e das tabelas
	felt_fx = Node2D.new()
	add_child(felt_fx)
	felt_fx.draw.connect(_draw_felt_fx)
	# luzes das mesas/bordas especiais: só na madeira (fora do pano), embaixo das caçapas e marcações
	edge_node = Node2D.new()
	add_child(edge_node)
	edge_node.draw.connect(_draw_edge_fx)
	_edge_real = edge_node
	var em := ShaderMaterial.new()
	em.shader = load("res://shaders/edge_fx.gdshader")
	edge_node.material = em
	# tabelas, caçapas, enfeites e marcações: também desenhados uma vez numa textura (2x)
	rails_vp = SubViewport.new()
	rails_vp.size = Vector2i(RAILS_TEX.x * 2, RAILS_TEX.y * 2)
	rails_vp.disable_3d = true
	rails_vp.transparent_bg = true
	rails_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(rails_vp)
	var rn := Node2D.new()
	rn.position = Vector2(RAILS_TEX.x, RAILS_TEX.y)
	rn.scale = Vector2(2, 2)
	rails_vp.add_child(rn)
	rails = rn
	rails.draw.connect(_draw_rails)
	rails_s = Sprite2D.new()
	rails_s.texture = rails_vp.get_texture()
	rails_s.scale = Vector2(0.5, 0.5)
	add_child(rails_s)
	ball_layer = Node2D.new()
	add_child(ball_layer)
	overlay = Node2D.new()
	add_child(overlay)
	overlay.draw.connect(_draw_overlay)
	cue_layer = Node2D.new()
	add_child(cue_layer)
	var cshader: Shader = load("res://shaders/cue.gdshader")
	cue_sh = Sprite2D.new()
	cue_s = Sprite2D.new()
	for sp in [cue_sh, cue_s]:
		sp.texture = white_tex
		sp.centered = false
		sp.offset = Vector2(0, -32)
		sp.scale = Vector2(560.0 / 64.0, 17.0 / 64.0)
		sp.visible = false
		var cm := ShaderMaterial.new()
		cm.shader = cshader
		sp.material = cm
		cue_layer.add_child(sp)
	(cue_sh.material as ShaderMaterial).set_shader_parameter("shadow", 1.0)
	cue_fx_n = Node2D.new()
	cue_fx_a = Node2D.new()
	var fxm := CanvasItemMaterial.new()
	fxm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	cue_fx_a.material = fxm
	cue_layer.add_child(cue_fx_n)
	cue_layer.add_child(cue_fx_a)
	cue_fx_n.draw.connect(_draw_cue_fx.bind(false))
	cue_fx_a.draw.connect(_draw_cue_fx.bind(true))
	apply_felt()
	var cl := CanvasLayer.new()
	cl.layer = 5
	add_child(cl)
	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(hud)
	hud.draw.connect(_draw_hud)
	ui = UIScript.new()
	ui.game = self
	add_child(ui)
	ui.build()
	chat = load("res://chat.gd").new()
	add_child(chat)
	chat.setup(self)
	replay = load("res://replay.gd").new()
	add_child(replay)
	replay.setup(self)
	tutorial = load("res://tutorial.gd").new()
	add_child(tutorial)
	tutorial.setup(self)
	trade = load("res://trade.gd").new()
	add_child(trade)
	trade.setup(self)
	news = load("res://news.gd").new()
	add_child(news)
	news.setup(self)
	safety = load("res://safety.gd").new()
	add_child(safety)
	safety.setup(self)
	gift = load("res://gift.gd").new()
	add_child(gift)
	gift.setup(self)
	rack()
	attract_kick()
	var args := OS.get_cmdline_user_args()
	if bot:
		start_game(Mode.AI, 2 if (args.has("--hard") or args.has("--duel")) else 1)
		ai = [true, true]
		ui.show_screen("")
	elif args.has("--worldtest"):
		net_auto = true
		net_game = "truco" if args.has("--truco") else "sinuca"
		net_team = args.has("--team")
		if args.has("--b"):
			save.name = "Amigo"
			save.pcode = "BBBBBB"
			save.name = "Pedro"
			save.cue = "dragao"
		else:
			save.pcode = "AAAAAA"
		for a2 in args:
			if a2.begins_with("--code="):
				save.pcode = a2.substr(7)
				save.name = "J" + a2.substr(7, 1)
			if a2.begins_with("--stake="):
				save["bet_on"] = int(a2.substr(8))
			if a2.begins_with("--coins="):
				save.coins = int(a2.substr(8))
			if a2.begins_with("--myfelt="):
				save.felt = a2.substr(9)
		ui.show_screen("")
		if args.has("--tourcreate"):
			net.connect_server()
			get_tree().create_timer(2.0).timeout.connect(func(): net.world_send({"t": "tcreate", "game": net_game, "stake": int(save.get("bet_on", 0))}))
			get_tree().create_timer(10.0).timeout.connect(func(): net.world_send({"t": "lstart"}))
		elif args.has("--lobbycreate"):
			net.connect_server()
			get_tree().create_timer(2.0).timeout.connect(func(): net.world_send({"t": "lcreate", "game": net_game, "four": net_team}))
			if not args.has("--nostart"):
				get_tree().create_timer(9.0).timeout.connect(func(): net.world_send({"t": "lstart"}))
		elif not args.has("--autolobby") or not args.has("--idle"):
			net.world_search(net_game)
		if args.has("--idle"):
			net.connect_server()
		for a3 in args:
			if a3.begins_with("--lobbyinvite="):
				var lt := a3.substr(14)
				for lt1 in lt.split(","):
					var lt2: String = lt1
					get_tree().create_timer(3.0 + 0.5 * lt.split(",").find(lt1)).timeout.connect(func(): game_invite_lobby(lt2))
	elif args.has("--tnethost") or args.has("--tnetjoin"):
		net_game = "truco"
		net_auto = true
		if args.has("--tnetjoin"):
			save.name = "Amigo"
			net.start_join("127.0.0.1")
		else:
			net.start_host()
		ui.show_screen("")
	elif args.has("--netsearch"):
		net_auto = true
		if args.has("--b"):
			save.cue = "dragao"
			save.name = "Amigo"
		net.start_search()
		ui.show_screen("")
	elif args.has("--nethost") or args.has("--netjoin"):
		net_auto = true
		if args.has("--nethost"):
			print("NET host start ", net.start_host())
		else:
			save.cue = "dragao"
			save.name = "Amigo"
			save.felt = "neon"
			print("NET join start ", net.start_join("127.0.0.1"))
		ui.show_screen("")
	elif args.has("--pockettest"):
		start_game(Mode.TRAIN, 1)
		ui.show_screen("")
		pocket_test()
		get_tree().quit()
	elif args.has("--aimtest"):
		start_game(Mode.TRAIN, 1)
		ui.show_screen("")
		var miss := 0
		var tot := 0
		var ex := []
		for spd in [400.0, 1000.0, 1750.0, 2050.0]:
			for k in 60:
				var o := -25.8 + k * (51.6 / 59.0)
				for dy in [0.0, 0.37, 0.71]:
					for bb in balls:
						bb.on = false
					var cb := get_ball(0)
					var ob := get_ball(1)
					cb.on = true
					ob.on = true
					cb.pos = Vector2(-300, dy)
					ob.pos = Vector2(100, o + dy)
					cb.vel = Vector2.ZERO
					ob.vel = Vector2.ZERO
					aim_angle = randf_range(-0.0, 0.0)
					var h := ray_hit(cb.pos, Vector2.from_angle(aim_angle))
					cb.vel = Vector2.from_angle(aim_angle) * spd
					cb.top = 0.0
					cb.side = 1.3 if args.has("--side") else 0.0
					first_hit = -1
					st = St.ROLL
					var steps := 0
					while steps < 400 and cb.on and cb.pos.x < 140.0:
						for b2 in balls:
							if b2.on:
								b2["pp"] = b2.pos
						move_balls()
						steps += 1
						if first_hit != -1:
							break
					st = St.AIM
					if h.ball != null:
						tot += 1
						if first_hit != 1:
							miss += 1
							ex.append([spd, snappedf(o, 0.01)])
		print("AIMTEST previstos=", tot, " erros=", miss, " exemplos=", ex.slice(0, 12))
		get_tree().quit()
	elif args.has("--trucotest"):
		var stats := {"games": 0, "hands": 0, "w0": 0, "w1": 0, "truco": 0, "ferro": 0, "onze": 0, "bad": 0}
		for nn in [2, 4]:
			for g in (int(OS.get_environment("TG")) if OS.get_environment("TG") != "" else 60):
				var tr: Control = load("res://truco.gd").new()
				printerr("game ", nn, " ", g)
				tr.setup(self, nn, true)
				var hands_seen := 0
				var qprev := 0
				var guard := 0
				while tr.phase != "over" and guard < 2000:
					var before: Array = tr.score.duplicate()
					var q0: int = tr.queue.size()
					if q0 == 0:
						break
					var f: Callable = tr.queue.pop_front()
					if OS.get_environment("TV") != "":
						printerr("  call ", f.get_method(), " phase=", tr.phase, " turn=", tr.turn, " score=", tr.score, " res=", tr.results)
					f.call()
					if tr.phase == "respond":
						stats.truco += 1
					if tr.ferro and tr.results.is_empty() and tr.plays.is_empty():
						stats.ferro += 1
					if tr.onze != -1 and tr.results.is_empty() and tr.plays.is_empty():
						stats.onze += 1
					var qsum: int = tr.quedas[0] + tr.quedas[1]
					if qsum == qprev and (tr.score[0] < before[0] or tr.score[1] < before[1]) and not (tr.score == [0, 0] and tr.phase != "over"):
						stats.bad += 1
					if tr.score[0] > 12 or tr.score[1] > 12:
						stats.bad += 1
					qprev = qsum
					guard += 1
				stats.games += 1
				if tr.phase != "over":
					stats.bad += 1
				elif tr.quedas[tr.winner] != 2 or tr.quedas[1 - tr.winner] > 1:
					stats.bad += 1
				elif tr.winner == 0:
					stats.w0 += 1
				else:
					stats.w1 += 1
				tr.free()
		var tc: Control = load("res://truco.gd").new()
		tc.sim = true
		tc.n = 2
		tc.vira = {"r": 3, "s": 0}
		var errs := []
		# vira 7 -> manilha Q ; zap (Q paus) > Q copas > Q espadas > Q ouros > 3 > 2 > A > K > J > 7...
		var ordem := [{"r": 4, "s": 3}, {"r": 4, "s": 2}, {"r": 4, "s": 1}, {"r": 4, "s": 0}, {"r": 9, "s": 0}, {"r": 8, "s": 1}, {"r": 7, "s": 2}, {"r": 6, "s": 3}, {"r": 5, "s": 0}, {"r": 3, "s": 1}, {"r": 0, "s": 2}]
		for i in ordem.size() - 1:
			if tc.power(ordem[i]) <= tc.power(ordem[i + 1]):
				errs.append("ordem %d" % i)
		var casos := [[[0, 0], 0], [[0, 1], -2], [[0, 1, 1], 1], [[0, 1, -1], 0], [[-1, 1], 1], [[-1, -1], -2], [[-1, -1, 0], 0], [[-1, -1, -1], -1], [[1, -1], 1], [[0, -1], 0]]
		for cs in casos:
			tc.results = cs[0]
			if tc.hand_winner() != cs[1]:
				errs.append("vazas %s deu %d" % [str(cs[0]), tc.hand_winner()])
		tc.free()
		print("TRUCORULES erros=", errs)
		print("TRUCOTEST ", stats)
		get_tree().quit()
	elif args.has("--breaktest"):
		start_game(Mode.TRAIN, 1)
		ui.show_screen("")
		var cnt := [0, 0, 0, 0, 0, 0]
		var tot := 0
		var N := 60
		for k in N:
			rack()
			var cue := get_ball(0)
			cue.pos = Vector2(-250, 0)
			pocketed = []
			cue.vel = Vector2.from_angle(randf_range(-0.004, 0.004) if args.has("--jit") else 0.0) * MAXV
			st = St.ROLL
			var steps := 0
			while st == St.ROLL and steps < 40000:
				phys_step()
				steps += 1
			for bb in balls:
				if not bb.on and bb.n != 0:
					tot += 1
					var bi := 0
					for q in POCK.size():
						if bb.dpos.distance_to(POCK[q]) < bb.dpos.distance_to(POCK[bi]):
							bi = q
					cnt[bi] += 1
		print("BREAK N=", N, " bolas/quebra=", float(tot) / N, " por caçapa [TL,TR,BL,BR,TM,BM]=", cnt)
		get_tree().quit()
	elif args.has("--timeouttest"):
		start_game(Mode.TWO, 1)
		ui.show_screen("")
		turn_left = 0.005
		for i in 10:
			phys_step()
		print("TIMEOUTTEST turn=", turn, " hand=", ball_in_hand, " msg=", msg)
		get_tree().quit()
	elif args.has("--ruletest"):
		start_game(Mode.TWO, 1)
		ui.show_screen("")
		groups = [0, 1]
		break_shot = false
		first_hit = 9
		shot_by = 0
		rem_before = 7
		pocketed = []
		resolve_shot()
		var gone := []
		for b in balls:
			if not b.on:
				gone.append(b.n)
		print("RULETEST turn=", turn, " hand=", ball_in_hand, " fora=", gone, " msg=", msg)
		get_tree().quit()
	elif args.has("--rulecmp"):
		# mesmas jogadas resolvidas contra a IA, online 1x1 e online 2x2: o resultado tem que ser igual
		var cases := [
			{"nome": "matou a sua bola", "g": [0, 1], "bs": false, "fh": 3, "rb": 7, "pk": [3], "cp": false},
			{"nome": "errou tudo", "g": [0, 1], "bs": false, "fh": -1, "rb": 7, "pk": [], "cp": false},
			{"nome": "branca caiu", "g": [0, 1], "bs": false, "fh": 3, "rb": 7, "pk": [], "cp": true},
			{"nome": "bateu na do adversário", "g": [0, 1], "bs": false, "fh": 9, "rb": 7, "pk": [], "cp": false},
			{"nome": "8 antes da hora", "g": [0, 1], "bs": false, "fh": 8, "rb": 7, "pk": [8], "cp": false},
			{"nome": "8 certa no fim", "g": [0, 1], "bs": false, "fh": 8, "rb": 0, "pk": [8], "cp": false},
			{"nome": "8 certa mas branca caiu", "g": [0, 1], "bs": false, "fh": 8, "rb": 0, "pk": [8], "cp": true},
			{"nome": "8 na saída", "g": [-1, -1], "bs": true, "fh": 1, "rb": 99, "pk": [8], "cp": false},
			{"nome": "mesa aberta matou lisa", "g": [-1, -1], "bs": false, "fh": 2, "rb": 99, "pk": [2], "cp": false},
			{"nome": "mesa aberta bateu na 8", "g": [-1, -1], "bs": false, "fh": 8, "rb": 99, "pk": [], "cp": false},
			{"nome": "errou sem falta", "g": [0, 1], "bs": false, "fh": 3, "rb": 7, "pk": [], "cp": false},
		]
		var bad := 0
		for cs in cases:
			var outs := []
			for md in ["ia", "on1", "on2"]:
				start_game(Mode.AI if md == "ia" else Mode.ONLINE, 2 if md == "on2" else 1)
				net4 = md == "on2"
				bot_seats = []
				tm_member = [0, 0]
				last_team = 0
				ui.show_screen("")
				turn = 0
				groups = (cs.g as Array).duplicate()
				break_shot = bool(cs.bs)
				first_hit = int(cs.fh)
				shot_by = 0
				rem_before = int(cs.rb)
				pocketed = (cs.pk as Array).duplicate()
				cue_pocketed = bool(cs.cp)
				for n2 in pocketed:
					get_ball(int(n2)).on = false
				if cue_pocketed:
					get_ball(0).on = false
				st = St.ROLL
				_resolve_core()
				var gone := []
				for b in balls:
					if not b.on and b.n != 0:
						gone.append(b.n)
				outs.append("vez=%d mão=%s grupos=%s fim=%s vencedor=%d fora=%s" % [turn, ball_in_hand, groups, st == St.OVER, winner if st == St.OVER else -1, gone])
			var same: bool = outs[0] == outs[1] and outs[1] == outs[2]
			if not same:
				bad += 1
			print("RULECMP %-26s %s  %s" % [cs.nome, "IGUAL" if same else "DIFERENTE", outs[0] if same else str(outs)])
		print("RULECMP diferentes=", bad)
		get_tree().quit()
	elif args.has("--cuttest"):
		ccd_on = not args.has("--noccd")
		var miss := 0
		var total := 0
		for off in [0.5, 0.8, 0.9, 0.95, 0.98]:
			for pw in [0.6, 1.0]:
				start_game(Mode.TRAIN, 1)
				ui.show_screen("")
				for b in balls:
					if b.n != 0 and b.n != 1:
						b.on = false
				get_ball(0).pos = Vector2(-300, 0)
				get_ball(1).pos = Vector2(0, 0)
				var yo: float = 2.0 * R * off
				aim_angle = (Vector2(0, -yo) - Vector2(-300, 0) + Vector2(0, 0)).angle() * 0.0
				# mira para a bola alvo deslocada: ponto de contato fantasma
				var ghost := Vector2(0, 0) + Vector2(0, -1) * 0.0
				aim_angle = atan2(yo * 0.0 - 0.0, 1.0)
				# aponta para o ponto (0, yo) em relacao ao centro: o centro da branca passa a yo do centro da alvo
				aim_angle = (Vector2(0, yo) - Vector2(-300, 0)).angle()
				shoot(pw)
				var hit := false
				var guard := 0
				while st == St.STRIKE or st == St.ROLL:
					phys_step()
					if first_hit == 1:
						hit = true
						break
					guard += 1
					if guard > 240 * 6:
						break
				total += 1
				if not hit:
					miss += 1
				print("CUT off=", off, " pw=", pw, " hit=", hit)
		print("CUTTEST misses=", miss, "/", total)
		get_tree().quit()
	elif args.has("--spintest"):
		for sp_try in [Vector2(0, 0), Vector2(0, -1), Vector2(0, 1)]:
			start_game(Mode.TRAIN, 1)
			ui.show_screen("")
			for b in balls:
				if b.n != 0 and b.n != 1:
					b.on = false
			get_ball(0).pos = Vector2(-200, 0)
			get_ball(1).pos = Vector2(0, 0)
			aim_angle = 0.0
			spin = sp_try
			save.cue = "galaxia_taco"
			shoot(0.6)
			var n_after := -1
			while st == St.STRIKE or st == St.ROLL:
				phys_step()
				if first_hit != -1 and n_after < 0:
					n_after = 6
				if n_after > 0:
					n_after -= 1
				if n_after == 0:
					break
			print("SPIN ", sp_try, " cue vel after hit=", get_ball(0).vel, " obj vel=", get_ball(1).vel)
		for sp_try in [Vector2(0, 0), Vector2(1, 0), Vector2(-1, 0)]:
			start_game(Mode.TRAIN, 1)
			ui.show_screen("")
			for b in balls:
				if b.n != 0:
					b.on = false
			get_ball(0).pos = Vector2(-100, 100)
			aim_angle = -0.6
			spin = sp_try
			save.cue = "galaxia_taco"
			shoot(0.6)
			var seen := false
			var cnt := 0
			while st == St.STRIKE or st == St.ROLL:
				phys_step()
				var cv: Vector2 = get_ball(0).vel
				if st == St.ROLL and not seen and cv.y > 0.0:
					seen = true
				if seen:
					cnt += 1
					if cnt == 3:
						break
			print("RAIL ", sp_try, " cue vel after rail=", get_ball(0).vel)
		get_tree().quit()
	elif args.has("--demo"):
		start_game(Mode.TWO, 1)
		ui.show_screen("")
		for a in args:
			if a.begins_with("--felt="):
				save.felt = a.substr(7)
				apply_felt()
			if a.begins_with("--cue="):
				save.cue = a.substr(6)
			if a.begins_with("--aim="):
				aim_angle = float(a.substr(6))
			if a.begins_with("--spin="):
				var pr := a.substr(7).split(",")
				spin = Vector2(float(pr[0]), float(pr[1]))
		aim_angle = 0.25
		power = 0.3
		for a in args:
			if a.begins_with("--aim="):
				aim_angle = float(a.substr(6))
		if args.has("--backtest"):
			get_tree().create_timer(0.5).timeout.connect(func(): on_back())
		if args.has("--groups"):
			groups = [0, 1]
			turn = 0
			begin_turn()
		if args.has("--fire"):
			aim_angle = 0.0
			shoot(0.8)
	else:
		ui.show_screen("main")
		var has_screen := false
		for a in args:
			if a.begins_with("--screen="):
				has_screen = true
		if not has_screen and not args.has("--nosplash"):
			var sp: CanvasLayer = load("res://splash.gd").new()
			add_child(sp)
			sp.start(self)
			splash_node = sp
		# folha de figuras dos efeitos de vitória: feita agora, atrás da tela de carregamento
		load("res://wfx_sprites.gd").bake(self)
		get_tree().create_timer(4.6).timeout.connect(_daily_after_splash)
		if not has_screen and FileAccess.file_exists(MATCH_FILE):
			get_tree().create_timer(4.4 if not args.has("--nosplash") else 0.3).timeout.connect(_offer_resume)
		for a in args:
			if a.begins_with("--screen="):
				ui.show_screen(a.substr(9))
			if a.begins_with("--truco="):
				ui.open_truco(int(a.substr(8)))
			if a == "--showtest":
				ui.open_truco(2)
				var ts: Control = ui.truco_node
				get_tree().create_timer(0.3).timeout.connect(func():
					ts.plays = [{"seat": 0, "c": {"r": 9, "s": 2}, "hid": false, "show": true}, {"seat": 1, "c": {"r": 5, "s": 0}, "hid": false, "show": true}]
					ts.phase = "resolve"
					ts._resolve_round())
			if a == "--teamui":
				net_team = true
			if a == "--trucoui":
				net_game = "truco"
			if a == "--backtest":
				get_tree().create_timer(0.5).timeout.connect(func(): on_back())
			if a == "--savetest":
				start_game(Mode.AI, 1)
				ui.show_screen("")
				get_ball(3).on = false
				get_ball(0).pos = Vector2(-100, 50)
				groups = [0, 1]
				break_shot = false
				save_match()
				print("SAVED ", FileAccess.file_exists(MATCH_FILE))
				get_tree().quit()
			if a == "--ferrotest":
				ui.open_truco(2)
				var tf: Control = ui.truco_node
				tf.score = [11, 11]
				tf.dealer = 0
				tf.new_hand()
			if a == "--facetest":
				ui.open_truco(2)
				var tn2: Control = ui.truco_node
				tn2.hands[0] = [{"r": 5, "s": 2}, {"r": 4, "s": 3}, {"r": 6, "s": 0}]
				tn2.vira = {"r": 3, "s": 1}
			if a.begins_with("--trucomodal="):
				ui.open_truco(4)
				var tn: Control = ui.truco_node
				var kind := a.substr(13)
				get_tree().create_timer(0.3).timeout.connect(func():
					tn.phase = "respond"
					tn.asker = 1
					tn.pending = 3
					if kind == "onze":
						tn._show_onze()
					elif kind == "over":
						tn.winner = 0
						tn.score = [12, 7]
						tn._show_over()
					else:
						tn._show_respond())
			if a.begins_with("--as="):
				save.pcode = a.substr(5)
				save.name = "Italo"
			if a.begins_with("--freq="):
				var tgt := a.substr(7)
				get_tree().create_timer(3.0).timeout.connect(func(): ui._friend_request(tgt, ""))
			if a == "--autoaccept":
				get_tree().create_timer(6.0).timeout.connect(func():
					for q in save.f_in.duplicate():
						ui._friend_accept(str(q.code), str(q.name)))
			if a == "--dumpfriends":
				get_tree().create_timer(10.0).timeout.connect(func():
					print("FRIENDS ", save.pcode, " friends=", save.friends, " in=", save.f_in, " out=", save.f_out)
					get_tree().quit())
			if a == "--clearfriends":
				save.friends = []
				save.f_in = []
				save.f_out = []
				save.f_dec = []
			if a.begins_with("--searchtest="):
				var qq := a.substr(13)
				get_tree().create_timer(2.5).timeout.connect(func():
					ui.friend_edit.text = qq
					ui._friend_search())
			if a == "--fakefriends":
				save.friends = [{"code": "BBBBBB", "name": "Pedro"}, {"code": "CCCCCC", "name": "Lucas"}, {"code": "DDDDDD", "name": "Ana"}, {"code": "EEEEEE", "name": "Bruna"}, {"code": "FFFFFF", "name": "Carlos"}, {"code": "GGGGGG", "name": "Duda"}, {"code": "HHHHHH", "name": "Rafa"}, {"code": "JJJJJJ", "name": "Tio Zé"}]
			if a.begins_with("--overtest="):
				var pr := a.substr(11).split(",")
				mode = Mode.ONLINE
				net4 = true
				net_seat = int(pr[0])
				winner = int(pr[1])
				ui.show_over()
				print("OVERTEST seat=", net_seat, " time_vencedor=", winner, " -> ", ui.over_title.text)
				get_tree().quit()
			if a == "--scrolltest" or a == "--taptest":
				var steps := 12 if a == "--scrolltest" else 0
				get_tree().create_timer(1.5).timeout.connect(func():
					var p0 := Vector2(1348, 520)
					var ev := InputEventScreenTouch.new()
					ev.index = 0
					ev.position = p0
					ev.pressed = true
					Input.parse_input_event(ev)
					for k in steps:
						await get_tree().process_frame
						var dr := InputEventScreenDrag.new()
						dr.index = 0
						dr.relative = Vector2(0, -15)
						dr.position = p0 + Vector2(0, -15 * (k + 1))
						Input.parse_input_event(dr)
					await get_tree().process_frame
					var up := InputEventScreenTouch.new()
					up.index = 0
					up.position = p0 + Vector2(0, -15 * steps)
					up.pressed = false
					Input.parse_input_event(up)
					await get_tree().create_timer(0.5).timeout
					print("SCROLLTEST rolou=", ui.friends_scroll.scroll_vertical, " modal=", ui.has_modal(), " amigos=", save.friends.size())
					get_tree().quit())
			if a == "--updtest":
				get_tree().create_timer(0.5).timeout.connect(func():
					ui.show_update(99, "http://127.0.0.1:18080/raw", "teste")
					ui._update_download("http://127.0.0.1:18080/raw"))
				get_tree().create_timer(60.0).timeout.connect(func(): get_tree().quit())
			if a.begins_with("--pmopen="):
				var pc := a.substr(9)
				get_tree().create_timer(4.0).timeout.connect(func():
					ui.open_pm(pc, "Pedro")
					ui._pm_send("Bora! Cria o lobby que eu entro"))
			if a.begins_with("--deck="):
				save.deck = a.substr(7)
			if a == "--lobbyask":
				get_tree().create_timer(0.3).timeout.connect(func(): ui.lobby_create_ask(""))
			if a.begins_with("--rewardtest="):
				var rk := a.substr(13)
				get_tree().create_timer(0.3).timeout.connect(func():
					if rk == "roleta":
						ui.show_reward("Prêmio da Roleta", "+250 MOEDAS", {"coins": 250})
					else:
						var lvx := int(rk)
						ui.show_reward("Passe de Nível  •  Nível %d" % lvx, str(pass_reward(lvx).txt).to_upper(), pass_reward(lvx)))
			if a.begins_with("--fakewins="):
				save.wins = int(a.substr(11))
				save.grana = 25
				ui.refresh_top()
			if a.begins_with("--tab="):
				ui._shop_tab(a.substr(6))
			if a.begins_with("--scroll="):
				var sv := int(a.substr(9))
				get_tree().create_timer(0.4).timeout.connect(func(): ui.shop_scroll.scroll_horizontal = sv)


# ---------------------------------------------------------------- save
func load_save() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://save.cfg") == OK and cf.has_section("s"):
		# carrega TODAS as chaves salvas (antes só as que já existiam no padrão, e as novas
		# como prêmio diário, conquistas, missões e liga se perdiam toda vez que abria o jogo)
		for k in cf.get_section_keys("s"):
			save[k] = cf.get_value("s", k, save.get(k))
	_off_keys()


# opções que começam DESLIGADAS (o botão dos Ajustes considera "ligado" quando a chave não existe)
func _off_keys() -> void:
	for k in ["gfx_lite", "show_fps"]:
		if not save.has(k):
			save[k] = false
	# presente: Taco do Pedro para todo mundo
	# antes taco e mesa Galáxia tinham o mesmo código: quem tinha um fica com os dois
	if save.owned.has("galaxia") and not save.owned.has("galaxia_taco"):
		save.owned.append("galaxia_taco")
	if str(save.cue) == "galaxia":
		save.cue = "galaxia_taco"
	# o passe dava tacos que também estavam na loja: agora os níveis 80 e 90 têm tacos só do passe;
	# quem já tinha pegado esses níveis ganha o taco novo também
	for pr in [[80, "gelo_eterno"], [90, "nebulosa"]]:
		if (save.get("pass_got", []) as Array).has(pr[0]) and not save.owned.has(pr[1]):
			save.owned.append(pr[1])


func write_save() -> void:
	if bot:
		return
	if net != null:
		net.send_coins()
		net.csave_dirty = true
	var cf := ConfigFile.new()
	for k in save.keys():
		cf.set_value("s", k, save[k])
	cf.save("user://save.cfg")


func felt_def() -> Dictionary:
	if not pv_felt.is_empty():
		return pv_felt
	var fid: String = felt_override if felt_override != "" else str(save.felt)
	fid = fid.get_slice("~", 0)
	for f in FELTS:
		if f.id == fid:
			return f
	return FELTS[0]


# borda: a escolhida pelo jogador (ou pelo dono da mesa no online); "rb_padrao" = a da própria mesa
func rail_def() -> Dictionary:
	if not pv_rail.is_empty():
		return pv_rail
	var rid: String = str(save.get("rail", "rb_padrao"))
	if felt_override != "":
		rid = felt_override.get_slice("~", 1) if felt_override.contains("~") else "rb_padrao"
	if rid == "" or rid == "rb_padrao":
		rid = str(felt_def().get("rail", ""))
	return rail_for(rid)


func rail_for(rid: String) -> Dictionary:
	for r in RAILS:
		if str(r.id) == rid and r.has("c1"):
			return r
	return {"id": "", "c1": Color(0.45, 0.25, 0.1), "c2": Color(0.2, 0.1, 0.04), "trim": Color(0.86, 0.68, 0.32), "mat": 0}


# mesa + borda num texto só ("mesa~borda"): vai para o servidor e para quem joga na minha mesa
func my_felt_tag() -> String:
	var r := str(save.get("rail", "rb_padrao"))
	return str(save.felt) if r == "rb_padrao" or r == "" else str(save.felt) + "~" + r


func cue_def() -> Dictionary:
	return cue_by_id(str(save.cue))


func shooter() -> int:
	if net4:
		return turn + 2 * int(tm_member[turn])
	return turn


func cur_ai() -> bool:
	if net4:
		return net.is_host and bot_seats.has(shooter())
	return bool(ai[turn])


# ---------------------------------------------------------------- moedas no servidor
# Toda mudança de moedas/grana passa por aqui: muda na hora no celular e entra numa fila que vai
# para o servidor conferir. O saldo que o servidor devolve é o que vale (editar o save não adianta).
func eco(dc: int, dg: int, why: String, extra: Dictionary = {}) -> void:
	if bot or (dc == 0 and dg == 0):
		return
	var q: Array = save.get("eco_q", [])
	var sq := int(save.get("eco_seq", 0)) + 1
	save["eco_seq"] = sq
	var tx := {"s": sq, "c": dc, "g": dg, "w": why}
	tx.merge(extra)
	q.append(tx)
	save["eco_q"] = q
	if net != null:
		net.eco_dirty = true


# resposta do servidor: tira da fila o que ele já conferiu e usa o saldo dele
func eco_result(m: Dictionary) -> void:
	if bool(m.get("denied", false)):
		return
	var seq := int(m.get("seq", 0))
	var q: Array = save.get("eco_q", [])
	var rest: Array = []
	var pc := 0
	var pg := 0
	for tx in q:
		if int(tx.s) > seq:
			rest.append(tx)
			pc += int(tx.c)
			pg += int(tx.g)
	save["eco_q"] = rest
	if seq > int(save.get("eco_seq", 0)):
		save["eco_seq"] = seq
	save["eco_ok"] = true
	save["eco_srv_c"] = int(m.get("coins", 0))
	save["eco_srv_g"] = int(m.get("grana", 0))
	var nc := int(m.get("coins", 0)) + pc
	var ng := int(m.get("grana", 0)) + pg
	var changed: bool = nc != int(save.coins) or ng != int(save.get("grana", 0))
	save.coins = nc
	save["grana"] = ng
	var cf := ConfigFile.new()
	for k in save.keys():
		cf.set_value("s", k, save[k])
	cf.save("user://save.cfg")
	if changed and ui != null:
		ui.refresh_top()
	if (m.get("rej", []) as Array).size() > 0 and ui != null:
		ui.say("O servidor corrigiu seu saldo de moedas.")


# segredo deste aparelho (protege o backup na nuvem: só quem tem o token grava por cima)
func my_tok() -> String:
	var t := str(save.get("tok", ""))
	if t.length() < 24:
		var abc := "abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789"
		var crypto := Crypto.new()
		var rb := crypto.generate_random_bytes(32)
		t = ""
		for i in 32:
			t += abc[rb[i] % abc.length()]
		save["tok"] = t
		write_save()
	return t


# JSON devolve números como decimais: volta para inteiro o que era inteiro
func _jfix(v):
	if v is float and is_equal_approx(v, round(v)) and absf(v) < 1e15:
		return int(round(v))
	if v is Array:
		var a: Array = []
		for x in v:
			a.append(_jfix(x))
		return a
	if v is Dictionary:
		var d := {}
		for k in v:
			d[k] = _jfix(v[k])
		return d
	return v


# entrou na conta em outro celular: troca o save deste pelo da nuvem
func apply_recovered(code: String, tok: String, sv: Dictionary, eco_d = null) -> void:
	var keep := {}
	for k in ["sfx", "vib", "voice_hear", "voice_mic", "table_fx", "chats", "onb_done", "push_rem"]:
		if save.has(k):
			keep[k] = save[k]
	keep["gfx_lite"] = save.get("gfx_lite", false)
	keep["show_fps"] = save.get("show_fps", false)
	var ns: Dictionary = _jfix(sv)
	for k in ns:
		save[k] = ns[k]
	for k in keep:
		save[k] = keep[k]
	save["pcode"] = code
	save["tok"] = tok
	if eco_d is Dictionary and not eco_d.is_empty():
		save.coins = int(float(eco_d.get("coins", save.coins)))
		save["grana"] = int(float(eco_d.get("grana", save.get("grana", 0))))
		save["eco_seq"] = int(float(eco_d.get("seq", 0)))
		save["eco_srv_c"] = int(save.coins)
		save["eco_srv_g"] = int(save.grana)
		save["eco_q"] = []
		save["eco_ok"] = true
	else:
		save["eco_q"] = []
		save["eco_ok"] = false
	write_save()
	load_save()
	if net != null:
		net.reconnect()


func my_code() -> String:
	var c := str(save.get("pcode", ""))
	if c.length() < 6:
		var abc := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
		c = ""
		for i in 6:
			c += abc[randi() % abc.length()]
		save.pcode = c
		write_save()
	return c


func my_name() -> String:
	var n := str(save.get("name", "")).strip_edges().left(15)
	return n if n != "" else "Jogador"


func cue_by_id(id: String) -> Dictionary:
	for c in CUES:
		if c.id == id:
			return c
	for c in MONTHLY:
		if c.id == id:
			return c
	for c in ELITE:
		if c.id == id:
			return c
	return CUES[0]


# taco de quem está jogando agora (cada um usa o seu)
# replay: o taco que aparece é o de quem tacou naquela hora
var rp_cue_id := ""
var rp_pull := 0.0
var rp_cue_vis := false


func turn_cue_def() -> Dictionary:
	if st == St.REPLAY and rp_cue_id != "":
		return cue_by_id(rp_cue_id)
	var cs := shooter()
	if (mode == Mode.AI or mode == Mode.ONLINE) and cs < cue_ids.size() and str(cue_ids[cs]) != "":
		return cue_by_id(str(cue_ids[cs]))
	return cue_def()


func random_ai_cue() -> String:
	var pool: Array = []
	for c in CUES + MONTHLY:
		pool.append(c.id)
	return pool[randi() % pool.size()]


# ---------------------------------------------------------------- economia: nível, passe, roleta, grana
func xp() -> int:
	var tw := int(save.get("truco_wins", 0))
	var tl := int(save.get("truco_losses", 0))
	return int(save.wins) * 30 + int(save.losses) * 10 + int(save.played) * 5 + tw * 35 + tl * 15


# níveis 1 a 100: 100 XP cada (igual sempre foi, ninguém perde nível). Do 100 em diante fica mais difícil:
# 101-125 pedem 250 XP por nível, 126-150 pedem 350 e depois 400.
const XP_BASE_MAX := 9900


func xp_need(lv: int) -> int:
	if lv < 100:
		return 100
	if lv < 125:
		return 250
	if lv < 150:
		return 350
	return 400


# XP "normalizado": cada nível vale 100 unidades (barra de progresso e nível usam isso)
func xp_norm(x: int = -1) -> float:
	if x < 0:
		x = xp()
	if x <= XP_BASE_MAX:
		return float(x)
	var rest := x - XP_BASE_MAX
	var lv := 100
	var units := float(XP_BASE_MAX)
	while rest >= xp_need(lv) and lv < 5000:
		rest -= xp_need(lv)
		lv += 1
		units += 100.0
	return units + 100.0 * float(rest) / float(xp_need(lv))


func player_level() -> int:
	return 1 + int(xp_norm()) / 100


# XP que falta / tem no nível atual (para mostrar "120/250 XP")
func xp_in_level() -> Vector2i:
	var lv := player_level()
	var frac := fposmod(xp_norm(), 100.0) / 100.0
	return Vector2i(int(round(frac * xp_need(lv))), xp_need(lv))


const PASS_MAX := 150


func pass_reward(lv: int) -> Dictionary:
	if lv == 10:
		return {"grana": 10, "item": "campeao", "txt": "Mesa Campeão + 10 Grana"}
	if lv == 20:
		return {"grana": 15, "txt": "15 Grana"}
	if lv == 30:
		return {"grana": 20, "item": "lenda", "txt": "Taco Raio Dourado + 20 Grana"}
	if lv == 40:
		return {"grana": 20, "item": "esmeralda", "txt": "Mesa Esmeralda + 20 Grana"}
	if lv == 50:
		return {"grana": 25, "item": "cometa", "txt": "Taco Cometa + 25 Grana"}
	if lv == 60:
		return {"grana": 25, "item": "neon", "txt": "Mesa Neon Cyber + 25 Grana"}
	if lv == 70:
		return {"grana": 30, "item": "ametista", "txt": "Mesa Cristal Ametista + 30 Grana"}
	if lv == 80:
		return {"grana": 30, "item": "gelo_eterno", "txt": "Taco Gelo Eterno + 30 Grana"}
	if lv == 90:
		return {"grana": 35, "item": "nebulosa", "txt": "Taco Nebulosa + 35 Grana"}
	if lv == 100:
		return {"grana": 50, "item": "imperador", "txt": "Taco Imperador + 50 Grana"}
	if lv == 15:
		return {"grana": 5, "item": "rb_bronze", "txt": "Borda Bronze Antigo + 5 Grana"}
	if lv == 25:
		return {"grana": 20, "item": "safira", "txt": "Taco Safira + 20 Grana"}
	if lv == 35:
		return {"grana": 8, "item": "bordo_real", "txt": "Mesa Bordô Real + 8 Grana"}
	if lv == 45:
		return {"grana": 10, "item": "rb_esmeralda", "txt": "Borda Esmeralda e Ouro + 10 Grana"}
	if lv == 55:
		return {"grana": 12, "item": "fenix", "txt": "Taco Fênix + 12 Grana"}
	if lv == 65:
		return {"grana": 12, "item": "petroleo", "txt": "Mesa Azul Petróleo + 12 Grana"}
	if lv == 75:
		return {"grana": 20, "item": "rb_platina", "txt": "Borda Platina + 20 Grana"}
	if lv == 85:
		return {"grana": 15, "item": "obsidiana", "txt": "Taco Obsidiana + 15 Grana"}
	if lv == 95:
		return {"grana": 18, "item": "realeza", "txt": "Mesa Realeza Dourada + 18 Grana"}
	# ---- níveis 101 a 150 (passe estendido): tacos, mesas e bordas que só existem aqui
	if lv == 105:
		return {"grana": 20, "item": "galaxia_profunda", "txt": "Mesa Galáxia Profunda + 20 Grana"}
	if lv == 110:
		return {"grana": 30, "item": "tempestade", "txt": "Taco Tempestade + 30 Grana"}
	if lv == 115:
		return {"grana": 20, "item": "rb_obsidiana", "txt": "Borda Obsidiana + 20 Grana"}
	if lv == 120:
		return {"grana": 35, "item": "cristal_rubi", "txt": "Taco Cristal Rubi + 35 Grana"}
	if lv == 125:
		return {"grana": 25, "item": "rubi_imperial", "txt": "Mesa Rubi Imperial + 25 Grana"}
	if lv == 130:
		return {"grana": 40, "item": "circuito", "txt": "Taco Circuito Quântico + 40 Grana"}
	if lv == 135:
		return {"grana": 25, "item": "rb_neon_roxo", "txt": "Borda Neon Roxo + 25 Grana"}
	if lv == 140:
		return {"grana": 45, "item": "eclipse", "txt": "Taco Eclipse + 45 Grana"}
	if lv == 145:
		return {"grana": 30, "item": "ouro_negro", "txt": "Mesa Ouro Negro + 30 Grana"}
	if lv == 150:
		return {"grana": 100, "item": "supremo", "txt": "Taco SUPREMO + 100 Grana"}
	if lv > 100:
		if lv % 10 == 0:
			return {"grana": 20, "txt": "20 Grana"}
		if lv % 3 == 0:
			return {"spins": 2, "txt": "2 giros na Roleta"}
		var cn2: int = 400 + 20 * (lv - 100)
		return {"coins": cn2, "txt": "%d moedas" % cn2}
	if lv % 25 == 0:
		return {"grana": 20, "txt": "20 Grana"}
	if lv % 10 == 0:
		return {"grana": 12, "txt": "12 Grana"}
	if lv % 5 == 0:
		return {"grana": 5, "txt": "5 Grana"}
	if lv % 3 == 0:
		return {"spins": 1, "txt": "1 giro na Roleta"}
	var cn: int = 40 + 5 * mini(lv, 60)
	return {"coins": cn, "txt": "%d moedas" % cn}


func pass_claim(lv: int) -> bool:
	if lv > player_level() or save.pass_got.has(lv):
		return false
	var r := pass_reward(lv)
	save.coins += int(r.get("coins", 0))
	save.grana += int(r.get("grana", 0))
	eco(int(r.get("coins", 0)), int(r.get("grana", 0)), "pass")
	save.spins = int(save.get("spins", 0)) + int(r.get("spins", 0))
	if r.has("item"):
		if save.owned.has(r.item):
			save.grana += 15 # já tinha comprado: vira Grana extra
			eco(0, 15, "pass")
		else:
			save.owned.append(r.item)
	save.pass_got.append(lv)
	write_save()
	return true


func pass_pending() -> int:
	var c := 0
	for lv in range(2, mini(player_level(), PASS_MAX) + 1):
		if not save.pass_got.has(lv):
			c += 1
	return c


func today_str() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [d.year, d.month, d.day]


func can_spin() -> bool:
	return str(save.spin_day) != today_str() or int(save.get("spins", 0)) > 0


# fatias da roleta: [tipo, valor, peso]
const WHEEL := [["c", 50, 22], ["c", 100, 20], ["c", 150, 16], ["c", 250, 12], ["g", 2, 6], ["c", 400, 8], ["c", 75, 14], ["c", 1000, 2]]


func spin_pick() -> int:
	var tot := 0
	for w in WHEEL:
		tot += int(w[2])
	var r := randi() % tot
	for i in WHEEL.size():
		r -= int(WHEEL[i][2])
		if r < 0:
			return i
	return 0


func spin_award(i: int) -> String:
	var w: Array = WHEEL[i]
	if str(save.spin_day) != today_str():
		save.spin_day = today_str()
	else:
		save.spins = maxi(0, int(save.spins) - 1)
	if w[0] == "g":
		save.grana += int(w[1])
		eco(0, int(w[1]), "roleta")
		write_save()
		return "+%d Grana!" % int(w[1])
	save.coins += int(w[1])
	eco(int(w[1]), 0, "roleta")
	write_save()
	return "+%d moedas!" % int(w[1])


# Grana compra os itens caros por bem menos (mas Grana é rara)
func grana_price(it: Dictionary, promo: bool = false) -> int:
	var p: int = int(it.price)
	if promo:
		p = month_price(it)
	if p < 1000:
		return 0
	return int(ceil(float(p) / 150.0))


func event_active() -> bool:
	for ar in OS.get_cmdline_user_args():
		if ar == "--noevent":
			return false
	var td := today_str()
	return td >= str(EVENT.start) and td <= str(EVENT.end)


func event_days_left() -> int:
	var a := Time.get_unix_time_from_datetime_string(today_str() + "T00:00:00")
	var b := Time.get_unix_time_from_datetime_string(str(EVENT.end) + "T23:59:59")
	return maxi(1, int(ceil(float(b - a) / 86400.0)))


func event_items() -> Array:
	var out := []
	for id in EVENT.items:
		var it := item_def(str(id))
		if not it.is_empty():
			out.append(it)
	return out


# ---------------------------------------------------------------- itens repetidos
# save.owned continua sendo a lista do que a pessoa TEM (1 de cada); as cópias extras ficam em
# save.dup = {id: quantas a mais}. Ex.: owned tem "dragao" e dup.dragao = 1 -> inventário mostra 2x.
func item_count(id: String) -> int:
	if not save.owned.has(id):
		return 0
	return 1 + int((save.get("dup", {}) as Dictionary).get(id, 0))


# dá um item: se já tinha, vira repetido. Devolve true se era novo.
func add_item(id: String) -> bool:
	if not save.owned.has(id):
		save.owned.append(id)
		return true
	if not save.has("dup") or typeof(save.dup) != TYPE_DICTIONARY:
		save["dup"] = {}
	save.dup[id] = int(save.dup.get(id, 0)) + 1
	return false


# tira 1 cópia (troca). Se era a última, sai do inventário e, se estava em uso, volta para o padrão.
func remove_item(id: String) -> void:
	var d: Dictionary = save.get("dup", {})
	if int(d.get(id, 0)) > 0:
		d[id] = int(d[id]) - 1
		if int(d[id]) <= 0:
			d.erase(id)
		save["dup"] = d
		return
	save.owned.erase(id)
	if str(save.felt) == id:
		save.felt = "verde"
	if str(save.get("rail", "")) == id:
		save["rail"] = "rb_padrao"
	if str(save.cue) == id:
		save.cue = "classico"
	if "dk_" + str(save.get("deck", "")) == id:
		save.deck = "classico"
	if str(save.get("wfx", "")) == id:
		save["wfx"] = "wf_confete"


func dup_total() -> int:
	var n := 0
	for v in (save.get("dup", {}) as Dictionary).values():
		n += int(v)
	return n


var _idef := {}


# índice id -> item (antes juntava todas as listas e procurava um por um a cada chamada)
func item_def(id: String) -> Dictionary:
	var it: Dictionary = _idef.get(id, {})
	if not it.is_empty():
		return it
	for x in CUES + MONTHLY + ELITE + FELTS + RAILS + DECKS + WFX:
		_idef[str(x.id)] = x
	return _idef.get(id, {})


func event_item_grana(it: Dictionary) -> int:
	return int(ceil(float(int(it.price)) / 100.0))


func month_cue() -> Dictionary:
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("--month="):
			return MONTHLY[int(ar.substr(8)) % MONTHLY.size()]
	var d := Time.get_date_dict_from_system()
	return MONTHLY[(int(d.year) * 12 + int(d.month) - 1) % MONTHLY.size()]


func month_name() -> String:
	return MONTH_NAMES[int(Time.get_date_dict_from_system().month) - 1]


func month_days_left() -> int:
	var d := Time.get_date_dict_from_system()
	var y := int(d.year)
	var mo := int(d.month)
	var dim: int = [31, 29 if (y % 4 == 0 and (y % 100 != 0 or y % 400 == 0)) else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][mo - 1]
	return dim - int(d.day) + 1


func month_price(c: Dictionary) -> int:
	return int(round(float(c.price) * 0.7 / 50.0)) * 50


func apply_felt() -> void:
	var f := felt_def()
	var m: ShaderMaterial = felt_rect.material
	m.set_shader_parameter("c_light", f.light)
	m.set_shader_parameter("c_dark", f.dark)
	m.set_shader_parameter("pat", int(f.pat))
	m.set_shader_parameter("accent", f.get("accent", Color.WHITE))
	m.set_shader_parameter("accent2", f.get("accent2", Color.WHITE))
	felt_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	if wood_rect != null:
		wood_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var rd := rail_def()
		var wm: ShaderMaterial = wood_rect.material
		wm.set_shader_parameter("c1", rd.c1)
		wm.set_shader_parameter("c2", rd.c2)
		wm.set_shader_parameter("trim", rd.trim)
		wm.set_shader_parameter("mat", int(rd.mat))
	if rails != null:
		rails.queue_redraw()
		rails_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	if felt_fx != null:
		felt_fx.queue_redraw()


# ---------------------------------------------------------------- atlas dos números
func _make_atlas() -> void:
	atlas_vp = SubViewport.new()
	atlas_vp.size = Vector2i(512, 512)
	atlas_vp.transparent_bg = true
	atlas_vp.render_target_update_mode = SubViewport.UPDATE_ONCE  # números das bolas não mudam
	add_child(atlas_vp)
	atlas_ctrl = Control.new()
	atlas_ctrl.size = Vector2(512, 512)
	atlas_vp.add_child(atlas_ctrl)
	atlas_ctrl.draw.connect(_atlas_draw)


func _atlas_draw() -> void:
	for n in range(1, 16):
		var cell := Vector2((n % 4) * 128, int(n / 4) * 128)
		atlas_ctrl.draw_string(font, cell + Vector2(0, 90), str(n), HORIZONTAL_ALIGNMENT_CENTER, 128, 88, Color(0.05, 0.05, 0.05, 1))


# ---------------------------------------------------------------- áudio
func _wav(freq: float, dur: float, vol: float, slide: float, noise: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	for i in n:
		var env := pow(1.0 - float(i) / n, 2.0)
		var f := freq + slide * (float(i) / rate)
		ph += TAU * f / rate
		var v := sin(ph) * (1.0 - noise) + (randf() * 2.0 - 1.0) * noise
		data.encode_s16(i * 2, int(clampf(v * env * vol, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w


func _make_sounds() -> void:
	var groups_f := {
		"hit": ["s_hit1", "s_hit2", "s_hit3", "s_hit4", "s_hit5", "s_hit6", "s_hit7", "s_hit8"],
		"rail": ["s_rail1", "s_rail2", "s_rail3"],
		"pocket": ["s_pocket"],
		"shot": ["s_shot"],
		"click": ["s_click"],
	}
	for k in groups_f.keys():
		var arr: Array = []
		for f in groups_f[k]:
			arr.append(load("res://sounds/%s.wav" % f))
		snd[k] = arr
	snd["intro"] = load("res://sounds/intro.wav")
	snd["win"] = _wav(660.0, 0.5, 0.6, 500.0, 0.0)
	# sons de interface e de recompensa
	for nm in ["coin", "cash", "lose", "whoosh", "pop", "levelup", "tick", "card", "gift"]:
		snd[nm] = load("res://sounds/s_%s.wav" % nm)
	snd["victory"] = load("res://sounds/s_win.wav")
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	music_p = AudioStreamPlayer.new()
	var ms: AudioStream = load("res://sounds/menu_music.ogg")
	if "loop" in ms:
		ms.loop = true
	music_p.stream = ms
	music_p.volume_db = -60.0
	add_child(music_p)


const UI_SOUNDS := ["click", "coin", "cash", "lose", "whoosh", "pop", "levelup", "tick", "card", "gift", "victory", "win"]


var _snd_frame := -1
var _fps_avg := 60.0
var low_perf := false
# ---- medidor de desempenho de verdade, em cada celular (manda um resumo ao servidor no fim da partida)
var pf_frames := 0
var pf_time := 0.0
var pf_slow := 0     # quadros acima de 25 ms (abaixo de 40 FPS)
var pf_hitch := 0    # travadinhas (quadro acima de 70 ms)
var pf_worst := 0.0
var fps_show := 0.0


# modo leve: tira as animações decorativas na partida (escolhido nos Ajustes ou ligado sozinho em celular fraco)
func lite() -> bool:
	return bool(save.get("gfx_lite", false))


var fps_lbl: Label
var _world_hidden := false
var _world_vis := {}


func _world_hide(h: bool) -> void:
	if h == _world_hidden:
		return
	_world_hidden = h
	for c in get_children():
		if c is CanvasItem:
			if h:
				_world_vis[c] = c.visible
				c.visible = false
			elif _world_vis.has(c):
				c.visible = _world_vis[c]
	if not h:
		_world_vis.clear()


func perf_track(delta: float) -> void:
	fps_show = lerpf(fps_show, 1.0 / maxf(delta, 0.001), 0.1)
	# contador de FPS (Ajustes > Mostrar FPS): atualiza 4x por segundo
	if bool(save.get("show_fps", false)):
		if fps_lbl == null:
			var cl := CanvasLayer.new()
			cl.layer = 120
			add_child(cl)
			fps_lbl = Label.new()
			fps_lbl.position = Vector2(8, 4)
			fps_lbl.add_theme_font_size_override("font_size", 16)
			fps_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
			fps_lbl.add_theme_constant_override("outline_size", 5)
			fps_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cl.add_child(fps_lbl)
		fps_lbl.visible = true
		if Engine.get_process_frames() % 15 == 0:
			var f := int(round(fps_show))
			fps_lbl.text = "%d FPS" % f
			fps_lbl.add_theme_color_override("font_color", Color("3ddc84") if f >= 55 else (Color("ffd35a") if f >= 40 else Color("ff6b6b")))
	elif fps_lbl != null:
		fps_lbl.visible = false
	if bot or st == St.MENU or st == St.OVER or st == St.REPLAY:
		return
	pf_frames += 1
	pf_time += delta
	if delta > 0.025:
		pf_slow += 1
	if delta > 0.07:
		pf_hitch += 1
	pf_worst = maxf(pf_worst, delta)


func perf_report() -> void:
	if pf_frames < 600 or pf_time < 20.0:
		return
	var fps := float(pf_frames) / pf_time
	var slow := float(pf_slow) / float(pf_frames) * 100.0
	var hpm := float(pf_hitch) / (pf_time / 60.0)
	# celular sofrendo (abaixo de ~52 FPS, mais de 10% de quadros lentos ou muitas travadinhas):
	# liga o modo leve sozinho, uma vez, e avisa
	if not lite() and not bool(save.get("gfx_auto_done", false)) and (fps < 52.0 or slow > 10.0 or hpm > 8.0):
		save["gfx_lite"] = true
		save["gfx_auto_done"] = true
		write_save()
		get_tree().create_timer(2.5).timeout.connect(func():
			if ui != null:
				ui.say("Ativamos o MODO LEVE para o jogo rodar mais liso neste celular (dá para mudar em Ajustes).", 5.0))
	if net != null:
		net.world_send({"t": "perf", "model": OS.get_model_name().left(40), "gpu": RenderingServer.get_video_adapter_name().left(40),
			"os": OS.get_version().left(12), "felt": str(save.get("felt", "")), "rail": str(save.get("rail", "")),
			"cue": str(save.get("cue", "")), "fps": snappedf(fps, 0.1), "slow": snappedf(slow, 0.1), "hpm": snappedf(hpm, 0.1),
			"worst": int(pf_worst * 1000.0), "lite": lite(), "v": APP_VERSION, "min": snappedf(pf_time / 60.0, 0.1)})
	pf_frames = 0
	pf_time = 0.0
	pf_slow = 0
	pf_hitch = 0
	pf_worst = 0.0
var _snd_n := 0


func play(sname: String, vol: float = 1.0) -> void:
	if bot or not save.sfx:
		return
	if sname == "hit" or sname == "rail":
		# na quebra acontecem dezenas de batidas no mesmo quadro: tocar todas pesava no celular fraco
		# e o ouvido nem distingue. Toca no máximo 3 por quadro e ignora as batidinhas quase mudas
		if vol < 0.08:
			return
		var fr := Engine.get_process_frames()
		if fr != _snd_frame:
			_snd_frame = fr
			_snd_n = 0
		if _snd_n >= 3:
			return
		_snd_n += 1
	if st == St.MENU and not UI_SOUNDS.has(sname):
		return
	var p: AudioStreamPlayer = pool[pool_i]
	pool_i = (pool_i + 1) % pool.size()
	var sv: Variant = snd[sname]
	if sv is Array:
		p.stream = sv[randi() % sv.size()]
		p.pitch_scale = randf_range(0.97, 1.03)
	else:
		p.stream = sv
		p.pitch_scale = 1.0
	p.volume_db = linear_to_db(clampf(vol, 0.05, 1.0))
	p.play()


func music_update(delta: float) -> void:
	if bot or music_p == null:
		return
	var want: bool = music_ok and st == St.MENU and save.sfx
	var tgt := -8.0 if want else -60.0
	music_db = move_toward(music_db, tgt, delta * (14.0 if want else 80.0))
	if want and not music_p.playing:
		music_p.play()
	elif not want and music_p.playing and music_db <= -55.0:
		music_p.stop()
	music_p.volume_db = music_db


func vibrate(ms: int) -> void:
	if not bot and save.vib:
		Input.vibrate_handheld(ms)


# ---------------------------------------------------------------- jogo
func group_of(n: int) -> int:
	if n == BLACK:
		return 2
	return 0 if n < 8 else 1


func gname(g: int) -> String:
	return "LISAS" if g == 0 else "LISTRADAS"


func new_ball(n: int, p: Vector2) -> Dictionary:
	var q := Quaternion(Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized(), randf() * TAU)
	var spr := Sprite2D.new()
	spr.texture = white_tex
	spr.scale = Vector2.ONE * (2.0 * R * PAD / 64.0)
	var m := ShaderMaterial.new()
	m.shader = ball_shader
	var col := Color("f4f4ee")
	if n != 0:
		col = BALL_COL[n if n <= 8 else n - 8]
	m.set_shader_parameter("base_color", col)
	m.set_shader_parameter("striped", 1.0 if n > 8 else 0.0)
	m.set_shader_parameter("is_cue", 1.0 if n == 0 else 0.0)
	m.set_shader_parameter("number", float(n))
	m.set_shader_parameter("atlas", atlas_vp.get_texture())
	spr.material = m
	ball_layer.add_child(spr)
	return {"n": n, "pos": p, "vel": Vector2.ZERO, "on": true, "basis": Basis(q), "spr": spr, "drop": -1.0, "dpos": Vector2.ZERO, "top": 0.0, "side": 0.0}


func get_ball(n: int) -> Dictionary:
	for b in balls:
		if b.n == n:
			return b
	return {}


func start_game(m: Mode, d: int = 1, names: Array = []) -> void:
	turn_time = 30
	mode = m
	diff = d
	# aposta: contra a IA desconta agora; no online já foi descontada quando a partida foi montada
	if m == Mode.AI and not bet_resuming:
		bet_begin(mini(int(save.get("bet_ai", 0)), ai_stake_max(d)))
	elif m != Mode.ONLINE:
		bet_cur = 0
	paused = false
	net_shot_q = {}
	ai = [false, m == Mode.AI]
	if m == Mode.AI:
		players = [my_name(), "IA GoScripts"]
	elif names.size() == 2:
		players = [str(names[0]), str(names[1])]
	else:
		players = ["Jogador 1", "Jogador 2"]
	rack()
	cue_ids = [str(save.cue), random_ai_cue() if m == Mode.AI else str(save.cue)]
	var a := OS.get_cmdline_user_args()
	turn = 0 if (m == Mode.TRAIN or a.has("--ruletest") or a.has("--timeouttest") or a.has("--breaktest")) else randi() % 2
	banner_turn = turn
	banner_ms = Time.get_ticks_msec()
	groups = [-1, -1]
	if m == Mode.ONLINE:
		regra = net_rule if RULES.has(net_rule) else "classic"
	elif m == Mode.TRAIN:
		regra = "classic"
	else:
		regra = str(save.get("rule", "classic"))
		if not RULES.has(regra):
			regra = "classic"
	chance_team = -1
	chance_owner = -1
	bonus_visit = false
	called_pocket = -1
	user_call = -1
	break_shot = true
	ball_in_hand = false
	winner = -1
	reward_txt = ""
	bot_shots = 0
	if m == Mode.TRAIN:
		say("Quebre o triângulo!", 3.0)
	else:
		say("%s começa! Quebre o triângulo." % players[turn], 3.5)
	begin_turn()


func go_menu() -> void:
	self_away = false
	opp_away_t = 0.0
	if bet_cur > 0 and st != St.OVER and st != St.MENU and (mode == Mode.AI or mode == Mode.ONLINE):
		ui.say("Você saiu da partida e perdeu a aposta de %d moedas." % bet_cur)
		bet_cur = 0
	clear_match()
	paused = false
	net4 = false
	if felt_override != "":
		felt_override = ""
		apply_felt()
	net_wait = false
	net_pending = {}
	if net != null:
		net.stop_search()
		if net.active:
			net.close()
	st = St.MENU
	rack()
	attract_kick()
	if ui.in_lobby():
		ui.back_to_lobby()
	else:
		ui.show_screen("main")


func rack() -> void:
	for b in balls:
		if b.has("spr"):
			b.spr.queue_free()
	balls.clear()
	balls.append(new_ball(0, Vector2(-250, 0)))
	var pos: Array = []
	var dx := 2.0 * R * 0.866 + 0.6
	for row in 5:
		for j in row + 1:
			# pequenas imperfeições no triângulo, como numa mesa de verdade: cada quebra sai diferente
			pos.append(Vector2(250.0 + row * dx + randf_range(-0.3, 0.3), (j - row / 2.0) * (2.0 * R + 0.4) + randf_range(-0.3, 0.3)))
	var solids: Array = [1, 2, 3, 4, 5, 6, 7]
	var stripes: Array = [9, 10, 11, 12, 13, 14, 15]
	solids.shuffle()
	stripes.shuffle()
	var c1: int = solids.pop_back()
	var c2: int = stripes.pop_back()
	var corners: Array = [c1, c2]
	corners.shuffle()
	var rest: Array = solids + stripes
	rest.shuffle()
	var assign := {}
	assign[10] = corners[0]
	assign[14] = corners[1]
	assign[4] = BLACK
	var k := 0
	for i in 15:
		if not assign.has(i):
			assign[i] = rest[k]
			k += 1
	for i in 15:
		balls.append(new_ball(assign[i], pos[i]))
	# ordem de processamento aleatória: evita que a física resolva os choques sempre para o mesmo lado
	balls.shuffle()
	update_visuals(0.0)


func attract_kick() -> void:
	var cue := get_ball(0)
	if cue.on:
		cue.vel = Vector2.from_angle(randf() * TAU) * 1100.0
	var k := 0
	for b in balls:
		if b.on and b.n != 0 and randf() < 0.3 and k < 4:
			k += 1
			b.vel = Vector2.from_angle(randf() * TAU) * randf_range(200.0, 520.0)


func say(s: String, t: float) -> void:
	msg = s
	msg_t = t


func target_balls() -> Array:
	var res: Array = []
	var g: int = groups[turn]
	if mode == Mode.TRAIN or g == -1:
		for b in balls:
			if b.on and b.n != 0 and b.n != BLACK:
				res.append(b)
		if res.is_empty():
			res.append(get_ball(BLACK))
		return res
	for b in balls:
		if b.on and b.n != 0 and group_of(b.n) == g:
			res.append(b)
	if res.is_empty():
		var bk := get_ball(BLACK)
		if bk.on:
			res.append(bk)
	return res


func remaining(g: int) -> int:
	var c := 0
	for b in balls:
		if b.on and b.n != 0 and group_of(b.n) == g:
			c += 1
	return c


func begin_turn() -> void:
	st = St.AIM
	_save_soon = true
	net_tgt = {}
	if net4 and turn != last_team:
		tm_member[turn] = 1 - int(tm_member[turn])
		last_team = turn
	var bkey := shooter() if net4 else turn
	if mode != Mode.TRAIN and bkey != banner_turn:
		banner_turn = bkey
		banner_ms = Time.get_ticks_msec()
	turn_left = float(turn_time)
	tick_last = -1
	user_call = -1
	hard_cands = []
	hard_i = 0
	ai_phase = 0
	ai_t = 0.0
	ai_total = 0.0
	power = 0.0
	spin = Vector2.ZERO
	touches.clear()
	var cue := get_ball(0)
	var tg := target_balls()
	if cue.on and not tg.is_empty():
		var avg := Vector2.ZERO
		for b in tg:
			avg += b.pos
		avg /= tg.size()
		aim_angle = (avg - cue.pos).angle()


func shoot(pw: float, remote: bool = false) -> void:
	if mode == Mode.ONLINE and not remote and not net.is_host and turn_left <= 0.02:
		# o tempo já acabou aqui: a tacada não vale (o anfitrião já passou a vez)
		power = 0.0
		return
	var h0 := ball_in_hand
	if not remote:
		shot_pow = float(cue_def().pow)
		shot_spin = float(cue_def().spin)
	# a tacada fica "congelada" aqui: mira e efeito não mudam durante a animação do taco
	shot_ang = aim_angle
	shot_spv = spin
	first_hit = -1
	rail_after = false
	pocketed = []
	cue_pocketed = false
	shot_by = turn
	var g: int = groups[turn]
	rem_before = remaining(g) if g != -1 else 99
	called_pocket = -1
	if regra == "cantada" and g != -1 and rem_before == 0:
		if remote:
			called_pocket = net_call if net_call >= 0 else predicted_pocket()
		else:
			called_pocket = user_call if user_call >= 0 else predicted_pocket()
	net_call = -1
	ball_in_hand = false
	bot_shots += 1
	strike_pw = pw
	strike_pull = power * 130.0
	strike_t = 0.0
	strike_dur = 0.13 - 0.06 * pw
	power = 0.0
	launch_pre = {}
	if mode == Mode.ONLINE and not remote:
		# quem taca calcula a velocidade exata da branca e manda pronta: assim os outros celulares
		# não recalculam seno/cosseno (que muda no último dígito de um Android para outro e
		# fazia as bolas pararem em lugares diferentes — e depois "teleportarem")
		launch_pre = launch_params()
		var c0 := get_ball(0)
		net.send_shot({"a": shot_ang, "pw": pw, "p": strike_pull / 130.0, "sp": shot_spv, "cp": c0.pos, "h": h0, "sps": shot_pow, "sss": shot_spin,
			"lv": launch_pre.v, "lt": launch_pre.t, "ls": launch_pre.s, "la": launch_pre.ang, "ck": called_pocket})
	if bot:
		launch()
	else:
		st = St.STRIKE


# velocidade e efeito da branca no momento da tacada
func launch_params() -> Dictionary:
	# no 2x2 online todos os celulares precisam saber que a tacada é da IA (senão a força/efeito
	# muda só no anfitrião e as bolas andam diferente em cada aparelho)
	var is_bot: bool = bot_seats.has(shooter()) if net4 else cur_ai()
	var human: bool = mode == Mode.TRAIN or not is_bot
	var ang := shot_ang
	var maxv := MAXV
	var top := 0.0
	var side := 0.0
	if human and not bot:
		# acima de 100% (tacos ELITE) cada ponto extra rende um pouco menos, para não quebrar o jogo
		maxv = MAXV * (0.92 + 0.05 * minf(shot_pow, 5.0) + 0.035 * maxf(0.0, shot_pow - 5.0))
		var sm := 0.55 + 0.15 * minf(shot_spin, 5.0) + 0.09 * maxf(0.0, shot_spin - 5.0)
		top = -shot_spv.y * sm
		side = shot_spv.x * sm
		# PRECISÃO: taco bom acerta mesmo na tacada forte; taco fraco desvia um pouquinho quando bate com força
		var prc := float(turn_cue_def().get("prec", 3))
		var dev := deg_to_rad(0.3 * maxf(0.0, 5.0 - prc)) * pow(strike_pw, 3.0)
		ang += dev if fposmod(ang * 997.0, 2.0) < 1.0 else -dev
	var v := Vector2.from_angle(ang) * (150.0 + pow(strike_pw, 1.5) * (maxv - 150.0))
	return {"v": v, "t": top, "s": side, "ang": ang}


func launch() -> void:
	var cue := get_ball(0)
	aim_angle = shot_ang
	spin = shot_spv
	var lp: Dictionary = launch_pre if not launch_pre.is_empty() else launch_params()
	launch_pre = {}
	cue.top = float(lp.t)
	cue.side = float(lp.s)
	cue.vel = lp.v
	if net_auto:
		print("LAUNCH shooter=", shooter(), " seat=", net_seat, " sum=", net_checksum(), " cp=", cue.pos, " v=", cue.vel, " t=", cue.top, " s=", cue.side, " pre=", not lp.has("x"))
	var imp := str(turn_cue_def().get("impact", ""))
	if imp == "math" and not bot:
		spawn_math(cue.pos, float(lp.ang), strike_pw)
	elif imp != "" and not bot:
		spawn_impact(imp, cue.pos, float(lp.ang), strike_pw)
	if replay != null and not bot:
		replay.note_shot(imp, cue.pos, float(lp.ang), strike_pw)
	st = St.ROLL
	play("shot", 0.4 + strike_pw * 0.6)
	vibrate(15)


# ---------------------------------------------------------------- física
func phys_step() -> void:
	sim_t += DT
	if msg_t > 0.0:
		msg_t -= DT
	if st == St.ROLL or st == St.MENU:
		move_balls()
	elif st == St.AIM:
		ai_update()
		timer_update()
	elif st == St.STRIKE:
		strike_t += DT
		if strike_t >= strike_dur:
			launch()


func timer_active() -> bool:
	# no online o relógio corre também na vez da IA (se ela empacar, a vez passa)
	if mode == Mode.ONLINE:
		# alguém caiu e pode voltar: o relógio espera
		return st == St.AIM and opp_away_t <= 0.0 and not self_away
	return st == St.AIM and not paused and mode != Mode.TRAIN and not cur_ai()


func timer_update() -> void:
	if not timer_active():
		return
	turn_left -= DT
	var sec := int(ceil(turn_left))
	if sec <= 5 and sec != tick_last and sec > 0:
		tick_last = sec
		play("tick", 0.9)
		vibrate(10)
	if turn_left <= 0.0:
		if mode == Mode.ONLINE and not net.is_host:
			turn_left = 0.01
			return
		# tacada do outro celular pode estar a caminho: dá uma folguinha antes de passar a vez
		if mode == Mode.ONLINE and shooter() != net_seat and not (net4 and bot_seats.has(shooter())) and turn_left > -1.5:
			return
		touches.clear()
		power = 0.0
		var who: String = players[turn]
		if chance_team >= 0 and turn == chance_team:
			var cw := chance_owner
			chance_team = -1
			say("Tempo esgotado na chance! Vitória de %s." % players[cw], 3.5)
			end_game(cw)
			if mode == Mode.ONLINE:
				net_send_state()
			return
		turn = 1 - turn
		ball_in_hand = true
		bonus_visit = regra == "bar"
		begin_turn()
		say("Tempo esgotado para %s! Bola na mão para %s.%s" % [who, players[turn], " Ele tem 2 tacadas." if regra == "bar" else ""], 3.5)
		if mode == Mode.ONLINE:
			net_send_state()


func move_balls() -> void:
	# otimizado para celular fraco: a física roda 240x por segundo, então tudo aqui dentro foi enxugado
	# (o resultado das bolas é EXATAMENTE o mesmo de antes; só a rotação visual foi para o desenho)
	var live: Array = []
	for b in balls:
		if b.on:
			b["pp"] = b.pos
			live.append(b)
	for b in live:
		var v: Vector2 = b.vel
		if v == Vector2.ZERO:
			continue
		var p: Vector2 = b.pos + v * DT
		var sp := v.length()
		# giro da bola: só soma aqui; o desenho aplica uma vez por quadro (antes eram 4 a 8 contas de matriz por quadro por bola)
		var rv: Vector3 = b.get("rv", Vector3.ZERO)
		rv += Vector3(-v.y, v.x, 0.0) * (DT / R)
		if b.n == 0 and (absf(b.top) > 0.01 or absf(b.side) > 0.01):
			var dv: Vector2 = v / sp
			rv += Vector3(-dv.y, dv.x, 0.0) * (b.top * 9.0 * DT) + Vector3(0.0, 0.0, -b.side * 10.0 * DT)
			v += Vector2(-dv.y, dv.x) * b.side * 14.0 * minf(1.0, sp / 500.0) * DT
			b.top *= 1.0 - 1.8 * DT
			b.side *= 1.0 - 0.7 * DT
		var ns := maxf(0.0, sp - (110.0 + sp * 0.32) * DT)
		if ns < 4.0:
			v = Vector2.ZERO
			b.top = 0.0
			b.side = 0.0
		else:
			v *= ns / sp
		b["rv"] = rv
		if absf(p.x) >= HW - R - 2.0 or absf(p.y) >= HH - R - 2.0:
			var ch := cushion_hit(b, p, v, true)
			p = ch[0]
			v = ch[1]
		b.pos = p
		b.vel = v
		# longe das caçapas e dentro da mesa: não precisa medir distância para as 6 caçapas
		if absf(p.y) < 230.0 and absf(p.x) <= HW + 40.0:
			continue
		var caught := -1
		for k in POCK.size():
			var dd: float = p.distance_to(POCK[k])
			var pr: float = PR_CORNER if k < 4 else PR_SIDE
			if dd < pr:
				caught = k
				break
		if caught == -1 and (absf(p.x) > HW + 40.0 or absf(p.y) > HH + 40.0):
			caught = 0
			var bd := 1e9
			for k in POCK.size():
				var dd: float = p.distance_to(POCK[k])
				if dd < bd:
					bd = dd
					caught = k
		if caught != -1:
			pocket_ball(b, POCK[caught])
	# pares de bolas: mesma ordem de antes (o resultado não muda), mas só com as que estão na mesa
	# (bola encaçapada não entra) e sem conta nenhuma quando as duas estão paradas ou longe
	live.clear()
	for b in balls:
		if b.on:
			live.append(b)
	var n := live.size()
	# posições e "parada?" em listas simples (ler do dicionário 120 vezes por passo era o que mais pesava)
	var P := PackedVector2Array()
	P.resize(n)
	var still := PackedByteArray()
	still.resize(n)
	for i in n:
		P[i] = live[i].pos
		still[i] = 1 if live[i].vel == Vector2.ZERO else 0
	for i in n:
		var a: Dictionary = live[i]
		var apos: Vector2 = P[i]
		var astill: bool = still[i] == 1
		for j in range(i + 1, n):
			if astill and still[j] == 1:
				continue
			var d: Vector2 = P[j] - apos
			var d2 := d.length_squared()
			# longe demais para se tocarem neste passo (nenhuma bola anda 40px em 1/240s): pula as contas.
			# o resultado é exatamente o mesmo de antes, só que sem gastar com os pares distantes
			if d2 > PAIR_FAR2:
				continue
			var b: Dictionary = live[j]
			var ccd_rem := 0.0
			if ccd_on and (b.pp - a.pp).length_squared() >= 4.0 * R * R:
				# colisão contínua: volta as bolas ao instante exato do toque (antes só fazia isso quando
				# uma atravessava a outra; numa tacada forte elas se sobrepunham uns pixels e a bola saía torta)
				var r0: Vector2 = b.pp - a.pp
				var da: Vector2 = a.pos - a.pp
				var db: Vector2 = b.pos - b.pp
				var rv: Vector2 = db - da
				var qa := rv.length_squared()
				var qc := r0.length_squared() - 4.0 * R * R
				if qa > 0.0001 and qc > 0.0:
					var qb := r0.dot(rv)
					var disc := qb * qb - qa * qc
					if disc >= 0.0:
						var sc := (-qb - sqrt(disc)) / qa
						if sc >= 0.0 and sc <= 1.0:
							sc = minf(sc + 0.003, 1.0)
							a.pos = a.pp + da * sc
							b.pos = b.pp + db * sc
							ccd_rem = 1.0 - sc
							d = b.pos - a.pos
							d2 = d.length_squared()
			if d2 < 4.0 * R * R and d2 > 0.0001:
				var dist := sqrt(d2)
				var nrm := d / dist
				var ov := 2.0 * R - dist
				a.pos -= nrm * ov * 0.5
				b.pos += nrm * ov * 0.5
				var vn: float = (b.vel - a.vel).dot(nrm)
				if vn < 0.0:
					# giro visual (não mexe na física): o atrito no toque faz as bolas girarem em volta de si
					# dependendo de onde bateu (batida de raspão gira mais) e elas continuam girando um pouco paradas
					var rel: Vector2 = b.vel - a.vel
					var spn: float = clampf((nrm.x * rel.y - nrm.y * rel.x) * 0.011, -14.0, 14.0)
					a["sz"] = float(a.get("sz", 0.0)) + spn
					b["sz"] = float(b.get("sz", 0.0)) + spn
					var cb: Dictionary = a if a.n == 0 else (b if b.n == 0 else {})
					var vpre: Vector2 = cb.vel if not cb.is_empty() else Vector2.ZERO
					var jj := -(1.0 + 0.96) * vn / 2.0
					a.vel -= nrm * jj
					b.vel += nrm * jj
					if not cb.is_empty() and (absf(cb.top) > 0.01 or absf(cb.side) > 0.01) and vpre.length() > 20.0:
						var dp := vpre.normalized()
						var spd := minf(vpre.length(), 1100.0)
						cb.vel += dp * cb.top * 0.42 * spd
						cb.vel += Vector2(-dp.y, dp.x) * cb.side * 0.16 * spd
						cb.top *= 0.2
						cb.side *= 0.75
					play("hit", 0.15 + absf(vn) / 700.0)
					if first_hit == -1 and st == St.ROLL:
						if a.n == 0:
							first_hit = b.n
						elif b.n == 0:
							first_hit = a.n
				if ccd_rem > 0.0:
					a.pos += a.vel * DT * ccd_rem
					b.pos += b.vel * DT * ccd_rem
			apos = a.pos
			astill = a.vel == Vector2.ZERO
			P[i] = apos
			still[i] = 1 if astill else 0
			P[j] = b.pos
			still[j] = 1 if b.vel == Vector2.ZERO else 0
	for b in balls:
		if b.on and b.vel != Vector2.ZERO:
			return
	if st == St.MENU:
		attract_kick()
	elif st == St.ROLL:
		if mode == Mode.ONLINE and not net.is_host:
			if not net_wait:
				net_wait = true
				if not net_pending.is_empty():
					var sn := net_pending
					net_pending = {}
					net_apply(sn)
			return
		if net_auto:
			print("HOST endsim sum=", net_checksum())
		resolve_shot()


# tabelas: [início, fim, normal p/ fora, recuo do bico no início, recuo no fim] (mesmas do desenho)
func pt_run(p0: Vector2, v0: Vector2) -> Dictionary:
	for bb in balls:
		bb.on = false
	var b := get_ball(1)
	b.on = true
	b.pos = p0
	b.vel = v0
	b.top = 0.0
	b.side = 0.0
	st = St.AIM
	var worst := 0.0
	var hits := 0
	var steps := 0
	while b.on and b.vel != Vector2.ZERO and steps < 6000:
		var pp: Vector2 = b.pos
		var sp: float = b.vel.length()
		move_balls()
		if b.on:
			var jump: float = (b.pos - pp).length() - sp * DT
			worst = maxf(worst, jump)
		steps += 1
	var k := -1
	if not b.on:
		for q in POCK.size():
			if b.dpos == POCK[q]:
				k = q
	return {"in": not b.on, "k": k, "jump": worst}


func pocket_test() -> void:
	var worst := 0.0
	print("== CANTO (caçapa sup. esquerda): faixa de desvio lateral (px) que entra; bola tem diâmetro 26")
	var C: Vector2 = POCK[0]
	for spd in [350.0, 800.0, 1400.0]:
		var line := "vel %4d:" % int(spd)
		for ang in [8.0, 20.0, 35.0, 45.0, 55.0, 70.0, 82.0]:
			var u := Vector2.from_angle(PI + deg_to_rad(ang))
			var perp := u.orthogonal()
			var lo := 999.0
			var hi := -999.0
			var n_in := 0
			var wrong := 0
			var e := -30.0
			while e <= 30.0:
				var s: Vector2 = C - u * 240.0 + perp * e
				s.x = clampf(s.x, -HW + R + 1.0, HW - R - 1.0)
				s.y = clampf(s.y, -HH + R + 1.0, HH - R - 1.0)
				var r := pt_run(s, (C + perp * e - s).normalized() * spd)
				worst = maxf(worst, r.jump)
				if r.in and r.k == 0:
					n_in += 1
					lo = minf(lo, e)
					hi = maxf(hi, e)
				elif r.in:
					wrong += 1
				e += 1.0
			line += "  %2d°:[%+.0f,%+.0f]" % [int(ang), lo, hi] if n_in > 0 else "  %2d°:nenhuma" % int(ang)
		print(line)
	print("== MEIO (caçapa sup. do meio)")
	var M: Vector2 = POCK[4]
	for spd in [350.0, 800.0, 1400.0]:
		var line := "vel %4d:" % int(spd)
		for ang in [90.0, 70.0, 55.0, 40.0, 30.0]:
			var u := Vector2.from_angle(-deg_to_rad(ang))
			if ang != 90.0:
				u = Vector2(-cos(deg_to_rad(ang)), -sin(deg_to_rad(ang)))
			else:
				u = Vector2(0, -1)
			var perp := u.orthogonal()
			var lo := 999.0
			var hi := -999.0
			var n_in := 0
			var e := -30.0
			while e <= 30.0:
				var s: Vector2 = M - u * 220.0 + perp * e
				s.x = clampf(s.x, -HW + R + 1.0, HW - R - 1.0)
				s.y = clampf(s.y, -HH + R + 1.0, HH - R - 1.0)
				var r := pt_run(s, (M + perp * e - s).normalized() * spd)
				worst = maxf(worst, r.jump)
				if r.in and r.k == 4:
					n_in += 1
					lo = minf(lo, e)
					hi = maxf(hi, e)
				e += 1.0
			line += "  %2d°:[%+.0f,%+.0f]" % [int(ang), lo, hi] if n_in > 0 else "  %2d°:nenhuma" % int(ang)
		print(line)
	print("== ROLANDO COLADA NA TABELA")
	for spd in [250.0, 600.0, 1200.0]:
		var r1 := pt_run(Vector2(-300, -HH + R + 0.5), Vector2(-spd, 0))
		var r2 := pt_run(Vector2(250, -HH + R + 0.5), Vector2(-spd, 0))
		var r3 := pt_run(Vector2(250, -HH + R + 4.0), Vector2(-spd, -spd * 0.02))
		worst = maxf(worst, maxf(r1.jump, maxf(r2.jump, r3.jump)))
		print("vel %4d: rumo ao canto=%s  passando pela do meio=%s (k=%d)  quase colada=%s (k=%d)" % [int(spd), "ENTRA" if r1.in else "fica", "ENTRA" if r2.in else "passa", r2.k, "ENTRA" if r3.in else "passa", r3.k])
	print("== BICO: bola batendo direto na ponta da tabela perto da caçapa")
	var nb := 0
	var ni := 0
	for spd in [400.0, 900.0, 1500.0]:
		for off in [-14.0, -10.0, 10.0, 14.0]:
			var tip := Vector2(-HW + 26.0, -HH)
			var target := tip + Vector2(off, 13.0)
			var s := target + Vector2(120, 160)
			var r := pt_run(s, (target - s).normalized() * spd)
			worst = maxf(worst, r.jump)
			nb += 1
			if r.in:
				ni += 1
	print("batidas na ponta do bico: %d, caíram: %d" % [nb, ni])
	print("== MAIOR SALTO ANORMAL ENTRE PASSOS (teletransporte): %.2f px" % worst)


const MATH_TXT := ["π", "+1", "×2", "2+2=4", "√9=3", "7", "3,14", "=", "÷", "10", "x²", "∞", "5×5", "1+1"]


func spawn_math(p: Vector2, ang: float, pw: float) -> void:
	var n := 7 + int(pw * 6.0)
	for i in n:
		var a := ang + PI + randf_range(-1.6, 1.6)
		impacts.append({"p": p, "v": Vector2.from_angle(a) * randf_range(60.0, 170.0) * (0.7 + pw), "t": 0.0, "life": randf_range(0.9, 1.5), "txt": MATH_TXT[randi() % MATH_TXT.size()], "c": [Color("3df0ff"), Color("ffd34a"), Color("ffffff"), Color("ff6b8a")][randi() % 4], "s": randi_range(16, 26)})


func _impact_leaf(c: CanvasItem, p: Vector2, s: float, rot: float, col: Color, wide: float) -> void:
	var pts := PackedVector2Array()
	for j in 12:
		var a := float(j) / 12.0 * TAU
		pts.append(p + Vector2(cos(a) * s, sin(a) * s * wide).rotated(rot))
	tb_poly(pts, col)


func draw_impact(c: CanvasItem, f: Dictionary, font: Font) -> void:
	var k: float = clampf(float(f.t) / float(f.life), 0.0, 1.0)
	var al := 1.0 - k * k
	var pos: Vector2 = f.p
	var col: Color = f.get("c", Color.WHITE)
	col.a *= al
	match str(f.get("k", "txt")):
		"ring":
			var r: float = lerpf(float(f.r0), float(f.r1), 1.0 - pow(1.0 - k, 2.0))
			tb_ring(pos, r, col, float(f.w) * (1.0 - k * 0.6), 36)
			tb_ring(pos, r, Color(col.r, col.g, col.b, col.a * 0.3), float(f.w) * 3.0, 36)
		"halo":
			var r2: float = lerpf(float(f.r0), float(f.r1), 1.0 - pow(1.0 - k, 2.0))
			tb_ring(pos + Vector2(0, -r2 * 0.3), r2, col, float(f.w) * 2.0, 36, 0.35)
			tb_ring(pos + Vector2(0, -r2 * 0.3), r2, Color(1, 1, 0.9, col.a * 0.5), float(f.w) * 5.0, 36, 0.35)
		"flash":
			tb_circle(pos, float(f.r) * (0.6 + 0.6 * k), Color(col.r, col.g, col.b, col.a * 0.55))
			tb_circle(pos, float(f.r) * 0.45 * (1.0 - k), Color(1, 1, 1, col.a))
		"spark":
			var v: Vector2 = f.v
			tb_line(pos, pos - v * 0.06, Color(col.r, col.g, col.b, col.a * 0.6), float(f.s))
			tb_circle(pos, float(f.s), col)
		"sq":
			var sz: float = f.s
			tb_rect(Rect2(pos - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), col)
			tb_rect(Rect2(pos - Vector2(sz, sz), Vector2(sz, sz) * 2.0), Color(col.r, col.g, col.b, col.a * 0.25))
		"leaf":
			_impact_leaf(c, pos, float(f.s), float(f.rot), col, 0.45)
			tb_line(pos - Vector2(float(f.s), 0).rotated(float(f.rot)), pos + Vector2(float(f.s), 0).rotated(float(f.rot)), Color(0, 0, 0, col.a * 0.25), 1.0)
		"feather":
			_impact_leaf(c, pos, float(f.s), float(f.rot), Color(1, 1, 1, col.a * 0.95), 0.32)
			tb_line(pos - Vector2(float(f.s) * 1.2, 0).rotated(float(f.rot)), pos + Vector2(float(f.s), 0).rotated(float(f.rot)), Color(0.85, 0.7, 0.3, col.a), 1.4)
		"shard":
			var sz2: float = f.s
			var rt: float = f.rot
			var tri := PackedVector2Array([pos + Vector2(0, -sz2).rotated(rt), pos + Vector2(sz2 * 0.6, sz2 * 0.7).rotated(rt), pos + Vector2(-sz2 * 0.6, sz2 * 0.7).rotated(rt)])
			tb_poly(tri, col)
			tb_line(tri[0], tri[1], Color(1, 1, 1, col.a * 0.8), 1.2)
		"pull":
			tb_circle(pos, float(f.s) * (1.0 - k * 0.5), Color(col.r, col.g, col.b, minf(1.0, k * 3.0) * al))
		"hole":
			var hr: float = float(f.r) * sin(k * PI)
			tb_circle(pos, hr * 1.8, Color(0.64, 0.35, 1.0, 0.25 * al))
			tb_ring(pos, hr * 1.25, Color(1.0, 0.6, 0.2, 0.8 * al), 2.5, 32)
			tb_circle(pos, hr, Color(0, 0, 0, 0.92 * al))
		"heart":
			var hs: float = float(f.s) * (1.0 - k * 0.3)
			var hp := PackedVector2Array()
			for j in 20:
				var s := float(j) / 20.0 * TAU
				hp.append(pos + Vector2(16.0 * pow(sin(s), 3.0), -(13.0 * cos(s) - 5.0 * cos(2.0 * s) - 2.0 * cos(3.0 * s) - cos(4.0 * s))) * hs / 17.0)
			tb_poly(hp, col)
		"bubble":
			tb_ring(pos, float(f.s) * (1.0 + k * 0.4), col, 1.6, 18)
			tb_circle(pos + Vector2(-0.3, -0.3) * float(f.s), float(f.s) * 0.25, Color(1, 1, 1, col.a * 0.7))
		"bolt":
			var flick := 0.6 + 0.4 * sin(float(f.t) * 70.0)
			var bp: PackedVector2Array = f.pts
			for j in bp.size() - 1:
				tb_line(bp[j], bp[j + 1], Color(col.r, col.g, col.b, col.a * 0.45 * flick), 7.0)
			for j in bp.size() - 1:
				tb_line(bp[j], bp[j + 1], Color(1, 1, 1, col.a * flick), 2.2)
		_:
			if f.get("rainbow", false):
				col = Color.from_hsv(fmod(float(f.t) * 1.5, 1.0), 0.6, 1.0, al)
			c.draw_string_outline(font, pos + Vector2(-40, 0), f.txt, HORIZONTAL_ALIGNMENT_CENTER, 80, int(f.s), 5, Color(0, 0, 0, 0.5 * col.a))
			c.draw_string(font, pos + Vector2(-40, 0), f.txt, HORIZONTAL_ALIGNMENT_CENTER, 80, int(f.s), col)


# efeito de batida dos tacos ELITE (só visual: usa randf à vontade, não mexe na física)
func spawn_impact(kind: String, p: Vector2, ang: float, pw: float) -> void:
	if lite():
		return # modo leve: sem partículas do efeito do taco na tacada
	var back := ang + PI
	var k := 0.6 + pw
	var add := func(d: Dictionary) -> void:
		d["p"] = d.get("p", p)
		d["t"] = 0.0
		impacts.append(d)
	match kind:
		"neon":
			for c in [Color("ff3df0"), Color("3df0ff")]:
				add.call({"k": "ring", "r0": 6.0, "r1": 70.0 * k, "w": 4.0, "c": c, "life": 0.45 + randf() * 0.2})
			for i in 14 + int(pw * 10.0):
				var a := back + randf_range(-1.7, 1.7)
				add.call({"k": "sq", "v": Vector2.from_angle(a) * randf_range(90, 260) * k, "s": randf_range(3, 7), "c": [Color("ff3df0"), Color("3df0ff"), Color("ffffff")][randi() % 3], "life": randf_range(0.4, 0.8)})
			add.call({"txt": ["GG", "POW!", "+1UP", "HIT!"][randi() % 4], "v": Vector2.from_angle(back) * 60.0 + Vector2(0, -40), "c": Color("3df0ff"), "s": 22, "life": 0.9})
		"jade":
			for i in 12 + int(pw * 10.0):
				var a := back + randf_range(-1.5, 1.5)
				add.call({"k": "leaf", "v": Vector2.from_angle(a) * randf_range(70, 200) * k, "s": randf_range(6, 11), "rot": randf() * TAU, "w": randf_range(-8, 8), "c": [Color("3dffa0"), Color("1fbf6a"), Color("e3b341")][randi() % 3], "life": randf_range(0.7, 1.2)})
			add.call({"k": "ring", "r0": 4.0, "r1": 55.0 * k, "w": 3.0, "c": Color("3dffa0"), "life": 0.5})
		"nova":
			add.call({"k": "flash", "r": 34.0 * k, "c": Color("fff2c0"), "life": 0.22})
			add.call({"k": "ring", "r0": 8.0, "r1": 110.0 * k, "w": 6.0, "c": Color("ff9a3d"), "life": 0.55})
			add.call({"k": "ring", "r0": 4.0, "r1": 70.0 * k, "w": 3.0, "c": Color("c070ff"), "life": 0.7})
			for i in 22 + int(pw * 14.0):
				var a := randf() * TAU
				add.call({"k": "spark", "v": Vector2.from_angle(a) * randf_range(120, 340) * k, "s": randf_range(2, 4), "c": [Color("ffd08a"), Color("ff7a1a"), Color("ffffff"), Color("c070ff")][randi() % 4], "life": randf_range(0.35, 0.8)})
		"rose":
			for i in 14 + int(pw * 12.0):
				var a := back + randf_range(-1.8, 1.8)
				add.call({"k": "leaf", "v": Vector2.from_angle(a) * randf_range(60, 190) * k, "s": randf_range(7, 12), "rot": randf() * TAU, "w": randf_range(-6, 6), "c": [Color("c0102a"), Color("ff2a4a"), Color("7a0010")][randi() % 3], "life": randf_range(0.8, 1.4), "fall": true})
			add.call({"k": "ring", "r0": 5.0, "r1": 50.0 * k, "w": 3.0, "c": Color("ff2a4a"), "life": 0.45})
		"angel":
			add.call({"k": "flash", "r": 28.0 * k, "c": Color("fffbe8"), "life": 0.25})
			add.call({"k": "halo", "r0": 10.0, "r1": 60.0 * k, "w": 4.0, "c": Color("ffd34a"), "life": 0.8})
			for i in 10 + int(pw * 10.0):
				var a := back + randf_range(-1.6, 1.6)
				add.call({"k": "feather", "v": Vector2.from_angle(a) * randf_range(50, 170) * k, "s": randf_range(9, 15), "rot": a, "w": randf_range(-3, 3), "c": Color(1, 1, 1), "life": randf_range(0.9, 1.5), "fall": true})
			for i in 10:
				add.call({"k": "spark", "v": Vector2.from_angle(randf() * TAU) * randf_range(60, 160), "s": 2.5, "c": Color("ffe9a0"), "life": randf_range(0.5, 0.9)})
		"void":
			for i in 26 + int(pw * 10.0):
				var a := randf() * TAU
				var d := randf_range(45, 95) * k
				add.call({"k": "pull", "p": p + Vector2.from_angle(a) * d, "c0": p, "a0": a, "d0": d, "s": randf_range(2, 4), "c": [Color("a35aff"), Color("ff8a2a"), Color("ffffff")][randi() % 3], "life": randf_range(0.45, 0.7)})
			add.call({"k": "hole", "r": 16.0 * k, "life": 0.7})
			add.call({"k": "ring", "r0": 70.0 * k, "r1": 6.0, "w": 3.0, "c": Color("a35aff"), "life": 0.5})
		"zeus":
			add.call({"k": "flash", "r": 40.0 * k, "c": Color("fff6c0"), "life": 0.18})
			for i in 5 + int(pw * 4.0):
				var a := back + randf_range(-1.9, 1.9)
				var pts := PackedVector2Array([p])
				var q := p
				for j in 6:
					q += Vector2.from_angle(a + randf_range(-0.6, 0.6)) * randf_range(10, 22) * k
					pts.append(q)
				add.call({"k": "bolt", "pts": pts, "c": Color("ffe45a"), "life": randf_range(0.2, 0.35)})
			add.call({"k": "ring", "r0": 6.0, "r1": 90.0 * k, "w": 4.0, "c": Color("ffe45a"), "life": 0.4})
			add.call({"txt": "⚡", "v": Vector2(0, -70), "c": Color("ffe45a"), "s": 30, "life": 0.8})
		"infinity":
			add.call({"k": "flash", "r": 36.0 * k, "c": Color(1, 1, 1), "life": 0.2})
			for i in 3:
				add.call({"k": "ring", "r0": 6.0, "r1": (60.0 + i * 30.0) * k, "w": 4.0, "c": Color.from_hsv(float(i) / 3.0, 0.7, 1.0), "life": 0.5 + i * 0.12})
			for i in 18 + int(pw * 14.0):
				var a := randf() * TAU
				add.call({"k": "shard", "v": Vector2.from_angle(a) * randf_range(100, 300) * k, "s": randf_range(5, 9), "rot": randf() * TAU, "w": randf_range(-10, 10), "c": Color.from_hsv(randf(), 0.65, 1.0), "life": randf_range(0.5, 1.0)})
			add.call({"txt": "∞", "v": Vector2(0, -60), "c": Color("ffffff"), "s": 40, "life": 1.0, "rainbow": true})
		"natal":
			add.call({"k": "flash", "r": 30.0 * k, "c": Color("ffffff"), "life": 0.22})
			add.call({"k": "ring", "r0": 6.0, "r1": 80.0 * k, "w": 4.0, "c": Color("ff3b3b"), "life": 0.5})
			add.call({"k": "ring", "r0": 4.0, "r1": 55.0 * k, "w": 3.0, "c": Color("3bd16f"), "life": 0.6})
			for i in 18 + int(pw * 12.0):
				var a := back + randf_range(-1.9, 1.9)
				add.call({"k": "spark", "v": Vector2.from_angle(a) * randf_range(80, 240) * k, "s": randf_range(2, 4), "c": [Color("ffffff"), Color("ff3b3b"), Color("3bd16f"), Color("ffd34a")][randi() % 4], "life": randf_range(0.5, 1.0)})
			for i in 8:
				add.call({"k": "sq", "v": Vector2.from_angle(randf() * TAU) * randf_range(60, 160) * k, "s": randf_range(3, 5), "c": Color(1, 1, 1), "life": randf_range(0.7, 1.2), "fall": true})
			add.call({"txt": "★", "v": Vector2(0, -60), "c": Color("ffd34a"), "s": 38, "life": 1.0})
		"heart":
			add.call({"k": "flash", "r": 30.0 * k, "c": Color("ffd0e0"), "life": 0.22})
			add.call({"k": "ring", "r0": 6.0, "r1": 80.0 * k, "w": 4.0, "c": Color("ff5a9a"), "life": 0.55})
			add.call({"k": "ring", "r0": 4.0, "r1": 50.0 * k, "w": 3.0, "c": Color("f6c27a"), "life": 0.7})
			for i in 16 + int(pw * 12.0):
				var a := back + randf_range(-1.9, 1.9)
				add.call({"k": "heart", "v": Vector2.from_angle(a) * randf_range(70, 220) * k, "s": randf_range(5, 10), "c": [Color("ff2a6a"), Color("ff8ab0"), Color("f6c27a"), Color("ffffff")][randi() % 4], "life": randf_range(0.7, 1.3), "fall": true})
			add.call({"txt": "♥", "v": Vector2(0, -60), "c": Color("ff5a9a"), "s": 38, "life": 1.0})
		"soccer":
			add.call({"k": "flash", "r": 30.0 * k, "c": Color(1, 1, 1), "life": 0.2})
			add.call({"k": "ring", "r0": 6.0, "r1": 85.0 * k, "w": 5.0, "c": Color(1, 1, 1), "life": 0.5})
			add.call({"k": "ring", "r0": 4.0, "r1": 55.0 * k, "w": 3.0, "c": Color(0.1, 0.1, 0.1), "life": 0.6})
			for i in 18 + int(pw * 12.0):
				var a := back + randf_range(-1.8, 1.8)
				add.call({"k": "sq", "v": Vector2.from_angle(a) * randf_range(90, 260) * k, "s": randf_range(4, 8), "c": Color(1, 1, 1) if i % 2 == 0 else Color(0.08, 0.08, 0.08), "life": randf_range(0.5, 1.0), "fall": true})
			add.call({"txt": "GOL!", "v": Vector2(0, -70), "c": Color("ffffff"), "s": 30, "life": 1.0})
		"abyss":
			add.call({"k": "ring", "r0": 6.0, "r1": 70.0 * k, "w": 3.0, "c": Color("3de8ff"), "life": 0.6})
			for i in 16 + int(pw * 10.0):
				var a := back + randf_range(-1.7, 1.7)
				add.call({"k": "bubble", "v": Vector2.from_angle(a) * randf_range(50, 170) * k + Vector2(0, -40), "s": randf_range(3, 7), "c": [Color("8af0ff"), Color("d070ff"), Color("ffffff")][randi() % 3], "life": randf_range(0.6, 1.1)})
		"forest":
			add.call({"k": "ring", "r0": 5.0, "r1": 60.0 * k, "w": 3.0, "c": Color("9aff5a"), "life": 0.5})
			for i in 12 + int(pw * 8.0):
				var a := back + randf_range(-1.6, 1.6)
				add.call({"k": "leaf", "v": Vector2.from_angle(a) * randf_range(60, 190) * k, "s": randf_range(6, 10), "rot": randf() * TAU, "w": randf_range(-6, 6), "c": [Color("3dc860"), Color("1f8a3a"), Color("9aff5a")][randi() % 3], "life": randf_range(0.8, 1.3), "fall": true})
			for i in 10:
				add.call({"k": "spark", "v": Vector2.from_angle(randf() * TAU) * randf_range(40, 140), "s": 2.5, "c": Color("eaff70"), "life": randf_range(0.6, 1.1)})
		"bluefire":
			add.call({"k": "flash", "r": 32.0 * k, "c": Color("c8e4ff"), "life": 0.2})
			add.call({"k": "ring", "r0": 6.0, "r1": 95.0 * k, "w": 5.0, "c": Color("3d8aff"), "life": 0.5})
			for i in 22 + int(pw * 14.0):
				var a := back + randf_range(-1.9, 1.9)
				add.call({"k": "spark", "v": Vector2.from_angle(a) * randf_range(110, 320) * k, "s": randf_range(2, 4), "c": [Color("3d8aff"), Color("8ac8ff"), Color("ffffff")][randi() % 3], "life": randf_range(0.35, 0.8)})


# ---------------------------------------------------------------- proteção: voltar / sair do app sem querer
const MATCH_FILE := "user://partida.json"
var _save_soon := false


func in_match() -> bool:
	return st != St.MENU and st != St.OVER


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		on_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		# saiu do app (botão home, ligação, notificação): pausa e guarda a partida
		if what == NOTIFICATION_APPLICATION_PAUSED and net != null and net.server_ok:
			net.world_send({"t": "bg", "on": true})  # jogo minimizado: convites e mensagens viram notificação
		if in_match() and not bot:
			save_match()
			if mode != Mode.ONLINE and not paused:
				paused = true
				touches.clear()
				ui.show_screen("pause")
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		if in_match():
			save_match()
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if what == NOTIFICATION_APPLICATION_RESUMED and net != null and net.server_ok:
			net.world_send({"t": "bg", "on": false})
		# voltou para o app: reconecta logo ao servidor se a conexão caiu
		if net != null and net.keep_online:
			net.retry_wait = 0.5


func on_back() -> void:
	if ui.onb_active:
		return  # boas-vindas (Google e nome): não fecha pelo voltar
	if ui.has_modal():
		ui.close_modal()
		return
	var tn = ui.truco_node
	if tn != null and is_instance_valid(tn):
		tn.on_back()
		return
	if in_match():
		if ui.cur == "pause":
			ui._resume()
		else:
			paused = mode != Mode.ONLINE
			touches.clear()
			ui.show_screen("pause")
		return
	ui.menu_back()


func save_match() -> void:
	if mode == Mode.ONLINE or not in_match() or st == St.ROLL or st == St.STRIKE:
		return
	var bl := []
	for b in balls:
		bl.append([b.n, b.on, b.pos.x, b.pos.y])
	var d := {"mode": int(mode), "diff": diff, "players": players, "turn": turn, "groups": groups, "hand": ball_in_hand,
		"brk": break_shot, "cues": cue_ids, "balls": bl, "bet": bet_cur,
		"rg": regra, "ch": [chance_team, chance_owner], "bv": bonus_visit, "tt": turn_time}
	var f := FileAccess.open(MATCH_FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))


func clear_match() -> void:
	if FileAccess.file_exists(MATCH_FILE):
		DirAccess.remove_absolute(MATCH_FILE)


func _offer_resume() -> void:
	if splash_node != null and is_instance_valid(splash_node):
		get_tree().create_timer(0.5).timeout.connect(_offer_resume)
		return
	if in_match() or not FileAccess.file_exists(MATCH_FILE):
		return
	if ui.truco_node != null and is_instance_valid(ui.truco_node):
		return
	ui.confirm("PARTIDA EM ANDAMENTO", "Você saiu no meio de uma partida de sinuca.\nQuer continuar de onde parou?", "CONTINUAR", resume_match, "DESCARTAR", clear_match)


func resume_match() -> void:
	var txt := FileAccess.get_file_as_string(MATCH_FILE)
	var d = JSON.parse_string(txt)
	if not (d is Dictionary):
		clear_match()
		return
	ui.show_screen("")
	bet_resuming = true
	start_game(int(d.mode) as Mode, int(d.diff), d.players if int(d.mode) == Mode.TWO else [])
	bet_resuming = false
	bet_cur = int(d.get("bet", 0))
	players = d.players
	turn = int(d.turn)
	groups = [int(d.groups[0]), int(d.groups[1])]
	ball_in_hand = bool(d.hand)
	break_shot = bool(d.brk)
	if RULES.has(str(d.get("rg", ""))):
		regra = str(d.rg)
	var rch: Array = d.get("ch", [-1, -1])
	if rch.size() == 2:
		chance_team = int(rch[0])
		chance_owner = int(rch[1])
	bonus_visit = bool(d.get("bv", false))
	cue_ids = d.cues
	for e in d.balls:
		var b := get_ball(int(e[0]))
		if b.is_empty():
			continue
		b.on = bool(e[1])
		b.pos = Vector2(float(e[2]), float(e[3]))
		b.vel = Vector2.ZERO
		b.drop = -1.0
	banner_turn = -1
	begin_turn()
	say("Partida retomada!", 2.5)


func cushion_specs() -> Array:
	return [
		[Vector2(-HW + 26, -HH), Vector2(-21, -HH), Vector2(0, -1), 19.0, 2.0],
		[Vector2(21, -HH), Vector2(HW - 26, -HH), Vector2(0, -1), 2.0, 19.0],
		[Vector2(-HW + 26, HH), Vector2(-21, HH), Vector2(0, 1), 19.0, 2.0],
		[Vector2(21, HH), Vector2(HW - 26, HH), Vector2(0, 1), 2.0, 19.0],
		[Vector2(-HW, -HH + 26), Vector2(-HW, HH - 26), Vector2(-1, 0), 19.0, 19.0],
		[Vector2(HW, -HH + 26), Vector2(HW, HH - 26), Vector2(1, 0), 19.0, 19.0],
	]


var segs: Array = []


func build_segs() -> void:
	segs = []
	for c in cushion_specs():
		var a: Vector2 = c[0]
		var b: Vector2 = c[1]
		var nrm: Vector2 = c[2]
		var d := (b - a).normalized()
		var ab := a + nrm * 27.0 - d * float(c[3])
		var bb := b + nrm * 27.0 + d * float(c[4])
		segs.append([ab, a])
		segs.append([a, b])
		segs.append([b, bb])


# colisão com tabelas e bicos das caçapas (segmentos com pontas arredondadas)
func cushion_hit(b: Dictionary, p: Vector2, v: Vector2, real: bool) -> Array:
	if absf(p.x) < HW - R - 2.0 and absf(p.y) < HH - R - 2.0:
		return [p, v]
	if segs.is_empty():
		build_segs()
	for s in segs:
		var a: Vector2 = s[0]
		var ab: Vector2 = s[1] - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var q: Vector2 = a + ab * t
		var dv: Vector2 = p - q
		var dl := dv.length()
		if dl < R and dl > 0.0001:
			var n: Vector2 = dv / dl
			p = q + n * R
			var vn := v.dot(n)
			if vn < 0.0:
				var vn0 := -vn
				var vt: Vector2 = v - n * vn
				v = vt * 0.98 - n * vn * 0.8
				if real:
					play("rail", vn0 / 900.0)
					v = rail_spin(b, v, -n, vn0)
					if first_hit != -1:
						rail_after = true
	return [p, v]


func rail_spin(b: Dictionary, v: Vector2, n: Vector2, vn: float) -> Vector2:
	if b.n != 0:
		return v
	if absf(b.side) > 0.01:
		v += -n.orthogonal() * b.side * 0.32 * vn
		b.side *= 0.55
	if absf(b.top) > 0.01:
		v *= clampf(1.0 + 0.14 * b.top, 0.8, 1.2)
		b.top *= 0.5
	return v


func pocket_ball(b: Dictionary, pk: Vector2) -> void:
	if st == St.MENU:
		for k in 30:
			var p := Vector2(randf_range(-HW + 2 * R, HW - 2 * R), randf_range(-HH + 2 * R, HH - 2 * R))
			if free_spot(p, b.n):
				b.pos = p
				b.vel = Vector2.from_angle(randf() * TAU) * randf_range(250.0, 700.0)
				return
		b.pos = Vector2.ZERO
		return
	if OS.get_cmdline_user_args().has("--dbgpocket"):
		print("POCKET n=", b.n, " pos=", b.pos, " vel=", b.vel, " t=", sim_t)
	b.on = false
	b.vel = Vector2.ZERO
	b.drop = 0.0
	b.dpos = pk
	if b.n == 0:
		cue_pocketed = true
	else:
		pocketed.append(b.n)
		if st == St.ROLL and mode != Mode.TRAIN and (mode == Mode.TWO or (mode == Mode.AI and not ai[turn]) or (mode == Mode.ONLINE and shooter() == net_seat)):
			mission_event("pocket", 1)
			# 2ª bola da mesma tacada (conta 1 vez por tacada) — missão "2 bolas na mesma tacada"
			if pocketed.size() == 2:
				mission_event("multi", 1)
			stat_add("pockets", 1)
	play("pocket")
	vibrate(25)


func free_spot(p: Vector2, ignore: int = 0) -> bool:
	if absf(p.x) > HW - R or absf(p.y) > HH - R:
		return false
	for b in balls:
		if b.on and b.n != ignore and b.pos.distance_to(p) < 2.0 * R + 1.0:
			return false
	return true


func end_game(win_idx: int) -> void:
	perf_report()
	clear_match()
	winner = win_idx
	st = St.OVER
	xp_before = int(xp_norm())
	xp_raw_before = xp()
	lvl_before = player_level()
	var me_won0: bool = (win_idx == 0) if mode == Mode.AI else (win_idx == net_seat % 2)
	if mode == Mode.AI or mode == Mode.ONLINE:
		play("victory" if me_won0 else "lose")
	else:
		play("victory")
	save.played += 1
	if mode == Mode.AI:
		if win_idx == 0:
			var r: int = 50 + diff * 25
			save.coins += r
			eco(r, 0, "ia")
			save.wins += 1
			reward_txt = "+%d moedas" % r
		else:
			save.coins += 10
			eco(10, 0, "ia")
			save.losses += 1
			reward_txt = "+10 moedas"
	if mode == Mode.ONLINE:
		if win_idx == net_seat % 2:
			save.wins += 1
			save.coins += 60
			eco(60, 0, "online")
			reward_txt = "+60 moedas"
		else:
			save.losses += 1
			save.coins += 15
			eco(15, 0, "online")
			reward_txt = "+15 moedas"
	var me_won: bool = (win_idx == 0) if mode == Mode.AI else (win_idx == net_seat % 2)
	# o anfitrião avisa o servidor quem ganhou (o torneio usa isso para avançar a chave)
	if mode == Mode.ONLINE and net != null and net.is_host:
		net.world_send({"t": "mresult", "team": win_idx})
	if (mode == Mode.AI or mode == Mode.ONLINE) and me_won:
		play_victory()
	elif mode == Mode.ONLINE:
		play_loser_fx()
	if mode == Mode.AI or mode == Mode.ONLINE:
		var bt := bet_settle("win" if me_won else "lose")
		if bt != "":
			reward_txt += "\n" + bt
		record_match("sinuca", me_won, mode == Mode.ONLINE)
		mission_event("play", 1)
		mission_event("sinuca_play", 1)
		if me_won:
			mission_event("win", 1)
			mission_event("sinuca_win", 1)
		if mode == Mode.ONLINE:
			mission_event("online", 1)
			if me_won:
				mission_event("online_win", 1)
	write_save()
	if not bot:
		ui.show_over()


func resolve_shot() -> void:
	if mode == Mode.ONLINE:
		# zera giros que sobraram nas bolas paradas: os outros celulares recebem as bolas sem giro
		for b in balls:
			b.top = 0.0
			b.side = 0.0
			b.vel = Vector2.ZERO
	_resolve_core()
	if mode == Mode.ONLINE:
		net_send_state()


func _resolve_core() -> void:
	var cue := get_ball(0)
	if mode == Mode.TRAIN:
		if cue_pocketed:
			cue.on = true
			cue.drop = -1.0
			cue.pos = Vector2(-250, 0)
		var left := 0
		for b in balls:
			if b.on and b.n != 0:
				left += 1
		if left == 0:
			rack()
		begin_turn()
		return
	var me := shot_by
	var g: int = groups[me]
	var foul := false
	var wrong := false
	var why := ""
	if cue_pocketed:
		foul = true
		why = "Branca caiu!"
	elif first_hit == -1:
		foul = true
		why = "Não tocou em nenhuma bola!"
	elif g == -1:
		if first_hit == BLACK:
			foul = true
			why = "Bateu na 8 com a mesa aberta!"
	else:
		var need_black := rem_before == 0
		if need_black and first_hit != BLACK:
			foul = true
			wrong = true
			why = "Agora é só a preta!"
		elif not need_black and first_hit == BLACK:
			foul = true
			wrong = true
			why = "Bateu na 8 antes da hora!"
		elif not need_black and group_of(first_hit) != g:
			foul = true
			wrong = true
			why = "Bateu primeiro na bola do adversário!"
	# regra oficial (não vale na regra de bar nem na quebra): depois de tocar na bola certa,
	# alguma bola tem que cair ou bater na tabela. Evita a tacada "covarde" só encostando
	if not foul and regra != "bar" and not break_shot and first_hit != -1 and pocketed.is_empty() and not rail_after:
		foul = true
		why = "Nenhuma bola bateu na tabela depois do toque!"
	if pocketed.has(BLACK):
		if break_shot:
			var bk := get_ball(BLACK)
			bk.on = true
			bk.drop = -1.0
			bk.pos = Vector2(250, 0)
			for o in balls:
				if o.on and o.n != BLACK and o.pos.distance_to(bk.pos) < 2.0 * R:
					bk.pos.x += 2.0 * R
			pocketed.erase(BLACK)
		else:
			var legal := g != -1 and rem_before == 0 and not foul
			if legal and regra == "cantada" and called_pocket >= 0:
				var bk2 := get_ball(BLACK)
				if nearest_pocket(bk2.dpos) != called_pocket:
					legal = false
					say("A preta caiu em outra caçapa! Não era a cantada.", 4.0)
			if legal and regra == "bar" and chance_team < 0:
				# Regra de Bar: derrubou a preta junto com bola do adversário = ele ganha uma chance
				var opp_in := false
				for n in pocketed:
					if n != BLACK and n != 0 and group_of(n) == 1 - g:
						opp_in = true
				if opp_in and remaining(1 - g) > 0:
					chance_owner = me
					chance_team = 1 - me
					bonus_visit = false
					break_shot = false
					turn = 1 - me
					say("CHANCE! A preta caiu junto com bola de %s. Agora %s precisa matar TODAS as suas sem errar!" % [players[1 - me], players[1 - me]], 5.0)
					begin_turn()
					return
			end_game(me if legal else 1 - me)
			return
	if g == -1 and not foul:
		for n in pocketed:
			if n != BLACK:
				groups[me] = group_of(n)
				groups[1 - me] = 1 - group_of(n)
				g = groups[me]
				say("%s joga com as %s!" % [players[me], gname(g)], 3.0)
				break
	var scored := false
	for n in pocketed:
		if n != BLACK and (g == -1 or group_of(n) == g):
			scored = true
	# Regra de Bar: derrubou bola do adversário (mesmo matando a sua) = passa a vez
	var gave_opp := false
	if regra == "bar" and g != -1 and not break_shot:
		for n in pocketed:
			if n != BLACK and n != 0 and group_of(n) == 1 - g:
				gave_opp = true
	break_shot = false
	if cue_pocketed:
		cue.on = true
		cue.drop = -1.0
		cue.pos = Vector2(-250, 0)
		cue.vel = Vector2.ZERO
	if chance_team >= 0 and me == chance_team:
		# Regra de Bar: na chance, errou ou fez falta = perde; matou todas = ganha
		if foul or not scored:
			var w := chance_owner
			say("%s errou na chance! Vitória de %s." % [players[me], players[w]], 4.0)
			chance_team = -1
			end_game(w)
			return
		if remaining(g) == 0:
			say("%s matou todas na chance e virou o jogo!" % players[me], 4.0)
			chance_team = -1
			end_game(me)
			return
		say("Boa! Continua na chance: faltam %d" % remaining(g), 2.0)
		begin_turn()
		return
	if foul:
		turn = 1 - me
		var extra := ""
		if cue_pocketed or not wrong:
			ball_in_hand = true
			extra = " Bola na mão para %s." % players[turn]
		if wrong:
			var opp: int = 1 - int(groups[me])
			var low: Dictionary = {}
			for b in balls:
				if b.on and b.n != 0 and group_of(b.n) == opp:
					if low.is_empty() or b.n < low.n:
						low = b
			if not low.is_empty():
				var bp: Vector2 = POCK[0]
				for k in POCK:
					if low.pos.distance_to(k) < low.pos.distance_to(bp):
						bp = k
				low.on = false
				low.drop = 0.0
				low.dpos = bp
				extra += " Sai a bola %d de %s." % [low.n, players[turn]]
		if regra == "bar":
			bonus_visit = true
			extra += " %s tem 2 tacadas." % players[turn]
		say("Falta: %s%s" % [why, extra], 4.5)
	elif scored and gave_opp:
		bonus_visit = false
		turn = 1 - me
		say("Derrubou bola de %s: passa a vez (regra de bar)" % players[1 - me], 3.0)
	elif scored:
		if msg_t <= 0.0:
			say("Boa! Joga de novo", 2.0)
	elif regra == "bar" and bonus_visit and not gave_opp:
		# Regra de Bar: errou, mas ainda tinha a 2ª tacada da falta do adversário
		bonus_visit = false
		say("%s ainda tem a 2ª tacada!" % players[me], 2.5)
	else:
		bonus_visit = false
		turn = 1 - me
	if net_auto and net4:
		print("RES4 shooter=", shooter(), " bot=", bot_seats.has(shooter()), " team=", me, " g=", g, " pk=", pocketed, " first=", first_hit, " foul=", foul, " scored=", scored, " -> turn=", turn)
	begin_turn()


# ---------------------------------------------------------------- online
func net_snapshot() -> Dictionary:
	var arr := []
	for b in balls:
		arr.append([b.n, b.on, b.pos, b.drop, b.dpos])
	return {"b": arr, "turn": turn, "g": groups, "h": ball_in_hand, "bs": break_shot, "msg": msg if msg_t > 0.0 else "", "mt": msg_t, "over": st == St.OVER, "w": winner,
		"mem": tm_member, "lt": last_team, "cues": cue_ids, "sn": seat_names, "bots": bot_seats,
		"rg": regra, "ch": [chance_team, chance_owner], "bv": bonus_visit, "tt": turn_time}


func net_checksum() -> float:
	var s := 0.0
	for b in balls:
		s += (b.pos.x * 7.0 + b.pos.y * 13.0 + float(b.n)) * (1.0 if b.on else 0.0) + (0.5 if b.on else 0.0)
	return snappedf(s, 0.01)


func net_send_state() -> void:
	net.send_state(net_snapshot())
	if net_auto:
		print("NET host snap turn=", turn, " sum=", net_checksum(), " over=", st == St.OVER)


func net_apply(s: Dictionary) -> void:
	var pre := net_checksum()
	turn_time = int(s.get("tt", 20))
	# mesma ordem de bolas do anfitrião (a física depende da ordem)
	var ordered: Array = []
	for e in s.b:
		var bo := get_ball(int(e[0]))
		if not bo.is_empty():
			ordered.append(bo)
	if ordered.size() == balls.size():
		balls = ordered
	for e in s.b:
		var b := get_ball(int(e[0]))
		if b.is_empty():
			continue
		var on: bool = e[1]
		var was_on: bool = b.on
		if on:
			if not b.on:
				b.drop = -1.0
			b.on = true
		else:
			if b.on:
				b.drop = 0.0
				b.dpos = e[4]
			b.on = false
		# se a bola estava em outro lugar aqui, desliza até a posição certa em vez de "teleportar"
		if on and was_on:
			var off: Vector2 = (b.pos as Vector2) - (e[2] as Vector2)
			if off.length() > 0.5 and off.length() < 900.0:
				b["voff"] = off
		b.pos = e[2]
		b.vel = Vector2.ZERO
		b.top = 0.0
		b.side = 0.0
	turn = int(s.turn)
	groups = s.g
	ball_in_hand = s.h
	break_shot = s.bs
	if s.has("rg") and RULES.has(str(s.rg)):
		regra = str(s.rg)
	var ch: Array = s.get("ch", [-1, -1])
	if ch.size() == 2:
		chance_team = int(ch[0])
		chance_owner = int(ch[1])
	bonus_visit = bool(s.get("bv", false))
	net_wait = false
	net_pending = {}
	if str(s.msg) != "":
		say(str(s.msg), float(s.mt))
	if net_auto:
		print("NET join snap turn=", turn, " sum=", net_checksum(), " pre=", pre, " over=", s.over)
	if s.has("cues"):
		cue_ids = s.cues
	if s.has("sn") and not (s.sn as Array).is_empty():
		seat_names = s.sn
		bot_seats = s.get("bots", [])
	if s.over:
		end_game(int(s.w))
	else:
		begin_turn()
		if s.has("mem"):
			tm_member = s.mem
			last_team = int(s.lt)
		if net_auto and net4:
			print("GUEST4 turn=", turn, " shooter=", shooter(), " seat=", net_seat)
		if not net_shot_q.is_empty():
			var q := net_shot_q
			net_shot_q = {}
			net_remote_shot(q)


# ---- online 2x2 (4 jogadores). Assento = peer - 1; times: assentos pares x ímpares
func net_start4(is_host: bool, plist: Array, my_peer: int) -> void:
	seat_names = ["IA GoScripts", "IA GoScripts", "IA GoScripts", "IA GoScripts"]
	bot_seats = [0, 1, 2, 3]
	var peers := {}
	for p in plist:
		var s := int(p.peer) - 1
		if s >= 0 and s < 4:
			seat_names[s] = str(p.name)
			bot_seats.erase(s)
			if int(p.peer) != 1:
				peers[s] = int(p.peer)
	net_seat = my_peer - 1
	if net_auto:
		print("START4 ", save.pcode, " seat=", net_seat, " names=", seat_names, " bots=", bot_seats)
	if net_game == "truco":
		if is_host:
			ui.open_truco_net("host", {"names": seat_names.duplicate(), "peers": peers})
		else:
			ui.open_truco_net("guest", {})
		return
	if not is_host:
		ui.online_status("Mesa montada! Esperando o anfitrião...")
		return
	net4 = true
	ui.show_screen("")
	var own4 := net_owner
	if own4 < 0 or own4 > 3 or bot_seats.has(own4):
		var hs := []
		for k in 4:
			if not bot_seats.has(k):
				hs.append(k)
		own4 = hs[randi() % hs.size()]
	var tf4 := _table_felt(own4)
	felt_override = tf4
	apply_felt()
	start_game(Mode.ONLINE, 2, ["%s & %s" % [seat_names[0], seat_names[2]], "%s & %s" % [seat_names[1], seat_names[3]]])
	cue_ids = [str(save.cue), random_ai_cue(), random_ai_cue(), random_ai_cue()]
	# o dono da mesa desta partida quebra o triângulo
	turn = own4 % 2
	tm_member = [1, 1]
	tm_member[turn] = 1 - own4 / 2
	last_team = -1
	banner_turn = -1
	say("Mesa de %s! %s começa quebrando o triângulo." % [seat_names[own4], seat_names[own4]], 3.5)
	begin_turn()
	var sn := net_snapshot()
	sn["names"] = players
	sn["felt"] = tf4
	sn["n4"] = true
	net.send_start(sn)


func net_hello4(peer: int, d: Dictionary) -> void:
	var s := peer - 1
	if net4 and s >= 0 and s < cue_ids.size():
		cue_ids[s] = cue_by_id(str(d.get("cue", "classico"))).id


func net_peer_dropped(peer: int) -> void:
	var s := peer - 1
	var tn = ui.truco_node
	if tn != null and is_instance_valid(tn) and tn.netmode == "host":
		tn.seat_dropped(peer)
		return
	if net4 and s >= 0 and s < 4 and not bot_seats.has(s):
		bot_seats.append(s)
		say("%s saiu. A IA GoScripts assume o lugar." % str(seat_names[s]), 3.0)
		seat_names[s] = "IA GoScripts"
		if net.is_host:
			net_send_state()


func net_start_match() -> void:
	if net_game == "truco":
		ui.open_truco_net("host", net_peer_name)
		net.send_tstart({"name": my_name()})
		return
	net_seat = 0
	ui.show_screen("")
	var own := net_owner if net_owner == 0 or net_owner == 1 else randi() % 2
	var tf := _table_felt(own)
	felt_override = tf
	apply_felt()
	start_game(Mode.ONLINE, 1, [my_name(), net_peer_name])
	cue_ids = [str(save.cue), net_peer_cue]
	# quem é o dono da mesa desta partida quebra o triângulo
	turn = own
	banner_turn = -1
	say("Mesa de %s! %s começa quebrando o triângulo." % [players[own], players[own]], 3.5)
	begin_turn()
	var sn := net_snapshot()
	sn["names"] = players
	sn["cues"] = cue_ids
	sn["felt"] = tf
	net.send_start(sn)


func net_client_start(s: Dictionary) -> void:
	net_seat = 1
	net4 = bool(s.get("n4", false))
	if net4:
		net_seat = net.my_peer - 1
	ui.show_screen("")
	felt_override = str(s.get("felt", ""))
	var ok := false
	for f in FELTS:
		if f.id == felt_override.get_slice("~", 0):
			ok = true
	if not ok:
		felt_override = ""
	apply_felt()
	start_game(Mode.ONLINE, 1, s.get("names", []))
	var cs: Array = s.get("cues", [])
	if cs.size() == 2:
		cue_ids = [cue_by_id(str(cs[0])).id, cue_by_id(str(cs[1])).id]
	if net_auto:
		print("NET join cues=", cue_ids, " felt=", felt_def().id, " players=", players, " turn=", s.turn)
	net_apply(s)


func net_receive_state(s: Dictionary) -> void:
	if mode != Mode.ONLINE or st == St.MENU:
		return
	if st == St.ROLL and net_wait:
		net_apply(s)
	elif st == St.ROLL or st == St.STRIKE:
		net_pending = s
	else:
		net_apply(s)


func net_remote_shot(d: Dictionary) -> void:
	if mode == Mode.ONLINE and (st == St.ROLL or st == St.STRIKE):
		# ainda terminando a tacada anterior aqui: guarda e joga assim que chegar o estado do anfitrião
		net_shot_q = d
		return
	if mode != Mode.ONLINE or st != St.AIM or shooter() == net_seat:
		if net_auto:
			print("SHOT IGNORADO st=", st, " shooter=", shooter(), " seat=", net_seat)
		return
	net_tgt = {}
	var cue := get_ball(0)
	# ANTI-TRAPAÇA: tudo que vem de quem tacou é conferido contra o taco dele e o estado da mesa
	# daqui. Se passar do limite, a tacada é corrigida para o máximo permitido e a conta é marcada.
	var bad: Array = []
	var cdef := turn_cue_def()
	var max_p := float(cdef.pow)
	var max_s := float(cdef.spin)
	var sps := float(d.get("sps", max_p))
	var sss := float(d.get("sss", max_s))
	if sps > max_p + 0.001 or sss > max_s + 0.001:
		bad.append("força/efeito acima do taco")
	var pw := float(d.get("pw", 0.0))
	if pw < -0.001 or pw > 1.001 or is_nan(pw):
		bad.append("força inválida")
	pw = clampf(pw if not is_nan(pw) else 0.0, 0.0, 1.0)
	var spv: Vector2 = d.get("sp", Vector2.ZERO) if d.get("sp") is Vector2 else Vector2.ZERO
	if spv.length() > 1.05:
		bad.append("efeito inválido")
		spv = spv.limit_length(1.0)
	var cp: Vector2 = d.get("cp", cue.pos) if d.get("cp") is Vector2 else cue.pos
	if not (bool(d.get("h", false)) and ball_in_hand) and cp.distance_to(cue.pos) > 6.0:
		# sem bola na mão a branca não pode "pular" de lugar
		bad.append("moveu a branca")
		cp = cue.pos
	aim_angle = float(d.a)
	power = clampf(float(d.get("p", 0.0)), 0.0, 1.0)
	spin = spv
	# a posição da branca vem de quem tacou (bola na mão, saída etc.)
	cue.pos = cp
	touches.clear()
	shot_pow = minf(sps, max_p)
	shot_spin = minf(sss, max_s)
	net_call = clampi(int(d.get("ck", -1)), -1, POCK.size() - 1)
	shoot(pw, true)
	# confere a velocidade pronta que veio junto com o que o taco permite
	var lp := launch_params()
	if d.has("lv") and d.lv is Vector2:
		var lv: Vector2 = d.lv
		var vmax := Vector2(lp.v).length() * 1.02 + 3.0
		var tmax := absf(float(lp.t)) + 0.05
		var smax := absf(float(lp.s)) + 0.05
		if lv.length() > vmax or absf(float(d.get("lt", 0.0))) > tmax or absf(float(d.get("ls", 0.0))) > smax:
			bad.append("velocidade acima do taco")
			launch_pre = lp
		else:
			launch_pre = {"v": lv, "t": float(d.lt), "s": float(d.ls), "ang": float(d.get("la", d.a))}
	if not bad.is_empty():
		print("anti-trapaça: ", bad)
		if safety != null and net != null:
			net.send_cheat(safety.code_of_peer(int(d.get("_from", 0))), ", ".join(bad))


func net_remote_aim(d: Dictionary) -> void:
	if mode != Mode.ONLINE or st != St.AIM or shooter() == net_seat:
		return
	# guarda o alvo; o movimento é suavizado a cada quadro em net_tick
	net_tgt = d


# ---------------------------------------------------------------- queda e volta para a partida
func _truco_net():
	var tn = ui.truco_node if ui != null else null
	if tn != null and is_instance_valid(tn) and tn.netmode != "":
		return tn
	return null


func net_match_live() -> bool:
	var tn = _truco_net()
	if tn != null:
		return tn.phase != "over"
	return mode == Mode.ONLINE and st != St.MENU and st != St.OVER


func net_self_away(on: bool) -> void:
	self_away = on


func net_opp_away(nm: String, secs: int) -> void:
	opp_away_name = nm if nm != "" else net_peer_name
	opp_away_t = float(secs)


func net_opp_back(nm: String) -> void:
	opp_away_t = 0.0
	var who := nm if nm != "" else opp_away_name
	if _truco_net() != null:
		ui.say("%s voltou para a partida!" % who, 3.0)
	else:
		say("%s voltou para a partida!" % who, 2.5)


# app aberto de novo depois de cair: pergunta se quer voltar
func net_offer_rejoin(m: Dictionary) -> void:
	if splash_node != null and is_instance_valid(splash_node):
		get_tree().create_timer(0.6).timeout.connect(net_offer_rejoin.bind(m))
		return
	var g := str(m.get("game", "sinuca"))
	if int(m.get("seats", 2)) == 4:
		# 2x2: com o app fechado a mesa de 4 se perdeu; só dá pra voltar se a internet caiu com o jogo aberto
		net.rejoin_answer(false)
		return
	if g.begins_with("truco") and str(m.get("role", "")) == "host":
		# a mesa de truco ficava no seu celular e se perdeu ao fechar o app: não tem como continuar
		net.rejoin_answer(false)
		return
	if net.rejoin_offer.is_empty():
		return
	if net_auto:
		print("TEST rejoin offer ", m)
		net.rejoin_answer(true)
		return
	var secs := int(m.get("secs", 60))
	var nm := str(m.get("name", ""))
	ui.close_modal()
	ui.confirm("VOLTAR PARA A PARTIDA?", "Sua conexão caiu no meio de uma partida de %s%s.\nSua vaga fica guardada por mais %d segundos." % ["TRUCO" if g.begins_with("truco") else "SINUCA", (" contra " + nm) if nm != "" else "", secs], "VOLTAR", func():
		ui.close_modal()
		net.rejoin_answer(true), "SAIR (perde a partida)", func():
		ui.close_modal()
		net.rejoin_answer(false))


func net_rejoined(was_live: bool) -> void:
	self_away = false
	opp_away_t = 0.0
	var tn = _truco_net()
	if net_game == "truco":
		if tn == null and not net.is_host:
			ui.open_truco_net("guest", {})  # a mesa chega em instantes (o anfitrião manda sozinho)
		ui.say("Você voltou para a partida!", 3.0)
		return
	# sinuca: quem ficou manda a partida do jeito que está
	net.ask_state()
	if was_live:
		say("Conexão de volta!", 2.0)


func net_can_send_state() -> bool:
	if _truco_net() != null:
		return false
	if mode != Mode.ONLINE or st == St.MENU or st == St.STRIKE:
		return false
	if st == St.ROLL:
		# convidado esperando o resultado de um anfitrião que caiu: se as bolas já pararam, pode mandar
		for b in balls:
			if b.on and (b.vel as Vector2).length_squared() > 1.0:
				return false
		return not net.is_host
	return true


func net_full_snapshot() -> Dictionary:
	var sn := net_snapshot()
	if net_auto:
		print("TEST send state seat=", net_seat, " sum=", net_checksum())
	sn["names"] = players
	sn["cues"] = cue_ids
	sn["felt"] = felt_override
	return sn


func net_resync(sn: Dictionary) -> void:
	if net_auto:
		print("TEST resync host=", net.is_host, " live=", mode == Mode.ONLINE and st != St.MENU)
	if mode == Mode.ONLINE and st != St.MENU:
		if st == St.ROLL or st == St.STRIKE:
			net_pending = sn
		else:
			net_apply(sn)
		if net_auto:
			print("TEST resynced seat=", net_seat, " sum=", net_checksum())
		return
	if net.is_host:
		# o anfitrião fechou o app: monta a partida de novo com o que o outro tinha
		net_seat = 0
		ui.close_modal()
		ui.show_screen("")
		felt_override = str(sn.get("felt", ""))
		apply_felt()
		var nm: Array = sn.get("names", [my_name(), net_peer_name])
		start_game(Mode.ONLINE, 1, nm)
		var cs: Array = sn.get("cues", [])
		if cs.size() == 2:
			cue_ids = [cue_by_id(str(cs[0])).id, cue_by_id(str(cs[1])).id]
		net_apply(sn)
	else:
		ui.close_modal()
		net_client_start(sn)
	say("Você voltou para a partida!", 2.5)
	if net_auto:
		print("TEST resynced seat=", net_seat, " sum=", net_checksum(), " names=", players)


# minha conexão caiu e não deu para voltar a tempo: a partida acabou (conta como derrota)
func net_lost_self() -> void:
	var tn = _truco_net()
	var msg := "Sua conexão caiu e não deu para voltar a tempo. A partida acabou."
	var bt := ""
	if bet_cur > 0:
		bt = "\n" + bet_settle("lose")
	if tn != null:
		ui.close_truco()
	elif mode == Mode.ONLINE and st != St.MENU:
		go_menu()
	ui.say(msg + bt, 5.0)


func net_lost(why: String = "") -> void:
	var tn = ui.truco_node if ui != null else null
	if tn != null and is_instance_valid(tn) and tn.netmode != "":
		var was_over: bool = tn.phase == "over"
		if not was_over:
			var bt := _bet_on_leave()
			ui.close_truco()
			ui.say((why if why != "" else "O adversário saiu da partida.") + bt)
		return
	if mode == Mode.ONLINE and st != St.MENU:
		var was_over := st == St.OVER
		var bt2 := "" if was_over else _bet_on_leave()
		go_menu()
		if not was_over:
			ui.say((why if why != "" else "O adversário saiu da partida.") + bt2)
	elif ui != null:
		ui.online_status("Conexão encerrada.")
	if net_auto:
		print("NET connection lost")
		get_tree().quit()


func net_tick(delta: float) -> void:
	if mode != Mode.ONLINE or net == null or not net.active:
		return
	net_wait_t = (net_wait_t + delta) if (st == St.ROLL and net_wait) else 0.0
	if st == St.AIM and shooter() != net_seat and not net_tgt.is_empty():
		var k := 1.0 - exp(-delta * 16.0)
		aim_angle = lerp_angle(aim_angle, float(net_tgt.a), k)
		power = lerpf(power, float(net_tgt.p), k)
		spin = spin.lerp(net_tgt.sp, k)
		if bool(net_tgt.h) and ball_in_hand:
			var cb := get_ball(0)
			cb.pos = cb.pos.lerp(net_tgt.cp, k)
	if human_turn():
		net_aim_t += delta
		if net_aim_t > 0.033:
			net_aim_t = 0.0
			net.send_aim({"a": aim_angle, "p": power, "sp": spin, "cp": get_ball(0).pos, "h": ball_in_hand})
		if net_auto:
			net_auto_t += delta
			if net_auto_t > 0.8:
				net_auto_t = 0.0
				var tg := target_balls()
				var cue := get_ball(0)
				if not tg.is_empty():
					var t: Dictionary = tg[randi() % tg.size()]
					aim_angle = (t.pos - cue.pos).angle() + randf_range(-0.08, 0.08)
				power = 0.55
				shoot(0.6)
	if net_auto and OS.get_cmdline_user_args().has("--tourquick"):
		if net.is_host and net.snaps >= 2 and st == St.AIM and not net4:
			print("TOURQUICK end seat=", net_seat)
			end_game(randi() % 2)
			net_send_state()
	if net_auto and OS.get_cmdline_user_args().has("--rematchtest"):
		rm_t += delta
		if net.is_host and net.snaps >= 3 and st == St.AIM and rm_n < 3:
			rm_n += 1
			net.snaps = 0
			end_game(0)
			net_send_state()
		if st == St.OVER and rm_t > 2.0 and ui.cur == "over" and not ui.over_rematch.disabled:
			rm_t = 0.0
			print("REMATCH ask seat=", net_seat)
			ui._rematch()
		if st != St.OVER:
			rm_t = 0.0
	if net_auto and OS.get_cmdline_user_args().has("--long"):
		net_dbg_t += delta
		if net_dbg_t > 1.0:
			net_dbg_t = 0.0
			print("ST seat=", net_seat, " st=", st, " shooter=", shooter(), " bots=", bot_seats, " cue_on=", get_ball(0).on, " cue_vis=", cue_s.visible, " snaps=", net.snaps)
		return
	if net_auto and net_match_live():
		# testes de queda: --dropat=S derruba a internet; --killat=S fecha o app
		drop_test_t += delta
		for a9 in OS.get_cmdline_user_args():
			if a9.begins_with("--dropat=") and not drop_done and drop_test_t > float(a9.substr(9)):
				drop_done = true
				print("TEST drop seat=", net_seat, " sum=", net_checksum())
				net.ws.close()
			if a9.begins_with("--killat=") and drop_test_t > float(a9.substr(9)):
				print("TEST kill seat=", net_seat, " sum=", net_checksum())
				get_tree().quit()
	var hold := 0.0
	for a8 in OS.get_cmdline_user_args():
		if a8.begins_with("--hold="):
			hold = float(a8.substr(7))
	if net_auto and net.snaps >= 8 and st == St.AIM and opp_away_t <= 0.0 and not self_away and drop_test_t >= hold:
		net_auto_t += delta
		if net_auto_t > 1.5:
			print("NET done snaps=", net.snaps)
			get_tree().quit()


# ---------------------------------------------------------------- IA
func seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


func path_clear_on(sb: Array, a: Vector2, b: Vector2, ignore: Array) -> bool:
	for o in sb:
		if o.on and not ignore.has(o.n):
			if seg_dist(o.pos, a, b) < 2.0 * R * 0.97:
				return false
	return true


func targets_on(sb: Array, grp: int) -> Array:
	var res: Array = []
	for b in sb:
		if b.on and b.n != 0 and b.n != BLACK:
			if grp == -1 or group_of(b.n) == grp:
				res.append(b)
	if res.is_empty():
		for b in sb:
			if b.n == BLACK and b.on:
				res.append(b)
	return res


func candidates_on(sb: Array, cpos: Vector2, grp: int) -> Array:
	var out: Array = []
	for tb in targets_on(sb, grp):
		for pk in AIMP:
			var dbp: Vector2 = pk - tb.pos
			var d_bp := dbp.length()
			if d_bp < 1.0:
				continue
			dbp /= d_bp
			var ghost: Vector2 = tb.pos - dbp * (2.0 * R)
			if absf(ghost.x) > HW - R or absf(ghost.y) > HH - R:
				continue
			var cg := ghost - cpos
			var d_cg := cg.length()
			if d_cg < 1.0:
				continue
			var dcg := cg / d_cg
			var cut := dcg.dot(dbp)
			if cut < 0.3:
				continue
			if not path_clear_on(sb, cpos, ghost, [0, tb.n]):
				continue
			if not path_clear_on(sb, tb.pos, pk, [0, tb.n]):
				continue
			out.append({
				"score": d_cg + d_bp * 1.2 + (1.0 - cut) * 600.0,
				"angle": dcg.angle(),
				"power": clampf(0.22 + (d_cg + d_bp) / 1900.0, 0.3, 0.95),
			})
	out.sort_custom(func(x, y): return x.score < y.score)
	return out


func best_shot_on(sb: Array, cpos: Vector2, grp: int) -> Dictionary:
	var c := candidates_on(sb, cpos, grp)
	if not c.is_empty():
		return c[0]
	var tgs := targets_on(sb, grp)
	if tgs.is_empty():
		return {"score": 5000.0, "angle": 0.0, "power": 0.5}
	var nearest: Dictionary = tgs[0]
	for tb in tgs:
		if tb.pos.distance_to(cpos) < nearest.pos.distance_to(cpos):
			nearest = tb
	return {"score": 5000.0, "angle": (nearest.pos - cpos).angle(), "power": 0.5}


func best_shot(cpos: Vector2) -> Dictionary:
	var grp: int = -1 if mode == Mode.TRAIN else int(groups[turn])
	return best_shot_on(balls, cpos, grp)


# ---- simulação (IA difícil): roda a física numa cópia da mesa
func sim_copy() -> Array:
	var out: Array = []
	for b in balls:
		out.append({"n": b.n, "pos": b.pos, "vel": Vector2.ZERO, "on": b.on})
	return out


func sim_run(sb: Array, angle: float, pw: float) -> Dictionary:
	var cue: Dictionary = {}
	for b in sb:
		if b.n == 0:
			cue = b
	cue.vel = Vector2.from_angle(angle) * (150.0 + pow(pw, 1.5) * (MAXV - 150.0))
	var first := -1
	var pk_list: Array = []
	var cue_in := false
	var dt := 1.0 / 150.0
	var n := sb.size()
	for step in 150 * 6:
		var any := false
		for b in sb:
			if not b.on:
				continue
			var v: Vector2 = b.vel
			if v == Vector2.ZERO:
				continue
			any = true
			var p: Vector2 = b.pos + v * dt
			var sp := v.length()
			var ns := maxf(0.0, sp - (110.0 + sp * 0.32) * dt)
			if ns < 4.0:
				v = Vector2.ZERO
			else:
				v *= ns / sp
			var ch := cushion_hit(b, p, v, false)
			p = ch[0]
			v = ch[1]
			b.pos = p
			b.vel = v
			var caught := false
			for k in POCK.size():
				var dd: float = p.distance_to(POCK[k])
				var pr: float = PR_CORNER if k < 4 else PR_SIDE
				if dd < pr:
					caught = true
					break
			if not caught and (absf(p.x) > HW + 40.0 or absf(p.y) > HH + 40.0):
				caught = true
			if caught:
				b.on = false
				b.vel = Vector2.ZERO
				if b.n == 0:
					cue_in = true
				else:
					pk_list.append(b.n)
		if not any:
			break
		for i in n:
			var a: Dictionary = sb[i]
			if not a.on:
				continue
			for j in range(i + 1, n):
				var b: Dictionary = sb[j]
				if not b.on:
					continue
				if a.vel == Vector2.ZERO and b.vel == Vector2.ZERO:
					continue
				var d: Vector2 = b.pos - a.pos
				var d2 := d.length_squared()
				if d2 < 4.0 * R * R and d2 > 0.0001:
					var dist := sqrt(d2)
					var nrm := d / dist
					var ov := 2.0 * R - dist
					a.pos -= nrm * ov * 0.5
					b.pos += nrm * ov * 0.5
					var vn: float = (b.vel - a.vel).dot(nrm)
					if vn < 0.0:
						var jj := -(1.0 + 0.96) * vn / 2.0
						a.vel -= nrm * jj
						b.vel += nrm * jj
						if first == -1:
							if a.n == 0:
								first = b.n
							elif b.n == 0:
								first = a.n
	return {"pocketed": pk_list, "cue_in": cue_in, "first": first}


func eval_outcome(res: Dictionary, sb: Array) -> float:
	var g: int = groups[turn]
	var need_black := g != -1 and remaining(g) == 0
	var own := 0
	var opp := 0
	var black_in := false
	var g_after := g
	for n in res.pocketed:
		if n == BLACK:
			black_in = true
		elif g == -1:
			own += 1
			if g_after == -1:
				g_after = group_of(n)
		elif group_of(n) == g:
			own += 1
		else:
			opp += 1
	var fh: int = res.first
	var foul := false
	if res.cue_in or fh == -1:
		foul = true
	elif g == -1:
		if fh == BLACK:
			foul = true
	elif need_black:
		if fh != BLACK:
			foul = true
	elif group_of(fh) != g:
		foul = true
	if black_in:
		if need_black and not foul:
			return 20000.0
		return -20000.0
	if foul:
		return -1100.0 - (300.0 if res.cue_in else 0.0) - opp * 100.0
	var score := own * 380.0 - opp * 200.0
	var cue_pos := Vector2.ZERO
	for b in sb:
		if b.n == 0 and b.on:
			cue_pos = b.pos
	if own > 0:
		var nxt := best_shot_on(sb, cue_pos, g_after)
		score += clampf(700.0 - float(nxt.score) * 0.4, 0.0, 450.0)
	else:
		var og := (1 - g_after) if g_after != -1 else -1
		var nxt2 := best_shot_on(sb, cue_pos, og)
		score -= clampf(700.0 - float(nxt2.score) * 0.4, 0.0, 450.0) * 0.8
	return score


func hard_prepare() -> void:
	var g: int = groups[turn]
	var cue := get_ball(0)
	var cands := candidates_on(balls, cue.pos, g)
	hard_cands = []
	var top := mini(cands.size(), 6)
	for i in top:
		var c: Dictionary = cands[i]
		hard_cands.append({"angle": c.angle, "power": c.power})
		if i < 3:
			hard_cands.append({"angle": c.angle, "power": minf(1.0, c.power + 0.22)})
			hard_cands.append({"angle": c.angle, "power": maxf(0.25, c.power - 0.12)})
	var tgs := targets_on(balls, g)
	tgs.sort_custom(func(x, y): return x.pos.distance_to(cue.pos) < y.pos.distance_to(cue.pos))
	for i in mini(tgs.size(), 2):
		var tb: Dictionary = tgs[i]
		hard_cands.append({"angle": (tb.pos - cue.pos).angle(), "power": 0.3})
	hard_best = {"score": -1e9, "angle": 0.0, "power": 0.5}
	hard_i = 0


func hard_eval_one() -> void:
	var cand: Dictionary = hard_cands[hard_i]
	hard_i += 1
	var sb := sim_copy()
	var res := sim_run(sb, cand.angle, cand.power)
	var sc := eval_outcome(res, sb)
	if sc > hard_best.score:
		hard_best = {"score": sc, "angle": cand.angle, "power": cand.power}


func cur_diff() -> int:
	if bot and duel and turn == 0:
		return 1
	return diff


var ai_total := 0.0


# plano de emergência da IA: mira na bola dela mais perto e taca com força média
func _ai_safe_plan() -> Dictionary:
	var cue := get_ball(0)
	var g: int = groups[turn]
	var best_d := 1e9
	var tgt: Vector2 = Vector2(1, 0) * 100.0 + (cue.pos as Vector2)
	for b in balls:
		if not b.on or b.n == 0:
			continue
		var mine: bool = (g == -1 and b.n != BLACK) or (g != -1 and remaining(g) > 0 and group_of(b.n) == g) or (g != -1 and remaining(g) == 0 and b.n == BLACK)
		if not mine:
			continue
		var d: float = cue.pos.distance_to(b.pos)
		if d < best_d:
			best_d = d
			tgt = b.pos as Vector2
	return {"angle": (tgt - (cue.pos as Vector2)).angle(), "power": 0.6}


func _ai_plan_ok() -> bool:
	if not (ai_plan is Dictionary) or not ai_plan.has("angle") or not ai_plan.has("power"):
		return false
	return not is_nan(float(ai_plan.angle)) and not is_nan(float(ai_plan.power)) and not is_inf(float(ai_plan.angle))


func ai_update() -> void:
	if mode == Mode.TRAIN or not cur_ai() or (paused and mode != Mode.ONLINE):
		return
	if mode == Mode.ONLINE and (opp_away_t > 0.0 or self_away):
		return  # 2x2: alguém caiu, a IA também espera
	ai_t += DT
	ai_total += DT
	# vigia: a IA nunca pode travar a partida. Passou de 14s sem tacar = tacada segura na hora
	if ai_total > 14.0:
		if ball_in_hand:
			ball_in_hand = false
		if not _ai_plan_ok():
			ai_plan = _ai_safe_plan()
		aim_angle = float(ai_plan.angle)
		power = clampf(float(ai_plan.power), 0.3, 1.0)
		print("IA: vigia forçou a tacada (fase ", ai_phase, ")")
		shoot(power)
		return
	if ai_phase == 1 or ai_phase == 2:
		if not _ai_plan_ok():
			ai_plan = _ai_safe_plan()
	var diff := cur_diff()
	match ai_phase:
		0:
			if ai_t > 0.5:
				var cue := get_ball(0)
				if break_shot:
					ai_plan = {"angle": randfn(0.0, 0.02), "power": 0.97 if diff < 2 else 1.0}
					ai_phase = 1
					ai_t = 0.0
					return
				if ball_in_hand:
					var bp: Vector2 = cue.pos
					var bs := 1e9
					var tries := 160 if diff == 2 else 60
					for k in tries:
						var p := Vector2(randf_range(-HW + 2 * R, HW - 2 * R), randf_range(-HH + 2 * R, HH - 2 * R))
						if not free_spot(p, 0):
							continue
						var s := best_shot(p)
						if s.score < bs:
							bs = s.score
							bp = p
					cue.pos = bp
					ball_in_hand = false
				if diff == 2:
					hard_prepare()
					ai_phase = 3
				else:
					ai_plan = best_shot(cue.pos)
					var noise: float = [0.05, 0.02][diff]
					ai_plan.angle += randfn(0.0, noise)
					ai_plan.power = clampf(ai_plan.power + randfn(0.0, 0.03 + 0.03 * (1 - diff)), 0.2, 1.0)
					if diff == 0 and randf() < 0.2:
						ai_plan.angle += randfn(0.0, 0.2)
					ai_phase = 1
				ai_t = 0.0
		3:
			if eval_budget > 0:
				eval_budget -= 1
				if hard_i < hard_cands.size():
					hard_eval_one()
				if hard_i >= hard_cands.size():
					if hard_cands.is_empty():
						ai_plan = best_shot(get_ball(0).pos)
					else:
						ai_plan = {
							"angle": hard_best.angle + randfn(0.0, 0.0025),
							"power": clampf(hard_best.power + randfn(0.0, 0.012), 0.2, 1.0),
						}
					ai_phase = 1
					ai_t = 0.0
		1:
			var df := angle_difference(aim_angle, ai_plan.angle)
			var step := 2.2 * DT
			if absf(df) <= step:
				aim_angle = ai_plan.angle
				if ai_t > 0.35:
					ai_phase = 2
					ai_t = 0.0
			else:
				aim_angle += signf(df) * step
		2:
			power = minf(ai_plan.power, ai_t * 1.5)
			if power >= ai_plan.power:
				shoot(power)


# ---------------------------------------------------------------- entrada
func _input(e) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			touch_down(e.index, e.position)
		else:
			touch_up(e.index, e.position)
	elif e is InputEventScreenDrag:
		touch_move(e.index, e.position)


func bar_rect() -> Rect2:
	return Rect2(vw - 90.0, 150.0, 56.0, 450.0)


func spin_center() -> Vector2:
	return Vector2(vw - 62.0, 76.0)


func spin_big_center() -> Vector2:
	return Vector2(vw / 2.0, 318.0)


func spin_reset_rect() -> Rect2:
	return Rect2(vw / 2.0 - 230.0, 562.0, 210.0, 56.0)


func spin_ok_rect() -> Rect2:
	return Rect2(vw / 2.0 + 20.0, 562.0, 210.0, 56.0)


# painel grande de efeito (8 Ball Pool style): bola branca enorme, o taco alinhado apontando no ponto
func _draw_spin_panel() -> void:
	if not spin_open:
		return
	if not human_turn():
		spin_open = false
		return
	var c := spin_big_center()
	hud.draw_rect(Rect2(0, 0, vw, 720), Color(0, 0.01, 0.03, 0.72))
	var pr := Rect2(c.x - 300, 62, 600, 580)
	var sb: StyleBoxFlat = ui.sbox(Color(0.03, 0.05, 0.1, 0.96), 28, Color(1, 1, 1, 0.14), 1, 0)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 24
	hud.draw_style_box(sb, pr)
	hud.draw_string(font, Vector2(pr.position.x, pr.position.y + 44), "EFEITO NA BOLA BRANCA", HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 26, Color.WHITE)
	# bola: sombra, base, sombreado e brilho
	var R := SPIN_BR
	hud.draw_circle(c + Vector2(6, 10), R, Color(0, 0, 0, 0.45))
	hud.draw_circle(c, R, Color("d9d6cc"))
	hud.draw_circle(c + Vector2(-R * 0.08, -R * 0.1), R * 0.9, Color("ebe8df"))
	hud.draw_circle(c + Vector2(-R * 0.16, -R * 0.2), R * 0.72, Color("f6f4ee"))
	hud.draw_circle(c + Vector2(-R * 0.36, -R * 0.42), R * 0.22, Color(1, 1, 1, 0.75))
	hud.draw_arc(c, R, 0, TAU, 72, Color(0.15, 0.15, 0.15, 0.9), 3.0)
	# mira: cruz e anéis
	for rr in [0.33, 0.66]:
		hud.draw_arc(c, R * 0.85 * rr, 0, TAU, 48, Color(0, 0, 0, 0.16), 2.0)
	hud.draw_line(c + Vector2(-R * 0.85, 0), c + Vector2(R * 0.85, 0), Color(0, 0, 0, 0.18), 2.0)
	hud.draw_line(c + Vector2(0, -R * 0.85), c + Vector2(0, R * 0.85), Color(0, 0, 0, 0.18), 2.0)
	# taco vindo de baixo, alinhado certinho no ponto escolhido
	var hit := c + spin * R * 0.85
	var cd: Dictionary = cue_def()
	var dir := Vector2(0, 1).rotated(spin.x * 0.25)
	var tip := hit
	# o taco termina logo abaixo da bola (não passa por cima do texto e dos botões)
	var pr_end := 62.0 + 580.0 - 4.0
	var far := tip + dir * ((pr_end - tip.y) / maxf(0.2, dir.y))
	var nrm := dir.orthogonal()
	var w0 := 11.0
	var w1 := 22.0
	var shaft_c: Color = cd.get("shaft", Color("e8d6b0"))
	var butt_c: Color = cd.get("butt", Color("5a3a1a"))
	var mid := tip + dir * 120.0
	hud.draw_colored_polygon(PackedVector2Array([tip + dir * 18.0 + nrm * w0, mid + nrm * 14.0, mid - nrm * 14.0, tip + dir * 18.0 - nrm * w0]), shaft_c)
	hud.draw_colored_polygon(PackedVector2Array([mid + nrm * 14.0, far + nrm * w1, far - nrm * w1, mid - nrm * 14.0]), butt_c)
	hud.draw_line(mid + nrm * 14.0, mid - nrm * 14.0, cd.get("ring", Color("e3b341")), 4.0)
	hud.draw_colored_polygon(PackedVector2Array([tip + nrm * w0, tip + dir * 18.0 + nrm * w0, tip + dir * 18.0 - nrm * w0, tip - nrm * w0]), Color("f2efe6"))
	hud.draw_colored_polygon(PackedVector2Array([tip + nrm * w0 * 0.9, tip + dir * 6.0 + nrm * w0, tip + dir * 6.0 - nrm * w0, tip - nrm * w0 * 0.9]), Color("3f86d6"))
	hud.draw_line(tip + dir * 20.0 + nrm * (w0 - 3.0), mid + nrm * 10.0, Color(1, 1, 1, 0.35), 3.0)
	# contorno escuro (o taco claro não some em cima da bola branca)
	hud.draw_line(tip + nrm * w0, mid + nrm * 14.0, Color(0, 0, 0, 0.55), 2.0)
	hud.draw_line(tip - nrm * w0, mid - nrm * 14.0, Color(0, 0, 0, 0.55), 2.0)
	hud.draw_line(tip + nrm * w0, tip - nrm * w0, Color(0, 0, 0, 0.55), 2.0)
	# ponto de batida
	hud.draw_circle(hit, 15.0, Color(0.85, 0.1, 0.15, 0.3))
	hud.draw_circle(hit, 9.0, Color("d4202a"))
	hud.draw_arc(hit, 9.0, 0, TAU, 20, Color(0, 0, 0, 0.7), 2.0)
	# faixa de baixo do painel: o taco "entra" por trás dela (não fica por cima do texto e dos botões)
	var by := c.y + R + 26.0
	var band: StyleBoxFlat = ui.sbox(Color(0.03, 0.05, 0.1, 1.0), 0)
	band.corner_radius_bottom_left = 28
	band.corner_radius_bottom_right = 28
	hud.draw_style_box(band, Rect2(pr.position.x + 1, by, pr.size.x - 2, pr.end.y - by - 1))
	hud.draw_line(Vector2(pr.position.x + 30, by), Vector2(pr.end.x - 30, by), Color(1, 1, 1, 0.08), 1.0)
	# o que esse efeito faz
	var tx := "Batida no centro: a branca para depois de bater"
	if spin.length() > 0.12:
		var parts: Array = []
		if spin.y < -0.25:
			parts.append("SEGUIR: a branca continua andando para frente")
		elif spin.y > 0.25:
			parts.append("PUXAR: a branca volta para trás")
		if spin.x < -0.25:
			parts.append("efeito à esquerda")
		elif spin.x > 0.25:
			parts.append("efeito à direita")
		if not parts.is_empty():
			tx = "  •  ".join(parts)
	hud.draw_string(font, Vector2(pr.position.x, 540), tx, HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 17, Color("ffe066"))
	# botões
	var rr1 := spin_reset_rect()
	hud.draw_style_box(ui.sbox(Color("4f5d72"), 16), rr1)
	hud.draw_string(font, Vector2(rr1.position.x, rr1.position.y + 36), "CENTRALIZAR", HORIZONTAL_ALIGNMENT_CENTER, rr1.size.x, 20, Color.WHITE)
	var rr2 := spin_ok_rect()
	hud.draw_style_box(ui.sbox(Color("1fa85a"), 16), rr2)
	hud.draw_string(font, Vector2(rr2.position.x, rr2.position.y + 36), "OK", HORIZONTAL_ALIGNMENT_CENTER, rr2.size.x, 22, Color.WHITE)


func dial_center() -> Vector2:
	return Vector2(vw - 62.0, 662.0)


func pause_rect() -> Rect2:
	return Rect2(8, 8, 60, 60)


# botão "salvar replay" (últimos 30s), embaixo do pause
func rec_rect() -> Rect2:
	return Rect2(6, 76, 64, 30)


func rec_active() -> bool:
	return st != St.MENU and st != St.REPLAY and not bot


# quanto o taco está puxado agora (para o replay desenhar igual)
func cur_pull() -> float:
	if st == St.STRIKE:
		var k := clampf(strike_t / strike_dur, 0.0, 1.0)
		return strike_pull * (1.0 - k * k)
	return power * 130.0


func human_turn() -> bool:
	if mode == Mode.ONLINE and (shooter() != net_seat or self_away):
		return false
	return st == St.AIM and not paused and not (mode != Mode.TRAIN and cur_ai())


func touch_down(i: int, p: Vector2) -> void:
	if st == St.MENU or st == St.OVER or st == St.REPLAY or paused:
		return
	if pause_rect().has_point(p):
		paused = mode != Mode.ONLINE
		touches.clear()
		ui.show_screen("pause")
		return
	if rec_rect().grow(6).has_point(p):
		replay.save_clip()
		return
	if not human_turn():
		return
	# painel grande de efeito aberto: arrasta na bola grande; fora dela fecha
	if spin_open:
		var bc := spin_big_center()
		if p.distance_to(bc) < SPIN_BR + 24.0:
			touches[i] = {"m": "spin_big"}
			touch_move(i, p)
		elif spin_reset_rect().has_point(p):
			spin = Vector2.ZERO
			play("click", 0.6)
		else:
			spin_open = false
			play("click", 0.5)
		return
	if p.distance_to(spin_center()) < 56.0:
		spin_open = true
		play("click", 0.6)
		return
	if p.distance_to(dial_center()) < 55.0:
		touches[i] = {"m": "dial", "last": (p - dial_center()).angle()}
		return
	if bar_rect().grow(20).has_point(p):
		touches[i] = {"m": "power"}
		touch_move(i, p)
		return
	var lp := to_local(p)
	var cue := get_ball(0)
	if cantada_needed():
		var pk := nearest_pocket(lp)
		if lp.distance_to(POCK[pk]) < 46.0:
			user_call = pk
			play("click", 0.8)
			say("Preta cantada nessa caçapa!", 1.6)
			return
	if ball_in_hand and lp.distance_to(cue.pos) < 75.0:
		touches[i] = {"m": "place"}
	else:
		touches[i] = {"m": "aim", "last": lp}


func touch_move(i: int, p: Vector2) -> void:
	if not touches.has(i) or not human_turn():
		return
	var t: Dictionary = touches[i]
	var cue := get_ball(0)
	var lp := to_local(p)
	if t.m == "power":
		var br := bar_rect()
		power = clampf((p.y - br.position.y) / br.size.y, 0.0, 1.0)
	elif t.m == "place":
		cue.pos = Vector2(clampf(lp.x, -HW + R, HW - R), clampf(lp.y, -HH + R, HH - R))
	elif t.m == "spin":
		var sd := (p - spin_center()) / 32.0
		if sd.length() > 1.0:
			sd = sd.normalized()
		spin = sd
	elif t.m == "spin_big":
		var sd2 := (p - spin_big_center()) / (SPIN_BR * 0.85)
		if sd2.length() > 1.0:
			sd2 = sd2.normalized()
		spin = sd2
	elif t.m == "dial":
		var a: float = (p - dial_center()).angle()
		var da: float = angle_difference(t.last, a)
		aim_angle += da * 0.1 * maxf(0.5, 1.0 - 0.07 * (float(cue_def().prec) - 1.0))
		dial_rot += da
		t.last = a
	elif t.m == "aim":
		var old: Vector2 = t.last - cue.pos
		var cur: Vector2 = lp - cue.pos
		if old.length() > 20.0 and cur.length() > 20.0:
			var da := old.angle_to(cur)
			aim_angle += da * clampf(cur.length() / 200.0, 0.12, 1.0) * 0.55 * maxf(0.55, 1.0 - 0.06 * (float(cue_def().prec) - 1.0))
		t.last = lp


func touch_up(i: int, _p: Vector2) -> void:
	if not touches.has(i):
		return
	var t: Dictionary = touches[i]
	touches.erase(i)
	if not human_turn():
		return
	var cue := get_ball(0)
	if t.m == "power":
		if power > 0.06:
			shoot(power)
		else:
			power = 0.0
	elif t.m == "place":
		var p: Vector2 = cue.pos
		for o in balls:
			if o.on and o.n != 0:
				var d: Vector2 = p - o.pos
				if d.length() < 2.0 * R + 1.0:
					p = o.pos + (d.normalized() if d.length() > 0.01 else Vector2.RIGHT) * (2.0 * R + 2.0)
		cue.pos = Vector2(clampf(p.x, -HW + R, HW - R), clampf(p.y, -HH + R, HH - R))


# ---------------------------------------------------------------- loop
func update_visuals(delta: float) -> void:
	for i in range(impacts.size() - 1, -1, -1):
		var f: Dictionary = impacts[i]
		f.t += delta
		if f.has("v"):
			f.p += f.v * delta
			f.v *= 1.0 - 2.2 * delta
			if f.has("fall"):
				f.v += Vector2(0, 60) * delta
		if f.has("rot"):
			f.rot = float(f.rot) + float(f.get("w", 0.0)) * delta
		if str(f.get("k", "")) == "pull":
			var kk: float = clampf(float(f.t) / float(f.life), 0.0, 1.0)
			var a2: float = float(f.a0) + kk * kk * 5.0
			f.p = (f.c0 as Vector2) + Vector2.from_angle(a2) * float(f.d0) * (1.0 - kk * kk)
		if f.t >= f.life:
			impacts.remove_at(i)
	for b in balls:
		var spr: Sprite2D = b.spr
		var m: ShaderMaterial = spr.material
		var bs: Basis = b.basis
		# giro acumulado pela física desde o último quadro: aplica de uma vez só
		var rv: Vector3 = b.get("rv", Vector3.ZERO)
		var szv: float = b.get("sz", 0.0)
		if szv != 0.0:
			rv += Vector3(0.0, 0.0, szv * delta)
			szv *= exp(-1.1 * delta)
			b["sz"] = szv if absf(szv) > 0.15 else 0.0
		var turned: bool = not b.has("lb")
		if rv != Vector3.ZERO:
			b["rv"] = Vector3.ZERO
			var ang := rv.length()
			if ang > 0.000001:
				bs = Basis(rv / ang, ang) * bs
				b["rc"] = int(b.get("rc", 0)) + 1
				if int(b.rc) % 30 == 0:
					bs = bs.orthonormalized()
				b.basis = bs
				turned = true
		# só manda a rotação para o shader quando a bola girou (parada não gasta nada)
		if turned:
			b["lb"] = bs
			m.set_shader_parameter("rx", bs.x)
			m.set_shader_parameter("ry", bs.y)
			m.set_shader_parameter("rz", bs.z)
		if b.on:
			spr.visible = true
			var ex: Vector2 = Vector2.ZERO
			if (st == St.ROLL or st == St.MENU) and not paused:
				ex = (b.vel as Vector2) * acc
			if b.has("voff"):
				var vo: Vector2 = b.voff
				vo *= exp(-delta * 7.0)
				if vo.length() < 0.3:
					b.erase("voff")
				else:
					b.voff = vo
					ex += vo
			spr.position = (b.pos as Vector2) + ex
			spr.scale = Vector2.ONE * (2.0 * R * PAD / 64.0)
			spr.modulate = Color.WHITE
		elif b.drop >= 0.0:
			b.drop += delta
			var k := clampf(b.drop / 0.22, 0.0, 1.0)
			spr.visible = k < 1.0
			spr.position = b.pos.lerp(b.dpos, k)
			spr.scale = Vector2.ONE * (2.0 * R * PAD / 64.0) * (1.0 - k * 0.7)
			spr.modulate = Color(1.0 - k * 0.6, 1.0 - k * 0.6, 1.0 - k * 0.6, 1.0 - k)
		else:
			spr.visible = false


func _process(delta: float) -> void:
	vw = get_viewport_rect().size.x
	var s := minf(1.0, (vw - 130.0) / 1100.0)
	scale = Vector2(s, s)
	position = Vector2(vw / 2.0 if st == St.MENU or st == St.REPLAY else (vw - 110.0) / 2.0, 390.0)
	if bot:
		for k in 960:
			eval_budget = 1 if k % 120 == 0 else eval_budget
			phys_step()
		for b in balls:
			if b.on and (absf(b.pos.x) > HW + 1.0 or absf(b.pos.y) > HH + 1.0):
				print("ESCAPOU: ", b.n, " ", b.pos)
		if st == St.OVER or bot_shots > 120:
			var rest := []
			for b in balls:
				if b.on and b.n != 0:
					rest.append(b.n)
			print("FIM bot: vencedor=", winner, " tacadas=", bot_shots, " sobraram=", rest, " grupos=", groups)
			get_tree().quit()
		return
	eval_budget = 1
	if _save_soon and st == St.AIM:
		_save_soon = false
		save_match()
	net_tick(delta)
	fx_t += delta
	music_update(delta)
	# nos menus a mesa de fundo fica atrás de uma tela opaca: não calcula nem desenha nada dela
	# (o que a pessoa não está vendo não gasta processador nem placa de vídeo)
	var hw: bool = st == St.MENU and ui != null and ui.cur != "" and ui.opaque_screens.has(ui.cur)
	# truco aberto: a mesa do truco cobre a tela toda, a de sinuca por trás não precisa existir
	if ui != null and ui.truco_node != null and is_instance_valid(ui.truco_node) and st != St.AIM and st != St.ROLL:
		hw = true
	_world_hide(hw)
	if hw:
		perf_track(delta)
		return
	if not paused:
		acc += minf(delta, 0.025 if st == St.MENU else 0.05)
		while acc >= DT:
			phys_step()
			acc -= DT
	update_visuals(delta)
	update_cue()
	if opp_away_t > 0.0:
		opp_away_t = maxf(0.0, opp_away_t - delta)
	overlay.queue_redraw()
	_fx_frame += 1
	perf_track(delta)
	# celular fraco: se o jogo passar a rodar abaixo de ~40 quadros/s, as luzes/animações decorativas
	# passam a ser redesenhadas com menos frequência (a física e as bolas continuam iguais)
	_fps_avg = lerpf(_fps_avg, 1.0 / maxf(delta, 0.001), 0.05)
	if _fps_avg < 40.0:
		low_perf = true
	elif _fps_avg > 52.0:
		low_perf = false
	var fx_div := 4 if low_perf or lite() else 2
	if edge_node != null:
		var em_s := edge_mode()
		# modo leve: na partida as luzes da borda desligam (alivia a placa de vídeo de celular fraco)
		edge_node.visible = em_s != "" and not (lite() and st != St.MENU and st != St.OVER)
		if edge_node.visible:
			# a geometria só é refeita quando troca a borda; a animação é toda na GPU (custo ~zero na CPU)
			if em_s != _edge_built:
				(edge_node.material as ShaderMaterial).set_shader_parameter("mode", maxi(0, EDGE_MODES.find(em_s)))
				edge_node.queue_redraw()
			(edge_node.material as ShaderMaterial).set_shader_parameter("t", fmod(fx_t, 600.0))
	if felt_fx != null and str(felt_def().get("anim", "")) != "":
		# durante a partida a animação fica bem fraquinha (para não atrapalhar a mira); forte só no menu
		var on_fx: bool = bool(save.get("table_fx", true)) and (not lite() or st == St.MENU)
		var tgt: float = 0.0 if not on_fx else (1.0 if st == St.MENU or st == St.OVER else (0.15 if st == St.AIM or st == St.STRIKE else 0.3))
		felt_fx.modulate.a = move_toward(felt_fx.modulate.a, tgt, delta * 1.5)
		felt_fx.visible = felt_fx.modulate.a > 0.01
		if felt_fx.visible and (st == St.MENU or _fx_frame % fx_div == 0):  # na partida, 30 quadros/s bastam (fica bem fraquinha)
			felt_fx.queue_redraw()
	# placar de cima: com as bolas rolando nada muda rápido ali, então 30 quadros/s (15 em celular fraco).
	# Mirando sem encostar na tela (só o relógio andando) também basta 30; tocando, volta para todo quadro.
	var hud_every := 1
	if st == St.ROLL:
		hud_every = fx_div
	elif st != St.STRIKE and touches.is_empty() and not spin_open and power <= 0.0:
		hud_every = 2
	if _fx_frame % hud_every == 0:
		hud.queue_redraw()


# ---------------------------------------------------------------- desenho
func rule_name(r: String = "") -> String:
	match (r if r != "" else regra):
		"bar":
			return "REGRA DE BAR"
		"cantada":
			return "BOLA CANTADA"
	return "CLÁSSICA"


func nearest_pocket(p: Vector2) -> int:
	var best := 0
	for k in POCK.size():
		if p.distance_to(POCK[k]) < p.distance_to(POCK[best]):
			best = k
	return best


# Bola Cantada: a vez é da preta?
func cantada_needed(only_me: bool = true) -> bool:
	if regra != "cantada" or mode == Mode.TRAIN or st != St.AIM:
		return false
	if only_me and not human_turn():
		return false
	var g: int = groups[turn]
	return g != -1 and remaining(g) == 0


# caçapa para onde a mira está mandando a preta (vale como cantada se o jogador não tocar em outra)
func predicted_pocket() -> int:
	var cue := get_ball(0)
	var bk := get_ball(BLACK)
	if bk.is_empty() or not bk.on or cue.is_empty():
		return -1
	var dir := Vector2.from_angle(aim_angle)
	var h := ray_hit(cue.pos, dir)
	var tdir := Vector2.ZERO
	if h.ball != null and int(h.ball.n) == BLACK:
		var endp: Vector2 = cue.pos + dir * float(h.t)
		tdir = (bk.pos - endp).normalized()
	var best := 0
	var bs := -INF
	for k in POCK.size():
		var v: Vector2 = (POCK[k] as Vector2) - (bk.pos as Vector2)
		var sc := v.normalized().dot(tdir) * 1000.0 - v.length() * 0.05 if tdir != Vector2.ZERO else -v.length()
		if sc > bs:
			bs = sc
			best = k
	return best


func ray_hit(origin: Vector2, dir: Vector2) -> Dictionary:
	var best_t := 1e9
	var hit: Variant = null
	for b in balls:
		if b.on and b.n != 0:
			var oc: Vector2 = origin - b.pos
			var bq := oc.dot(dir)
			var c := oc.dot(oc) - 4.0 * R * R
			var disc := bq * bq - c
			if disc >= 0.0:
				var t := -bq - sqrt(disc)
				if t > 0.0 and t < best_t:
					best_t = t
					hit = b
	var tw := 1e9
	if dir.x > 0.001:
		tw = minf(tw, (HW - R - origin.x) / dir.x)
	elif dir.x < -0.001:
		tw = minf(tw, (-HW + R - origin.x) / dir.x)
	if dir.y > 0.001:
		tw = minf(tw, (HH - R - origin.y) / dir.y)
	elif dir.y < -0.001:
		tw = minf(tw, (-HH + R - origin.y) / dir.y)
	if best_t <= tw:
		return {"t": best_t, "ball": hit}
	return {"t": tw, "ball": null}


func cushion(a: Vector2, b: Vector2, nrm: Vector2, ea: float = 12.0, eb: float = 12.0) -> void:
	var d := (b - a).normalized()
	var f := felt_def()
	var base: Color = f.dark.lerp(f.light, 0.2).darkened(0.1)
	# sombra da tabela no pano
	rails.draw_line(a - nrm * 2.5, b - nrm * 2.5, Color(0, 0, 0, 0.3), 6.0)
	rails.draw_line(a - nrm * 6.0, b - nrm * 6.0, Color(0, 0, 0, 0.12), 9.0)
	# corpo em faixas: borracha clara na frente, escurecendo até a dobra junto da madeira
	_cband(a, b, nrm, d, ea, eb, 0.0, 27.0, base)
	_cband(a, b, nrm, d, ea, eb, 0.0, 3.5, base.lightened(0.42))
	_cband(a, b, nrm, d, ea, eb, 3.5, 7.0, base.lightened(0.26))
	_cband(a, b, nrm, d, ea, eb, 7.0, 11.0, base.lightened(0.12))
	_cband(a, b, nrm, d, ea, eb, 17.0, 22.0, base.darkened(0.12))
	_cband(a, b, nrm, d, ea, eb, 22.0, 27.0, base.darkened(0.3))
	var hi: Color = base.lightened(0.62)
	hi.a = 0.95
	rails.draw_line(a, b, hi, 1.6)


# faixa da tabela entre as profundidades t0 e t1 (0 = bico da borracha, 27 = madeira)
func _cband(a: Vector2, b: Vector2, nrm: Vector2, d: Vector2, ea: float, eb: float, t0: float, t1: float, col: Color) -> void:
	var pts := PackedVector2Array([
		a + nrm * t0 - d * (ea * t0 / 27.0), b + nrm * t0 + d * (eb * t0 / 27.0),
		b + nrm * t1 + d * (eb * t1 / 27.0), a + nrm * t1 - d * (ea * t1 / 27.0)])
	rails.draw_colored_polygon(pts, col)


func _draw_rails() -> void:
	for sy in [-1.0, 1.0]:
		for sx in [-1.0, 1.0]:
			var n1 := Vector2(sx * (HW - 26.0), sy * HH)
			var n2 := Vector2(sx * HW, sy * (HH - 26.0))
			var b1 := n1 + Vector2(sx * -19.0 * -1.0, sy * 27.0)
			var b2 := n2 + Vector2(sx * 27.0, sy * 19.0)
			# boca da caçapa: sombra que escurece aos poucos até a caçapa (antes era um triângulo preto chapado)
			rails.draw_polygon(PackedVector2Array([n1, b1, b2, n2]), PackedColorArray([Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.0)]))
		rails.draw_polygon(PackedVector2Array([Vector2(-21, sy * HH), Vector2(-19, sy * (HH + 27.0)), Vector2(19, sy * (HH + 27.0)), Vector2(21, sy * HH)]), PackedColorArray([Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.0)]))
	cushion(Vector2(-HW + 26, -HH), Vector2(-21, -HH), Vector2(0, -1), 19.0, 2.0)
	cushion(Vector2(21, -HH), Vector2(HW - 26, -HH), Vector2(0, -1), 2.0, 19.0)
	cushion(Vector2(-HW + 26, HH), Vector2(-21, HH), Vector2(0, 1), 19.0, 2.0)
	cushion(Vector2(21, HH), Vector2(HW - 26, HH), Vector2(0, 1), 2.0, 19.0)
	cushion(Vector2(-HW, -HH + 26), Vector2(-HW, HH - 26), Vector2(-1, 0), 19.0, 19.0)
	cushion(Vector2(HW, -HH + 26), Vector2(HW, HH - 26), Vector2(1, 0), 19.0, 19.0)
	for i in [-3, -2, -1, 1, 2, 3]:
		for sy in [-1.0, 1.0]:
			_diamond(Vector2(i * 125.0, sy * 289.0))
	for i in [-1, 0, 1]:
		for sx in [-1.0, 1.0]:
			_diamond(Vector2(sx * 539.0, i * 125.0))
	rails.draw_line(Vector2(-250, -HH + 6), Vector2(-250, HH - 6), Color(1, 1, 1, 0.1), 1.5)
	rails.draw_arc(Vector2(-250, 0), 62.0, PI / 2.0, PI * 1.5, 40, Color(1, 1, 1, 0.1), 1.5)
	rails.draw_circle(Vector2(250, 0), 2.5, Color(1, 1, 1, 0.3))
	rails.draw_circle(Vector2(-250, 0), 2.5, Color(1, 1, 1, 0.3))
	for pi in POCK.size():
		var pk: Vector2 = POCK[pi]
		var rr := 25.0 if pi < 4 else 21.0
		# aro de latão com brilho em cima e sombra embaixo, e a boca escurecendo para dentro
		# brilhos espelhados: cada caçapa fica igual à do canto superior esquerdo, vista do seu próprio canto
		# (as do meio ficam simétricas, viradas para o centro)
		var arcs: Array = [[1.05, 1.6], [0.1, 0.55], [0.15, 0.7]] if pi < 4 else [[1.22, 1.78], [0.28, 0.72], [0.22, 0.78]]
		var fx: bool = pk.x > 0.0 and pi < 4
		var fy: bool = pk.y > 0.0
		var arc_at := func(k: int) -> Vector2:
			var a0: float = PI * float(arcs[k][0])
			var a1: float = PI * float(arcs[k][1])
			if fx:
				var t0 := PI - a1
				a1 = PI - a0
				a0 = t0
			if fy:
				var t1 := -a1
				a1 = -a0
				a0 = t1
			return Vector2(a0, a1)
		var ain: Vector2 = arc_at.call(2)
		# aro de latão só na parte de trás (embutida na madeira); a boca virada para a mesa fica aberta, onde a bola entra
		var outa: float = pk.angle()
		var half: float = deg_to_rad(78.0) if pi < 4 else deg_to_rad(80.0)
		_pocket_cap(pk, rr, pi < 4, outa, half)
		rails.draw_circle(pk, rr + 2.0, Color("1c130c"))
		rails.draw_circle(pk, rr, Color("0d0a08"))
		rails.draw_circle(pk, rr - 4.0, Color("070504"))
		rails.draw_circle(pk, rr - 8.0, Color("030202"))
		rails.draw_circle(pk, rr - 12.0, Color("000000"))
		rails.draw_arc(pk, rr - 1.5, ain.x, ain.y, 20, Color(1, 1, 1, 0.1), 2.0)


# enfeite de metal em volta de cada caçapa (estilo mesa de luxo): aro grosso com gravação
# e duas "asas" pontudas deitadas na madeira; tudo fica na madeira, nada entra no pano
func _pocket_cap(pk: Vector2, rr: float, corner: bool, outa: float, half: float) -> void:
	var gold: bool = str(rail_def().get("id", "")) == "rb_ouro"
	var mid: Color = Color("e0b84a") if gold else Color("c3c9d2")
	var hi: Color = Color("fff1b8") if gold else Color("f6f8fb")
	var lo: Color = Color("7a5a14") if gold else Color("6c727c")
	var ink := Color("1a1c20")
	var sy: float = signf(pk.y)
	var sx: float = signf(pk.x)
	var wings: Array = []
	if corner:
		# asa no trilho comprido (vai para o meio) e no trilho curto (vai para cima/baixo)
		wings.append([Vector2(sx * 476.0, sy * 278.0), Vector2(sx * 476.0, sy * 300.0), Vector2(sx * 446.0, sy * 289.5)])
		wings.append([Vector2(sx * 528.0, sy * 228.0), Vector2(sx * 550.0, sy * 228.0), Vector2(sx * 539.5, sy * 198.0)])
	else:
		for d in [-1.0, 1.0]:
			wings.append([Vector2(d * 26.0, sy * 279.0), Vector2(d * 26.0, sy * 300.0), Vector2(d * 58.0, sy * 289.5)])
	for w in wings:
		var a0: Vector2 = w[0]
		var a1: Vector2 = w[1]
		var tip: Vector2 = w[2]
		var cen := (a0 + a1) * 0.5
		var dir := (tip - cen).normalized()
		var nrm := dir.orthogonal()
		var wd := a0.distance_to(a1) * 0.5
		var shape := func(grow: float) -> PackedVector2Array:
			return PackedVector2Array([cen - dir * 6.0 + nrm * (wd + grow), cen + dir * 12.0 + nrm * (wd * 0.55 + grow), tip + dir * grow * 1.5, cen + dir * 12.0 - nrm * (wd * 0.55 + grow), cen - dir * 6.0 - nrm * (wd + grow)])
		rails.draw_colored_polygon(shape.call(2.0), ink)
		rails.draw_colored_polygon(shape.call(0.0), mid)
		var hl: PackedVector2Array = shape.call(0.0)
		rails.draw_colored_polygon(PackedVector2Array([hl[0], hl[1], hl[2], cen + dir * 4.0]), Color(hi.r, hi.g, hi.b, 0.55))
		rails.draw_line(cen + dir * 2.0, tip - dir * 6.0, Color(lo.r, lo.g, lo.b, 0.9), 1.2)
		rails.draw_circle(cen + dir * 8.0, 2.2, lo)
		rails.draw_circle(cen + dir * 7.6 - nrm * 0.5, 1.0, hi)
	# aro grosso (só na parte de trás; a boca virada para a mesa fica aberta)
	var th := 13.0 if corner else 10.0
	var rc := rr + 3.0 + th * 0.5
	var h2 := half + deg_to_rad(14.0)
	rails.draw_arc(pk, rc, outa - h2, outa + h2, 48, ink, th + 3.0)
	rails.draw_arc(pk, rc, outa - h2, outa + h2, 48, mid, th)
	rails.draw_arc(pk, rc - th * 0.3, outa - h2 * 0.8, outa + h2 * 0.35, 32, Color(hi.r, hi.g, hi.b, 0.8), 2.2)
	rails.draw_arc(pk, rc + th * 0.32, outa - h2 * 0.2, outa + h2 * 0.9, 32, Color(lo.r, lo.g, lo.b, 0.85), 2.0)
	# gravação: arabesco fino e rebites
	rails.draw_arc(pk, rc, outa - h2 * 0.85, outa + h2 * 0.85, 40, Color(lo.r, lo.g, lo.b, 0.7), 1.0)
	for k in [-0.6, 0.0, 0.6]:
		var pp: Vector2 = pk + Vector2.from_angle(outa + h2 * float(k)) * rc
		rails.draw_circle(pp, 2.4, lo)
		rails.draw_circle(pp + Vector2(-0.6, -0.6), 1.1, hi)
	# borda escura fina por dentro, separando o metal do buraco
	rails.draw_arc(pk, rr + 2.2, outa - h2, outa + h2, 40, Color(0, 0, 0, 0.8), 1.6)


func _diamond(c: Vector2) -> void:
	# marcação de madrepérola com aro dourado e sombra
	rails.draw_colored_polygon(PackedVector2Array([c + Vector2(1, -5.5), c + Vector2(7.5, 1), c + Vector2(1, 8), c + Vector2(-5.5, 1)]), Color(0, 0, 0, 0.4))
	rails.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7.5), c + Vector2(7.5, 0), c + Vector2(0, 7.5), c + Vector2(-7.5, 0)]), Color("b88a2e"))
	rails.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6), c + Vector2(6, 0), c + Vector2(0, 6), c + Vector2(-6, 0)]), Color("e9dfc8"))
	rails.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6), c + Vector2(6, 0), c + Vector2(-6, 0)]), Color("fffaf0"))
	rails.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -3), c + Vector2(3, 0), c + Vector2(0, 3), c + Vector2(-3, 0)]), Color(0.627, 0.843, 0.922, 0.35))


func quad(a: Vector2, b: Vector2, wa: float, wb: float, col: Color, off: Vector2 = Vector2.ZERO) -> void:
	var n := (b - a).orthogonal().normalized()
	var pts := PackedVector2Array([a + n * wa / 2.0 + off, b + n * wb / 2.0 + off, b - n * wb / 2.0 + off, a - n * wa / 2.0 + off])
	overlay.draw_colored_polygon(pts, col)


func _draw_overlay() -> void:
	if st == St.AIM and mode != Mode.TRAIN and human_turn() and groups[turn] != -1:
		# destaca as bolas que o jogador da vez pode acertar
		var pul := 0.5 + 0.5 * sin(sim_t * 5.0)
		for tb in target_balls():
			overlay.draw_arc(tb.pos, R + 4.0 + pul * 2.0, 0, TAU, 28, Color(1.0, 0.95, 0.4, 0.55 + 0.35 * pul), 2.5)
	# efeitos de batida dos tacos ELITE: dezenas de partículas viram UM comando de desenho (antes ~80 por quadro bem na hora da tacada)
	for f in impacts:
		if f.has("k"):
			draw_impact(overlay, f, font)
	tb_flush(overlay)
	for f in impacts:
		if not f.has("k"):
			draw_impact(overlay, f, font)
	if st != St.AIM and st != St.STRIKE:
		return
	var cue := get_ball(0)
	if not cue.on:
		return
	var dir := Vector2.from_angle(aim_angle)
	if st == St.AIM:
		var h := ray_hit(cue.pos, dir)
		var endp: Vector2 = cue.pos + dir * float(h.t)
		overlay.draw_dashed_line(cue.pos + dir * R, endp, Color(1, 1, 1, 0.75), 2.0, 9.0)
		overlay.draw_arc(endp, R, 0, TAU, 28, Color(1, 1, 1, 0.9), 2.0)
		if h.ball != null:
			var tdir: Vector2 = (h.ball.pos - endp).normalized()
			# linha amarela do caminho da bola: cresce com a MIRA do taco, mas nunca fica minúscula
			# a mira mostrada é sempre a do taco de quem está jogando (igual para quem assiste)
			var ast := float(turn_cue_def().aim)
			# igual física de verdade: batida cheia → a bola alvo leva quase toda a força (linha dela longa,
			# a da branca some); batida fina → a alvo sai fraca (linha curta) e a branca desvia muito (linha longa)
			var full := clampf(dir.dot(tdir), 0.0, 1.0)  # cos do ângulo de corte
			var thin := sqrt(maxf(0.0, 1.0 - full * full))  # sen do ângulo de corte
			var L := 80.0 + 26.0 * ast
			var ol := L * (0.12 + 0.88 * full)
			overlay.draw_line(h.ball.pos, h.ball.pos + tdir * ol, Color(1.0, 0.88, 0.4, 0.35), 6.0)
			overlay.draw_line(h.ball.pos, h.ball.pos + tdir * ol, Color("ffe066"), 2.5)
			var cd := dir - tdir * dir.dot(tdir)
			var cl := L * 0.9 * thin
			if cd.length() > 0.02 and cl > 6.0:
				overlay.draw_line(endp, endp + cd.normalized() * cl, Color(1, 1, 1, 0.6), 2.0)
	if st == St.AIM and cantada_needed(false):
		var ck := user_call if (user_call >= 0 and human_turn()) else predicted_pocket()
		if ck >= 0:
			var pc: Vector2 = POCK[ck]
			var pp := 0.5 + 0.5 * sin(sim_t * 5.0)
			overlay.draw_arc(pc, 30.0 + pp * 5.0, 0, TAU, 32, Color(1.0, 0.85, 0.2, 0.95), 4.0)
			overlay.draw_arc(pc, 42.0 + pp * 5.0, 0, TAU, 32, Color(1.0, 0.85, 0.2, 0.35), 2.0)
			overlay.draw_string(font, pc + Vector2(-60, (-48.0 if pc.y < 0 else 62.0)), "CANTADA", HORIZONTAL_ALIGNMENT_CENTER, 120, 18, Color("ffe066"))
	if ball_in_hand:
		var pul := 0.5 + 0.5 * sin(sim_t * 6.0 * 1.0)
		overlay.draw_arc(cue.pos, R + 10.0 + pul * 6.0, 0, TAU, 32, Color(1.0, 0.88, 0.4, 0.9), 3.0)
		overlay.draw_arc(cue.pos, R + 22.0 + pul * 6.0, 0, TAU, 32, Color(1.0, 0.88, 0.4, 0.35), 2.0)


# miniatura fiel da mesa (loja, inventário, troca, novidades): usa o MESMO desenho da partida
# (tabelas, caçapas com enfeite de prata, marcações e luz na madeira), só que em escala pequena.
# Quem chama já pôs o transform de escala no canvas.
func draw_table_preview(c: CanvasItem, rd: Dictionary, felt: Dictionary, lights: bool) -> void:
	var old_r := rails
	var old_e := edge_node
	pv_felt = felt
	pv_rail = rd
	pv_boost = 2.6
	rails = c
	edge_node = c
	if lights:
		_draw_edge_fx()
	else:
		_draw_rails()
	rails = old_r
	edge_node = old_e
	pv_felt = {}
	pv_rail = {}
	pv_boost = 1.0


func edge_mode() -> String:
	var m := str(rail_def().get("edge", ""))
	if m == "":
		m = str(felt_def().get("edge", ""))
	return m


# mesa/borda decorativa: fita de luz correndo no meio da madeira (nunca dentro do pano),
# parando antes dos enfeites de prata das caçapas
func _draw_edge_fx() -> void:
	var mode_e := edge_mode()
	if mode_e == "":
		return
	var c := edge_node
	var W := HW + 39.5
	var H := HH + 39.5
	var segs := [
		[Vector2(-438, -H), Vector2(-64, -H)], [Vector2(64, -H), Vector2(438, -H)],
		[Vector2(W, -190), Vector2(W, 190)],
		[Vector2(438, H), Vector2(64, H)], [Vector2(-64, H), Vector2(-438, H)],
		[Vector2(-W, 190), Vector2(-W, -190)],
	]
	if c == _edge_real and pv_boost <= 1.0:
		_draw_edge_static(c, segs, mode_e)
		return
	if mode_e == "natal":
		_draw_xmas_lights(c, segs)
		return
	var dist := 0.0
	var zap: float = floor(fx_t * 14.0)
	for sg in segs:
		var a0: Vector2 = sg[0]
		var a1: Vector2 = sg[1]
		var ln := a0.distance_to(a1)
		var n := int(ln / (10.0 if pv_boost <= 1.0 else 26.0))
		for k in n:
			var p0 := a0.lerp(a1, float(k) / n)
			var p1 := a0.lerp(a1, float(k + 1) / n)
			var s2 := dist + ln * float(k) / n
			var col := Color.WHITE
			var pulse := 1.0
			match mode_e:
				"rainbow":
					pulse = 0.55 + 0.45 * sin(s2 * 0.035 - fx_t * 6.0)
					col = Color.from_hsv(fposmod(s2 / 520.0 - fx_t * 0.22, 1.0), 0.85, 1.0, 0.9 * pulse)
				"neon":
					pulse = 0.5 + 0.5 * pow(0.5 + 0.5 * sin(s2 * 0.02 - fx_t * 4.0), 3.0)
					col = Color(0.1, 0.9, 1.0, 0.9 * pulse)
				"fire":
					var fl := FxScript.hsh(floor(s2 / 12.0) * 1.3 + floor(fx_t * 10.0))
					pulse = 0.45 + 0.55 * (0.5 + 0.5 * sin(s2 * 0.05 + fx_t * 7.0)) * (0.6 + 0.4 * fl)
					col = Color(1.0, 0.35 + 0.45 * fl, 0.05, 0.9 * pulse)
				"ice":
					pulse = 0.5 + 0.5 * sin(s2 * 0.02 - fx_t * 2.0)
					var gl := pow(maxf(0.0, sin(s2 * 0.013 - fx_t * 3.0)), 18.0)
					col = Color(0.6 + 0.4 * gl, 0.9 + 0.1 * gl, 1.0, 0.55 + 0.4 * pulse)
				"gold":
					var ch := fposmod(s2 / 60.0 - fx_t * 1.5, 1.0)
					pulse = 0.35 + 0.65 * smoothstep(0.75, 1.0, ch)
					col = Color(1.0, 0.82, 0.3, 0.9 * pulse)
				"electric":
					var on := FxScript.hsh(floor(s2 / 36.0) + zap * 7.7)
					pulse = 0.25 + (0.75 if on > 0.78 else 0.0)
					col = Color(0.45, 0.85, 1.0, 0.9 * pulse)
			tb_line(p0, p1, Color(col.r, col.g, col.b, 0.16 * pulse), 13.0 * pv_boost)
			tb_line(p0, p1, Color(col.r, col.g, col.b, 0.32 * pulse), 7.0 * pv_boost)
			tb_line(p0, p1, col.lightened(0.3), 2.6 * pv_boost)
		dist += ln
	tb_flush(c)


# luz das bordas NA PARTIDA: monta a fita uma vez só e quem anima é o shader (edge_fx.gdshader)
const EDGE_MODES := ["rainbow", "neon", "fire", "ice", "gold", "electric", "natal"]
var _edge_real: CanvasItem
var _edge_built := ""


func _draw_edge_static(c: CanvasItem, segs: Array, mode_e: String) -> void:
	_edge_built = mode_e
	if mode_e == "natal":
		var idx := 0
		var step := 34.0
		var pal := [Color("ff3b3b"), Color("ffd34a"), Color("3bd16f"), Color("3bb0ff"), Color("ff6ad5")]
		for sg in segs:
			var a0: Vector2 = sg[0]
			var a1: Vector2 = sg[1]
			var ln := a0.distance_to(a1)
			var dir := (a1 - a0) / ln
			var n := int(ln / step)
			var prev := a0
			for k in n + 1:
				var p := a0 + dir * (float(k) * ln / maxf(1.0, float(n)))
				_tb_uv = Vector2(idx, 0)
				tb_line(prev, p, Color.WHITE, 2.0)
				prev = p
				var pc: Color = pal[idx % pal.size()]
				_tb_uv = Vector2(idx, 1)
				tb_circle(p, 9.0, pc, 14)
				_tb_uv = Vector2(idx, 2)
				tb_circle(p, 4.2, pc, 10)
				_tb_uv = Vector2(idx, 3)
				tb_circle(p - Vector2(1.2, 1.2), 1.4, Color.WHITE, 6)
				idx += 1
		tb_flush(c)
		return
	var dist := 0.0
	for sg in segs:
		var a0: Vector2 = sg[0]
		var a1: Vector2 = sg[1]
		var ln := a0.distance_to(a1)
		var n := int(ln / 10.0)
		for lay in 3:
			for k in n:
				_tb_uv = Vector2(dist + ln * float(k) / n, lay)
				tb_line(a0.lerp(a1, float(k) / n), a0.lerp(a1, float(k + 1) / n), Color.WHITE, [13.0, 7.0, 2.6][lay])
		dist += ln
	tb_flush(c)


# ---- desenho em lote: junta centenas de linhas/bolinhas num ÚNICO comando para a GPU
# (a fita de luz das bordas fazia ~290 chamadas de desenho por quadro; no celular fraco isso derrubava o FPS)
var _tb_p := PackedVector2Array()
var _tb_c := PackedColorArray()
var _tb_i := PackedInt32Array()
var _tb_u := PackedVector2Array()
var _tb_uv := Vector2.ZERO  # dado extra por vértice (usado pela luz das bordas na GPU)


func tb_line(a: Vector2, b: Vector2, col: Color, w: float) -> void:
	var d := b - a
	var l := d.length()
	if l < 0.001:
		return
	var nn := Vector2(-d.y, d.x) / l * (w * 0.5)
	var o := _tb_p.size()
	_tb_p.append(a + nn)
	_tb_p.append(b + nn)
	_tb_p.append(b - nn)
	_tb_p.append(a - nn)
	for k in 4:
		_tb_c.append(col)
		_tb_u.append(_tb_uv)
	_tb_i.append_array([o, o + 1, o + 2, o, o + 2, o + 3])


func tb_circle(p: Vector2, r: float, col: Color, seg: int = 12) -> void:
	var o := _tb_p.size()
	_tb_p.append(p)
	_tb_c.append(col)
	_tb_u.append(_tb_uv)
	for k in seg:
		_tb_p.append(p + Vector2.from_angle(TAU * float(k) / float(seg)) * r)
		_tb_c.append(col)
		_tb_u.append(_tb_uv)
	for k in seg:
		_tb_i.append_array([o, o + 1 + k, o + 1 + (k + 1) % seg])


func tb_poly(pts: PackedVector2Array, col: Color) -> void:
	# polígono convexo (pétala): leque a partir do 1º ponto
	var o := _tb_p.size()
	for q in pts:
		_tb_p.append(q)
		_tb_c.append(col)
		_tb_u.append(_tb_uv)
	for k in range(1, pts.size() - 1):
		_tb_i.append_array([o, o + k, o + k + 1])


func tb_rect(r: Rect2, col: Color) -> void:
	var o := _tb_p.size()
	_tb_p.append_array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	for k in 4:
		_tb_c.append(col)
		_tb_u.append(_tb_uv)
	_tb_i.append_array([o, o + 1, o + 2, o, o + 2, o + 3])


func tb_ring(p: Vector2, r: float, col: Color, w: float, seg: int = 12, ysc: float = 1.0) -> void:
	var o := _tb_p.size()
	for k in seg:
		var d := Vector2.from_angle(TAU * float(k) / float(seg))
		if ysc != 1.0:
			_tb_p.append(p + Vector2(d.x, d.y * ysc) * (r + w * 0.5))
			_tb_p.append(p + Vector2(d.x, d.y * ysc) * (r - w * 0.5))
			_tb_c.append(col)
			_tb_u.append(_tb_uv)
			_tb_c.append(col)
			_tb_u.append(_tb_uv)
			continue
		_tb_p.append(p + d * (r + w * 0.5))
		_tb_p.append(p + d * (r - w * 0.5))
		_tb_c.append(col)
		_tb_u.append(_tb_uv)
		_tb_c.append(col)
		_tb_u.append(_tb_uv)
	for k in seg:
		var i0 := o + k * 2
		var i1 := o + ((k + 1) % seg) * 2
		_tb_i.append_array([i0, i1, i0 + 1, i1, i1 + 1, i0 + 1])


func tb_flush(c: CanvasItem) -> void:
	if not _tb_i.is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), _tb_i, _tb_p, _tb_c, _tb_u)
	_tb_p = PackedVector2Array()
	_tb_c = PackedColorArray()
	_tb_i = PackedInt32Array()
	_tb_u = PackedVector2Array()
	_tb_uv = Vector2.ZERO


# pisca-pisca: fio verde com lâmpadas coloridas que acendem em sequência
func _draw_xmas_lights(c: CanvasItem, segs: Array) -> void:
	var cols := [Color("ff3b3b"), Color("ffd34a"), Color("3bd16f"), Color("3bb0ff"), Color("ff6ad5")]
	var idx := 0
	var step := 34.0 if pv_boost <= 1.0 else 60.0
	for sg in segs:
		var a0: Vector2 = sg[0]
		var a1: Vector2 = sg[1]
		var ln := a0.distance_to(a1)
		var dir := (a1 - a0) / ln
		var nrm := Vector2(-dir.y, dir.x)
		var n := int(ln / step)
		var prev := a0
		for k in n + 1:
			var p := a0 + dir * (float(k) * ln / maxf(1.0, float(n)))
			var sag := nrm * 4.0 * pv_boost
			tb_line(prev, p + sag * 0.0, Color(0.05, 0.25, 0.1, 0.9), 2.0 * pv_boost)
			prev = p
			var col: Color = cols[idx % cols.size()]
			var ph := fposmod(fx_t * 1.6 - float(idx) * 0.37, 3.0)
			var on := 1.0 if ph < 1.6 else 0.25
			on *= 0.75 + 0.25 * sin(fx_t * 9.0 + float(idx))
			tb_circle(p, 9.0 * pv_boost, Color(col.r, col.g, col.b, 0.22 * on), 14)
			tb_circle(p, 4.2 * pv_boost, Color(col.r * on + 0.1, col.g * on + 0.1, col.b * on + 0.1, 1.0), 10)
			tb_circle(p - Vector2(1.2, 1.2) * pv_boost, 1.4 * pv_boost, Color(1, 1, 1, 0.8 * on), 6)
			idx += 1
	tb_flush(c)


func _h(x: float) -> float:
	return fposmod(sin(x * 127.1) * 43758.5453, 1.0)


# animações das mesas especiais (desenhadas por cima do pano, embaixo das bolas); tudo vem do tempo
# (sem lista de partículas) e com pouca opacidade para não atrapalhar a mira
func _draw_felt_fx() -> void:
	var kind := str(felt_def().get("anim", ""))
	if kind == "":
		return
	var c := felt_fx
	var t := fx_t
	var W2 := HW - 20.0
	var H2 := HH - 20.0
	match kind:
		"stars":
			for i in 60:
				var p := Vector2((_h(float(i) * 1.7) * 2.0 - 1.0) * W2, (_h(float(i) * 3.1) * 2.0 - 1.0) * H2)
				var tw: float = pow(0.5 + 0.5 * sin(t * (1.5 + _h(float(i)) * 3.0) + float(i)), 3.0)
				tb_circle(p, 1.2 + tw * 1.6, Color(1.0, 0.95, 0.8, 0.25 + 0.55 * tw))
				if tw > 0.85:
					tb_line(p - Vector2(6, 0), p + Vector2(6, 0), Color(1, 1, 1, 0.35 * tw), 1.0)
					tb_line(p - Vector2(0, 6), p + Vector2(0, 6), Color(1, 1, 1, 0.35 * tw), 1.0)
			var ph := fposmod(t * 0.35, 1.0)
			var sid: float = floor(t * 0.35)
			var a0 := Vector2((_h(sid) * 1.6 - 0.8) * W2, -H2 + _h(sid * 2.0) * 60.0)
			var hd := a0 + Vector2(260, 160) * ph
			if ph < 0.6:
				for k in 10:
					var q := hd - Vector2(26, 16) * float(k) * 0.6
					tb_circle(q, 2.4 * (1.0 - float(k) / 10.0), Color(1.0, 0.95, 0.8, 0.7 * (1.0 - float(k) / 10.0) * (1.0 - ph / 0.6)))
		"aurora":
			for k in 3:
				var pts := PackedVector2Array()
				for j in 41:
					var x := -W2 + float(j) / 40.0 * W2 * 2.0
					var y := sin(x * 0.006 + t * 0.6 + float(k) * 2.1) * 80.0 + sin(x * 0.017 - t * 0.9 + float(k)) * 30.0 + (float(k) - 1.0) * 70.0
					pts.append(Vector2(x, y))
				var col: Color = [Color(0.3, 1.0, 0.7), Color(0.5, 0.5, 1.0), Color(0.2, 0.9, 1.0)][k]
				c.draw_polyline(pts, Color(col.r, col.g, col.b, 0.06), 70.0)
				c.draw_polyline(pts, Color(col.r, col.g, col.b, 0.10), 30.0)
				c.draw_polyline(pts, Color(col.r, col.g, col.b, 0.22), 6.0)
		"matrix":
			var fnt := font
			for col_i in 26:
				var x := -W2 + (float(col_i) + 0.5) / 26.0 * W2 * 2.0
				var spd := 60.0 + _h(float(col_i) * 2.3) * 90.0
				var head := fposmod(t * spd + _h(float(col_i)) * 900.0, H2 * 2.0 + 200.0) - H2 - 100.0
				for k in 12:
					var y := head - float(k) * 17.0
					if absf(y) > H2:
						continue
					var ch: String = ["0", "1", "7", "Z", "X", "4", "9", "8", "$", "#"][int(_h(float(col_i) * 11.0 + float(k) + floor(t * 6.0)) * 10.0) % 10]
					var a := (1.0 - float(k) / 12.0) * (0.6 if k > 0 else 0.95)
					c.draw_string(fnt, Vector2(x - 7, y), ch, HORIZONTAL_ALIGNMENT_CENTER, 14, 16, Color(0.75, 1.0, 0.8, a) if k == 0 else Color(0.15, 1.0, 0.45, a * 0.7))
		"lava":
			for i in 7:
				var p := Vector2((_h(float(i) * 5.3) * 2.0 - 1.0) * W2 * 0.85, (_h(float(i) * 2.9) * 2.0 - 1.0) * H2 * 0.8)
				var pu := 0.5 + 0.5 * sin(t * 1.3 + float(i) * 1.9)
				tb_circle(p, 50.0 + 25.0 * pu, Color(1.0, 0.35, 0.05, 0.05 + 0.05 * pu), 32)
			for i in 40:
				var life := fposmod(t * (0.12 + _h(float(i)) * 0.12) + _h(float(i) * 7.0), 1.0)
				var x := (_h(float(i) * 3.3) * 2.0 - 1.0) * W2 + sin(t * 2.0 + float(i)) * 8.0
				var y := H2 - life * H2 * 2.0
				tb_circle(Vector2(x, y), 1.5 + (1.0 - life) * 2.0, Color(1.0, 0.6 - life * 0.4, 0.15, 0.7 * sin(life * PI)))
		"sakura":
			for i in 34:
				var life := fposmod(t * (0.06 + _h(float(i)) * 0.05) + _h(float(i) * 4.0), 1.0)
				var x := (_h(float(i) * 2.2) * 2.0 - 1.0) * W2 + sin(t * 0.8 + float(i)) * 40.0 + life * 120.0
				x = fposmod(x + W2, W2 * 2.0) - W2
				var y := -H2 + life * H2 * 2.0
				var rot := t * (1.0 + _h(float(i))) + float(i)
				var pts2 := PackedVector2Array()
				for j in 10:
					var aa := float(j) / 10.0 * TAU
					pts2.append(Vector2(x, y) + Vector2(cos(aa) * 6.0, sin(aa) * 3.4 * (0.4 + 0.6 * absf(sin(rot)))).rotated(rot))
				tb_poly(pts2, Color(1.0, 0.82, 0.88, 0.75 * sin(life * PI)))
		"sea":
			for i in 9:
				var p := Vector2(sin(t * 0.3 + float(i) * 2.1) * W2 * 0.8, cos(t * 0.25 + float(i) * 1.3) * H2 * 0.7)
				tb_circle(p, 60.0 + 20.0 * sin(t + float(i)), Color(0.6, 1.0, 1.0, 0.045), 32)
			for i in 30:
				var life := fposmod(t * (0.08 + _h(float(i)) * 0.08) + _h(float(i) * 9.0), 1.0)
				var x := (_h(float(i) * 1.9) * 2.0 - 1.0) * W2 + sin(t * 3.0 + float(i)) * 6.0
				var y := H2 - life * H2 * 2.0
				var rr := 2.0 + _h(float(i) * 3.0) * 4.0
				tb_ring(Vector2(x, y), rr, Color(0.85, 1.0, 1.0, 0.5 * sin(life * PI)), 1.2, 12)
				tb_circle(Vector2(x - rr * 0.35, y - rr * 0.35), rr * 0.25, Color(1, 1, 1, 0.5 * sin(life * PI)))
		"storm":
			for i in 70:
				var life := fposmod(t * 1.6 + _h(float(i) * 5.0), 1.0)
				var x := (_h(float(i) * 2.7) * 2.2 - 1.1) * W2 + life * 80.0
				var y := -H2 + life * H2 * 2.0
				if absf(x) < W2:
					tb_line(Vector2(x, y), Vector2(x - 8, y - 22), Color(0.75, 0.85, 1.0, 0.28), 1.2)
			var cyc := fposmod(t, 5.0)
			if cyc < 0.35:
				var fl := (1.0 if cyc < 0.08 or (cyc > 0.16 and cyc < 0.22) else 0.3)
				c.draw_rect(Rect2(-W2, -H2, W2 * 2.0, H2 * 2.0), Color(0.75, 0.85, 1.0, 0.04 * fl))
				var sd: float = floor(t / 5.0)
				var pts3 := PackedVector2Array()
				var q := Vector2((_h(sd) * 1.6 - 0.8) * W2, -H2)
				pts3.append(q)
				while q.y < H2 * 0.6:
					q += Vector2((_h(sd + q.y) - 0.5) * 70.0, 40.0)
					pts3.append(q)
				c.draw_polyline(pts3, Color(0.7, 0.85, 1.0, 0.35 * fl), 8.0)
				c.draw_polyline(pts3, Color(1, 1, 1, 0.8 * fl), 2.0)
		"snow":
			for i in 56:
				var life := fposmod(t * (0.05 + _h(float(i)) * 0.05) + _h(float(i) * 4.0), 1.0)
				var x := (_h(float(i) * 2.2) * 2.0 - 1.0) * W2 + sin(t * 0.9 + float(i)) * 22.0
				var y := -H2 + life * H2 * 2.0
				var rr := 1.6 + _h(float(i) * 7.0) * 2.6
				var al := 0.65 * sin(life * PI)
				tb_circle(Vector2(x, y), rr * 1.9, Color(1, 1, 1, al * 0.18))
				tb_circle(Vector2(x, y), rr, Color(1, 1, 1, al))
				if i % 7 == 0:
					var fr := rr * 3.2
					for a2 in 3:
						var dv := Vector2.from_angle(float(a2) * PI / 3.0 + t * 0.5) * fr
						tb_line(Vector2(x, y) - dv, Vector2(x, y) + dv, Color(1, 1, 1, al * 0.8), 1.0)
		"glints":
			for i in 26:
				var life := fposmod(t * 0.5 + _h(float(i) * 6.0), 1.0)
				var cyc2: float = floor(t * 0.5 + _h(float(i) * 6.0))
				var p := Vector2((_h(float(i) + cyc2 * 3.3) * 2.0 - 1.0) * W2, (_h(float(i) * 2.0 + cyc2 * 1.7) * 2.0 - 1.0) * H2)
				var a := sin(life * PI)
				var sz := 3.0 + a * 9.0
				var col2 := Color(1, 1, 1, 0.75 * a) if i % 3 != 0 else Color(1.0, 0.85, 0.4, 0.75 * a)
				tb_line(p - Vector2(sz, 0), p + Vector2(sz, 0), col2, 1.4)
				tb_line(p - Vector2(0, sz), p + Vector2(0, sz), col2, 1.4)
				tb_circle(p, 1.8 * a, col2)
	tb_flush(c)


func _draw_cue_fx(additive: bool) -> void:
	var kind: String = turn_cue_def().get("fx", "")
	if kind == "":
		return
	var sn := FxScript.Sink.new()
	var sa := FxScript.Sink.new()
	if additive:
		sa.t = cue_fx_a
	else:
		sn.t = cue_fx_n
	FxScript.draw(sn, sa, kind, fx_t, cue_s.rotation, 1.0)
	sn.flush()
	sa.flush()


func update_cue() -> void:
	var cue := get_ball(0)
	var show: bool = ((st == St.AIM or st == St.STRIKE) or (st == St.REPLAY and rp_cue_vis)) and not cue.is_empty() and bool(cue.on)
	cue_s.visible = show
	cue_sh.visible = show
	var has_fx: bool = show and turn_cue_def().get("fx", "") != ""
	cue_fx_n.visible = has_fx
	cue_fx_a.visible = has_fx
	if not show:
		return
	var cs := turn_cue_def()
	if cue_applied != cs.id:
		cue_applied = cs.id
		var mythic: bool = cs.has("theme")
		var nm := ShaderMaterial.new()
		nm.shader = load("res://shaders/cue_mythic.gdshader") if mythic else load("res://shaders/cue.gdshader")
		cue_s.material = nm
		cue_s.scale = Vector2(560.0 / 64.0, (17.0 * (2.2 if mythic else 1.0)) / 64.0)
		if mythic:
			nm.set_shader_parameter("theme", int(cs.theme))
			nm.set_shader_parameter("glow", cs.glow)
			nm.set_shader_parameter("shaft", cs.shaft)
			nm.set_shader_parameter("ring", cs.ring)
			nm.set_shader_parameter("pad", 2.2)
			nm.set_shader_parameter("ulen", 560.0 / 8.5)
		for sp in ([] if mythic else [cue_s]):
			var m: ShaderMaterial = sp.material
			m.set_shader_parameter("shaft", cs.shaft)
			m.set_shader_parameter("butt", cs.butt)
			m.set_shader_parameter("accent", cs.accent)
			m.set_shader_parameter("ring", cs.ring)
			m.set_shader_parameter("wrap", cs.wrap)
			m.set_shader_parameter("pat", int(cs.pat))
			m.set_shader_parameter("shine", int(cs.get("shine", 0)))
			m.set_shader_parameter("butt2", cs.get("butt2", cs.butt))
	var dir := Vector2.from_angle(aim_angle)
	var pull := power * 130.0
	if st == St.STRIKE:
		var k := clampf(strike_t / strike_dur, 0.0, 1.0)
		pull = strike_pull * (1.0 - k * k)
	elif st == St.REPLAY:
		pull = rp_pull
	var tip: Vector2 = cue.pos - dir * (R + 4.0 + pull) + Vector2(-dir.y, dir.x) * spin.x * R * 0.6
	cue_s.position = tip
	cue_s.rotation = aim_angle + PI
	cue_sh.position = tip + Vector2(5, 9)
	cue_sh.rotation = aim_angle + PI
	if has_fx:
		var butt: Vector2 = tip + Vector2.from_angle(aim_angle + PI) * 560.0
		cue_fx_n.position = butt
		cue_fx_a.position = butt
		cue_fx_n.queue_redraw()
		cue_fx_a.queue_redraw()


# tipo do aviso pelo texto: falta/erro em vermelho, acerto em verde, chance em laranja, resto azul
func msg_kind(t: String) -> String:
	var l := t.to_lower()
	if l.begins_with("chance") or l.contains("na chance") or l.contains("cantada"):
		return "warn"
	if l.begins_with("falta") or l.contains("errou") or l.contains("esgotado") or l.contains("passa a vez") or l.contains("não era") or l.contains("perdeu") or l.contains("saiu"):
		return "err"
	if l.begins_with("boa") or l.contains("joga de novo") or l.contains("matou todas") or l.contains("retomada") or l.contains("joga com as") or l.contains("tacada!"):
		return "ok"
	return "info"


func kind_color(k: String) -> Color:
	match k:
		"err":
			return Color("e5484d")
		"ok":
			return Color("30c46b")
		"warn":
			return Color("f5a524")
		"hand":
			return Color("f2f2ec")
	return Color("4aa3ff")


# ícone desenhado (não depende de a fonte ter o símbolo)
func kind_icon(c: CanvasItem, ctr: Vector2, r: float, k: String, al: float) -> void:
	var col := kind_color(k)
	c.draw_circle(ctr, r, Color(col.r, col.g, col.b, al))
	var ink := Color(0.06, 0.07, 0.1, al)
	match k:
		"ok":
			c.draw_polyline(PackedVector2Array([ctr + Vector2(-r * 0.45, 0), ctr + Vector2(-r * 0.12, r * 0.35), ctr + Vector2(r * 0.48, -r * 0.35)]), ink, maxf(2.0, r * 0.22))
		"err", "warn":
			c.draw_line(ctr + Vector2(0, -r * 0.5), ctr + Vector2(0, r * 0.15), ink, maxf(2.0, r * 0.22))
			c.draw_circle(ctr + Vector2(0, r * 0.45), r * 0.13, ink)
		"hand":
			c.draw_circle(ctr, r * 0.55, Color(1, 1, 1, al))
			c.draw_arc(ctr, r * 0.55, 0, TAU, 20, ink, 1.5)
		_:
			c.draw_line(ctr + Vector2(0, -r * 0.1), ctr + Vector2(0, r * 0.5), ink, maxf(2.0, r * 0.22))
			c.draw_circle(ctr + Vector2(0, -r * 0.45), r * 0.13, ink)


# aviso em cartão: fundo escuro arredondado, ícone colorido e texto branco (quebra em 2 linhas se for comprido)
func hud_card(t: String, cx: float, y: float, k: String, al: float, size: int = 22) -> void:
	if al <= 0.01 or t == "":
		return
	var maxw := minf(vw - 260.0, 860.0)
	var lines: Array = [t]
	var fs := size
	var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if tw > maxw:
		# divide no espaço mais perto do meio
		var mid := t.length() / 2
		var cut := -1
		for d in t.length():
			if mid + d < t.length() and t[mid + d] == " ":
				cut = mid + d
				break
			if mid - d > 0 and t[mid - d] == " ":
				cut = mid - d
				break
		if cut > 0:
			lines = [t.substr(0, cut), t.substr(cut + 1)]
		fs = size - 2
		tw = 0.0
		for ln in lines:
			tw = maxf(tw, font.get_string_size(str(ln), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		tw = minf(tw, maxw)
	var lh := fs + 8.0
	var h := 22.0 + lh * lines.size()
	var w := tw + h * 0.5 + 64.0
	var slide := (1.0 - al) * -10.0
	var rect := Rect2(cx - w / 2.0, y + slide, w, h)
	var col := kind_color(k)
	var sb: StyleBoxFlat = ui.sbox(Color(0.055, 0.07, 0.11, 0.95 * al), int(minf(h * 0.5, 26.0)), Color(col.r, col.g, col.b, 0.75 * al), 2, 6)
	sb.shadow_color = Color(0, 0, 0, 0.45 * al)
	hud.draw_style_box(sb, rect)
	var ir := minf(15.0, h * 0.5 - 7.0)
	kind_icon(hud, Vector2(rect.position.x + 14.0 + ir, rect.get_center().y), ir, k, al)
	var tx := rect.position.x + 24.0 + ir * 2.0
	for i in lines.size():
		var by := rect.position.y + 11.0 + lh * i + fs * 0.92
		hud.draw_string(font, Vector2(tx, by), str(lines[i]), HORIZONTAL_ALIGNMENT_LEFT, rect.end.x - tx - 16.0, fs, Color(1, 1, 1, al))


# faixa de "SUA VEZ": cartão central com a cor de quem joga (verde você, vermelho adversário, azul IA/parceiro)
func _turn_banner(title: String, sub: String, col: Color, cx: float, al: float) -> void:
	var fs := 46
	var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var w := maxf(tw + 120.0, 420.0)
	var h := 96.0 if sub != "" else 80.0
	var y := 262.0 - h / 2.0 + (1.0 - al) * 14.0
	var rect := Rect2(cx - w / 2.0, y, w, h)
	var sb: StyleBoxFlat = ui.sbox(Color(0.05, 0.065, 0.1, 0.93 * al), 22, Color(col.r, col.g, col.b, 0.9 * al), 3, 10)
	sb.shadow_color = Color(0, 0, 0, 0.5 * al)
	hud.draw_style_box(sb, rect)
	# brilho da cor no topo do cartão
	hud.draw_style_box(ui.sbox(Color(col.r, col.g, col.b, 0.16 * al), 20), Rect2(rect.position + Vector2(3, 3), Vector2(w - 6, h * 0.42)))
	hud.draw_string(font, Vector2(rect.position.x, rect.position.y + (54.0 if sub != "" else 56.0)), title, HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color(1, 1, 1, al))
	if sub != "":
		hud.draw_string(font, Vector2(rect.position.x, rect.position.y + 82.0), sub, HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color(col.lightened(0.35).r, col.lightened(0.35).g, col.lightened(0.35).b, al))


func ctext(s: String, cx: float, y: float, size: int, col: Color) -> void:
	hud.draw_string_outline(font, Vector2(cx - 600.0, y), s, HORIZONTAL_ALIGNMENT_CENTER, 1200, size, 6, Color(0, 0, 0, 0.7))
	hud.draw_string(font, Vector2(cx - 600.0, y), s, HORIZONTAL_ALIGNMENT_CENTER, 1200, size, col)


# canaleta das bolas encaçapadas (igual às mesas de bar): fica entre a mesa e a barra de força,
# as bolas descem rolando e empilham de baixo para cima na ordem em que caíram
func _draw_tray() -> void:
	if st == St.MENU or st == St.REPLAY:
		tray.clear()
		tray_y.clear()
		tray_v.clear()
		return
	# o placar pode ser redesenhado a 30/15 quadros: usa o tempo real desde o último desenho
	var now := Time.get_ticks_msec()
	var dt := clampf(float(now - _tray_ms) / 1000.0, 0.0, 0.1)
	_tray_ms = now
	var gone := {}
	for b in balls:
		if b.n != 0 and not b.on:
			gone[int(b.n)] = true
			if not tray.has(int(b.n)) and (float(b.drop) < 0.0 or float(b.drop) >= 0.2):
				tray.append(int(b.n))
	for n in tray.duplicate():
		if not gone.has(n):
			tray.erase(n)
			tray_y.erase(n)
			tray_v.erase(n)
	var s := scale.x
	var wr := position.x + 552.0 * s
	var bl := vw - 96.0
	var gap := bl - wr
	if gap < 30.0:
		return
	var tw := minf(34.0, gap - 8.0)
	var r := tw * 0.5 - 4.0
	var cx := (wr + bl) * 0.5
	var top := 150.0
	var bot := 596.0
	var rect := Rect2(cx - tw * 0.5, top, tw, bot - top)
	var rad := int(tw * 0.5)
	# canaleta: sombra, aro metálico escovado, vidro escuro com brilho lateral
	hud.draw_style_box(ui.sbox(Color(0, 0, 0, 0.5), rad + 5), rect.grow(5).grow_individual(0, 0, 0, 3))
	var frame: StyleBoxFlat = ui.sbox(Color("1a1f27"), rad + 3, Color("d7dde5"), 2, 0)
	hud.draw_style_box(frame, rect.grow(3))
	hud.draw_style_box(ui.sbox(Color("05070b"), rad), rect)
	# vidro: degradê (mais claro no meio) para parecer um tubo redondo
	var ix := rect.position.x + 3.0
	var iw := tw - 6.0
	var gy0 := top + rad
	var gy1 := bot - rad
	hud.draw_polygon(PackedVector2Array([Vector2(ix, gy0), Vector2(ix + iw * 0.5, gy0), Vector2(ix + iw * 0.5, gy1), Vector2(ix, gy1)]),
		PackedColorArray([Color(0.1, 0.13, 0.18, 0.9), Color(0.16, 0.2, 0.27, 0.6), Color(0.16, 0.2, 0.27, 0.6), Color(0.1, 0.13, 0.18, 0.9)]))
	hud.draw_polygon(PackedVector2Array([Vector2(ix + iw * 0.5, gy0), Vector2(ix + iw, gy0), Vector2(ix + iw, gy1), Vector2(ix + iw * 0.5, gy1)]),
		PackedColorArray([Color(0.16, 0.2, 0.27, 0.6), Color(0.02, 0.03, 0.05, 0.95), Color(0.02, 0.03, 0.05, 0.95), Color(0.16, 0.2, 0.27, 0.6)]))
	# boca de caçapa no alto (de onde as bolas descem), com aro prateado
	var mc := Vector2(cx, top + 2.0)
	hud.draw_circle(mc, tw * 0.5 + 6.0, Color(0, 0, 0, 0.45))
	hud.draw_circle(mc, tw * 0.5 + 4.0, Color("c3cad3"))
	hud.draw_circle(mc, tw * 0.5 + 1.5, Color("6c7480"))
	hud.draw_circle(mc, tw * 0.5 - 1.0, Color("030405"))
	hud.draw_arc(mc, tw * 0.5 + 3.0, PI * 1.1, PI * 1.9, 12, Color(1, 1, 1, 0.55), 1.5)
	# bolas: caem com gravidade, quicam ao chegar e o número gira enquanto rolam
	for i in tray.size():
		var n: int = tray[i]
		var ty := bot - 4.0 - r - float(i) * (r * 2.0 + 1.0)
		var cy: float = tray_y.get(n, top + r)
		var v: float = tray_v.get(n, 0.0)
		if cy < ty or absf(v) > 0.0:
			v += 2200.0 * dt
			cy += v * dt
			if cy >= ty:
				cy = ty
				v = -v * 0.32 if v > 160.0 else 0.0
				if v != 0.0 and absf(v) > 120.0:
					play("hit", 0.18)
		tray_y[n] = cy
		tray_v[n] = v
		_tray_ball(Vector2(cx, cy), r, n, cy / r)
	# reflexo do vidro por cima das bolas
	hud.draw_line(Vector2(rect.position.x + 6, top + 16), Vector2(rect.position.x + 6, bot - 14), Color(1, 1, 1, 0.16), 2.5)
	hud.draw_line(Vector2(rect.end.x - 6, top + 30), Vector2(rect.end.x - 6, bot - 30), Color(1, 1, 1, 0.05), 1.5)
	# contador embaixo
	var ctxt := "%d/15" % tray.size() if mode != Mode.TRAIN else str(tray.size())
	var cr := Rect2(cx - 26, bot + 8, 52, 22)
	hud.draw_style_box(ui.sbox(Color(0.04, 0.06, 0.1, 0.9), 11, Color(1, 1, 1, 0.18), 1, 0), cr)
	hud.draw_string(font, Vector2(cr.position.x, cr.position.y + 16), ctxt, HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, 14, Color(1, 1, 1, 0.85))


func _tray_ball(c: Vector2, r: float, n: int, rot: float = 0.0) -> void:
	var col: Color = BALL_COL[n if n <= 8 else n - 8]
	var white := Color(0.97, 0.96, 0.91)
	hud.draw_circle(c + Vector2(0.8, 2.0), r, Color(0, 0, 0, 0.45))
	if n > 8:
		hud.draw_circle(c, r, white)
		# faixa da listrada recortada no formato da bola
		var band := PackedVector2Array()
		var hb := r * 0.5
		var steps := 10
		for k in steps + 1:
			var yy := lerpf(-hb, hb, float(k) / steps)
			band.append(c + Vector2(sqrt(maxf(0.0, r * r - yy * yy)), yy))
		for k in steps + 1:
			var yy := lerpf(hb, -hb, float(k) / steps)
			band.append(c + Vector2(-sqrt(maxf(0.0, r * r - yy * yy)), yy))
		hud.draw_colored_polygon(band, col)
	else:
		hud.draw_circle(c, r, col)
	# volume: sombra na parte de baixo e brilho em cima
	hud.draw_arc(c, r * 0.8, PI * 0.05, PI * 0.95, 14, Color(0, 0, 0, 0.22), r * 0.4)
	# número girando
	var nc := c + Vector2(sin(rot), -cos(rot) * 0.15) * r * 0.25
	hud.draw_circle(nc, r * 0.5, white)
	hud.draw_set_transform(nc, sin(rot) * 0.6, Vector2.ONE)
	hud.draw_string(font, Vector2(-r, r * 0.28), str(n), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, int(r * 0.8), Color(0.05, 0.05, 0.05))
	hud.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	hud.draw_arc(c, r, 0, TAU, 24, Color(0, 0, 0, 0.55), 1.2)
	hud.draw_circle(c + Vector2(-r * 0.36, -r * 0.42), r * 0.28, Color(1, 1, 1, 0.5))
	hud.draw_circle(c + Vector2(-r * 0.42, -r * 0.48), r * 0.12, Color(1, 1, 1, 0.8))


func mini_ball(c: Vector2, n: int, alpha: float) -> void:
	var col: Color = BALL_COL[n if n <= 8 else n - 8]
	col.a = alpha
	var white := Color(0.96, 0.95, 0.9, alpha)
	if n > 8:
		hud.draw_circle(c, 10, white)
		hud.draw_rect(Rect2(c.x - 9, c.y - 4, 18, 8), col, true)
	else:
		hud.draw_circle(c, 10, col)
	hud.draw_arc(c, 10, 0, TAU, 20, Color(0, 0, 0, 0.5 * alpha), 1.5)
	hud.draw_circle(c + Vector2(-3, -3), 3, Color(1, 1, 1, 0.35 * alpha))


func _draw_hud() -> void:
	if st == St.MENU or st == St.REPLAY:
		return
	var cx := (vw - 110.0) / 2.0
	var prr := pause_rect()
	hud.draw_style_box(ui.sbox(Color(0.04, 0.07, 0.12, 0.88), 16, Color(1, 1, 1, 0.18), 1, 4), prr)
	var pc := prr.get_center()
	hud.draw_style_box(ui.sbox(Color.WHITE, 3), Rect2(pc + Vector2(-11, -13), Vector2(8, 26)))
	hud.draw_style_box(ui.sbox(Color.WHITE, 3), Rect2(pc + Vector2(3, -13), Vector2(8, 26)))
	if st != St.OVER and replay != null:
		var rr := rec_rect()
		var sv: bool = replay.busy
		hud.draw_style_box(ui.sbox(Color(0.04, 0.07, 0.12, 0.88), 14, Color(1.0, 0.35, 0.35, 0.6), 1, 4), rr)
		var blink := 0.55 + 0.45 * sin(fx_t * 4.0)
		hud.draw_circle(rr.position + Vector2(14, 15), 6.0, Color(1.0, 0.2, 0.2, blink if not sv else 1.0))
		hud.draw_string(font, rr.position + Vector2(23, 21), "..." if sv else "30s", HORIZONTAL_ALIGNMENT_LEFT, 40, 15, Color.WHITE)
	if mode != Mode.TRAIN:
		for i in 2:
			_draw_player_panel(i)
		# selo VS entre as duas placas
		var vc := Vector2(510, 39)
		hud.draw_circle(vc + Vector2(0, 2), 19, Color(0, 0, 0, 0.45))
		hud.draw_circle(vc, 18, Color("141a26"))
		hud.draw_arc(vc, 18, 0, TAU, 32, Color("f4c542"), 2.5)
		hud.draw_string(font, vc + Vector2(-18, 6), "VS", HORIZONTAL_ALIGNMENT_CENTER, 36, 15, Color("f4c542"))
		# regra da partida (só aparece quando não é a clássica) + situação especial
		if regra != "classic":
			var tag := rule_name()
			if chance_team >= 0:
				tag = "CHANCE: %s PRECISA MATAR TODAS" % str(players[chance_team]).to_upper()
			elif bonus_visit and st == St.AIM:
				tag = "%s  •  2 TACADAS" % tag
			var tw := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 26.0
			var tr := Rect2(vc.x - tw / 2.0, 62, tw, 24)
			var tcol := Color("e74c3c") if chance_team >= 0 else Color("f4c542")
			hud.draw_style_box(ui.sbox(Color(0.04, 0.07, 0.12, 0.9), 12, tcol, 2, 4), tr)
			hud.draw_string(font, tr.position + Vector2(0, 17), tag, HORIZONTAL_ALIGNMENT_CENTER, tw, 14, tcol)
	else:
		ctext("Treino livre", cx, 44, 28, Color.WHITE)
	if mode != Mode.TRAIN and st != St.OVER:
		var el := float(Time.get_ticks_msec() - banner_ms) / 1000.0
		if el >= 0.0 and el < 1.9:
			var al := clampf(minf(el * 5.0, (1.9 - el) * 2.5), 0.0, 1.0)
			var vtxt := "SUA VEZ"
			var vsub := ""
			var vcol := Color("30c46b")
			if mode == Mode.ONLINE:
				if shooter() != net_seat:
					vtxt = "VEZ DO ADVERSÁRIO"
					vcol = Color("e5484d")
				if net4 and shooter() != net_seat:
					var mate: bool = shooter() % 2 == net_seat % 2
					vtxt = "VEZ DO PARCEIRO" if mate else "VEZ DO ADVERSÁRIO"
					vsub = str(seat_names[shooter()])
					vcol = Color("4aa3ff") if mate else Color("e5484d")
			elif cur_ai() or (net4 and bot_seats.has(shooter())):
				vtxt = "VEZ DA IA"
				vsub = "GoScripts"
				vcol = Color("4aa3ff")
			elif mode == Mode.TWO:
				vsub = String(players[turn])
			if not (mode == Mode.ONLINE and (self_away or opp_away_t > 0.0)):
				_turn_banner(vtxt, vsub, vcol, cx, al)
	var net_pause: bool = mode == Mode.ONLINE and st != St.OVER and (self_away or opp_away_t > 0.0)
	if msg_t > 0.0 and st != St.OVER and not net_pause:
		hud_card(msg, cx, MSG_Y, msg_kind(msg), clampf(msg_t * 3.0, 0.0, 1.0))
	if net_pause:
		# partida pausada: aviso pequeno no alto (no lugar das mensagens), sem tampar a mesa
		if self_away:
			hud_card("PARTIDA PAUSADA  •  Sua internet caiu, voltando... %ds" % maxi(0, NET_AWAY_S - int(net.away_t)), cx, MSG_Y, "err", 1.0, 20)
		else:
			hud_card("PARTIDA PAUSADA  •  %s caiu da conexão  •  %ds" % [opp_away_name, int(ceil(opp_away_t))], cx, MSG_Y, "warn", 1.0, 20)
	if mode == Mode.ONLINE and net_wait_t > 3.0 and st == St.ROLL:
		# a tacada já parou aqui, mas o resultado vem do anfitrião: deixa claro que é a conexão dele
		var hn: String = str(seat_names[0]) if net4 and seat_names.size() > 0 else str(players[0])
		var dots := ".".repeat(1 + int(Time.get_ticks_msec() / 400) % 3)
		hud.draw_rect(Rect2(cx - 330, 300, 660, 70), Color(0, 0, 0, 0.7), true)
		ctext("Aguardando %s%s" % [hn, dots], cx, 332, 26, Color.WHITE)
		ctext("(conexão lenta ou o jogo dele foi minimizado)", cx, 360, 17, Color(1, 1, 1, 0.7))
	_draw_tray()
	if human_turn():
		var br := bar_rect()
		hud.draw_rect(br.grow(5), Color(0, 0, 0, 0.55), true)
		hud.draw_rect(br, Color(0.08, 0.1, 0.12, 0.9), true)
		var fh := br.size.y * power
		hud.draw_rect(Rect2(br.position.x, br.position.y, br.size.x, fh), Color(1.0, 0.85 - 0.6 * power, 0.15), true)
		for k in range(1, 10):
			hud.draw_line(Vector2(br.position.x, br.position.y + br.size.y * k / 10.0), Vector2(br.position.x + 14, br.position.y + br.size.y * k / 10.0), Color(1, 1, 1, 0.5), 2.0)
		hud.draw_rect(br, Color.WHITE, false, 3.0)
		hud.draw_string(font, Vector2(br.position.x - 20, br.position.y - 14), "FORÇA", HORIZONTAL_ALIGNMENT_CENTER, br.size.x + 40, 20, Color.WHITE)
		hud.draw_string(font, Vector2(br.position.x - 20, br.end.y + 18), "puxe e solte", HORIZONTAL_ALIGNMENT_CENTER, br.size.x + 40, 14, Color(1, 1, 1, 0.7))
		var dc := dial_center()
		hud.draw_circle(dc + Vector2(0, 3), 36, Color(0, 0, 0, 0.35))
		hud.draw_circle(dc, 34, Color(0.08, 0.1, 0.12, 0.92))
		for k in 12:
			var ang := dial_rot + k * TAU / 12.0
			hud.draw_line(dc + Vector2.from_angle(ang) * 24.0, dc + Vector2.from_angle(ang) * 32.0, Color(1, 1, 1, 0.8 if k == 0 else 0.45), 3.0 if k == 0 else 2.0)
		hud.draw_circle(dc, 9, Color("ffe066"))
		hud.draw_arc(dc, 34, 0, TAU, 40, Color.WHITE, 2.5)
		hud.draw_string(font, Vector2(dc.x - 40, dc.y + 54), "AJUSTE FINO", HORIZONTAL_ALIGNMENT_CENTER, 80, 12, Color(1, 1, 1, 0.75))
		var sc := spin_center()
		hud.draw_circle(sc + Vector2(0, 3), 40, Color(0, 0, 0, 0.4))
		hud.draw_circle(sc, 38, Color("f2f2ec"))
		hud.draw_circle(sc + Vector2(-8, -10), 26, Color(1, 1, 1, 0.55))
		hud.draw_arc(sc, 38, 0, TAU, 48, Color(0.1, 0.1, 0.1, 0.9), 3.0)
		hud.draw_line(sc + Vector2(-34, 0), sc + Vector2(34, 0), Color(0, 0, 0, 0.22), 1.5)
		hud.draw_line(sc + Vector2(0, -34), sc + Vector2(0, 34), Color(0, 0, 0, 0.22), 1.5)
		hud.draw_arc(sc, 20, 0, TAU, 32, Color(0, 0, 0, 0.15), 1.5)
		var sdot := sc + spin * 32.0
		hud.draw_circle(sdot, 8, Color("d4202a"))
		hud.draw_arc(sdot, 8, 0, TAU, 20, Color(0, 0, 0, 0.7), 2.0)
		hud.draw_string(font, Vector2(sc.x - 50, 20), "EFEITO", HORIZONTAL_ALIGNMENT_CENTER, 100, 16, Color(1, 1, 1, 0.85))
		if ball_in_hand:
			hud_card("BOLA NA MÃO: arraste a bola branca para onde quiser", cx, 669, "hand", 1.0, 18)
		else:
			hud.draw_string(font, Vector2(20, 706), "Arraste na mesa para mirar  •  EFEITO: toque na bola branca (canto superior)", HORIZONTAL_ALIGNMENT_LEFT, 900, 18, Color(1, 1, 1, 0.6))
	_draw_spin_panel()



# ---------------------------------------------------------------- apostas (moedas do jogo)
const STAKES := [0, 50, 100, 500, 1000]
const AI_STAKES := [0, 50, 100, 200]
var bet_cur := 0  # moedas apostadas na partida atual (já descontadas)
var bet_resuming := false
var match_stake := 0
var net_owner := -1  # lugar do dono da mesa da partida (vem do servidor)


func stake_txt(v: int) -> String:
	if v <= 0:
		return "SEM APOSTA"
	return "1K" if v == 1000 else str(v)


# contra a IA: Fácil até 50, Médio até 100, Difícil até 200
func ai_stake_max(d: int) -> int:
	return [50, 100, 200][clampi(d, 0, 2)]


var bet_online := false


func bet_begin(v: int, online: bool = false) -> void:
	bet_cur = 0
	bet_online = online
	v = mini(v, int(save.coins))
	if v <= 0:
		return
	bet_cur = v
	save.coins -= v
	eco(-v, 0, "bet")
	if net_auto:
		print("BET begin seat=", net_seat, " stake=", v, " coins=", save.coins)
	write_save()
	if ui != null:
		ui.refresh_top()


# fim da partida: "win" leva a mesa (o dobro), "lose" perde, "refund" devolve
func bet_settle(result: String) -> String:
	if bet_cur <= 0:
		return ""
	var v := bet_cur
	bet_cur = 0
	var t := ""
	if result == "win":
		save.coins += v * 2
		eco(v * 2, 0, "bet_win" if bet_online else "aposta_ia")
		t = "Aposta: você levou a mesa! +%d moedas" % (v * 2)
		mission_event("bet_win", 1)
		stat_add("bets_won", 1)
		if v >= 1000:
			stat_add("bet1k_won", 1)
	elif result == "refund":
		save.coins += v
		eco(v, 0, "bet_refund" if bet_online else "aposta_ia")
		t = "Aposta devolvida (%d moedas)" % v
	else:
		t = "Aposta perdida: -%d moedas" % v
	if net_auto:
		print("BET settle ", result, " coins=", save.coins)
	write_save()
	if ui != null:
		ui.refresh_top()
	return t


# o adversário saiu no meio: no 1x1 quem ficou leva a mesa; no 2x2 (quem criou a sala saiu) devolve
func _bet_on_leave() -> String:
	if bet_cur <= 0:
		return ""
	var four: bool = net != null and net.room_seats == 4
	var t := bet_settle("refund" if four else "win")
	return "\n" + t


# ---------------------------------------------------------------- missões diárias e prêmio por dias seguidos
const MISSION_POOL := [
	{"id": "play3", "ev": "play", "n": 3, "txt": "Jogue 3 partidas", "r": 80},
	{"id": "win2", "ev": "win", "n": 2, "txt": "Ganhe 2 partidas", "r": 120},
	{"id": "pocket10", "ev": "pocket", "n": 10, "txt": "Encaçape 10 bolas", "r": 90},
	{"id": "pocket25", "ev": "pocket", "n": 25, "txt": "Encaçape 25 bolas", "r": 160},
	{"id": "sinuca_w1", "ev": "sinuca_win", "n": 1, "txt": "Ganhe 1 partida de sinuca", "r": 80},
	{"id": "truco_w1", "ev": "truco_win", "n": 1, "txt": "Ganhe 1 partida de truco", "r": 80},
	{"id": "truco_call3", "ev": "truco_call", "n": 3, "txt": "Peça TRUCO 3 vezes", "r": 60},
	{"id": "online2", "ev": "online", "n": 2, "txt": "Jogue 2 partidas online", "r": 150},
	{"id": "betwin1", "ev": "bet_win", "n": 1, "txt": "Ganhe 1 partida apostando", "r": 150},
	{"id": "truco_p2", "ev": "truco_play", "n": 2, "txt": "Jogue 2 partidas de truco", "r": 70},
	{"id": "sinuca_p2", "ev": "sinuca_play", "n": 2, "txt": "Jogue 2 partidas de sinuca", "r": 70},
	{"id": "spin1", "ev": "spin", "n": 1, "txt": "Gire a roleta", "r": 40},
	{"id": "play6", "ev": "play", "n": 6, "txt": "Jogue 6 partidas", "r": 180},
	{"id": "win4", "ev": "win", "n": 4, "txt": "Ganhe 4 partidas", "r": 260},
	{"id": "pocket40", "ev": "pocket", "n": 40, "txt": "Encaçape 40 bolas", "r": 240},
	{"id": "multi2", "ev": "multi", "n": 2, "txt": "Encaçape 2 bolas na mesma tacada (2 vezes)", "r": 150},
	{"id": "multi5", "ev": "multi", "n": 5, "txt": "Encaçape 2+ bolas na mesma tacada (5 vezes)", "r": 300},
	{"id": "onwin1", "ev": "online_win", "n": 1, "txt": "Ganhe 1 partida online", "r": 200},
	{"id": "onwin3", "ev": "online_win", "n": 3, "txt": "Ganhe 3 partidas online", "r": 450},
	{"id": "online4", "ev": "online", "n": 4, "txt": "Jogue 4 partidas online", "r": 260},
	{"id": "truco_w3", "ev": "truco_win", "n": 3, "txt": "Ganhe 3 partidas de truco", "r": 220},
	{"id": "sinuca_w3", "ev": "sinuca_win", "n": 3, "txt": "Ganhe 3 partidas de sinuca", "r": 220},
	{"id": "truco_call8", "ev": "truco_call", "n": 8, "txt": "Peça TRUCO 8 vezes", "r": 140},
	{"id": "raspa1", "ev": "raspa", "n": 1, "txt": "Jogue 1 raspadinha", "r": 60},
	{"id": "box1", "ev": "box", "n": 1, "txt": "Abra 1 pacote", "r": 60},
]
const MISSIONS_PER_DAY := 5
const STREAK_REWARDS := [50, 75, 100, 150, 200, 300, 500]


func _day_num(ds: String) -> int:
	var p := ds.split("-")
	if p.size() != 3:
		return -99999
	return int(Time.get_unix_time_from_datetime_dict({"year": int(p[0]), "month": int(p[1]), "day": int(p[2]), "hour": 12, "minute": 0, "second": 0}) / 86400)


# as 3 missões do dia (iguais para o dia todo; trocam à meia-noite)
func missions() -> Array:
	var td := today_str()
	var ms: Dictionary = save.get("missions", {})
	if str(ms.get("date", "")) != td:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(td + my_code())
		var pool := MISSION_POOL.duplicate()
		var pick := []
		while pick.size() < MISSIONS_PER_DAY and pool.size() > 0:
			var i := rng.randi() % pool.size()
			var m: Dictionary = pool[i]
			pool.remove_at(i)
			var same := false
			for q in pick:
				if str(q.ev) == str(m.ev):
					same = true
			if same:
				continue
			pick.append({"id": m.id, "ev": m.ev, "n": m.n, "txt": m.txt, "r": m.r, "prog": 0, "claimed": false})
		ms = {"date": td, "list": pick}
		save["missions"] = ms
	return ms.list


func mission_event(ev: String, amount: int) -> void:
	if bot or net_auto:
		return
	evm_event(ev, amount)
	if ev == "play":
		ref_play()
	var changed := false
	for m in missions():
		if str(m.ev) == ev and int(m.prog) < int(m.n):
			m.prog = mini(int(m.n), int(m.prog) + amount)
			changed = true
	if changed and ui != null:
		ui.missions_badge()



# ---------------------------------------------------------------- missões do evento (valem o evento todo)
# Missões de Natal: progresso guardado em save.evm (some quando o evento acaba). Completou todas:
# ganha o Baralho Noel (só sai aqui) + grana.
const EVENT_MISSIONS := [
	{"id": "nm_play15", "ev": "play", "n": 15, "txt": "Jogue 15 partidas", "c": 600, "g": 0},
	{"id": "nm_win8", "ev": "win", "n": 8, "txt": "Ganhe 8 partidas", "c": 900, "g": 0},
	{"id": "nm_pocket80", "ev": "pocket", "n": 80, "txt": "Encaçape 80 bolas", "c": 700, "g": 0},
	{"id": "nm_truco5", "ev": "truco_win", "n": 5, "txt": "Ganhe 5 partidas de truco", "c": 900, "g": 0},
	{"id": "nm_online6", "ev": "online", "n": 6, "txt": "Jogue 6 partidas online", "c": 1000, "g": 10},
	{"id": "nm_multi10", "ev": "multi", "n": 10, "txt": "Encaçape 2+ bolas na mesma tacada (10 vezes)", "c": 800, "g": 0},
	{"id": "nm_spin7", "ev": "spin_day", "n": 7, "txt": "Gire a roleta em 7 dias diferentes", "c": 0, "g": 15},
]
const EVENT_FINAL := {"item": "dk_noel", "g": 20}


func evm() -> Dictionary:
	var d: Dictionary = save.get("evm", {})
	if str(d.get("id", "")) != str(EVENT.id):
		d = {"id": str(EVENT.id), "p": {}, "got": [], "final": false, "sd": ""}
		save["evm"] = d
	return d


func evm_prog(id: String) -> int:
	return int((evm().p as Dictionary).get(id, 0))


func evm_event(ev: String, amount: int) -> void:
	if not event_active():
		return
	var d := evm()
	if ev == "spin":
		# roleta conta 1 vez por dia
		if str(d.sd) == today_str():
			return
		d.sd = today_str()
		ev = "spin_day"
		amount = 1
	var changed := false
	for m in EVENT_MISSIONS:
		if str(m.ev) == ev:
			var cur := evm_prog(str(m.id))
			if cur < int(m.n):
				d.p[str(m.id)] = mini(int(m.n), cur + amount)
				changed = true
	if changed and ui != null:
		ui.missions_badge()


func evm_ready() -> int:
	if not event_active():
		return 0
	var d := evm()
	var k := 0
	for m in EVENT_MISSIONS:
		if evm_prog(str(m.id)) >= int(m.n) and not (d.got as Array).has(str(m.id)):
			k += 1
	if evm_all_done() and not bool(d.final):
		k += 1
	return k


func evm_all_done() -> bool:
	var got: Array = evm().got
	for m in EVENT_MISSIONS:
		if not got.has(str(m.id)):
			return false
	return true


func evm_claim(id: String) -> void:
	if not event_active():
		return
	var d := evm()
	for m in EVENT_MISSIONS:
		if str(m.id) == id and evm_prog(id) >= int(m.n) and not (d.got as Array).has(id):
			(d.got as Array).append(id)
			var c := int(m.c)
			var g := int(m.g)
			save.coins += c
			save["grana"] = int(save.get("grana", 0)) + g
			eco(c, g, "missao")
			write_save()
			if ui != null:
				var big := ("+%d MOEDAS" % c) if c > 0 else ""
				if g > 0:
					big += ("  " if big != "" else "") + "+%d GRANA" % g
				ui.show_reward("Missão de Natal concluída!", big, {"coins": c})
				ui.refresh_top()
				ui.missions_badge()


func evm_claim_final() -> void:
	var d := evm()
	if not event_active() or not evm_all_done() or bool(d.final):
		return
	d.final = true
	var it := str(EVENT_FINAL.item)
	add_item(it)
	var g := int(EVENT_FINAL.g)
	save["grana"] = int(save.get("grana", 0)) + g
	eco(0, g, "missao")
	write_save()
	if ui != null:
		ui.show_reward("Você completou as Missões de Natal!", "%s  +%d GRANA" % [str(item_def(it).get("name", "")), g], {"coins": 0})
		ui.refresh_top()
		ui.missions_badge()


# ---------------------------------------------------------------- CONVIDE E GANHE
# O servidor guarda o prêmio de convite (total ganho); o celular resgata só a diferença do que já pegou.
func ref_prize(m: Dictionary) -> void:
	var dc := int(m.get("c", 0)) - int(save.get("ref_gc", 0))
	var dg := int(m.get("g", 0)) - int(save.get("ref_gg", 0))
	if dc <= 0 and dg <= 0:
		return
	# no meio de uma partida ou com outra janela aberta: entrega quando voltar ao menu
	if st != St.MENU or (ui != null and ui.has_modal()):
		get_tree().create_timer(3.0).timeout.connect(ref_prize.bind(m))
		return
	save["ref_gc"] = int(m.get("c", 0))
	save["ref_gg"] = int(m.get("g", 0))
	dc = maxi(0, dc)
	dg = maxi(0, dg)
	save.coins += dc
	save["grana"] = int(save.get("grana", 0)) + dg
	eco(dc, dg, "ref")
	write_save()
	if ui != null:
		var why: Array = m.get("why", [])
		var head := "PRÊMIO DE CONVITE!"
		if why.size() > 0:
			var w := str(why[why.size() - 1])
			head = w + "!" if w.begins_with("Convite de") else "%s jogou 3 partidas: prêmio de convite!" % w
		ui.show_reward(head, ("+%d MOEDAS" % dc) + ("  +%d GRANA" % dg if dg > 0 else ""), {"coins": dc})
		ui.refresh_top()


# entrou com o código de um amigo: cada partida terminada conta (o servidor confere e para em 3)
func ref_play() -> void:
	if str(save.get("ref_by", "")) == "" or bool(save.get("ref_done", false)):
		return
	if net != null:
		net.world_send({"t": "ref_play"})

# trocar 1 missão do dia de graça (a que ainda não terminou)
func mission_can_swap() -> bool:
	return str(save.get("mis_swap_day", "")) != today_str()


func mission_swap(id: String) -> bool:
	if not mission_can_swap():
		return false
	var lst: Array = missions()
	var idx := -1
	for i in lst.size():
		if str(lst[i].id) == id and int(lst[i].prog) < int(lst[i].n) and not bool(lst[i].claimed):
			idx = i
	if idx < 0:
		return false
	var used_ev := {}
	var used_id := {}
	for i in lst.size():
		used_id[str(lst[i].id)] = true
		if i != idx:
			used_ev[str(lst[i].ev)] = true
	var opts: Array = []
	for m in MISSION_POOL:
		if not used_id.has(str(m.id)) and not used_ev.has(str(m.ev)):
			opts.append(m)
	if opts.is_empty():
		return false
	var m: Dictionary = opts[randi() % opts.size()]
	lst[idx] = {"id": m.id, "ev": m.ev, "n": m.n, "txt": m.txt, "r": m.r, "prog": 0, "claimed": false}
	save["mis_swap_day"] = today_str()
	write_save()
	return true


func missions_ready() -> int:
	var k := 0
	for m in missions():
		if int(m.prog) >= int(m.n) and not bool(m.claimed):
			k += 1
	return k


func mission_claim(id: String) -> void:
	for m in missions():
		if str(m.id) == id and int(m.prog) >= int(m.n) and not bool(m.claimed):
			m.claimed = true
			save.coins += int(m.r)
			eco(int(m.r), 0, "missao")
			write_save()
			if ui != null:
				ui.show_reward("Missão concluída!", "+%d MOEDAS" % int(m.r), {"coins": int(m.r)})
				ui.refresh_top()
				ui.missions_badge()


func _daily_after_splash() -> void:
	if splash_node != null and is_instance_valid(splash_node):
		get_tree().create_timer(0.5).timeout.connect(_daily_after_splash)
		return
	if ui != null and ui.has_modal():
		get_tree().create_timer(1.5).timeout.connect(_daily_after_splash)
		return
	# boas-vindas: 1ª vez no jogo -> conectar o Google e escolher o nome; quem ainda é "Jogador" -> escolher o nome.
	# Só depois vem o prêmio do dia e o tutorial (a função é chamada de novo quando termina).
	if not net_auto and not bot and ui != null and not ui.onb_active:
		if needs_welcome():
			ui.open_welcome(_daily_after_splash)
			return
		if needs_name():
			ui.open_name_pick(_daily_after_splash)
			return
	daily_flow_done = true
	check_daily()
	get_tree().create_timer(1.0).timeout.connect(_league_after)
	# passe montado em segundo plano (menu parado): abrir o passe depois é na hora
	get_tree().create_timer(3.0).timeout.connect(func():
		if ui != null and st == St.MENU:
			ui.pass_prebuild())


var daily_flow_done := false


# jogador novo de verdade (nunca jogou, nunca viu as boas-vindas)
func needs_welcome() -> bool:
	if bool(save.get("onb_done", false)) or bool(save.get("tut_done", false)):
		return false
	return int(save.get("played", 0)) == 0 and int(save.get("truco_wins", 0)) + int(save.get("truco_losses", 0)) == 0


# ainda sem nome (aparece como "Jogador" para todo mundo)
func needs_name() -> bool:
	var n := str(save.get("name", "")).strip_edges()
	return n == "" or n.to_lower() == "jogador"


# confere o nome escolhido: "" = pode usar; senão devolve o motivo
const NAME_RESERVED := ["jogador", "player", "adversario", "adversário", "convidado", "sinucou", "goscripts", "admin", "adm", "suporte", "moderador", "oficial", "oitao", "oitão"]
func name_problem(n: String) -> String:
	n = name_tidy(n)
	if n.length() < 3:
		return "Use pelo menos 3 letras."
	if n.length() > 15:
		return "Use no máximo 15 letras."
	var rx := RegEx.new()
	rx.compile("^[\\p{L}\\p{N} _.\\-]+$")
	if rx.search(n) == null:
		return "Use só letras, números, espaço, ponto, traço e _."
	var rl := RegEx.new()
	rl.compile("\\p{L}")
	if rl.search(n) == null:
		return "O nome precisa ter letras."
	var low := n.to_lower()
	for w in NAME_RESERVED:
		if low == w or low.begins_with("jogador") or (w.length() >= 5 and low.replace(" ", "").find(w) >= 0):
			return "Esse nome não pode ser usado. Escolha um nome seu."
	if safety != null:
		if safety.clean(n) != n:
			return "Esse nome não é permitido. Escolha outro."
		# palavrão grudado em outra palavra (ex.: "CaralhoX"); só palavras de 5+ letras para não barrar nomes normais
		var fl: String = safety._fold(n.replace(" ", ""))
		for bw in safety.BAD:
			if str(bw).length() >= 5 and fl.find(safety._fold(str(bw))) >= 0:
				return "Esse nome não é permitido. Escolha outro."
	return ""


# tira espaços repetidos e das pontas
func name_tidy(n: String) -> String:
	n = n.strip_edges()
	while n.find("  ") >= 0:
		n = n.replace("  ", " ")
	return n


func _league_after() -> void:
	if ui != null and ui.has_modal():
		get_tree().create_timer(1.0).timeout.connect(_league_after)
		return
	league_prize_check()
	check_achs()
	# primeira vez no jogo: o Oitão aparece e ensina tudo
	if not bool(save.get("tut_done", false)) and int(save.get("played", 0)) == 0 and int(save.get("truco_wins", 0)) + int(save.get("truco_losses", 0)) == 0 and not net_auto:
		get_tree().create_timer(1.2).timeout.connect(func():
			if ui != null and not ui.has_modal() and st == St.MENU:
				# o Google e o nome já foram feitos nas boas-vindas: o Oitão começa a ensinar
				tutorial.start_full())
	elif news != null and news.should_show() and not net_auto and not bot:
		# novidade da atualização (uma vez só)
		get_tree().create_timer(1.0).timeout.connect(func():
			if ui != null and not ui.has_modal() and st == St.MENU and not tutorial.running:
				news.show_news())


# primeira vez que abre o jogo no dia: prêmio por dias seguidos (7 dias, depois recomeça)
func check_daily() -> void:
	if bot or net_auto or OS.get_cmdline_user_args().has("--nosplash"):
		return
	var td := today_str()
	var last := str(save.get("daily_last", ""))
	if last == td:
		return
	var streak := int(save.get("daily_streak", 0))
	streak = (streak + 1) if _day_num(td) - _day_num(last) == 1 else 1
	if streak > 7:
		streak = 1
	save["daily_last"] = td
	save["daily_streak"] = streak
	stat_max("daily_best", streak)
	var r: int = STREAK_REWARDS[streak - 1]
	save.coins += r
	var gems := 5 if streak == 7 else 0
	if gems > 0:
		save["grana"] = int(save.get("grana", 0)) + gems
	eco(r, gems, "diario")
	write_save()
	if ui != null:
		ui.show_daily(streak, r, gems)



# ---------------------------------------------------------------- estatísticas extras, liga semanal e conquistas
func stat(k: String) -> int:
	return int((save.get("st2", {}) as Dictionary).get(k, 0))


func stat_add(k: String, v: int) -> void:
	if bot or net_auto:
		return
	var d: Dictionary = save.get("st2", {})
	d[k] = int(d.get(k, 0)) + v
	save["st2"] = d


func stat_max(k: String, v: int) -> void:
	if bot or net_auto:
		return
	var d: Dictionary = save.get("st2", {})
	d[k] = maxi(int(d.get(k, 0)), v)
	save["st2"] = d


# chamado no fim de toda partida contra a IA ou online (sinuca e truco)
func record_match(kind: String, won: bool, online: bool) -> void:
	if bot or net_auto:
		return
	if won:
		stat_add("wins_all", 1)
		stat_add(kind + "_wins", 1)
		stat_add("streak", 1)
		stat_max("best_streak", stat("streak"))
	else:
		var d: Dictionary = save.get("st2", {})
		d["streak"] = 0
		save["st2"] = d
	if online:
		stat_add("online_played", 1)
		league_add(won, match_stake)
	check_achs()
	if net != null:
		net.send_profile()


# ---- liga semanal: pontos só no online; zera toda segunda-feira
# elos do ranking da temporada (os pontos e o MMR são calculados no servidor)
const DIVS := [
	{"name": "BRONZE", "min": 0, "col": Color("c27c3a"), "prize": 300},
	{"name": "PRATA", "min": 100, "col": Color("c9d3dd"), "prize": 600},
	{"name": "OURO", "min": 250, "col": Color("ffd34a"), "prize": 1000},
	{"name": "PLATINA", "min": 450, "col": Color("3fe0c5"), "prize": 1500},
	{"name": "DIAMANTE", "min": 700, "col": Color("6fb8ff"), "prize": 2500},
	{"name": "MESTRE", "min": 1000, "col": Color("c46aff"), "prize": 4000},
	{"name": "GRÃO-MESTRE", "min": 1400, "col": Color("ff4a5a"), "prize": 6000},
	{"name": "LENDA", "min": 1900, "col": Color("ffcf3a"), "prize": 10000},
]
# prêmio da temporada por elo em que terminou: na Temporada 1 é taco (cada elo tem o seu)
const SEASON_PRIZE := {1: ["t1_bronze", "t1_prata", "t1_ouro", "t1_platina", "t1_diamante", "t1_mestre", "t1_grao", "t1_lenda"]}


func week_id() -> int:
	# semana começa na segunda (01/01/1970 foi quinta)
	var days := int(Time.get_unix_time_from_system() + Time.get_time_zone_from_system().bias * 60) / 86400
	return (days + 3) / 7


func week_left_txt() -> String:
	# (nome antigo) quanto falta para acabar a temporada
	return "%d dias" % season_days_left()


# ranking da temporada: o servidor calcula e manda ("rk"); aqui fica só a cópia para mostrar
func league() -> Dictionary:
	var rk: Dictionary = save.get("rk", {})
	if int(rk.get("s", 0)) != int(SEASON.n):
		rk = {"s": int(SEASON.n), "pts": 0, "games": 0, "wins": 0, "peak": 0}
	return {"week": int(rk.get("s", 1)), "pts": int(rk.get("pts", 0)), "games": int(rk.get("games", 0)), "best": int(rk.get("peak", 0)), "wins": int(rk.get("wins", 0))}


func div_of(pts: int) -> int:
	var d := 0
	for i in DIVS.size():
		if pts >= int(DIVS[i].min):
			d = i
	return d


func league_add(_won: bool, _stake: int) -> void:
	pass  # os pontos agora são calculados no servidor


var rk_last_delta := 0


func rk_update(m: Dictionary) -> void:
	save["rk"] = {"s": int(m.get("s", SEASON.n)), "pts": int(m.get("pts", 0)), "games": int(m.get("games", 0)), "wins": int(m.get("wins", 0)), "peak": int(m.get("peak", 0))}
	write_save()
	if m.has("delta"):
		rk_last_delta = int(m.delta)
		if ui != null:
			ui.rank_delta(int(m.delta), bool(m.get("up", false)))


# fim de temporada: o servidor manda o elo em que a pessoa terminou; aqui entrega o taco e as moedas
func season_prize(m: Dictionary) -> void:
	var sn := int(m.get("s", 0))
	var tier := clampi(int(m.get("tier", 0)), 0, DIVS.size() - 1)
	var got: Array = save.get("season_got", [])
	if got.has(sn):
		if net != null:
			net.world_send({"t": "season_ack", "s": sn})
		return
	got.append(sn)
	save["season_got"] = got
	var coins: int = int(DIVS[tier].prize)
	save.coins += coins
	eco(coins, 0, "temporada")
	var item := ""
	var lst: Array = SEASON_PRIZE.get(sn, [])
	if tier < lst.size():
		item = str(lst[tier])
		if not save.owned.has(item):
			save.owned.append(item)
	write_save()
	if net != null:
		net.world_send({"t": "season_ack", "s": sn})
	if ui != null:
		var it := item_def(item)
		ui.show_reward("Fim da Temporada %d: você terminou no %s!" % [sn, DIVS[tier].name], ("%s + " % str(it.get("name", ""))) + "%d MOEDAS" % coins, {"coins": coins})


func league_prize_check() -> void:
	pass


# ---- conquistas
const ACHS := [
	{"id": "win1", "name": "Primeira Vitória", "desc": "Ganhe 1 partida", "k": "wins_all", "n": 1, "r": 50},
	{"id": "win10", "name": "Pegando o Jeito", "desc": "Ganhe 10 partidas", "k": "wins_all", "n": 10, "r": 150},
	{"id": "win100", "name": "Lenda do Bar", "desc": "Ganhe 100 partidas", "k": "wins_all", "n": 100, "r": 1000},
	{"id": "sinuca50", "name": "Tubarão", "desc": "Ganhe 50 partidas de sinuca", "k": "sinuca_wins", "n": 50, "r": 500},
	{"id": "truco10", "name": "Trucador", "desc": "Ganhe 10 partidas de truco", "k": "truco_wins", "n": 10, "r": 200},
	{"id": "truco50", "name": "Mestre do Truco", "desc": "Ganhe 50 partidas de truco", "k": "truco_wins", "n": 50, "r": 600},
	{"id": "streak3", "name": "Embalado", "desc": "Ganhe 3 seguidas", "k": "best_streak", "n": 3, "r": 100},
	{"id": "streak5", "name": "Pegando Fogo", "desc": "Ganhe 5 seguidas", "k": "best_streak", "n": 5, "r": 250},
	{"id": "streak10", "name": "Imparável", "desc": "Ganhe 10 seguidas", "k": "best_streak", "n": 10, "r": 800},
	{"id": "pocket100", "name": "Mão Certeira", "desc": "Encaçape 100 bolas", "k": "pockets", "n": 100, "r": 100},
	{"id": "pocket500", "name": "Atirador de Elite", "desc": "Encaçape 500 bolas", "k": "pockets", "n": 500, "r": 400},
	{"id": "online10", "name": "Conectado", "desc": "Jogue 10 partidas online", "k": "online_played", "n": 10, "r": 200},
	{"id": "bet10", "name": "Apostador", "desc": "Ganhe 10 apostas", "k": "bets_won", "n": 10, "r": 400},
	{"id": "bet1k", "name": "Mesa de 1K", "desc": "Ganhe uma aposta de 1K", "k": "bet1k_won", "n": 1, "r": 500},
	{"id": "daily7", "name": "Fiel", "desc": "Jogue 7 dias seguidos", "k": "daily_best", "n": 7, "r": 300},
	{"id": "cues5", "name": "Colecionador", "desc": "Tenha 5 tacos", "k": "cues_owned", "n": 5, "r": 200},
	{"id": "gold", "name": "Ouro no Ranking", "desc": "Chegue no elo OURO", "k": "div_best", "n": 2, "r": 300},
	{"id": "master", "name": "Mestre do Ranking", "desc": "Chegue no elo MESTRE", "k": "div_best", "n": 5, "r": 1500},
]


func ach_val(k: String) -> int:
	if k == "cues_owned":
		var c := 0
		for it in CUES + ELITE:
			if (save.owned as Array).has(str(it.id)):
				c += 1
		return c
	if k == "div_best":
		return int(league().get("best", 0))
	if k == "truco_wins":
		return maxi(stat("truco_wins"), int(save.get("truco_wins", 0)))
	return stat(k)


func check_achs() -> void:
	if bot or net_auto:
		return
	var got: Array = save.get("achs", [])
	var news := []
	for a in ACHS:
		if not got.has(str(a.id)) and ach_val(str(a.k)) >= int(a.n):
			got.append(str(a.id))
			save.coins += int(a.r)
			eco(int(a.r), 0, "conquista")
			news.append(a)
	save["achs"] = got
	if not news.is_empty():
		write_save()
		if ui != null:
			for a in news:
				ui.ach_toast(str(a.name), int(a.r))


# o que libera avatar/moldura/título: "" livre, "lv:N" nível, "ach:id" conquista, "div:N" divisão da liga
func unlocked(need: String) -> bool:
	if need == "":
		return true
	var p := need.split(":")
	if p[0] == "lv":
		return player_level() >= int(p[1])
	if p[0] == "ach":
		return (save.get("achs", []) as Array).has(p[1])
	if p[0] == "div":
		return int(league().get("best", 0)) >= int(p[1])
	return false


func need_txt(need: String) -> String:
	if need == "":
		return ""
	var p := need.split(":")
	if p[0] == "lv":
		return "Nível %s" % p[1]
	if p[0] == "div":
		return "Ranking: %s" % DIVS[int(p[1])].name
	for a in ACHS:
		if str(a.id) == p[1]:
			return "Conquista: %s" % a.name
	return ""


# resumo do perfil (vai para o servidor para os amigos verem)
func profile_data() -> Dictionary:
	var lg := league()
	return {"av": str(save.get("av", "b8")), "fr": str(save.get("frame", "simples")), "ti": str(save.get("title", "novato")),
		"lvl": player_level(), "wins": int(save.wins) + int(save.get("truco_wins", 0)), "played": int(save.played) + int(save.get("truco_wins", 0)) + int(save.get("truco_losses", 0)),
		"best": stat("best_streak"), "div": div_of(int(lg.pts)), "pts": int(lg.pts), "cue": str(save.cue), "achs": (save.get("achs", []) as Array).size()}



# ---------------------------------------------------------------- efeitos de vitória e pacotes surpresa
func play_victory() -> void:
	if bot or net_auto:
		return
	var id := str(save.get("wfx", "wf_confete"))
	var k := "confete"
	for w in WFX:
		if str(w.id) == id:
			k = str(w.wfx)
	var fx: CanvasLayer = load("res://victory_fx.gd").new()
	add_child(fx)
	fx.play(k)


# tipo do efeito de vitória que eu equipei (vai para o servidor para os outros verem)
func my_wfx() -> String:
	var id := str(save.get("wfx", "wf_confete"))
	for w in WFX:
		if str(w.id) == id:
			return str(w.wfx)
	return "confete"


# perdi online: mostra na minha tela o efeito de vitória de quem ganhou
func play_loser_fx() -> void:
	if bot or net_auto or net == null or not net.active:
		return
	var my_team: int = (int(net.my_peer) - 1) % 2
	var k := ""
	var who := ""
	for p in net.room_players:
		var pr := int(p.get("peer", 0))
		if pr <= 0 or pr == int(net.my_peer) or (pr - 1) % 2 == my_team:
			continue
		var w := str(p.get("wfx", ""))
		var ok := false
		for e in WFX:
			if str(e.wfx) == w:
				ok = true
		if ok and (k == "" or k == "confete"):
			k = w
			who = str(p.get("name", ""))
	if k == "":
		return
	var fx: CanvasLayer = load("res://victory_fx.gd").new()
	add_child(fx)
	fx.play(k)
	if who != "" and k != "confete" and ui != null:
		ui.say("Efeito de vitória de %s!" % who)


# itens que podem sair num pacote (só os que estão à venda e você ainda não tem)
func pack_pool(max_price: int, min_price: int) -> Array:
	var out := []
	var owned: Array = save.owned
	for it in CUES + FELTS + DECKS + WFX:
		var pr := int(it.get("price", 0))
		if pr <= 0 or it.has("pass") or it.has("event") or owned.has(str(it.id)):
			continue
		if pr <= max_price and pr >= min_price:
			out.append(it)
	return out


# itens que ainda podem sair do pacote (os que a pessoa não tem)
func pack_items(tier: int) -> Array:
	if tier == 0:
		return pack_pool(800, 1)
	if tier == 1:
		return pack_pool(2600, 300)
	var p := pack_pool(99999, 600)
	return p if not p.is_empty() else pack_pool(99999, 1)


# sorteio com peso: quanto mais caro o item, mais raro ele sai (tacos e mesas bons são difíceis)
func pack_pick(pool: Array, base: float, expo: float) -> Dictionary:
	var tot := 0.0
	var ws: Array = []
	for it in pool:
		var w := pow(base / maxf(float(it.price), base), expo)
		ws.append(w)
		tot += w
	var r := randf() * tot
	for i in pool.size():
		r -= float(ws[i])
		if r <= 0.0:
			return pool[i]
	return pool[pool.size() - 1]


func open_pack(id: String) -> Dictionary:
	var pk: Dictionary = {}
	for p in PACKS:
		if str(p.id) == id:
			pk = p
	if pk.is_empty():
		return {}
	var tier := int(pk.tier)
	var roll := randf()
	var pool: Array = pack_items(tier)
	var coins := 0
	# moedas valem MENOS que o preço do pacote na média (pacote é para ganhar itens, não moedas)
	if tier == 0:
		if roll < 0.75 or pool.is_empty():
			coins = [100, 150, 150, 200, 250, 300, 350][randi() % 7]
	elif tier == 1:
		if roll < 0.55 or pool.is_empty():
			coins = [400, 500, 600, 700, 900, 1100][randi() % 6]
	if tier == 2 and pool.is_empty():
		coins = 1500
	if coins > 0:
		save.coins += coins
		eco(coins, 0, "pacote")
		write_save()
		return {"coins": coins, "txt": "+%d MOEDAS" % coins}
	var it: Dictionary = pack_pick(pool, [200.0, 300.0, 600.0][tier], [1.5, 2.0, 1.5][tier])
	save.owned.append(str(it.id))
	write_save()
	check_achs()
	return {"item": str(it.id), "txt": str(it.name).to_upper()}



# ---------------------------------------------------------------- torneio
var tour := {}


func tour_active() -> bool:
	return not tour.is_empty() and not bool(tour.get("done", false))


func tour_update(m: Dictionary) -> void:
	if net_auto:
		print("TOUR round=", m.round, " done=", m.done, " champ=", m.get("champ", ""), " me=", my_code(), " coins=", save.coins)
	var first: bool = tour.is_empty() or int(tour.get("id", -1)) != int(m.id)
	tour = m
	var tid := str(m.id)
	# inscrição: paga uma vez quando o torneio começa
	if first and str(save.get("tour_paid", "")) != tid:
		save["tour_paid"] = tid
		var fee := mini(int(m.fee), int(save.coins))
		if fee > 0:
			save.coins -= fee
			eco(-fee, 0, "torneio")
			write_save()
	if bool(m.done) and str(m.get("champ", "")) == my_code().to_upper() and str(save.get("tour_won", "")) != tid:
		save["tour_won"] = tid
		var bonus := 50 * int(m.n)
		var prize := int(m.pot) + bonus
		save.coins += prize
		eco(prize, 0, "tour")
		stat_add("tour_wins", 1)
		write_save()
		play_victory()
		if ui != null:
			get_tree().create_timer(1.5).timeout.connect(func(): ui.show_reward("CAMPEÃO DO TORNEIO!", "+%d MOEDAS" % prize, {"coins": prize}))
	if ui != null:
		ui.tour_refresh()



func game_invite_lobby(code: String) -> void:
	net.world_send({"t": "invite", "code": code, "game": net_game, "lobby": true})



# mesa (feltro) do dono da partida: a minha se eu for o dono, senão a que ele mandou para o servidor
func _table_felt(seat: int) -> String:
	var fid := my_felt_tag() if seat == net_seat or seat == 0 else ""
	if fid == "" and net != null:
		for p in net.room_players:
			if int(p.get("peer", 0)) - 1 == seat:
				fid = str(p.get("felt", ""))
	for f in FELTS:
		if str(f.id) == fid.get_slice("~", 0):
			return fid
	return my_felt_tag()



# avatar e moldura de quem está em cada lado da mesa
func _side_av(i: int) -> Array:
	if mode == Mode.AI:
		return [str(save.get("av", "b8")), str(save.get("frame", "simples"))] if i == 0 else ["bolt", "prata"]
	if mode == Mode.TWO:
		return ["b1", "simples"] if i == 0 else ["b3", "simples"]
	if mode == Mode.ONLINE:
		if i == net_seat:
			return [str(save.get("av", "b8")), str(save.get("frame", "simples"))]
		if net != null:
			for p in net.room_players:
				if int(p.get("peer", 0)) - 1 == i:
					return [str(p.get("av", "b8")), str(p.get("fr", "simples"))]
	return ["b8", "simples"]


const AVS = preload("res://avatars.gd")


# 2x2: cada placa é um time; mostra os dois nomes, destaca quem está jogando agora e o grupo do time
func _draw_team_panel(i: int) -> void:
	var x := 90.0 + i * 430.0
	var w := 410.0
	var h := 78.0
	var right := i == 1
	var t := Time.get_ticks_msec() / 1000.0
	var active := i == turn and st != St.OVER
	var mine: bool = mode == Mode.ONLINE and i == net_seat % 2
	var tcol := Color("3d8bff") if mine else Color("ff4d4d")
	if mode != Mode.ONLINE:
		tcol = Color("3d8bff") if i == 0 else Color("ff4d4d")
	var r := Rect2(x, 4, w, h)
	var bg: StyleBoxFlat = ui.sbox(Color(0.04, 0.07, 0.12, 0.9), 18, Color(1, 0.8, 0.25, 0.85 + 0.15 * sin(t * 5.0)) if active else Color(tcol.r, tcol.g, tcol.b, 0.55), 3 if active else 2)
	bg.shadow_color = Color(1.0, 0.7, 0.15, 0.35) if active else Color(0, 0, 0, 0.35)
	bg.shadow_size = 10 if active else 4
	hud.draw_style_box(bg, r)
	# faixa da cor do time na borda de fora
	var strip := Rect2(x + 3, 10, 6, h - 12) if not right else Rect2(x + w - 9, 10, 6, h - 12)
	hud.draw_style_box(ui.sbox(tcol, 3), strip)
	var team_lab := ("SEU TIME" if mine else "ADVERSÁRIOS") if mode == Mode.ONLINE else ("TIME %d" % (i + 1))
	var tlw: float = font.get_string_size(team_lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 16.0
	var tlp := Vector2(x + 18, -4) if not right else Vector2(x + w - tlw - 18, -4)
	hud.draw_style_box(ui.sbox(tcol.darkened(0.2), 8, Color(1, 1, 1, 0.4), 1), Rect2(tlp, Vector2(tlw, 16)))
	hud.draw_string(font, tlp + Vector2(0, 12), team_lab, HORIZONTAL_ALIGNMENT_CENTER, tlw, 11, Color.WHITE)
	# os dois jogadores do time
	for k in 2:
		var seat := i + k * 2
		var now: bool = active and shooter() == seat
		var ry := 16.0 + k * 30.0
		var rowr := Rect2(x + 14, ry, 196, 28) if not right else Rect2(x + w - 210, ry, 196, 28)
		if now:
			hud.draw_style_box(ui.sbox(Color(1.0, 0.8, 0.25, 0.22), 14, Color(1.0, 0.85, 0.3, 0.9), 2), rowr)
		var ac := Vector2(rowr.position.x + 16, ry + 14) if not right else Vector2(rowr.end.x - 16, ry + 14)
		var pa: Array = _seat_av4(seat)
		AVS.draw(hud, ac, 12, str(pa[0]), str(pa[1]), t)
		if now and timer_active():
			var fr := clampf(turn_left / float(turn_time), 0.0, 1.0)
			var rc := Color("3ddc84") if fr > 0.5 else (Color("ffb020") if fr > 0.25 else Color("ff4040"))
			hud.draw_arc(ac, 15, -PI / 2.0, -PI / 2.0 + TAU * fr, 28, rc, 3.0)
		var nm := str(seat_names[seat]) if seat < seat_names.size() else "?"
		if mode == Mode.ONLINE and seat == net_seat:
			nm = "Você"
		elif bot_seats.has(seat):
			nm = "IA"
		nm = nm.left(13)
		var chip := "JOGANDO" + (("  %ds" % maxi(0, int(ceil(turn_left)))) if timer_active() else "")
		var cw: float = (font.get_string_size(chip, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 12.0) if now else 0.0
		var nwid := rowr.size.x - 40.0 - (cw + 6.0 if now else 0.0)
		var nx := rowr.position.x + 34 if not right else rowr.end.x - 34 - nwid
		var nal := HORIZONTAL_ALIGNMENT_LEFT if not right else HORIZONTAL_ALIGNMENT_RIGHT
		var nfs := 16
		while nfs > 12 and font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, nfs).x > nwid:
			nfs -= 1
		hud.draw_string(font, Vector2(nx, ry + 20), nm, nal, nwid, nfs, Color.WHITE if (now or not active) else Color(1, 1, 1, 0.55))
		if now:
			var cp := Vector2(rowr.end.x - cw - 4, ry + 6) if not right else Vector2(rowr.position.x + 4, ry + 6)
			hud.draw_style_box(ui.sbox(Color("f4c542"), 8), Rect2(cp, Vector2(cw, 16)))
			hud.draw_string(font, cp + Vector2(0, 12), chip, HORIZONTAL_ALIGNMENT_CENTER, cw, 11, Color("2a1a00"))
	# grupo do time: etiqueta grande + bolas que faltam
	var g: int = groups[i]
	var gx := x + 222.0 if not right else x + 12.0
	if g == -1:
		hud.draw_string(font, Vector2(gx, 36), "MESA ABERTA", HORIZONTAL_ALIGNMENT_CENTER, 176, 15, Color(1, 1, 1, 0.8))
		hud.draw_string(font, Vector2(gx, 56), "qualquer bola menos a 8", HORIZONTAL_ALIGNMENT_CENTER, 176, 12, Color(1, 1, 1, 0.55))
	else:
		var gtxt := "LISAS" if g == 0 else "LISTRADAS"
		var gcol := Color("2f6fd8") if g == 0 else Color("c9343e")
		if remaining(g) == 0:
			gtxt = "VALENDO A 8!"
			gcol = Color("111111")
		hud.draw_style_box(ui.sbox(gcol, 10, Color(1, 1, 1, 0.55), 1), Rect2(gx + 18, 14, 140, 22))
		hud.draw_string(font, Vector2(gx + 18, 31), gtxt, HORIZONTAL_ALIGNMENT_CENTER, 140, 15, Color.WHITE)
		var lst: Array = [1, 2, 3, 4, 5, 6, 7] if g == 0 else [9, 10, 11, 12, 13, 14, 15]
		if remaining(g) == 0:
			mini_ball(Vector2(gx + 88, 57), BLACK, 1.0)
		else:
			for k in lst.size():
				var bb := get_ball(lst[k])
				mini_ball(Vector2(gx + 19 + k * 23, 57), lst[k], 1.0 if bb.on else 0.18)


func _draw_player_panel(i: int) -> void:
	if net4 and seat_names.size() >= 4:
		_draw_team_panel(i)
		return
	var x := 90.0 + i * 430.0
	var w := 410.0
	var h := 66.0
	var active := i == turn and st != St.OVER
	var g: int = groups[i]
	var right := i == 1  # a placa da direita fica espelhada (avatar do lado de fora)
	var t := Time.get_ticks_msec() / 1000.0
	var r := Rect2(x, 6, w, h)
	# fundo de vidro escuro; na vez do jogador ganha borda dourada e brilho
	var bg: StyleBoxFlat = ui.sbox(Color(0.04, 0.07, 0.12, 0.88), 18, Color(1, 0.8, 0.25, 0.85 + 0.15 * sin(t * 5.0)) if active else Color(1, 1, 1, 0.14), 3 if active else 1)
	bg.shadow_color = Color(1.0, 0.7, 0.15, 0.35) if active else Color(0, 0, 0, 0.35)
	bg.shadow_size = 10 if active else 4
	hud.draw_style_box(bg, r)
	if active:
		hud.draw_style_box(ui.sbox(Color(1.0, 0.8, 0.25, 0.10), 16), Rect2(x + 3, 9, w - 6, h * 0.45))
	# avatar com o anel do tempo em volta
	var ac := Vector2(x + w - 36, 39) if right else Vector2(x + 36, 39)
	if net4:
		var s0 := i
		var s1 := i + 2
		for k in 2:
			var seat := s0 if k == 0 else s1
			var off := Vector2(-11 + k * 22, 0) * (-1.0 if right else 1.0)
			var pa: Array = _seat_av4(seat)
			AVS.draw(hud, ac + off, 17, str(pa[0]), str(pa[1]), t)
			if shooter() == seat and active:
				hud.draw_arc(ac + off, 20, 0, TAU, 24, Color("ffe066"), 2.5)
	else:
		var av: Array = _side_av(i)
		AVS.draw(hud, ac, 24, str(av[0]), str(av[1]), t)
	if active and timer_active() and not net4:
		var fr := clampf(turn_left / float(turn_time), 0.0, 1.0)
		var tcol := Color("3ddc84") if fr > 0.5 else (Color("ffb020") if fr > 0.25 else Color("ff4040"))
		hud.draw_arc(ac, 29, 0, TAU, 40, Color(0, 0, 0, 0.5), 4.0)
		hud.draw_arc(ac, 29, -PI / 2.0, -PI / 2.0 + TAU * fr, 40, tcol, 4.0)
	# nome e etiqueta
	var pname: String = players[i]
	if mode == Mode.ONLINE and i == net_seat % 2:
		pname += "  (você)"
	var tx := x + 74.0 if not right else x + 14.0
	var tw := w - 92.0
	var al := HORIZONTAL_ALIGNMENT_LEFT if not right else HORIZONTAL_ALIGNMENT_RIGHT
	if right:
		tx = x + 18.0
	hud.draw_string(font, Vector2(tx, 31), pname, al, tw - 4.0, 19, Color.WHITE)
	if active:
		var lab := "PENSANDO..." if (mode == Mode.AI and ai[i]) else "SUA VEZ"
		if mode == Mode.ONLINE:
			lab = ("SUA VEZ" if shooter() == net_seat else ("PARCEIRO" if net4 else "JOGANDO")) if i == net_seat % 2 else ("JOGANDO" if not net4 else str(seat_names[shooter()]).left(10))
		elif mode == Mode.TWO:
			lab = "SUA VEZ"
		var secs := ("  %ds" % maxi(0, int(ceil(turn_left)))) if timer_active() else ""
		var lw: float = font.get_string_size(lab + secs, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 18.0
		var lp := Vector2(x + w - lw - 10, -2) if not right else Vector2(x + 10, -2)
		hud.draw_style_box(ui.sbox(Color("f4c542"), 9), Rect2(lp, Vector2(lw, 18)))
		hud.draw_string(font, lp + Vector2(0, 13), lab + secs, HORIZONTAL_ALIGNMENT_CENTER, lw, 12, Color("2a1a00"))
	# grupo e bolas que faltam
	if g == -1:
		hud.draw_string(font, Vector2(tx, 55), "mesa aberta  •  qualquer bola menos a 8", al, tw - 4.0, 14, Color(1, 1, 1, 0.6))
	else:
		var lst: Array = [1, 2, 3, 4, 5, 6, 7] if g == 0 else [9, 10, 11, 12, 13, 14, 15]
		var tray_w := 7 * 23.0 + 10.0
		var tray := Rect2(tx if not right else x + w - 74.0 - tray_w, 41, tray_w, 24)
		hud.draw_style_box(ui.sbox(Color(0, 0, 0, 0.45), 12, Color(1, 1, 1, 0.08), 1), tray)
		for k in lst.size():
			var bb := get_ball(lst[k])
			mini_ball(Vector2(tray.position.x + 16 + k * 23, 53), lst[k], 1.0 if bb.on else 0.18)
		var gtxt := "LISAS" if g == 0 else "LISTRADAS"
		var gcol := Color("2f6fd8") if g == 0 else Color("c9343e")
		if remaining(g) == 0:
			gtxt = "VALENDO A 8!"
			gcol = Color("111111")
		var gw: float = font.get_string_size(gtxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 18.0
		var gp := Vector2(tray.end.x + 8, 44) if not right else Vector2(tray.position.x - gw - 8, 44)
		hud.draw_style_box(ui.sbox(gcol, 9, Color(1, 1, 1, 0.5), 1), Rect2(gp, Vector2(gw, 19)))
		hud.draw_string(font, gp + Vector2(0, 14), gtxt, HORIZONTAL_ALIGNMENT_CENTER, gw, 12, Color.WHITE)
		if remaining(g) == 0:
			mini_ball(gp + Vector2(gw + 14, 9.5) if not right else gp + Vector2(-14, 9.5), BLACK, 1.0)


func _seat_av4(seat: int) -> Array:
	if bot_seats.has(seat):
		return ["bolt", "prata"]
	if seat == net_seat:
		return [str(save.get("av", "b8")), str(save.get("frame", "simples"))]
	if net != null:
		for p in net.room_players:
			if int(p.get("peer", 0)) - 1 == seat:
				return [str(p.get("av", "b8")), str(p.get("fr", "simples"))]
	return ["b8", "simples"]
