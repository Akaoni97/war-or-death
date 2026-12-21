# Installa l'avvio in <cartella di Godot>\avvio e crea l'icona sul desktop.
# Uso: powershell -ExecutionPolicy Bypass -File installa.ps1 -Godot "C:\Users\NOME\Godot"
param([Parameter(Mandatory)][string]$Godot)
$ErrorActionPreference = 'Stop'
if (-not (Get-ChildItem $Godot -Filter 'Godot_v4.8*_win64_console.exe' -File)) { throw "Godot 4.8 non trovato in $Godot" }
$dest = Join-Path $Godot 'avvio'
New-Item -ItemType Directory -Force $dest | Out-Null
Copy-Item (Join-Path $PSScriptRoot 'avvia.ps1'), (Join-Path $PSScriptRoot 'icona.ico') $dest -Force
$s = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'WAR OR DEATH.lnk'))
$s.TargetPath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$s.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$dest\avvia.ps1`""
$s.WorkingDirectory = $dest; $s.IconLocation = "$dest\icona.ico"; $s.WindowStyle = 7; $s.Description = 'Aggiorna e apre WAR OR DEATH'
$s.Save()
"Icona creata: $($s.FullName)"
