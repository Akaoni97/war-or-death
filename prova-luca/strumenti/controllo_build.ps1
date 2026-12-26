<#
Controllo della build Windows: apre il gioco esportato in una finestra vera,
misura gli FPS di ogni pannello e ne fa la foto.

Perche esiste: le prove automatiche girano senza scheda video e non vedono
ne la fluidita ne quello che compare a schermo. Questo script usa la build
pubblicata o quella appena esportata, con gli stessi argomenti del gioco:
  --print-fps --quit-after N
  --pannello=NOME --screenshot=FILE.png

Uso (da qualunque cartella):
  powershell -NoProfile -ExecutionPolicy Bypass -File prova-luca\strumenti\controllo_build.ps1
  powershell -NoProfile -ExecutionPolicy Bypass -File prova-luca\strumenti\controllo_build.ps1 -Exe C:\percorso\WarOrDeath.exe -OutDir C:\temp\qa
  ... -Pannelli menu,gioca,aiuto -Frames 600 -MinMedia 55 -MinMinimo 30

Senza -Exe usa build\gioco\WarOrDeath.exe (quello di crea_build.sh).
Senza -OutDir salva in build\qa-windows. Il rapporto e riepilogo.md.
Esce con codice 1 se una finestra non parte, non produce campioni sufficienti,
una foto manca o non e un PNG, oppure se gli FPS scendono sotto le soglie.
Esce con codice 2 se l'eseguibile o i parametri non vanno.
Le soglie -MinMedia e -MinMinimo valgono solo se indicate (0 = solo misura).
#>
[CmdletBinding()]
param(
    [string]$Exe = '',
    [string]$OutDir = '',
    [string[]]$Pannelli = @('menu', 'gioca', 'deathmatch', 'zombie', 'coop', 'incursione', 'aiuto', 'opzioni', 'crediti'),
    [int]$Frames = 600,
    [int]$TimeoutSec = 60,
    [int]$ScartaCampioni = 2,
    [int]$MinCampioni = 6,
    [double]$MinMedia = 0,
    [int]$MinMinimo = 0,
    [switch]$SoloFoto,
    [switch]$SenzaFoto
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

function Ferma-ConErrore([string]$messaggio) {
    [Console]::Error.WriteLine("ERRORE: $messaggio")
    exit 2
}

if ($SoloFoto -and $SenzaFoto) { Ferma-ConErrore '-SoloFoto e -SenzaFoto non possono stare insieme.' }
if ($Frames -lt 60) { Ferma-ConErrore '-Frames deve essere almeno 60.' }
if ($TimeoutSec -lt 5) { Ferma-ConErrore '-TimeoutSec deve essere almeno 5.' }

if ([string]::IsNullOrWhiteSpace($Exe)) {
    $Exe = Join-Path $PSScriptRoot '..\..\build\gioco\WarOrDeath.exe'
}
if ([string]::IsNullOrWhiteSpace($OutDir)) {
    $OutDir = Join-Path $PSScriptRoot '..\..\build\qa-windows'
}
if (-not (Test-Path -LiteralPath $Exe -PathType Leaf)) {
    Ferma-ConErrore "Eseguibile non trovato: $Exe. Esegui prima .github/crea_build.sh oppure passa -Exe."
}
$Exe = (Resolve-Path -LiteralPath $Exe).Path
$ExeDir = Split-Path -Parent $Exe

if (-not (Test-Path -LiteralPath $OutDir)) {
    [void](New-Item -ItemType Directory -Path $OutDir -Force)
}
$OutDir = (Resolve-Path -LiteralPath $OutDir).Path

# Da cmd o da PowerShell -File un elenco puo arrivare come una sola stringa "menu,gioca".
$elenco = @()
foreach ($voce in $Pannelli) {
    foreach ($parte in ($voce -split ',')) {
        $nome = $parte.Trim()
        if ($nome -ne '') { $elenco += $nome }
    }
}
$Pannelli = $elenco
if ($Pannelli.Count -eq 0) { Ferma-ConErrore 'Nessun pannello da provare.' }

function Quota-Argomento([string]$testo) {
    if ($testo -match '[\s"]') {
        return '"' + ($testo -replace '"', '\"') + '"'
    }
    return $testo
}

function Avvia-Gioco {
    param(
        [string]$Etichetta,
        [string[]]$Argomenti,
        [int]$Secondi
    )
    $stdout = Join-Path $OutDir ($Etichetta + '.out.txt')
    $stderr = Join-Path $OutDir ($Etichetta + '.err.txt')
    $quotati = @()
    foreach ($a in $Argomenti) { $quotati += (Quota-Argomento $a) }
    $proc = Start-Process -FilePath $Exe -ArgumentList $quotati -WorkingDirectory $ExeDir -PassThru -WindowStyle Normal -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    $uscito = $proc.WaitForExit($Secondi * 1000)
    $timeout = $false
    if (-not $uscito) {
        $timeout = $true
        try { $proc.Kill() } catch { }
        try { [void]$proc.WaitForExit(3000) } catch { }
    }
    $codice = $null
    if ($uscito) { $codice = $proc.ExitCode }
    return [pscustomobject]@{
        Timeout = $timeout
        Codice = $codice
        Stdout = $stdout
        Stderr = $stderr
    }
}

function Errori-Nei-Log([string]$stdout, [string]$stderr) {
    $brutti = @()
    foreach ($file in @($stdout, $stderr)) {
        if (-not (Test-Path -LiteralPath $file)) { continue }
        foreach ($riga in (Get-Content -LiteralPath $file -ErrorAction SilentlyContinue)) {
            if ($riga -match 'SCRIPT ERROR|^ERRORE\b') {
                if ($brutti -notcontains $riga.Trim()) { $brutti += $riga.Trim() }
            } elseif ($riga -match '^ERROR:' -and $riga -notmatch 'leaked at exit|still in use at exit|still exist at exit') {
                # Godot 4.8 a volte saluta con errori di risorse non liberate all'uscita:
                # non sono errori dello script ne del gioco. Il resto degli ERROR: resta segnalato.
                if ($brutti -notcontains $riga.Trim()) { $brutti += $riga.Trim() }
            }
        }
    }
    return ($brutti -join ' | ')
}

function Test-Png([string]$percorso) {
    if (-not (Test-Path -LiteralPath $percorso -PathType Leaf)) { return $false }
    $f = Get-Item -LiteralPath $percorso
    if ($f.Length -lt 10000) { return $false }
    $b = [System.IO.File]::ReadAllBytes($percorso)
    if ($b.Length -lt 8) { return $false }
    $firma = @(0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A)
    for ($i = 0; $i -lt 8; $i++) {
        if ($b[$i] -ne $firma[$i]) { return $false }
    }
    return $true
}

function Nome-Sicuro([string]$testo) {
    return ($testo -replace '[^A-Za-z0-9_-]', '_')
}

$cpu = ''
try {
    $cpu = [string](Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1 -ExpandProperty Name)
} catch { }
$gpu = ''
try {
    $gpu = ((Get-CimInstance Win32_VideoController -ErrorAction Stop | ForEach-Object { $_.Name }) -join '; ')
} catch { }

$pck = [System.IO.Path]::ChangeExtension($Exe, '.pck')
$pckInfo = 'assente'
if (Test-Path -LiteralPath $pck -PathType Leaf) {
    $pi = Get-Item -LiteralPath $pck
    $pckInfo = ('{0} ({1:N1} MB, {2})' -f $pi.FullName, ($pi.Length / 1MB), $pi.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
}
$cfgInfo = 'predefinite (nessun file salvato)'
if (-not [string]::IsNullOrEmpty($env:APPDATA)) {
    $cfg = Join-Path $env:APPDATA 'Godot\app_userdata\WAR OR DEATH\impostazioni.cfg'
    if (Test-Path -LiteralPath $cfg -PathType Leaf) {
        $cfgInfo = "file utente: $cfg"
    }
} else {
    $cfgInfo = 'non rilevate (APPDATA assente)'
}

$data = Get-Date
$righe = New-Object System.Collections.Generic.List[string]
$righe.Add('# Controllo build Windows')
$righe.Add('')
$righe.Add("- Data: $($data.ToString('yyyy-MM-dd HH:mm:ss'))")
$righe.Add("- Eseguibile: $Exe")
$righe.Add("- Pacco: $pckInfo")
if ($cpu -ne '') { $righe.Add("- Processore: $cpu") }
if ($gpu -ne '') { $righe.Add("- Scheda video: $gpu") }
$righe.Add("- Impostazioni grafiche: $cfgInfo")
if (-not $SoloFoto) {
    $righe.Add("- Metodo FPS: ``--print-fps --quit-after $Frames``, scartati i primi $ScartaCampioni campioni; almeno $MinCampioni campioni validi.")
}
if (-not $SenzaFoto) {
    $righe.Add('- Metodo foto: `--pannello=NOME --screenshot=FILE.png` in una finestra vera.')
}
$righe.Add('')

Write-Host ''
Write-Host ("Controllo build: {0}" -f $Exe)
Write-Host ("Risultati in:   {0}" -f $OutDir)
if (-not $SoloFoto) {
    Write-Host ("FPS: {0} fotogrammi per pannello; scarto {1} campioni; soglie media={2} minimo={3}" -f $Frames, $ScartaCampioni, $MinMedia, $MinMinimo)
}

if ($SoloFoto) {
    $righe.Add('| Pannello | Foto | Esito |')
    $righe.Add('|---|---|---|')
} elseif ($SenzaFoto) {
    $righe.Add('| Pannello | Campioni | Media FPS | Min FPS | Sotto 58 | Esito |')
    $righe.Add('|---|---:|---:|---:|---:|---|')
} else {
    $righe.Add('| Pannello | Campioni | Media FPS | Min FPS | Sotto 58 | Foto | Esito |')
    $righe.Add('|---|---:|---:|---:|---:|---|---|')
}

$guasti = 0

foreach ($pannello in $Pannelli) {
    $id = Nome-Sicuro $pannello
    $problemi = @()
    $fotoOk = $null
    $valori = @()
    $campioni = 0
    $media = $null
    $minimo = $null
    $sotto58 = $null

    if (-not $SoloFoto) {
        $argomenti = @('--print-fps', '--quit-after', "$Frames")
        if ($id -ne 'menu') { $argomenti += @('--', "--pannello=$pannello") }
        $esito = Avvia-Gioco -Etichetta ($id + '.fps') -Argomenti $argomenti -Secondi $TimeoutSec
        if ($esito.Timeout) {
            $problemi += "timeout dopo $TimeoutSec s"
        } else {
            $erroriLog = Errori-Nei-Log $esito.Stdout $esito.Stderr
            if ($erroriLog -ne '') { $problemi += "errori nel log: $erroriLog" }
            if ($null -ne $esito.Codice -and $esito.Codice -ne 0) { $problemi += "uscita $($esito.Codice)" }
        }
        if (Test-Path -LiteralPath $esito.Stdout) {
            foreach ($riga in (Get-Content -LiteralPath $esito.Stdout -ErrorAction SilentlyContinue)) {
                if ($riga -match 'Project FPS:\s*([0-9]+(?:[.,][0-9]+)?)') {
                    $valori += [double]::Parse(($Matches[1] -replace ',', '.'), [System.Globalization.CultureInfo]::InvariantCulture)
                }
            }
        }
        $validi = @($valori | Select-Object -Skip $ScartaCampioni)
        $campioni = $validi.Count
        if ($campioni -lt $MinCampioni) {
            $problemi += "solo $campioni campioni validi (servono almeno $MinCampioni)"
        }
        if ($campioni -gt 0) {
            $misura = $validi | Measure-Object -Average -Minimum -Maximum
            $media = [math]::Round([double]$misura.Average, 1)
            $minimo = [math]::Round([double]$misura.Minimum, 1)
            $sotto58 = @($validi | Where-Object { $_ -lt 58 }).Count
            if ($MinMedia -gt 0 -and $media -lt $MinMedia) { $problemi += "media $media sotto $MinMedia" }
            if ($MinMinimo -gt 0 -and $minimo -lt $MinMinimo) { $problemi += "minimo $minimo sotto $MinMinimo" }
        }
    }

    if (-not $SenzaFoto) {
        $png = Join-Path $OutDir ($id + '.png')
        Remove-Item -LiteralPath $png -Force -ErrorAction SilentlyContinue
        $argomentiFoto = @('--')
        if ($id -ne 'menu') { $argomentiFoto += "--pannello=$pannello" }
        $argomentiFoto += "--screenshot=$png"
        $esitoFoto = Avvia-Gioco -Etichetta ($id + '.foto') -Argomenti $argomentiFoto -Secondi ([Math]::Max(15, [Math]::Min($TimeoutSec, 30)))
        if ($esitoFoto.Timeout) {
            $problemi += 'foto: timeout'
        } else {
            $erroriFoto = Errori-Nei-Log $esitoFoto.Stdout $esitoFoto.Stderr
            if ($erroriFoto -ne '') { $problemi += "foto: errori nel log: $erroriFoto" }
            if ($null -ne $esitoFoto.Codice -and $esitoFoto.Codice -ne 0) { $problemi += "foto: uscita $($esitoFoto.Codice)" }
        }
        $fotoOk = Test-Png $png
        if (-not $fotoOk) { $problemi += 'foto mancante o non PNG' }
    }

    $esitoRiga = 'OK'
    if ($problemi.Count -gt 0) {
        $esitoRiga = 'DA GUARDARE: ' + ($problemi -join '; ')
        $guasti += 1
    }

    if ($SoloFoto) {
        $righe.Add("| $pannello | $(if ($fotoOk) { 'si' } else { 'no' }) | $esitoRiga |")
        Write-Host ("{0,-11} foto={1}  {2}" -f $pannello, $(if ($fotoOk) { 'si' } else { 'no' }), $esitoRiga)
    } elseif ($SenzaFoto) {
        $righe.Add("| $pannello | $campioni | $media | $minimo | $sotto58 | $esitoRiga |")
        Write-Host ("{0,-11} campioni={1,2} media={2,5} min={3,4} sotto58={4,3}  {5}" -f $pannello, $campioni, $media, $minimo, $sotto58, $esitoRiga)
    } else {
        $righe.Add("| $pannello | $campioni | $media | $minimo | $sotto58 | $(if ($fotoOk) { 'si' } else { 'no' }) | $esitoRiga |")
        Write-Host ("{0,-11} campioni={1,2} media={2,5} min={3,4} sotto58={4,3} foto={5}  {6}" -f $pannello, $campioni, $media, $minimo, $sotto58, $(if ($fotoOk) { 'si' } else { 'no' }), $esitoRiga)
    }
}

$righe.Add('')
if ($guasti -eq 0) {
    $righe.Add('Esito complessivo: **OK**.')
} else {
    $righe.Add("Esito complessivo: **DA GUARDARE** ($guasti pannelli su $($Pannelli.Count)).")
}
$righe.Add('')
$righe.Add('I valori degli FPS dipendono da PC, scheda video, risoluzione e impostazioni grafiche. I log completi e le foto sono nella stessa cartella del rapporto.')
$riepilogo = Join-Path $OutDir 'riepilogo.md'
$utf8 = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList $false
[System.IO.File]::WriteAllLines($riepilogo, $righe, $utf8)

Write-Host ''
if ($guasti -eq 0) {
    Write-Host ("Tutto OK. Rapporto: {0}" -f $riepilogo)
    exit 0
} else {
    Write-Host ("Da guardare: {0} pannelli. Rapporto: {1}" -f $guasti, $riepilogo)
    exit 1
}
