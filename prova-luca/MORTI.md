# I morti della Sopravvivenza zombie (v0.71, rifatti nella v0.94)

Richiesta di Luca, 25/12/2026: che si vedano bene sulla mappa (viola), uno stemma accanto al nome, tanta varietà, boss da 6 di vita, cani veloci, qualche mossa speciale.

**Dalla v0.84** (Luca, 25/12/2026) il viola è solo un cerchiolino sottile a terra, più il nome con lo stemma: niente contorno, niente luci. I versi sono registrazioni vere (`docs/CREDITI-AUDIO.md`, in fondo).

**Dalla v0.94** (Nicholas, 25/12/2026) modelli rifatti da capo e tre morti nuovi. Vita, passo e morso degli undici di prima non sono cambiati.

**Dalla v0.96** altri tre, dalla proposta di Luca (`docs/proposta-zombie.md`), scelti da Nicholas: Ospite, Cieco e Sporoso.

| Chi | Vita | Passo | Morso | Cosa fa |
|---|---|---|---|---|
| Vagante | 3 | 2 | 2 | Lento. Uno su cinque, abbattuto, si spezza e continua strisciando |
| Corridore | 2 | 4 | 1 | Veloce, salta le finestre rotte |
| Urlatore | 2 | 3 | 0 | Se vi vede chiama gli altri |
| Cane | 1 | 5 | 1 | Arriva in coppia, basso: -15 a colpirlo. Azzanna le gambe |
| Strisciante | 1 | 1 | 1 | Mezzo vagante. -10 a colpirlo |
| Bestione | 4 | 1 | 3 | Pugno: scaraventa di una casella; se dietro c'è un muro, osso rotto. Porta via i vetri interi |
| Vomitatore | 3 | 2 | 1 | Acido fino a 4 caselle: 1 danno, scioglie una protezione, resta a terra 2 round |
| Gonfio | 2 | 2 | - | Scoppia quando cade o quando arriva addosso: 2 danni attorno, anche agli altri morti |
| Corazzato | 3 | 2 | 2 | Lo scudo ferma 1 danno da davanti. Di lato, alle spalle e col coltello no |
| **Carrellista** | 3 | 3 | 1 | Se vi ha in linea entro 8 caselle prende la mira: a terra si vede la corsia. Al turno dopo parte e travolge chi c'è: 2 danni e vola di lato. Contro un muro resta stordito un turno, +15 a colpirlo |
| **Finto morto** | 3 | 2 | 2 | Sembra un Vagante. La prima volta che cade fa finta: chi lo fruga perde 1 vita, prende il morso alle gambe e finisce il turno |
| **Bruciato** | 5 | 3 | 1 | Lascia fuoco dove passa e addosso a chi morde. Perde 1 vita a ogni suo turno |
| **Ospite** (nuovo) | 3 | 2 | 2 | Quando cade, dal collo esce una spina e si rialza **subito**, con 2 di vita. Da lì in poi non morde: frusta fino a 2 caselle, 1 danno e un taglio |
| **Cieco** (nuovo) | 4 | 3 | 4 | Non vede. Va verso l'ultimo rumore. Chi sta fermo e zitto non viene morso, neanche se gli passa accanto |
| **Sporoso** (nuovo) | 2 | 2 | 1 | Quando cade lascia una nube di 3x3 caselle per 2 round. Dentro: mira -20, e chi ci finisce il turno tossisce |
| **Macellaio** (boss) | 6 | 2 | 3 | Gancio da 2 a 5 caselle: ti tira accanto. Poi mannaia |
| **Vedova** (boss) | 6 | 2 | 2 | Rialza due cadaveri non frugati alla volta. Frugateli, o bruciateci i colpi |

- **Per riconoscerli da lontano** ognuno ha una sagoma e un colore suoi: cappuccio arancione il Corridore, camice bianco e capelli neri l'Urlatore, cappello da cuoco il Vomitatore, maglia rossa a pustole il Gonfio, scudo il Corazzato. Quando prendono colpi si sporcano di sangue.
- **Vagante**: sei persone diverse (commesso, cliente, operaio, nonno, ragazzo, guardia). Il Corridore ne ha due.
- **Carrellista**: sopprimerlo prima che parta annulla la rincorsa. Lo fermano muri, scaffali, casse, torrette, filo spinato, claymore, chi è in guardia e i morti grossi. Gli altri morti li travolge come voi.
- **Finto morto**: fra i cadaveri respira, piano. Un colpo di coltello lo uccide dov'è, e in tasca ha la roba di chi c'è cascato (4 colpi e una benda). Fuoco, esplosioni e coltello lo uccidono subito, senza trucchi. Se nessuno lo tocca si alza con l'orda dopo.
- **Bruciato**: il fuoco che lascia dura fino a tutto il vostro turno dopo e brucia anche gli altri morti. Se passa accanto a un barile lo fa saltare. Dove cade brucia per due round.
- **Ospite**: se c'è fuoco dove cade, o è il fuoco a ucciderlo, non esce niente. Appena rialzato non fa altro per quel turno. La frusta ha bisogno della linea libera, e le protezioni la fermano.
- **Cieco**: fanno rumore passi (entro 5 caselle), spari, lanci, vetri, scavalcare, tossire e quasi tutti i poteri. Non fanno rumore coltello, bende, passarsi le cose, silenziatore, stivali buoni, e i poteri Cura, Sparisci e Ordine. Il coltello lo prende sempre di sorpresa: 3 danni. Ma chi lo colpisce, lui lo sente. Se non ha sentito niente cerca a caso lì attorno. La radiosveglia lo porta via.
- **Sporoso**: la tosse sale nella barra dell'allarme e richiama i morti entro 6 caselle. I muri fermano la nube, il fuoco la mangia. Se cade nel fuoco non lascia niente.
- **Quando arrivano**: Sporoso dalla quarta orda, Ospite dalla quinta, Cieco dalla settima, al posto di vaganti e corridori.
- **Dalla v0.75 arrivano a orde** (`docs/proposta-orde.md`): quanti e quali in ogni orda stanno in `carte/ondate.gd`. Quello che segue vale per la modalità a 15 round, che non è più nel menu.
- I boss entrano ai round 6 e 12, uno per volta, in ordine a caso. Addosso hanno sempre un'arma, colpi, benda e disinfettante.
- Dal primo round ci sono soprattutto vaganti e corridori; gli altri arrivano con le ore. L'orda è mista.
- Per bilanciare: 5 colpi a testa invece di 4, 4 morti all'inizio invece di 5, meno arrivi. Il superstite finto esce vivo 22 volte su 80.

Dove: vita e passo `carte/zombie.gd`; numeri dei mestieri `carte/bestiario.gd`; regole `carte/battaglia_orda.gd`; come ragionano `carte/cpu_orda.gd`; corpi e pose `operatori/pedina_morto.gd`, `scheletro_cane.gd`, superficie `operatori/morto.gdshader`; effetti `effetti/orda_vista.gd`; stemmi e schede `interfaccia/icone_morti.gd`, `avviso_morti.gd`; schermata `partita/partita_orda.gd`.
I tre nuovi stanno in file loro: `carte/battaglia_razze.gd`, `carte/cpu_razze.gd`, `operatori/pedina_razza.gd`, `partita/partita_razze.gd`, `effetti/razze_vista.gd`; prove `tests/prova_razze.gd` e `prova_razze_scena.gd`.
Ospite, Cieco e Sporoso: `carte/battaglia_infezione.gd`, `carte/cpu_infezione.gd`, `operatori/pedina_infetta.gd`, `operatori/spina.gd`, `partita/partita_infezione.gd`, `effetti/spore_vista.gd`; prove `tests/prova_infezione.gd` e `prova_infezione_scena.gd`.
Si rigenerano con `strumenti/zombie.py` e `morti.py` (modelli: il corpo sta in `corpo_morto.py`, il cane in `cane_morto.py`), `carne_texture.py` (pelle e sangue), `icone_morti.py` (stemmi), `suoni_morti.py` (suoni).

## La cassa dei rifornimenti è per tutti (v0.117, richiesta di Luca)

Uno la apre, con un'azione, e **ogni operatore in piedi** riceve la sua parte: 4 colpi, una benda e, a orde alterne, un'arma oppure un giubbotto e un gadget (o una carta). Dopo un boss, tutto. In più una carica della super mossa. Chi è a terra non riceve niente. Vale anche in Difendi o Muori, che usa la stessa cassa. Sulla testa di ognuno si legge cosa ha avuto.

## Il mana di squadra (v0.88)

Idea di Luca, presa da Demeo. Una barra sola per tutta la squadra: parte da **0**, sale di **3** all'inizio di ogni round vostro e tiene al massimo **12**. Ogni operatore ha un potere suo, sul tasto **T**: costa mana, **un'azione** e una carica. Le cariche sono contate: si comincia con alcune, le altre si trovano fino al massimo (v0.128, richiesta di Luca; numeri in prova).

| Operatore | Potere | Mana | Cariche: inizio / massimo | Cosa fa |
|---|---|---|---|---|
| Assalto | Granata | 6 | 2 / 3 | 2 danni in 3x3, anche ai tuoi |
| Granatiere | Lanciagranate | 5 | 3 / 5 | 2 danni in 3x3, fino a 7 caselle, anche ai tuoi |
| Genio | Torretta | 6 | 2 / 3 | Accanto a te, spara da sola finché ha colpi |
| Cinofilo | Cane robot | 8 | 1 / 2 | A fine turno corre dal morto più vicino (5 caselle) e morde per 2, senza sbagliare. 4 di vita, 5 round di batteria, uno alla volta |
| Medico | Cura di gruppo | 5 | 3 / 5 | +2 vita a sé e ai compagni entro 2 caselle |
| Pesante | Spallata | 4 | 3 / 4 | I morti davanti volano di 2 caselle: 1 danno, 3 se sbattono, e restano storditi. I boss non si spostano |
| Cecchino | Perforante | 4 | 5 / 7 | 3 danni a tutti i morti in fila fino a 10 caselle, non sbaglia e non tocca i compagni |
| Ombra | Sparisci | 4 | 3 / 4 | Per 2 round i morti non vedono e non mordono. Finisce prima se attacca |
| Comandante | Ordine | 4 | 3 / 4 | Un compagno entro 5 caselle ha un'azione in più e può sparare di nuovo |
| Esploratore | Radiosveglia | 3 | 3 / 4 | Lanciata: per 2 turni i morti vanno da lei |
| Guastatore | Un'altra carica | 6 | 2 / 3 | Una C4 in più da attaccare a un muro, se ne ha meno di 3 |

- **Scartare una carta** dà 2 mana, senza costare azioni.
- **Le cariche** si ritrovano nelle casse dei rifornimenti (una a ognuno, se ci sta), nelle casse militari (una, oltre all'arma) e, 10 volte su 100, frugando altrove (1), tranne allo scaffale dei farmaci. Frugando va prima a chi la trova, se no a chi ne ha meno.
- **Bende, disinfettanti e stecche**: al massimo 3 per tipo, 5 il Medico. Si comincia con 1 benda, il Medico con 3. Quello che non ci sta passa al compagno che ne ha meno; se sono tutti pieni ci sono colpi. Numeri in `carte/scorte.gd`.
- **Il cane** ingombra la sua casella. I morti lo mordono solo se accanto non hanno nessuno di voi.
- **Per compensare**, dalla terza orda in poi c'è un vagante in più, e dalla sesta di solito anche un corridore. L'ultima ha due vaganti e un corridore in più.

Dove: numeri `carte/mana.gd`; regole `carte/battaglia_mana.gd`; schermata `partita/partita_mana.gd`, `interfaccia/barra_mana.gd`, `interfaccia/icone_poteri.gd`; cane e scie `effetti/poteri_vista.gd`; prove `tests/prova_mana.gd` e `tests/prova_mana_scena.gd`.
