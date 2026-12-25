# I morti della Sopravvivenza zombie (v0.71, rifatti nella v0.92)

Richiesta di Luca, 25/12/2026: che si vedano bene sulla mappa (viola), uno stemma accanto al nome, tanta varietà, boss da 6 di vita, cani veloci, qualche mossa speciale.

**Dalla v0.84** (Luca, 25/12/2026) il viola è solo un cerchiolino sottile a terra, più il nome con lo stemma: niente contorno, niente luci. I versi sono registrazioni vere (`docs/CREDITI-AUDIO.md`, in fondo).

**Dalla v0.92** (Nicholas, 25/12/2026) modelli rifatti da capo e tre morti nuovi. Vita, passo e morso degli undici di prima non sono cambiati.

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
| **Carrellista** (nuovo) | 3 | 3 | 1 | Se vi ha in linea entro 8 caselle prende la mira: a terra si vede la corsia. Al turno dopo parte e travolge chi c'è: 2 danni e vola di lato. Contro un muro resta stordito un turno, +15 a colpirlo |
| **Finto morto** (nuovo) | 3 | 2 | 2 | Sembra un Vagante. La prima volta che cade fa finta: chi lo fruga perde 1 vita, prende il morso alle gambe e finisce il turno |
| **Bruciato** (nuovo) | 5 | 3 | 1 | Lascia fuoco dove passa e addosso a chi morde. Perde 1 vita a ogni suo turno |
| **Macellaio** (boss) | 6 | 2 | 3 | Gancio da 2 a 5 caselle: ti tira accanto. Poi mannaia |
| **Vedova** (boss) | 6 | 2 | 2 | Rialza due cadaveri non frugati alla volta. Frugateli, o bruciateci i colpi |

- **Per riconoscerli da lontano** ognuno ha una sagoma e un colore suoi: cappuccio arancione il Corridore, camice bianco e capelli neri l'Urlatore, cappello da cuoco il Vomitatore, maglia rossa a pustole il Gonfio, scudo il Corazzato. Quando prendono colpi si sporcano di sangue.
- **Vagante**: sei persone diverse (commesso, cliente, operaio, nonno, ragazzo, guardia). Il Corridore ne ha due.
- **Carrellista**: sopprimerlo prima che parta annulla la rincorsa. Lo fermano muri, scaffali, casse, torrette, filo spinato, claymore, chi è in guardia e i morti grossi. Gli altri morti li travolge come voi.
- **Finto morto**: fra i cadaveri respira, piano. Un colpo di coltello lo uccide dov'è, e in tasca ha la roba di chi c'è cascato (4 colpi e una benda). Fuoco, esplosioni e coltello lo uccidono subito, senza trucchi. Se nessuno lo tocca si alza con l'orda dopo.
- **Bruciato**: il fuoco che lascia dura fino a tutto il vostro turno dopo e brucia anche gli altri morti. Se passa accanto a un barile lo fa saltare. Dove cade brucia per due round.
- **Dalla v0.75 arrivano a orde** (`docs/proposta-orde.md`): quanti e quali in ogni orda stanno in `carte/ondate.gd`. Quello che segue vale per la modalità a 15 round, che non è più nel menu.
- I boss entrano ai round 6 e 12, uno per volta, in ordine a caso. Addosso hanno sempre un'arma, colpi, benda e disinfettante.
- Dal primo round ci sono soprattutto vaganti e corridori; gli altri arrivano con le ore. L'orda è mista.
- Per bilanciare: 5 colpi a testa invece di 4, 4 morti all'inizio invece di 5, meno arrivi. Il superstite finto esce vivo 22 volte su 80.

Dove: vita e passo `carte/zombie.gd`; numeri dei mestieri `carte/bestiario.gd`; regole `carte/battaglia_orda.gd`; come ragionano `carte/cpu_orda.gd`; corpi e pose `operatori/pedina_morto.gd`, `scheletro_cane.gd`, superficie `operatori/morto.gdshader`; effetti `effetti/orda_vista.gd`; stemmi e schede `interfaccia/icone_morti.gd`, `avviso_morti.gd`; schermata `partita/partita_orda.gd`.
I tre nuovi stanno in file loro: `carte/battaglia_razze.gd`, `carte/cpu_razze.gd`, `operatori/pedina_razza.gd`, `partita/partita_razze.gd`, `effetti/razze_vista.gd`; prove `tests/prova_razze.gd` e `prova_razze_scena.gd`.
Si rigenerano con `strumenti/zombie.py` e `morti.py` (modelli: il corpo sta in `corpo_morto.py`, il cane in `cane_morto.py`), `carne_texture.py` (pelle e sangue), `icone_morti.py` (stemmi), `suoni_morti.py` (suoni).

## Il mana di squadra (v0.88)

Idea di Luca, presa da Demeo. Una barra sola per tutta la squadra: parte da **0**, sale di **3** all'inizio di ogni round vostro e tiene al massimo **12**. Ogni operatore ha un potere suo, sul tasto **T**: costa mana, **un'azione** e una carica. Le cariche ci sono tutte dall'inizio.

| Operatore | Potere | Mana | Cariche | Cosa fa |
|---|---|---|---|---|
| Assalto | Granata | 6 | 3 | 2 danni in 3x3, anche ai tuoi |
| Granatiere | Incendiaria | 6 | 3 | 3x3 di fuoco per 2 round, fino a 6 caselle |
| Genio | Torretta | 6 | 2 | Accanto a te, spara da sola finché ha colpi |
| Cinofilo | Cane robot | 8 | 2 | A fine turno corre dal morto più vicino (5 caselle) e morde per 2, senza sbagliare. 4 di vita, 5 round di batteria, uno alla volta |
| Medico | Cura di gruppo | 5 | 3 | +2 vita a sé e ai compagni entro 2 caselle |
| Pesante | Spallata | 4 | 3 | I morti davanti volano di 2 caselle: 1 danno, 3 se sbattono, e restano storditi. I boss non si spostano |
| Cecchino | Trapassa | 4 | 3 | 3 danni a tutti i morti in fila fino a 10 caselle, non sbaglia e non tocca i compagni |
| Ombra | Sparisci | 4 | 3 | Per 2 round i morti non vedono e non mordono. Finisce prima se attacca |
| Comandante | Ordine | 4 | 3 | Un compagno entro 5 caselle ha un'azione in più e può sparare di nuovo |
| Esploratore | Radiosveglia | 3 | 3 | Lanciata: per 2 turni i morti vanno da lei |

- **Scartare una carta** dà 2 mana, senza costare azioni.
- **Le cariche** si ritrovano nelle casse dei rifornimenti (2) e, 8 volte su 100, frugando (1), tranne nelle casse militari e allo scaffale dei farmaci. Vanno prima a chi le trova, poi a chi ne ha meno.
- **Il cane** ingombra la sua casella. I morti lo mordono solo se accanto non hanno nessuno di voi.
- **Per compensare**, dalla terza orda in poi c'è un vagante in più, e dalla sesta di solito anche un corridore. L'ultima ha due vaganti e un corridore in più.

Dove: numeri `carte/mana.gd`; regole `carte/battaglia_mana.gd`; schermata `partita/partita_mana.gd`, `interfaccia/barra_mana.gd`, `interfaccia/icone_poteri.gd`; cane e scie `effetti/poteri_vista.gd`; prove `tests/prova_mana.gd` e `tests/prova_mana_scena.gd`.
