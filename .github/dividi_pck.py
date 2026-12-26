#!/usr/bin/env python3
"""Divide WarOrDeath.pck in pacchi per gli aggiornamenti delta del launcher.

Il gioco resta identico: il pacco base (WarOrDeath.pck, caricato dall'exe)
tiene codice/scene/import; audio, modelli e texture vanno in pacchi separati
che l'autoload Pacchi carica all'avvio (prova-luca/pacchi.gd). Cosi' il
launcher scarica solo i componenti cambiati: una build di solo codice pesa
pochi MB invece di tutto il gioco.

Uso: dividi_pck.py <cartella-con-WarOrDeath.pck>
Scrive nella stessa cartella WarOrDeath-{audio,modelli,texture}.pck e
riscrive WarOrDeath.pck con la sola base. Stampa le dimensioni.
"""
import os
import struct
import sys

MAGIC = b"GDPC"
HEADER_SIZE = 112  # magic..file_base..directory_offset..reserved


def leggi_pck(percorso):
    with open(percorso, "rb") as f:
        dati = f.read()
    if dati[:4] != MAGIC:
        raise SystemExit(f"{percorso}: non e' un pck Godot")
    versione, major, minor, patch, flags = struct.unpack_from("<5I", dati, 4)
    file_base = struct.unpack_from("<Q", dati, 24)[0]
    dir_offset = struct.unpack_from("<Q", dati, 32)[0]
    count = struct.unpack_from("<I", dati, dir_offset)[0]
    pos = dir_offset + 4
    voci = []
    for _ in range(count):
        plen = struct.unpack_from("<I", dati, pos)[0]
        pos += 4
        path = dati[pos:pos + plen].rstrip(b"\0").decode("utf-8")
        pos += plen
        offset, size = struct.unpack_from("<QQ", dati, pos)
        pos += 16
        md5 = dati[pos:pos + 16]
        pos += 16
        vflags = struct.unpack_from("<I", dati, pos)[0]
        pos += 4
        inizio = file_base + offset
        voci.append({
            "path": path, "dati": dati[inizio:inizio + size],
            "md5": md5, "flags": vflags,
        })
        if len(voci[-1]["dati"]) != size:
            raise SystemExit(f"{path}: dati troncati nel pck")
    meta = (versione, major, minor, patch, flags)
    return meta, voci


def scrivi_pck(percorso, meta, voci):
    versione, major, minor, patch, flags = meta
    # Directory in fondo, dati subito dopo l'header: stesso layout di Godot.
    corpo = bytearray()
    directory = bytearray(struct.pack("<I", len(voci)))
    offset = 0
    for v in voci:
        corpo += v["dati"]
        path = v["path"].encode("utf-8")
        # Godot allinea il percorso a multipli di 4 con zeri finali.
        plen = (len(path) + 4) // 4 * 4
        directory += struct.pack("<I", plen)
        directory += path + b"\0" * (plen - len(path))
        directory += struct.pack("<QQ", offset, len(v["dati"]))
        directory += v["md5"]
        directory += struct.pack("<I", v["flags"])
        offset += len(v["dati"])
    header = bytearray(HEADER_SIZE)
    header[0:4] = MAGIC
    struct.pack_into("<5I", header, 4, versione, major, minor, patch, flags)
    struct.pack_into("<Q", header, 24, HEADER_SIZE)  # file_base
    struct.pack_into("<Q", header, 32, HEADER_SIZE + len(corpo))  # directory
    with open(percorso, "wb") as f:
        f.write(header)
        f.write(corpo)
        f.write(directory)
    return HEADER_SIZE + len(corpo) + len(directory)


def pacco_di(path):
    p = path.lower()
    if p.endswith((".mp3str", ".oggvorbisstr", ".wavstr")):
        return "audio"
    if p.endswith(".ctex"):
        return "texture"
    if p.endswith(".res"):
        return "modelli"
    return "base"


def main():
    cartella = sys.argv[1] if len(sys.argv) > 1 else "."
    origine = os.path.join(cartella, "WarOrDeath.pck")
    meta, voci = leggi_pck(origine)
    gruppi = {"base": [], "audio": [], "modelli": [], "texture": []}
    for v in voci:
        gruppi[pacco_di(v["path"])].append(v)
    nomi = {
        "base": "WarOrDeath.pck",
        "audio": "WarOrDeath-audio.pck",
        "modelli": "WarOrDeath-modelli.pck",
        "texture": "WarOrDeath-texture.pck",
    }
    for gruppo, nome in nomi.items():
        dim = scrivi_pck(os.path.join(cartella, nome), meta, gruppi[gruppo])
        print(f"{nome}: {len(gruppi[gruppo])} file, {dim / 1048576:.1f} MB")


if __name__ == "__main__":
    main()
