# I morti della Sopravvivenza zombie (v0.71)

Richiesta di Luca, 25/12/2026: che si vedano bene sulla mappa (viola), uno stemma accanto al nome, tanta varietà, boss da 6 di vita, cani veloci, qualche mossa speciale.

**Dalla v0.83** (Luca, 25/12/2026) il viola è solo un cerchiolino sottile a terra, più il nome con lo stemma: niente contorno, niente luci. I versi sono registrazioni vere (`docs/CREDITI-AUDIO.md`, in fondo). I modelli si rifaranno più avanti.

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
| **Macellaio** (boss) | 6 | 2 | 3 | Gancio da 2 a 5 caselle: ti tira accanto. Poi mannaia |
| **Vedova** (boss) | 6 | 2 | 2 | Rialza due cadaveri non frugati alla volta. Frugateli, o bruciateci i colpi |

- **Dalla v0.75 arrivano a orde** (`docs/proposta-orde.md`): quanti e quali in ogni orda stanno in `carte/ondate.gd`. Quello che segue vale per la modalità a 15 round, che non è più nel menu.
- I boss entrano ai round 6 e 12, uno per volta, in ordine a caso. Addosso hanno sempre un'arma, colpi, benda e disinfettante.
- Dal primo round ci sono soprattutto vaganti e corridori; gli altri arrivano con le ore. L'orda è mista.
- Per bilanciare: 5 colpi a testa invece di 4, 4 morti all'inizio invece di 5, meno arrivi. Il superstite finto esce vivo 22 volte su 80.

Dove: vita e passo `carte/zombie.gd`; numeri dei mestieri `carte/bestiario.gd`; regole `carte/battaglia_orda.gd`; come ragionano `carte/cpu_orda.gd`; corpi e pose `operatori/pedina_morto.gd`, `scheletro_cane.gd`; effetti `effetti/orda_vista.gd`; stemmi e schede `interfaccia/icone_morti.gd`, `avviso_morti.gd`; schermata `partita/partita_orda.gd`.
Si rigenerano con `strumenti/morti.py` (modelli), `icone_morti.py` (stemmi), `suoni_morti.py` (suoni).
