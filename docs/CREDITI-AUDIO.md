# CREDITI AUDIO — WAR OR DEATH

Campioni in `prova-luca/audio/effetti/`, agganciati da `prova-luca/audio/audio_gioco.gd`.

**Dalla v0.66** spari, ricariche, granata, coltello, dardo, bossoli e voci stanno in `audio/armi/` e `audio/voci/`: fonti in fondo, "Spari, ricariche e voci". I vecchi `sparo_*`, `voce_*`, `granata`, `dardo`, `ricarica_arma`, `bossolo` restano in `audio/effetti/` ma il gioco non li usa piu.

Preparato 2026-12-22, fix ritardo spari 22/12 sera (playtest Nicholas). Tutti i file: OGG Vorbis mono 44,1 kHz, normalizzati a picco
con headroom (spari ≈ −3 dB, passi/UI molto più bassi), fade anti-click in/out.
Verifica ffprobe/volumedetect su ogni file (durata/canali/picco nel report).
Nessun TTS, nessuno sparo sintetizzato: gli spari derivano da registrazioni reali.

## Fonti verificate

1. **"Gunshots" di kurt** — OpenGameArt, **CC0**.
   Pagina: https://opengameart.org/content/gunshots
   Già in workspace (`godot-saccheggio-prova/assets/audio/sparo_pistola.ogg`,
   `sparo_potente.ogg`, documentato CC0 nel README di quel progetto, sezione
   "Audio reale — OpenGameArt, CC0"). The Free Firearm Sound Library (194 MB .7z)
   NON scaricata (peso + nessun estrattore 7z disponibile): i 5 ruoli sono
   differenziati dai due spari reali kurt con pitch/EQ/eco diversi via ffmpeg.
2. **Kenney Impact Sounds 1.0** — Kenney (kenney.nl), **CC0** (License.txt nello zip).
   Pagina: https://kenney.nl/assets/impact-sounds
   Zip: https://kenney.nl/media/pages/assets/impact-sounds/87b4ddecda-1677589768/kenney_impact-sounds.zip
3. **Kenney Interface Sounds 1.0** — Kenney, **CC0** (License.txt nello zip).
   Pagina: https://kenney.nl/assets/interface-sounds
   Zip: https://kenney.nl/media/pages/assets/interface-sounds/fa43c1dd4d-1677589452/kenney_interface-sounds.zip
4. **Kenney RPG Audio** — Kenney Vleugels (Kenney.nl), **CC0** (License.txt nello zip).
   Pagina: https://kenney.nl/assets/rpg-audio
   Zip: https://kenney.nl/media/pages/assets/rpg-audio/8e99002d76-1677590336/kenney_rpg-audio.zip
5. **Sintesi procedurale originale** del progetto saccheggio (nessuna licenza
   esterna), usata SOLO per non-spari e dichiarata file per file:
   `radio_statica.ogg`, `cura.ogg`, `neon_ronzio.ogg`, `ambiente_vento.ogg`
   da `~/workspace/godot-saccheggio-prova/assets/audio/`.

Credito Kenney non obbligatorio (CC0) ma consigliato: "Audio: Kenney (kenney.nl), CC0;
spari: kurt via OpenGameArt, CC0".

## Per file

### Spari (fonte 1, kurt CC0; fix 22/12 sera)
- Causa del ritardo: i sorgenti kurt hanno 0,14-0,24s di silenzio in testa;
  il pitch-down della prima versione lo allungava a 0,5-1,35s prima del colpo.
- Ricostruiti tagliando l'attacco a ~5ms dal colpo (verifica ffprobe: primo
  campione sopra -35dB entro 10ms su tutti gli spari), pitch con rubberband
  (niente ritardo da resample), eco magazzino corta, picchi -3,5..-7,7 dB.
- `sparo_assalto_1/2`: sparo_pistola pitch 1.00/0.96, eco 60ms, 0,55/0,58s.
- `sparo_medico_1/2`: sparo_pistola pitch 1.12/1.18 (SMG leggero), 0,40/0,36s.
- `sparo_pesante_1/2`: sparo_potente pitch 0.88/0.84, bassi +4dB, eco 90ms, 0,85/0,90s.
- `sparo_cecchino_1/2`: sparo_potente pitch 0.97/1.00, eco 160/320ms, 1,10/1,05s.
- `sparo_genio_1/2`: sparo_pistola pitch 0.85/0.81, lowpass 7kHz (shotgun), 0,65/0,68s.
- Mix fix: passi -5dB, radio -5/-6dB, ambiente -5dB, selezione/UI/fine turno
  ribassati, code tagliate con fade, volume effetti default 0,75.

### Impatti, passi, caduta (fonte 2, Kenney Impact CC0; caduta anche fonte 4)
- `impatto_operatore.ogg`: impactPunch_heavy_001 + impactSoft_medium_000 (mix).
- `impatto_copertura.ogg`: impactMetal_medium_001 + impactWood_medium_000 (mix).
- `caduta.ogg`: impactSoft_heavy_001 + dropLeather (RPG Audio) ritardato 80 ms.
- `passo_1/2/3.ogg`: footstep_concrete_000/001/002, pitch 1.00/1.05/1.10, picco ≈ −18 dB.

### Radio, UI, turni (fonti 3/4 Kenney CC0; statica fonte 5 dichiarata)
- `radio_click.ogg`: metalClick (RPG) + burst 0,14 s di radio_statica procedurale lowpass.
- `radio_statica.ogg`: radio_statica procedurale originale, taglio 1,2 s, lowpass 4,5 kHz.
- `selezione.ogg`: select_003 (Interface).
- `fine_turno.ogg`: confirmation_001 + switch_002 ritardato 160 ms.
- `ui_hover.ogg`: tick_004 (Interface), picco ≈ −23 dB.
- `ui_click.ogg`: click_001 (Interface), picco ≈ −16 dB.
- `vittoria.ogg`: confirmation_002 in sequenza pitch 1.00/1.25/1.50 a 0/190/380 ms (derivato).
- `sconfitta.ogg`: error_002 in sequenza pitch 1.00/0.84/0.70 a 0/220/440 ms (derivato).

### Medico, oggetti, carte (fonti 2/3/4 Kenney CC0; cura fonte 5 dichiarata)
- `dardo.ogg`: knifeSlice (RPG) pitch 1.35 + impactSoft_medium_001 ritardato 340 ms.
- `cura.ogg`: cura procedurale originale + pluck_001 (Interface) pitch 1.2 ritardato.
- `rianima.ogg`: cura procedurale pitch 0.9 + confirmation_003 ritardato 450 ms.
- `cassa.ogg`: metalLatch + handleCoins + creak1 (RPG, mix ritardati).
- `carta.ogg`: bookFlip2 (RPG), highpass 300 Hz, taglio 0,55 s.
- `equipaggiamento.ogg`: beltHandle1 + clothBelt + metalClick (RPG, mix ritardati).

### Derivati dichiarati (nessuna registrazione dedicata verificata)
- `granata.ogg`: impactMining_000 pitch 0.55 + impactPlate_heavy_000 pitch 0.7,
  lowpass 2,6 kHz, eco doppia. NON è un'esplosione registrata: da giudicare in playtest.
- `fumogeno.ogg`: radio_statica procedurale lowpass 1,1 kHz, 2,2 s fade lunghi (fruscio).
- `drone.ogg`: neon_ronzio procedurale pitch 1.6 + tremolo 13 Hz, 2,5 s loopabile (fade bordi).
- `ambiente_magazzino.ogg`: ambiente_vento + neon_ronzio procedurali (ronzio −15 dB,
  lowpass), loop 20 s con crossfade reale di 1 s testa/coda, picco −20 dB.

## Buchi / limiti
- Nessun buco di nome: tutti i 29 nomi richiesti presenti (+10 varianti sparo _1/_2;
  il nome base sparo_<ruolo>.ogg è copia identica di _1).
- Limite qualità: 5 ruoli da sole 2 registrazioni kurt (differenziazione pitch/EQ/eco
  dichiarata). Per spari davvero distinti per arma serve The Free Firearm Sound
  Library CC0 (194 MB .7z) o altra fonte verificata.
- granata/fumogeno/drone/vittoria/sconfitta sono compositi/derivati, non registrazioni
  dedicate: MANUAL TEST REQUIRED all'ascolto di Nicholas.

## Pass realismo 23/12/2026 (v0.27, richiesta Nicholas)

76 campioni nuovi in `prova-luca/audio/effetti/`. Onset misurato con ffmpeg
(primo campione sopra -40 dB): **<=10 ms su 76/76** (`voce_giu_m` ritagliata
da 14 ms a 0 ms). Picchi: voci circa -5 dB, spari interni circa -4 dB,
lontani circa -12 dB, passi -14/-16 dB, ambiente -24/-27 dB. Ambiente
escluso dal taglio attacco (fade di loop).

- **Voci soldato uomo/donna** (contatto, ricarica, medico, movimento,
  coprimi, giu, cecchino, granata, bersaglio_giu, rinforzi, spalle,
  fuoco_copertura, occhio, rpg, andiamo, sbrigati, fermo solo donna,
  ferito): Kenney Voiceover Pack, voci Jeffrey M. Smith / Giselle,
  **CC0 1.0**. https://kenney.nl/assets/voiceover-pack -
  https://opengameart.org/content/voiceover-pack-40-lines
  Trattamento radio bandpass 350-3600 Hz. Nessun TTS.
- **Passi 8 superfici x3** (cemento, asfalto, ghiaia, erba, terra, legno,
  detriti, vetro): TinyWorlds "Different steps on wood, stone, leaves,
  gravel and mud", **CC0**.
  https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud
  Asfalto e vetro derivati EQ/pitch dichiarati.
- **Ambiente notte** (`ambiente_citta_notte` 30 s vento+grilli,
  `ambiente_vento`): vento Luke.RUSTLTD **CC0**
  https://opengameart.org/content/wind1 ; grilli Wolfgang_/Ted Kerr **CC0**
  https://opengameart.org/content/crickets-ambient-noise-loopable
- **Spari interno/lontano per ruolo**: derivati dagli spari reali kurt CC0
  gia in gioco (eco magazzino / lowpass + eco lontano), dichiarati.
- `ricarica_arma`, `bossolo`, impatti cemento/metallo/legno/terra,
  `voce_ferito`: derivati dai campioni CC0/procedurali gia creditati sopra,
  dichiarati derivati, da giudicare a orecchio (MANUAL TEST REQUIRED).

## Suoni dei materiali 23/12/2026 (v0.28, richiesta Nicholas)

50 campioni `mat_*.ogg` creati da zero con `prova-luca/strumenti/suoni_materiali.py`
(risonanze e rumore calcolati, nessun campione esterno, nessuna licenza di terzi):
assi, schegge, calcinacci, lamiere, coperchi, bossoli, legno che si spezza, macerie,
colpi su muro/legno/metallo/sacchi, vetro, vampata, filo, scintilla, fuoco, generatore, sacchi e cartoni che cadono (v0.29), claymore (v0.31), apertura delle casse e carte che girano (v0.55).

## Strato ambientale vivo 23/12/2026 (richiesta Nicholas)

11 campioni `amb_*.ogg` mono 44,1 kHz, picchi misurati -10,8..-22,1 dB,
medie -20..-49 dB (sotto spari/musica, ducking -7/-8 dB sotto gli spari).
Loop pioggia/neon con crossfade testa/coda 1 s. Eventi rari ogni 22-48 s.

- `amb_pioggia_tetto` (24 s), `amb_gocce`: "Rain in the Gutter Loop" di
  Ogrebane, OpenGameArt, **CC0** (pioggia su tetto/grondaia).
  https://opengameart.org/content/rain-gutter-loop
- `amb_pioggia_asfalto` (17 s), `amb_tuono_lontano`: "Rain + Long Thunder"
  di WuxiaScrub, OpenGameArt, **CC0** (pioggia naturale, tuono al ~20 s;
  tuono lowpass 420 Hz = lontano).
  https://opengameart.org/content/rain-long-thunder
- `amb_corvo`: "Crow caw" di zeroisnotnull, OpenGameArt, **CC0**
  (registrato al Cairo), pitch 0,92 + secondo verso quieto ritardato.
  https://opengameart.org/content/crow-caw
- `amb_sirena_lontana`: "Sirens and Alarm Noise" di aquinn, OpenGameArt,
  **CC0**, bandpass/lowpass + fade lunghi = lontanissima.
  https://opengameart.org/content/sirens-and-alarm-noise
- Derivati dichiarati da campioni gia in gioco (CC0/procedurali creditati
  sopra): `amb_artiglieria_lontana` (granata pitch 0,68 lowpass 480 Hz +
  sparo pesante lontano), `amb_spari_lontani` (spari lontano kurt CC0
  lowpass 800-900 Hz in sequenza), `amb_scricchiolio` (mat_crepa pitch
  0,78 + lamiera quieta), `amb_neon` (mat_generatore lowpass, loop 5 s),
  `amb_raffica_vento` (ambiente_vento Luke.RUSTLTD CC0, fade raffica).

## Casse che si aprono 24/12/2026 (v0.56, richiesta Nicholas)

7 campioni `mat_cassa_*.ogg` montati da `prova-luca/strumenti/suoni_casse.py` con registrazioni di
**50 RPG sound effects** di Kenney, **CC0** (la stessa fonte 4 qui sopra):
https://opengameart.org/content/50-rpg-sound-effects
- cassa armi di metallo, rifatti il 25/12/2026 (v0.85) al posto di quelli di legno (`ferro`, `leva_1`, `leva_2`, `schianto`): metalPot1/2/3, metalClick, metalLatch, knifeSlice, drawKnife2/3, creak1/2/3, chop, doorClose_1-4.
- plastica (`gancio_1`, `gancio_2`, `plastica`): metalLatch, bookPlace, handleSmallLeather, clothBelt.

## Trincee 24/12/2026 (v0.63)

`passo_neve_1..3` e `amb_vento_monte` (26 s, si richiude da solo): creati da zero con `prova-luca/strumenti/suoni_trincee.py`, nessun campione esterno.

## Ospedale 24/12/2026 (v0.68)

`mat_coccio_1..3` (schegge di vetro), `mat_bip` e `mat_monitor_piatto` (monitor), `amb_ospedale` (corridoi vuoti, 28 s, si richiude da solo), `amb_interfono` (annunci rotti), `amb_carrello` (barella lontana): creati da zero con `prova-luca/strumenti/suoni_ospedale.py`, nessun campione esterno.

## Avamposto 26/12/2026

`amb_avamposto` (vento nei campi, grilli, generatore lontano, 30 s, si richiude da solo), `amb_civetta`, `amb_lamiera` (un foglio che sbatte): creati da zero con `prova-luca/strumenti/suoni_avamposto.py`, nessun campione esterno.

## Banca 28/12/2026

`banca_caveau` (volante, perni e porta), `banca_allarme`, `banca_allarme_corto` (campana), `banca_sacco`, `banca_sacco_giu`: creati da zero con `prova-luca/strumenti/suoni_banca.py`, nessun campione esterno.

## Comando 28/12/2026

`comando_motore_parte`, `comando_motore_torna` (la jeep), `comando_sbarra`, `comando_pianale` (stivali sul cassone), `comando_fuoco` (il bidone acceso, 14 s, si richiude da solo): creati da zero con `prova-luca/strumenti/suoni_comando.py`, nessun campione esterno.

## Spari, ricariche e voci 24/12/2026 (v0.66, richiesta Nicholas)

Spari, ricariche, grida e voci inglesi sono registrazioni vere: niente sintesi. **Le voci italiane sono create** (scelta di Nicholas del 24/12/2026,
dopo aver sentito quelle dei volontari). Le voci inglesi CC BY e CC0 qui sotto sono state filtrate, accorciate e livellate; gli spari sono montati
con piu registrazioni. Ogni fonte si riascolta all'indirizzo indicato: `freesound.org/s/<numero>`.
Le licenze sono state lette sulle pagine il 24/12/2026. Lo stesso elenco e nel gioco, in Crediti (`audio/crediti.gd`).

### Armi (`audio/armi/`, montate da `prova-luca/strumenti/suoni_armi.py`)

| Nel gioco | Registrazione | Autore | Licenza |
|---|---|---|---|
| Assalto | AR-15 5.56, da vicino e da mezza distanza | The Free Firearm Sound Library (Ben Jaszczak e altri) | CC0 |
| Medico | Carl Gustaf m/45 9 mm | stessa raccolta | CC0 |
| Genio | AK-47 7,62x39 | stessa raccolta | CC0 |
| Esploratore | Savage 10 .300 Blackout | stessa raccolta | CC0 |
| Cecchino | Tikka .30-06 | stessa raccolta | CC0 |
| Pesante | 1917 .30-06 (stessa raccolta, CC0) sopra "249 bursts", M249, 568010 | Baelphazoar | CC BY 4.0 |
| Arma speciale | Nova calibro 12 e 1917 .30-06 | stessa raccolta | CC0 |

La raccolta: https://opengameart.org/content/the-free-firearm-sound-library

Meccanica che si sente sotto gli spari: 263513 wadaltmon (CC0), 427599 michorvath (CC0), 543597 dwightsabeast (CC BY 3.0), 234520 vumseplutten1709 (CC0).

Eco del posto, da impulsi registrati in luoghi veri (tutti CC0): 732457 djericmark (garage, per il Magazzino), 252847 kijjaz (uffici e bunker),
732027 LewisEmmott5 (sala, per il Supermercato), 816877 newlocknew (strada, per la Favela), 463607 greybrother01 (bosco d'inverno, per le Trincee e per gli spari lontani).

### Ricariche

| Arma | Registrazioni |
|---|---|
| Assalto | 263513 "AR15 Various Sounds", wadaltmon (CC0) |
| Medico | 263513 wadaltmon e 427599 "AR15 pistol load and chamber", michorvath (CC0) |
| Genio | 122690 "AKManipulation", Mittelmorder (CC BY 3.0); 851748 "AKM Inserting Loaded Polymer Magazine", DrinkingWindGames (CC BY 4.0); 543597 "AK 47 Action Rack 4", dwightsabeast (CC BY 3.0) |
| Esploratore | 377551 "AR Reload", Bunny_Clark (CC BY 4.0) |
| Pesante | composta, nessuna mitragliatrice vera: 718445 "Metal Hatch Small Open", Rudmer_Rotteveel (CC0) per il coperchio; 616996 "ShellCasingsInHand", GrantTheHierophant (CC BY 4.0) per il nastro; 855601 e 855599, qubodup (CC0) per aggancio e manetta |
| Cecchino | 377550 "Bolt Cycle Fast", Bunny_Clark (CC BY 4.0); 508747 "Bolt Action Rifle Reload", AugustSandberg (CC0) |
| Speciale | 855599 e 855601, qubodup (CC0) |

### Il roster: sedici armi in piu (v0.72, 25/12/2026, richiesta di Nicholas: "senza problemi di licenze")

Tutto **CC0**, pubblico dominio: niente da chiedere e nessun nome da citare per obbligo (gli autori li citiamo lo stesso, qui e nei Crediti del gioco).
Le licenze sono state lette sulle pagine il 25/12/2026. I nomi di marche e modelli qui sotto dicono solo che cosa e stato registrato: **nel gioco non compaiono mai**,
le armi del gioco hanno nomi e forme inventati (`prova-luca/carte/armeria.gd`, `prova-luca/strumenti/armi.py`).

**Spari**: tutti da The Free Firearm Sound Library, due registrazioni per arma (da vicino e da mezza distanza), poi tono, durata e peso cambiati.

| Nel gioco | Registrazioni | | Nel gioco | Registrazioni |
|---|---|---|---|---|
| Grillo | Walther PPQ | | Volpe | AR-15, SKS |
| Civetta | Ruger Mark III | | Muflone | Arisaka, SKS |
| Tasso | 1911 | | Istrice | Model 12, Mossberg |
| Cinghiale | Smith & Wesson 642, Model 1894 | | Talpa | Mossberg, Nova |
| Raganella | Bersa | | Bufalo | Nova, Model 12 |
| Calabrone | PPSh, Carl Gustaf m/45 | | Gheppio | Marlin 336, Model 1894 |
| Locusta | PPSh | | Nibbio | Mosin Nagant, Arisaka |
| Falena | Savage 10 | | Molosso | SKS, AK-47 |

Lo sbuffo delle due silenziate (Civetta, Falena): 466311 "Air Rifle Unedited", Fission9.

**Ricariche e meccanica** (freesound.org). Alcune sono state registrate con repliche da softair o da scena, non con armi vere: lo dicono i loro autori.

| Nel gioco | Registrazioni |
|---|---|
| Grillo | 674569 "Browning Hi-Power handgun being reloaded while empty", serøutōnin--deprivəd |
| Civetta | 854499 "A generic 9mm pistol being reloaded once", serøutōnin--deprivəd |
| Tasso | 674743 "Browning Hi-Power handgun having its magazine removed and replaced 3x", serøutōnin--deprivəd; 442560 "Sig Sauer P229 Handgun slide rack", nikkolaus |
| Raganella | 674743 (come sopra); 393734 "Glock 19 Handgun Pistol Slide Cocking Sounds", jackthemurray |
| Cinghiale | 475421 "Revolver reloading_1", o_ciz; 675956 "S25-04 Ejecting shells from 357 magnum pistol", craigsmith; 177863 "Clean Revolver Reload", Dredile (chiede di essere citato); 881371 "A .22LR Revolver being reloaded individually with bullets", serøutōnin--deprivəd |
| Calabrone | 677160 "Uzi submachine gun being reloaded while empty", serøutōnin--deprivəd |
| Locusta | 628693 "UZI Reloading", KeshaFilm |
| Falena | 815879 "Assault Rifle Reload", qubodup |
| Volpe | 725397 "An M16 Rifle being reloaded while empty", serøutōnin--deprivəd |
| Muflone | 276964 "m4a1 or m16 reload sound", GFL7; 675008 "AK-47 assault rifle being cocked 3x", serøutōnin--deprivəd |
| Istrice | 508746 "Pump Action Shotgun Reload", AugustSandberg; 755495 "Remington 870 12 gauge shotgun pump racking cha chock", TotallyPhilip |
| Talpa | 52202 "Single Barreled Shotgun Loading", sentryx86; 620929 "empty shotgun shells/casings hitting ground bouncing", Metrolynn |
| Bufalo | 386777 "Machine_Gun_Reload", ken788 |
| Gheppio | 326042 "m4 rifle reload", Freeman213SG; 460855 "GUNRif_M1 GARAND RELOAD_MP", MPierluissi |
| Nibbio | 263459 "Mosin Nagant Bolt", rammbostein; 855599 "Pulling and Releasing Barrett M82A1 Charging Handle to Load Round 2", qubodup |
| Molosso | 855601 "Putting .300 Winchester Magnum Box Magazine into Sniper Rifle", qubodup; 675008 (come sopra) |

Cartucce di plastica che cadono (`effetti/mat_cartuccia_1..3`): 620929, Metrolynn.
Restano CC BY, con i nomi gia citati, solo le registrazioni delle armi di serie della v0.66 segnate qui sopra (Genio, Esploratore, Pesante, Cecchino).

### Il resto

- Arma che si alza: 460850 "M1 Garand Handling", MPierluissi (CC0).
- Bossoli (anche `effetti/mat_bossolo_1..3`, prima calcolati): 210102 GrayJoy, 318964 GryffDavid (CC0).
- Colpo che passa vicino: 855248 "Real Bullet Flyby Sound", qubodup; 789222 modusmogulus (CC0). Rimbalzi: 148827 cedarstudios (CC0).
- Granata: 251401 "Dynamite explosion in the mountain", felix.blume; 160798 "120527 09 Dynamite 4", Evan Cruder (CC0). Ora e un'esplosione registrata.
- Coltello: 411742 "Knife Stab Pull", neilsher (CC0). Dardo: 466311 "Air Rifle Unedited", Fission9 (CC0).

### Narratore (`audio/narratore/`, fatto da `prova-luca/strumenti/narratore.py`)

Un uomo che non esiste, creato per il gioco da una descrizione scritta (e in cima allo script). **Nessuna persona vera e stata copiata.** Il campione di riferimento e `strumenti/narratore/riferimento.flac`, creato allo stesso modo.
Modello: VoxCPM2, OpenBMB: https://huggingface.co/openbmb/VoxCPM2 (Apache 2.0, uso commerciale permesso). Rifinitura nostra: tono, corpo, compressione, un po' di sala. **Per Steam** va dichiarato con le voci italiane.

### Voci degli operatori (`audio/voci/`, tagliate da `prova-luca/strumenti/voci.py`)

La tabella `prova-luca/strumenti/voci_battute.txt` dice per ogni battuta file, secondi, tono e testo. Tutte passano per la stessa radio.

**Italiano**: sei uomini che non esistono, creati per il gioco con `prova-luca/strumenti/voci_crea.py`. **Nessuna persona vera e stata copiata**: ogni voce
nasce da una descrizione scritta (`strumenti/voci_it/voci.json`, per esempio "uomo di 48 anni, mitragliere, voce molto bassa e ruvida"), poi recita il copione
(`strumenti/voci_copione.txt`). Gli originali puliti sono in `strumenti/voci_it/`.

| Cosa | Con che cosa | Licenza |
|---|---|---|
| Voci dalla descrizione | Qwen3-TTS-12Hz-1.7B-VoiceDesign, Qwen Team (Alibaba Cloud): https://huggingface.co/Qwen/Qwen3-TTS-12Hz-1.7B-VoiceDesign | Apache 2.0 |
| Le frasi, sempre con la stessa voce | Qwen3-TTS-12Hz-1.7B-Base: https://huggingface.co/Qwen/Qwen3-TTS-12Hz-1.7B-Base | Apache 2.0 |
| Grida di dolore, di una persona vera | "grunts of male death and pain", thebardofblasphemy (vedi sotto) | CC0 |

**Per Steam**: nel modulo di pubblicazione va dichiarato che le voci italiane sono fatte con l'intelligenza artificiale (contenuto pregenerato). Va fatto quando si pubblica.

**Inglese**:

| Voce | Registrazione | Licenza |
|---|---|---|
| Assalto, Pesante | TyrantTim: 814231, 814223, 814225, 814226, 814233, 814235, 800863, 800864 | CC0 |
| Pesante, Assalto | 191661 "Crappy Tactical FPS Voice", qubodup | CC BY 4.0 |
| Pesante, Assalto | 436150 "Reloading Soldier", 436151 "Cover Me Soldier", dersuperanton | CC BY 4.0 |
| Pesante | 376638 "Enemy Spotted!/Over There! Voice Lines (Mixed)", Evan Boyerman | CC BY 3.0 |
| Pesante | 163626 "Radio Chatter: Enemy down.", twisterman | CC BY 3.0 |
| Cecchino | 730463, 730464, 730465 "Announcer Pack" Grenadier, Radio Soldier, Warlord, SoundBiterSFX (VoiceBosch) | CC BY 4.0 |
| Genio, Esploratore, Medico | Voiceover Pack, Kenney: https://opengameart.org/content/voiceover-pack-40-lines | CC0 |
| Medico, Esploratore | "Female Soldier Voice", Charlotte Duckett: https://opengameart.org/content/female-soldier-voice | CC BY 3.0 |
| Grida: tutte quelle italiane; in inglese Pesante, Cecchino e Genio | "grunts of male death and pain", thebardofblasphemy: https://opengameart.org/content/grunts-male-death-and-pain | CC0 |

SoundBiterSFX vieta di copiare le sue voci con l'intelligenza artificiale: qui sono usate le sue registrazioni, tagliate.

## Versi dei morti (v0.84)

`prova-luca/audio/effetti/morto_*.ogg`, 42 file scelti da `prova-luca/effetti/versi_morti.gd`. Registrazioni vere, tutte **CC0**; licenze lette sulle pagine il 25/12/2026. Tagliate, abbassate di tono e messe nella stanza del supermercato.

| File | Registrazione |
|---|---|
| `morto_lamento_*`, `morto_grosso_*` | "Zombie moans", Darsycho: https://opengameart.org/content/zombie-moans e "Zombie Moans 01", EmoPreben: https://opengameart.org/content/zombie-moans-01-by-emopreben |
| `morto_ringhio_*`, `morto_morso_*`, parte di `morto_grosso_*`, `morto_fine_*`, `morto_pasto_*` | "Zombies Sound Pack", artisticdude: https://opengameart.org/content/zombies-sound-pack |
| `morto_rantolo_*` | "Hungry ghoul", Darsycho: https://opengameart.org/content/hungry-ghoul |
| carne in `morto_morso_*`, `morto_pasto_*` | "Ripping Into Meat", Eldritch Grim: https://opengameart.org/content/ripping-into-meat |
| ossa in `morto_morso_*`, `morto_fine_*` | "Deep Bone Crack/Break SFX", Zane Little Music: https://opengameart.org/content/deep-bone-crackbreak-sfx |
| `morto_passo_*`, `morto_striscia_*` | passi e sacchi già nel gioco, più uno striscio sintetizzato |
| `morto_orda` | tutte le voci qui sopra, sovrapposte |

`zombie_lamento_*`, `zombie_morso_*` e `zombie_orda` restano nella cartella ma il gioco non li usa più.

## Morti nuovi 25/12/2026 (v0.94)

`morti_ruote_1..3`, `morti_gratta`, `morti_carica`, `morti_travolge`, `morti_schianto` (Carrellista), `morti_presa`, `morti_fiato` (Finto morto), `morti_vampa`, `morti_brace` (Bruciato): creati da zero con `prova-luca/strumenti/suoni_morti.py`, nessun campione esterno.

## Difese 26/12/2026 (v0.109)

`difese_sirena`, `difese_fiammata`, `difese_mortaio`, `difese_fischio`, `difese_cancello`, `difese_sblocco`: creati da zero con `prova-luca/strumenti/suoni_difese.py`, nessun campione esterno.

## Morti nuovi 25/12/2026 (v0.96)

`morti_ospite`, `morti_schiude`, `morti_spina`, `morti_frusta` (Ospite), `morti_cieco` (Cieco), `morti_spore` (Sporoso) e la tosse dei soldati, `tosse_1..3`: creati da zero con `suoni_morti.py CARTELLA infezione`, nessun campione esterno.

## Audio cinema, pacchetto A 26/12/2026 (v0.124)

`ui_radio_hover`, `ui_radio_click`, `ui_radio_conferma`, `ui_radio_vittoria`, `ui_radio_sconfitta`, `impatto_corpo_1..2`, `caduta_corpo`, `urto_copertura`, `scivolata_detriti`, `equip_movimento_1..3`, `respiro_1..2`: derivati dai sorgenti CC0 gia creditati sopra (Kenney Impact/Interface/RPG, TinyWorlds passi, statica/vento del progetto); beep roger UI sintesi originale. Attacchi UI/impatti misurati <=6 ms.

## Assestamenti ed esplosioni (BE-013R e BE-015, Codex per Nicholas, 26/12/2026)

In `prova-luca/audio/assestamenti/` e `prova-luca/audio/pressione/`. Tutte **CC0 1.0**, controllate sulla pagina di ognuna il 26/12/2026. Solo tagli, dissolvenze, volume e montaggio.

**Assestamenti, fonti**

- Concrete Breaks Several Denoised by loganzsound - https://freesound.org/people/loganzsound/sounds/843339/
- Wood Creak Single V9 by Rudmer_Rotteveel - https://freesound.org/people/Rudmer_Rotteveel/sounds/506664/
- Wood panel board cracking snapping long by LampEight - https://freesound.org/people/LampEight/sounds/400645/
- Wood Creak Single V5 by Rudmer_Rotteveel - https://freesound.org/people/Rudmer_Rotteveel/sounds/506660/
- Breaking Wood INT.WAV by cribbler - https://freesound.org/people/cribbler/sounds/368621/
- Wood Breaking by ominouswhoosh - https://freesound.org/people/ominouswhoosh/sounds/679776/
- metal_pipes_collision.wav by Mihacappy - https://freesound.org/people/Mihacappy/sounds/848209/
- Light Metal Trash Impacts by loganzsound - https://freesound.org/people/loganzsound/sounds/850720/
- Loud Bang Crashing Metal Chunk Dropped in Metal Dumpster by qubodup - https://freesound.org/people/qubodup/sounds/859154/
- Small Hollow Metal Cylinder Impacts by loganzsound - https://freesound.org/people/loganzsound/sounds/850724/
- Metal Drop in Garage by loganzsound - https://freesound.org/people/loganzsound/sounds/874472/
- glass-shattering-hit_01.ogg by C_Rogers - https://freesound.org/people/C_Rogers/sounds/203368/
- glass_shard_bounce_2.ogg by C_Rogers - https://freesound.org/people/C_Rogers/sounds/203378/
- glass_break_01 by loganzsound - https://freesound.org/people/loganzsound/sounds/774250/
- moving around carboard boxes - 1 by FOSSarts - https://freesound.org/people/FOSSarts/sounds/761723/
- moving around carboard boxes - 2 by FOSSarts - https://freesound.org/people/FOSSarts/sounds/761724/
- ripping a empty very thin carboard box by hand - 1 by FOSSarts - https://freesound.org/people/FOSSarts/sounds/761728/

**Assestamenti, montaggi** (secondi della registrazione)

- `muro_0.mp3`: 843339 (3.14–4.06 s, ingresso 0 s, 0 dB rel.) + 843339 (1.31–1.88 s, ingresso 0.41 s, -6 dB rel.) + 843339 (0.05–0.6 s, ingresso 0.77 s, -11 dB rel.)
- `muro_1.mp3`: 843339 (6–6.98 s, ingresso 0 s, 0 dB rel.) + 843339 (0.06–0.65 s, ingresso 0.49 s, -8 dB rel.) + 843339 (1.3–1.96 s, ingresso 0.81 s, -11 dB rel.)
- `muro_2.mp3`: 843339 (0.07–0.61 s, ingresso 0 s, -6 dB rel.) + 843339 (6.05–7.05 s, ingresso 0.21 s, 0 dB rel.) + 843339 (3.16–4.08 s, ingresso 0.67 s, -9 dB rel.)
- `legno_0.mp3`: 506664 (0–0.83 s, ingresso 0 s, -5 dB rel.) + 400645 (2.18–3.19 s, ingresso 0.46 s, 0 dB rel.)
- `legno_1.mp3`: 506660 (0–0.88 s, ingresso 0 s, -6 dB rel.) + 368621 (0.91–1.91 s, ingresso 0.54 s, 0 dB rel.)
- `legno_2.mp3`: 400645 (0.4–1.95 s, ingresso 0 s, -5 dB rel.) + 679776 (1.77–2.5 s, ingresso 0.71 s, 0 dB rel.)
- `metallo_0.mp3`: 848209 (2.9–4.45 s, ingresso 0 s, 0 dB rel.) + 850720 (2.3–3.08 s, ingresso 0.68 s, -8 dB rel.)
- `metallo_1.mp3`: 859154 (0–1.54 s, ingresso 0 s, 0 dB rel.) + 850724 (1.11–1.87 s, ingresso 0.49 s, -10 dB rel.)
- `metallo_2.mp3`: 874472 (0–2.86 s, ingresso 0 s, 0 dB rel.)
- `vetro_0.mp3`: 203368 (0–0.83 s, ingresso 0 s, 0 dB rel.) + 203378 (0–0.57 s, ingresso 0.32 s, -5 dB rel.) + 774250 (0–0.24 s, ingresso 0.89 s, -12 dB rel.)
- `vetro_1.mp3`: 774250 (0–0.24 s, ingresso 0 s, -2 dB rel.) + 203368 (0.16–0.79 s, ingresso 0.07 s, -5 dB rel.) + 203378 (0–0.57 s, ingresso 0.59 s, -9 dB rel.)
- `vetro_2.mp3`: 203368 (0–0.72 s, ingresso 0 s, 0 dB rel.) + 774250 (0–0.24 s, ingresso 0.39 s, -7 dB rel.) + 203378 (0–0.57 s, ingresso 0.72 s, -12 dB rel.)
- `cartone_0.mp3`: 761723 (0–1.97 s, ingresso 0 s, 0 dB rel.)
- `cartone_1.mp3`: 761724 (0.51–1.83 s, ingresso 0 s, 0 dB rel.)
- `cartone_2.mp3`: 761728 (2.4–3.35 s, ingresso 0 s, -4 dB rel.) + 761724 (3.91–4.79 s, ingresso 0.51 s, 0 dB rel.)

**Boati, fonti**

- Big dynamite explosion in an open mine (Chile) by felix.blume - https://freesound.org/people/felix.blume/sounds/475780/
- Gravel Stone Dirt Debris Falling Small 1 12 by Sheyvan - https://freesound.org/people/Sheyvan/sounds/569745/
- S10-20 Heavy stone falling onto stone.wav by craigsmith - https://freesound.org/people/craigsmith/sounds/675741/
- Explosion with debris - authentic. 4kg TNT by sidohzen - https://freesound.org/people/sidohzen/sounds/165808/
- Gravel Stone Dirt Debris Falling Small 1 13 by Sheyvan - https://freesound.org/people/Sheyvan/sounds/569746/
- merrimack-st-demolition.aif by alienistcog - https://freesound.org/people/alienistcog/sounds/125937/
- Loud Bang Crashing Metal Chunk Dropped in Metal Dumpster by qubodup - https://freesound.org/people/qubodup/sounds/859154/
- Light Metal Trash Impacts by loganzsound - https://freesound.org/people/loganzsound/sounds/850720/
- metal_pipes_collision.wav by Mihacappy - https://freesound.org/people/Mihacappy/sounds/848209/

**Boati, montaggi** (secondi della registrazione)

- `aperto_0.mp3`: 475780 (0.03–2.77 s, ingresso 0 s, 0 dB rel.) + 569745 (0.17–1.81 s, ingresso 0.42 s, -9 dB rel.) + 675741 (0.16–0.94 s, ingresso 0.33 s, -6 dB rel.)
- `aperto_1.mp3`: 165808 (2.08–4.87 s, ingresso 0 s, 0 dB rel.) + 569746 (0.56–2.81 s, ingresso 0.29 s, -10 dB rel.)
- `aperto_2.mp3`: 125937 (9.98–12.76 s, ingresso 0 s, 0 dB rel.) + 675741 (2.53–3.54 s, ingresso 0.48 s, -7 dB rel.) + 569745 (1–2.89 s, ingresso 0.41 s, -11 dB rel.)
- `chiuso_0.mp3`: 165808 (2.09–3.9 s, ingresso 0 s, 0 dB rel.) + 859154 (0.01–1.19 s, ingresso 0.13 s, -6 dB rel.) + 569746 (0.42–2.62 s, ingresso 0.31 s, -7 dB rel.)
- `chiuso_1.mp3`: 125937 (10–12.31 s, ingresso 0 s, 0 dB rel.) + 675741 (5.48–6.38 s, ingresso 0.22 s, -4 dB rel.) + 850720 (2.3–3.25 s, ingresso 0.84 s, -10 dB rel.)
- `chiuso_2.mp3`: 475780 (0.09–2.12 s, ingresso 0 s, 0 dB rel.) + 848209 (2.95–4.15 s, ingresso 0.22 s, -6 dB rel.) + 569745 (0.4–2.56 s, ingresso 0.44 s, -9 dB rel.)

**Urti delle macerie (BE-052/053, 27/12/2026)** — 19 estratti in `prova-luca/audio/urti/`
da registrazioni Freesound dichiarate **CC0 1.0** sulle pagine di origine
(https://creativecommons.org/publicdomain/zero/1.0/): tagli, dissolvenze e
montaggio mono, nessuna sintesi. Fonti: craigsmith 675741, loganzsound
843339/850720/774250, Mihacappy 848209, C_Rogers 203378/203368, cribbler
368621, ominouswhoosh 679776, LampEight 400645, Sheyvan 569745.
Pacchetto di Nicholas + Codex, integrato da Kael.

**Tocca a te (v0.168, 28/12/2026)** — `prova-luca/audio/effetti/tocca_a_te.ogg`: due note, sintesi originale fatta per il gioco, nessuna fonte esterna.
