class_name CreditiAudio
## I suoni presi da registrazioni di altri, per la pagina Crediti. Chi ha scelto una licenza CC BY va nominato qui, con titolo, indirizzo e licenza.
## Elenco completo, file per file: docs/CREDITI-AUDIO.md.

const BY4 := "CC BY 4.0"
const BY3 := "CC BY 3.0"
## [autore, titolo, numero su freesound.org, licenza]
const ARMI := [
	["Baelphazoar", "249 bursts", 568010, BY4], ["DrinkingWindGames", "AKM Inserting Loaded Polymer Magazine", 851748, BY4],
	["Bunny_Clark", "AR Reload", 377551, BY4], ["Bunny_Clark", "Bolt Cycle Fast", 377550, BY4], ["GrantTheHierophant", "ShellCasingsInHand", 616996, BY4],
	["Mittelmorder", "AKManipulation", 122690, BY3], ["dwightsabeast", "AK 47 Action Rack 4", 543597, BY3]]
const VOCI := [
	["SoundBiterSFX (VoiceBosch)", "Announcer Pack: Radio Soldier", 730464, BY4], ["SoundBiterSFX (VoiceBosch)", "Announcer Pack: Grenadier", 730463, BY4], ["SoundBiterSFX (VoiceBosch)", "Announcer Pack: Warlord", 730465, BY4],
	["qubodup", "Crappy Tactical FPS Voice", 191661, BY4], ["dersuperanton", "Reloading Soldier", 436150, BY4], ["dersuperanton", "Cover Me Soldier", 436151, BY4],
	["Evan Boyerman", "Enemy Spotted!/Over There! Voice Lines", 376638, BY3], ["twisterman", "Radio Chatter: Enemy down", 163626, BY3]]


static func righe(elenco: Array) -> String:
	return "\n".join(elenco.map(func(r: Array) -> String: return "“%s” di %s, freesound.org/s/%d, %s" % [r[1], r[0], r[2], r[3]]))


## Un blocco di testo per volta.
static func testi() -> Array[String]:
	return [
		"ARMI: registrazioni vere, tagliate e mescolate per il gioco.\nThe Free Firearm Sound Library, di Ben Jaszczak e altri (CC0)\n" + righe(ARMI),
		"VOCI ITALIANE: sei voci create per il gioco da descrizioni scritte da noi, con Qwen3-TTS del Qwen Team di Alibaba Cloud (Apache 2.0). Nessuna persona vera è stata copiata. Le grida di dolore sono di thebardofblasphemy (CC0).",
		"NARRATORE: una voce creata per il gioco da una descrizione scritta da noi, con VoxCPM2 di OpenBMB (Apache 2.0). Nessuna persona vera è stata copiata.",
		"VOCI INGLESI: persone vere, passate alla radio del gioco.\nTyrantTim, Kenney, thebardofblasphemy (CC0)\n“Female Soldier Voice” di Charlotte Duckett, opengameart.org, " + BY3 + "\n" + righe(VOCI),
		"ALTRI SUONI (CC0): Kenney, kurt, TinyWorlds, Luke.RUSTLTD, Wolfgang_, Ted Kerr, Ogrebane, WuxiaScrub, zeroisnotnull, aquinn; da freesound.org qubodup, felix.blume, Evan Cruder, wadaltmon, michorvath, MPierluissi, vumseplutten1709, Rudmer_Rotteveel, AugustSandberg, GrayJoy, GryffDavid, modusmogulus, cedarstudios, neilsher, Fission9, djericmark, kijjaz, LewisEmmott5, newlocknew, greybrother01.\nRicariche del roster: serøutōnin--deprivəd, Dredile, jackthemurray, nikkolaus, o_ciz, craigsmith, KeshaFilm, GFL7, TotallyPhilip, sentryx86, Metrolynn, ken788, Freeman213SG, rammbostein.",
		"Le licenze CC BY si leggono su creativecommons.org/licenses/by/4.0 e /by/3.0. Tutti i suoni CC BY sono stati modificati."]
