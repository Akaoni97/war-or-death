# WAR OR DEATH - avvio con aggiornamento automatico.
# Controlla la repo, scarica la versione piu recente della prova scelta e la apre con Godot.
# Non tocca le cartelle di lavoro: usa solo "repo.git" e "versioni" accanto a questo file.
param([ValidateSet('', 'luca', 'nico')][string]$Prova = '', [switch]$SoloAggiorna)
$ErrorActionPreference = 'Continue'
$Url = 'https://github.com/Akaoni97/war-or-death'
$Base = $PSScriptRoot
$Repo = Join-Path $Base 'repo.git'
$Versioni = Join-Path $Base 'versioni'
$GodotDir = Split-Path $Base -Parent
$env:GIT_TERMINAL_PROMPT = '0'

function Invoke-Git {
    $out = & git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=15 "--git-dir=$Repo" @args 2>$null
    if ($LASTEXITCODE -ne 0) { return $null }
    return $out
}

function Update-Repo {
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) { return $false }
    if (-not (Test-Path (Join-Path $Repo 'HEAD'))) { & git init --bare --quiet $Repo 2>$null | Out-Null }
    $null = Invoke-Git fetch --quiet --no-tags $Url '+refs/heads/main:refs/heads/main'
    return ($LASTEXITCODE -eq 0)
}

# Ultimo commit di main che cambia quella prova: cosi un documento ritoccato non fa riscaricare il gioco.
function Get-Versione([string]$Quale) {
    [string[]]$percorso = if ($Quale -eq 'luca') { @('prova-luca') } else { @('project.godot', 'scenes', 'scripts', 'assets') }
    # '--' tra virgolette: senza, PowerShell lo toglie prima di passarlo a git
    $riga = Invoke-Git log -1 '--format=%ct %H' refs/heads/main '--' @percorso
    if (-not $riga) { return $null }
    $t, $sha = "$riga".Split(' ')
    return [pscustomobject]@{ Tempo = [long]$t; Sha = $sha }
}

# Numero della versione: prima voce di prova-luca/VERSIONI.md su main (vuoto se non c'e).
function Get-Numero {
    $riga = @(Invoke-Git show 'refs/heads/main:prova-luca/VERSIONI.md') -match '^## v' | Select-Object -First 1
    if ($riga) { return "$riga".Split(' ')[1] }
    return ''
}

function Get-Installata([string]$Quale) {
    $f = Join-Path $Versioni "$Quale.txt"
    if (-not (Test-Path $f)) { return $null }
    $sha = (Get-Content $f -TotalCount 1).Trim()
    $dir = Join-Path $Versioni "$Quale-$($sha.Substring(0, 12))"
    $prog = if ($Quale -eq 'luca') { Join-Path $dir 'prova-luca' } else { $dir }
    if (Test-Path (Join-Path $prog 'project.godot')) { return [pscustomobject]@{ Sha = $sha; Dir = $dir; Progetto = $prog } }
    return $null
}

function Get-Godot([switch]$Console) {
    $filtro = if ($Console) { 'Godot_v4.8*_win64_console.exe' } else { 'Godot_v4.8*_win64.exe' }
    return (Get-ChildItem $GodotDir -Filter $filtro -File | Sort-Object Name | Select-Object -Last 1).FullName
}

# Scarica in una cartella nuova e cambia versione solo se tutto e andato bene: quella vecchia resta usabile.
function Install-Versione([string]$Quale, [string]$Sha) {
    $vecchia = Get-Installata $Quale
    if ($vecchia -and $vecchia.Sha -eq $Sha) { return $true }
    New-Item -ItemType Directory -Force $Versioni | Out-Null
    $dir = Join-Path $Versioni "$Quale-$($Sha.Substring(0, 12))"
    $zip = "$dir.zip"
    if (Test-Path $dir) { Remove-Item $dir -Recurse -Force }
    [string[]]$cosa = if ($Quale -eq 'luca') { @('prova-luca') } else { @() }
    $null = Invoke-Git archive --format=zip "--output=$zip" $Sha @cosa
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $zip)) { return $false }
    try { Expand-Archive $zip -DestinationPath $dir -ErrorAction Stop } catch { return $false } finally { Remove-Item $zip -Force -ErrorAction SilentlyContinue }
    $prog = if ($Quale -eq 'luca') { Join-Path $dir 'prova-luca' } else { $dir }
    if (-not (Test-Path (Join-Path $prog 'project.godot'))) { return $false }
    $p = Start-Process (Get-Godot -Console) -ArgumentList '--headless', '--path', "`"$prog`"", '--import' -WindowStyle Hidden -PassThru
    $h = $p.Handle  # serve per leggere ExitCode
    if (-not $p.WaitForExit(180000)) { $p.Kill(); return $false }
    if ($p.ExitCode -ne 0) { return $false }
    Set-Content (Join-Path $Versioni "$Quale.txt") $Sha -Encoding Ascii
    if ($vecchia) { Remove-Item $vecchia.Dir -Recurse -Force -ErrorAction SilentlyContinue }
    return $true
}

# La bozza delle carte sta dentro la Prova Luca: si puo aprire solo quando e arrivata su main.
$Bozza = 'bozza_carte.tscn'
function Test-Bozza {
    $null = Invoke-Git cat-file -e "refs/heads/main:prova-luca/$Bozza"
    return ($LASTEXITCODE -eq 0)
}

function Start-Gioco([string]$Quale, [string]$Scena = '') {
    $v = Get-Installata $Quale
    if (-not $v) { return $false }
    $argomenti = @('--path', "`"$($v.Progetto)`""); if ($Scena) { $argomenti += $Scena }
    Start-Process (Get-Godot) -ArgumentList $argomenti | Out-Null
    return $true
}

if ($Prova) {
    $rete = Update-Repo; $v = Get-Versione $Prova; $ok = if ($v) { Install-Versione $Prova $v.Sha } else { $false }
    "rete=$rete numero=$(Get-Numero) ultima=$($v.Sha) aggiornata=$ok installata=$((Get-Installata $Prova).Sha)"
    if (-not $SoloAggiorna) { $null = Start-Gioco $Prova }
    exit
}

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
$f = New-Object System.Windows.Forms.Form
$f.Text = 'WAR OR DEATH'; $f.ClientSize = '460,334'; $f.StartPosition = 'CenterScreen'; $f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false
$f.BackColor = [System.Drawing.Color]::FromArgb(16, 21, 27); $f.ForeColor = [System.Drawing.Color]::White
$ico = Join-Path $Base 'icona.ico'; if (Test-Path $ico) { $f.Icon = New-Object System.Drawing.Icon $ico }
$stato = New-Object System.Windows.Forms.Label
$stato.SetBounds(20, 274, 420, 44); $stato.TextAlign = 'MiddleCenter'; $stato.Font = New-Object System.Drawing.Font 'Segoe UI', 10; $f.Controls.Add($stato)
$script:rete = $false; $bottoni = @{}

function Set-Stato([string]$t) { $stato.Text = $t; $f.Refresh(); [System.Windows.Forms.Application]::DoEvents() }

function Open-Prova([string]$Quale) {
    $scena = ''; if ($Quale -eq 'carte') { $Quale = 'luca'; $scena = "res://$Bozza" }
    foreach ($x in $bottoni.Values) { $x.Enabled = $false }
    if (-not (Get-Godot) -or -not (Get-Godot -Console)) { Set-Stato "Manca Godot 4.8 in $GodotDir"; return }
    $v = if ($script:rete) { Get-Versione $Quale } else { $null }; $inst = Get-Installata $Quale; $ok = $true
    if ($v -and (-not $inst -or $inst.Sha -ne $v.Sha)) { Set-Stato 'Scarico la versione nuova...'; $ok = Install-Versione $Quale $v.Sha }
    if (-not $ok -and $inst) { [void][System.Windows.Forms.MessageBox]::Show('Aggiornamento non riuscito: apro la versione precedente.', 'WAR OR DEATH') }
    if (Start-Gioco $Quale $scena) { $f.Close() } else { Set-Stato 'Non riesco ad aprirla: controlla la connessione e riprova.'; foreach ($x in $bottoni.Values) { $x.Enabled = ($x.Tag -ne 'carte') -or (Test-Bozza) } }
}

$y = 20
foreach ($q in 'luca', 'nico', 'carte') {
    $b = New-Object System.Windows.Forms.Button
    $b.SetBounds(20, $y, 420, 74); $b.FlatStyle = 'Flat'; $b.Font = New-Object System.Drawing.Font 'Segoe UI Semibold', 13; $b.Tag = $q; $b.Enabled = $false
    $b.BackColor = switch ($q) { 'luca' { [System.Drawing.Color]::FromArgb(24, 74, 170) } 'nico' { [System.Drawing.Color]::FromArgb(150, 36, 28) } default { [System.Drawing.Color]::FromArgb(70, 74, 80) } }
    $b.Text = if ($q -eq 'carte') { 'BOZZA CARTE' } else { "PROVA $($q.ToUpper())" }; $b.Add_Click({ Open-Prova $this.Tag }); $f.Controls.Add($b); $bottoni[$q] = $b; $y += 84
}
$f.Add_Shown({
    Set-Stato 'Controllo gli aggiornamenti...'
    $script:rete = Update-Repo; $novita = $false
    foreach ($q in 'luca', 'nico') {
        $v = Get-Versione $q; $inst = Get-Installata $q; $testo = 'non disponibile'
        if ($v) { $n = if ($q -eq 'luca') { Get-Numero } else { '' }; $testo = $(if ($n) { "$n del " } else { 'versione del ' }) + [DateTimeOffset]::FromUnixTimeSeconds($v.Tempo).LocalDateTime.ToString('dd/MM/yyyy HH:mm') }
        if ($script:rete -and $v -and (-not $inst -or $inst.Sha -ne $v.Sha)) { $testo += '  -  NUOVA'; $novita = $true }
        $bottoni[$q].Text = "PROVA $($q.ToUpper())`n$testo"; $bottoni[$q].Enabled = [bool]($inst -or ($script:rete -and $v))
    }
    $c = Test-Bozza
    $bottoni['carte'].Text = "BOZZA CARTE`n" + $(if ($c) { 'meccanica nuova, dentro la Prova Luca' } else { 'non ancora su main' }); $bottoni['carte'].Enabled = $c -and $bottoni['luca'].Enabled
    if (-not $script:rete) { Set-Stato 'Repo non raggiungibile: apro le ultime versioni scaricate.' } elseif ($novita) { Set-Stato 'Ci sono novita: si scaricano quando apri.' } else { Set-Stato 'Tutto aggiornato.' }
})
[void]$f.ShowDialog()
