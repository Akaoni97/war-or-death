#!/usr/bin/env python3
"""Manifest componenti delta da WarOrDeath-windows.zip.

Stampa JSON con, per ogni componente: nome, sha256, dimensione e dove
sta dentro lo zip (zip_offset, zip_dimensione compressa, zip_metodo).
Il launcher scarica solo gli intervalli cambiati con richieste Range
sullo zip della release: niente asset extra, niente workflow da cambiare.
Uso: manifest_delta.py build/WarOrDeath-windows.zip
"""
import hashlib
import json
import struct
import sys
import zipfile

COMPONENTI = [
    "WarOrDeath.exe",
    "WarOrDeath.pck",
    "WarOrDeath-audio.pck",
    "WarOrDeath-modelli.pck",
    "WarOrDeath-texture.pck",
]


def main():
    percorso = sys.argv[1]
    esito = []
    with zipfile.ZipFile(percorso) as z:
        for nome in COMPONENTI:
            info = z.getinfo(nome)
            dati = z.read(nome)
            # Inizio dei dati compressi: header locale + nome + extra.
            with open(percorso, "rb") as f:
                f.seek(info.header_offset)
                header = f.read(30)
            nome_len, extra_len = struct.unpack_from("<HH", header, 26)
            offset = info.header_offset + 30 + nome_len + extra_len
            esito.append({
                "nome": nome,
                "sha256": hashlib.sha256(dati).hexdigest(),
                "dimensione": info.file_size,
                "zip_offset": offset,
                "zip_dimensione": info.compress_size,
                "zip_metodo": info.compress_type,
            })
    print(json.dumps(esito))


if __name__ == "__main__":
    main()
