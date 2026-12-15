<#
.SYNOPSIS
  Prépare une distribution portable VS Code + Claude Code + Strata sur
  une clé USB ou un dossier quelconque, sans rien installer sur le poste.

.DESCRIPTION
  Télécharge et assemble dans <Destination> :
    apps\vscode   VS Code en mode portable (dossier data\ à côté de Code.exe)
    apps\node     Node.js LTS (zip officiel)
    apps\git      Git for Windows portable (bash requis par Claude Code)
    apps\strata   Strata, terminal (commande « strata ») : modèles d'IA en local
                  https://github.com/Niko1221/Strata
    apps\python   Python 3.12 + python-docx, openpyxl, python-pptx, pandas, markitdown, pypdf...
    apps\libreoffice  LibreOffice (conversion PDF, recalcul des formules)
    apps\poppler, apps\pandoc, apps\qpdf   pdftoppm, pandoc, qpdf
    apps\ms-playwright   Chromium pour Playwright (Node, Python, serveur MCP)
    apps\searxng  SearXNG, métamoteur de recherche local (http://127.0.0.1:8888)
    data\...      réglages Claude (+ skills docx/xlsx/pptx/pdf), paquets npm, Strata, gitconfig
  puis installe Claude Code (npm), docx/pptxgenjs/sharp (npm), les extensions VS Code
  (Claude Code, Office Viewer, Excel Viewer) et déclare les serveurs MCP strata et
  markitdown, playwright et searxng (recherche web) dans Claude Code.

  Tout est relatif au dossier de destination : la clé peut changer de lettre.
  Relancer le script complète une installation existante ; -MettreAJour
  retélécharge les applications.

  -MenuContextuel ajoute « Ouvrir avec VS Code (portable) » au clic droit de
  l'Explorateur (registre de l'utilisateur, sur ce PC seulement).

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tools\portable\installer.ps1 -Destination E:\Tools\ClaudePortable -AvecDepot
#>
[CmdletBinding()]
param(
  [string]$Destination = "E:\Tools\ClaudePortable",
  [switch]$MettreAJour,
  [switch]$AvecDepot,
  [switch]$MenuContextuel,
  [string]$DepotUrl = "https://github.com/sebhuet/aikido-kannagara.git"
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"   # Invoke-WebRequest est très lent avec la barre de progression
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Racine = [IO.Path]::GetFullPath($Destination)
$Apps = Join-Path $Racine "apps"
$Data = Join-Path $Racine "data"
$Tmp = Join-Path $Racine "_telechargements"
$Lanceurs = Join-Path $PSScriptRoot "lanceurs"

function Etape($texte) { Write-Host ""; Write-Host "=== $texte ===" -ForegroundColor Cyan }

function Telecharger($url, $fichier) {
  Write-Host "  Téléchargement : $url"
  Invoke-WebRequest -Uri $url -OutFile $fichier -UseBasicParsing -Headers @{ "User-Agent" = "portable-installer" }
}

function Extraire-Zip($zip, $cible) {
  New-Item -ItemType Directory -Force -Path $cible | Out-Null
  # tar.exe (Windows 10+) est bien plus rapide qu'Expand-Archive sur les gros zips
  $tar = Get-Command tar.exe -ErrorAction SilentlyContinue
  if ($tar) { & $tar.Source -xf $zip -C $cible; if ($LASTEXITCODE -ne 0) { throw "Échec d'extraction : $zip" } }
  else { Expand-Archive -Path $zip -DestinationPath $cible -Force }
}

function A-Installer($dossier) { return $MettreAJour -or -not (Test-Path $dossier) }

function Executer($exe, [string[]]$arguments) {
  & $exe @arguments
  if ($LASTEXITCODE -ne 0) { throw "Échec : $exe $($arguments -join ' ')" }
}

# Déplace le contenu de $source dans $cible ; si $source ne contient qu'un dossier
# (archive « nom-version\... »), c'est le contenu de ce dossier qui est déplacé.
function Deplacer-Contenu($source, $cible) {
  $contenu = @(Get-ChildItem -Force $source)
  if ($contenu.Count -eq 1 -and $contenu[0].PSIsContainer) { $source = $contenu[0].FullName }
  New-Item -ItemType Directory -Force -Path $cible | Out-Null
  Get-ChildItem -Force $source | Move-Item -Destination $cible
}

# Dernière version d'un dépôt GitHub : télécharge l'archive dont le nom correspond à
# $motif et l'installe dans $cible ; $temoin est un fichier qui doit exister ensuite.
function Installer-DepuisGitHub($titre, $depot, $motif, $cible, $temoin) {
  if (-not (A-Installer $temoin)) { return }
  Etape $titre
  $release = Invoke-RestMethod -Uri "https://api.github.com/repos/$depot/releases/latest" -UseBasicParsing
  $asset = $release.assets | Where-Object { $_.name -match $motif } | Select-Object -First 1
  if (-not $asset) { throw "Aucune archive « $motif » dans la dernière version de $depot" }
  Write-Host "  Version : $($release.tag_name)"
  $zip = Join-Path $Tmp $asset.name
  Telecharger $asset.browser_download_url $zip
  $ext = Join-Path $Tmp ("x-" + [IO.Path]::GetFileNameWithoutExtension($asset.name))
  if (Test-Path $ext) { Remove-Item -Recurse -Force $ext }
  Extraire-Zip $zip $ext
  Vider $cible
  Deplacer-Contenu $ext $cible
  Remove-Item -Recurse -Force $ext
  if (-not (Test-Path $temoin)) { throw "$temoin introuvable après l'installation de $depot" }
}

function Vider($dossier) {
  # Conserve data\ de VS Code (extensions et réglages) lors d'une mise à jour
  if (Test-Path $dossier) {
    Get-ChildItem -Force $dossier | Where-Object { $_.Name -ne "data" } | Remove-Item -Recurse -Force
  }
}

New-Item -ItemType Directory -Force -Path $Racine, $Apps, $Data, $Tmp | Out-Null
foreach ($d in "claude\skills", "npm-global", "npm-cache", "strata\profiles", "strata\connections", "strata\home", "libreoffice", "playwright\profil", "searxng\tmp") {
  New-Item -ItemType Directory -Force -Path (Join-Path $Data $d) | Out-Null
}

# ---------------------------------------------------------------- VS Code
$VsCode = Join-Path $Apps "vscode"
if (A-Installer (Join-Path $VsCode "Code.exe")) {
  Etape "VS Code (portable)"
  $zip = Join-Path $Tmp "vscode.zip"
  Telecharger "https://update.code.visualstudio.com/latest/win32-x64-archive/stable" $zip
  Vider $VsCode
  Extraire-Zip $zip $VsCode
}
# Le dossier data\ à côté de Code.exe active le mode portable de VS Code
New-Item -ItemType Directory -Force -Path (Join-Path $VsCode "data\tmp") | Out-Null

# ---------------------------------------------------------------- Node.js LTS
$Node = Join-Path $Apps "node"
if (A-Installer (Join-Path $Node "node.exe")) {
  Etape "Node.js LTS"
  $versions = Invoke-RestMethod -Uri "https://nodejs.org/dist/index.json" -UseBasicParsing
  $lts = $versions | Where-Object { $_.lts -and ($_.files -contains "win-x64-zip") } | Select-Object -First 1
  $nom = "node-$($lts.version)-win-x64"
  Write-Host "  Version : $($lts.version) ($($lts.lts))"
  $zip = Join-Path $Tmp "node.zip"
  Telecharger "https://nodejs.org/dist/$($lts.version)/$nom.zip" $zip
  Vider $Node
  Extraire-Zip $zip $Tmp
  Get-ChildItem -Force (Join-Path $Tmp $nom) | Move-Item -Destination $Node
  Remove-Item -Recurse -Force (Join-Path $Tmp $nom)
}

# ---------------------------------------------------------------- Git portable
$Git = Join-Path $Apps "git"
if (A-Installer (Join-Path $Git "bin\bash.exe")) {
  Etape "Git for Windows (PortableGit)"
  $release = Invoke-RestMethod -Uri "https://api.github.com/repos/git-for-windows/git/releases/latest" -UseBasicParsing
  $asset = $release.assets | Where-Object { $_.name -match '^PortableGit-.*-64-bit\.7z\.exe$' } | Select-Object -First 1
  if (-not $asset) { throw "PortableGit 64 bits introuvable dans la dernière version de git-for-windows" }
  Write-Host "  Version : $($release.tag_name)"
  $exe = Join-Path $Tmp $asset.name
  Telecharger $asset.browser_download_url $exe
  Vider $Git
  # Archive 7-Zip auto-extractible : -o<dossier> sans espace, -y sans question
  $p = Start-Process -FilePath $exe -ArgumentList "-o`"$Git`"", "-y" -Wait -PassThru
  if ($p.ExitCode -ne 0) { throw "Échec d'extraction de PortableGit" }
}

# ---------------------------------------------------------------- Strata (terminal)
# Installateur officiel, réglé par variables d'environnement :
#   STRATA_DATA_DIR  dossier d'installation (sur la clé au lieu de %LOCALAPPDATA%\Strata)
#   STRATA_NO_PATH=1 ne touche pas au PATH utilisateur (ni au registre)
# Le script est téléchargé puis exécuté dans un PowerShell séparé, avec TEMP sur la clé.
$Strata = Join-Path $Apps "strata"
$StrataVersion = Join-Path $Strata "terminal\version.txt"
if (A-Installer $StrataVersion) {
  Etape "Strata (terminal)"
  $script = Join-Path $Tmp "strata-install.ps1"
  Telecharger "https://github.com/Niko1221/Strata/releases/latest/download/install.ps1" $script
  New-Item -ItemType Directory -Force -Path $Strata | Out-Null
  $sauve = @{ STRATA_DATA_DIR = $env:STRATA_DATA_DIR; STRATA_NO_PATH = $env:STRATA_NO_PATH; TEMP = $env:TEMP; TMP = $env:TMP
    STRATA_COMPONENTS_DIR = $env:STRATA_COMPONENTS_DIR; STRATA_SETTINGS_FILE = $env:STRATA_SETTINGS_FILE }
  try {
    $env:STRATA_DATA_DIR = $Strata
    $env:STRATA_NO_PATH = "1"
    # Mêmes emplacements que env.cmd, pour la vérification « strata update --check » de l'installateur
    $env:STRATA_COMPONENTS_DIR = Join-Path $Strata "components"
    $env:STRATA_SETTINGS_FILE = Join-Path $Data "strata\settings.json"
    $env:TEMP = $Tmp; $env:TMP = $Tmp
    $p = Start-Process -FilePath "powershell.exe" -ArgumentList "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "`"$script`"" -Wait -PassThru -NoNewWindow
    if ($p.ExitCode -ne 0) { throw "Échec de l'installation de Strata (code $($p.ExitCode))" }
  }
  finally { foreach ($k in $sauve.Keys) { [Environment]::SetEnvironmentVariable($k, $sauve[$k], "Process") } }
  # terminal\current est une jonction à chemin absolu (lettre de lecteur figée) : on note
  # plutôt le dossier de la version installée, que env.cmd relit à chaque lancement.
  $version = Get-ChildItem -Directory (Join-Path $Strata "terminal") |
    Where-Object { $_.Name -ne "current" -and (Test-Path (Join-Path $_.FullName "bin\strata.cmd")) } |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1
  if (-not $version) { throw "Strata installé, mais terminal\<version>\bin\strata.cmd introuvable dans $Strata" }
  Set-Content -Path $StrataVersion -Value $version.Name -Encoding ASCII -NoNewline
  Write-Host "  Version : $($version.Name)"
}
foreach ($d in "install", "components", "models", "mcp") { New-Item -ItemType Directory -Force -Path (Join-Path $Strata $d) | Out-Null }

# Serveur MCP de Strata : absent du paquet terminal, pris dans les sources de la même
# version (tag de la dernière release, à défaut la branche main).
$StrataMcp = Join-Path $Strata "mcp\strata_mcp.py"
if (A-Installer $StrataMcp) {
  Etape "Strata (serveur MCP)"
  $tag = "main"
  try { $tag = (Invoke-RestMethod -Uri "https://api.github.com/repos/Niko1221/Strata/releases/latest" -UseBasicParsing).tag_name }
  catch { Write-Warning "Version de Strata inconnue (API GitHub) : strata_mcp.py pris sur la branche main" }
  Write-Host "  Sources : $tag"
  Telecharger "https://raw.githubusercontent.com/Niko1221/Strata/$tag/terminal/tools/strata_mcp.py" $StrataMcp
  Set-Content -Path (Join-Path $Strata "mcp\version.txt") -Value $tag -Encoding ASCII -NoNewline
}

# ---------------------------------------------------------------- uv
$Uv = Join-Path $Apps "uv"
if (A-Installer (Join-Path $Uv "uv.exe")) {
  Etape "uv (pour installer Python)"
  $zip = Join-Path $Tmp "uv.zip"
  Telecharger "https://github.com/astral-sh/uv/releases/latest/download/uv-x86_64-pc-windows-msvc.zip" $zip
  Vider $Uv
  Extraire-Zip $zip $Uv
}

# ---------------------------------------------------------------- Python portable
# CPython autonome (python-build-standalone) récupéré par uv puis sorti de son
# arborescence : un dossier python\ déplaçable, sans .venv à chemins absolus.
$Python = Join-Path $Apps "python"
$Py = Join-Path $Python "python.exe"
if (A-Installer $Py) {
  Etape "Python 3.12 (portable)"
  $env:UV_PYTHON_INSTALL_DIR = Join-Path $Tmp "uv-python"
  $env:UV_PYTHON_BIN_DIR = Join-Path $Tmp "uv-bin"
  $env:UV_CACHE_DIR = Join-Path $Tmp "uv-cache"
  Executer (Join-Path $Uv "uv.exe") @("python", "install", "3.12")
  $dir = Get-ChildItem -Directory $env:UV_PYTHON_INSTALL_DIR |
    Where-Object { $_.Name -like "cpython-3.12*" -and (Test-Path (Join-Path $_.FullName "python.exe")) } | Select-Object -First 1
  if (-not $dir) { throw "Python 3.12 introuvable après « uv python install »" }
  Vider $Python
  New-Item -ItemType Directory -Force -Path $Python | Out-Null
  Get-ChildItem -Force $dir.FullName | Move-Item -Destination $Python
}

# Bibliothèques Office et PDF (utilisées aussi par les skills docx/xlsx/pptx/pdf).
# Pillow sert en plus à tools/optimiser_images.py (build du site).
$PaquetsPython = @("python-docx", "openpyxl", "python-pptx", "pandas", "lxml", "defusedxml",
  "markitdown[docx,pptx,xlsx,xls,pdf]", "markitdown-mcp", "pypdf", "pdfplumber", "pypdfium2", "reportlab", "pillow",
  "playwright")
$TemoinPaquets = Join-Path $Python "paquets-office.txt"
$listePaquets = $PaquetsPython -join " "
if ($MettreAJour -or -not (Test-Path $TemoinPaquets) -or ((Get-Content $TemoinPaquets -Raw) -ne $listePaquets)) {
  Etape "Bibliothèques Python (Office, PDF)"
  $env:PIP_CACHE_DIR = Join-Path $Tmp "pip-cache"
  $env:PYTHONNOUSERSITE = "1"
  cmd /c "`"`"$Py`" -m pip --version >nul 2>nul`""
  if ($LASTEXITCODE -ne 0) { Executer $Py @("-m", "ensurepip", "--upgrade") }
  Executer $Py (@("-m", "pip", "install", "--upgrade", "--no-warn-script-location", "--break-system-packages") + $PaquetsPython)
  Set-Content -Path $TemoinPaquets -Value $listePaquets -Encoding ASCII -NoNewline
}

# ---------------------------------------------------------------- SearXNG
# Pas de version publiée ni de paquet PyPI : sources de la branche master. Ses
# dépendances vont dans apps\searxng\lib (pip --target), à part des bibliothèques
# Office : SearXNG fige des versions (python-dateutil 3.0...) qui pourraient les gêner.
$SearXNG = Join-Path $Apps "searxng"
$TemoinSearXNG = Join-Path $SearXNG "src\searx\webapp.py"
if (A-Installer $TemoinSearXNG) {
  Etape "SearXNG (recherche web locale)"
  $zip = Join-Path $Tmp "searxng.zip"
  Telecharger "https://github.com/searxng/searxng/archive/refs/heads/master.zip" $zip
  $ext = Join-Path $Tmp "searxng"
  if (Test-Path $ext) { Remove-Item -Recurse -Force $ext }
  Extraire-Zip $zip $ext
  foreach ($d in "src", "lib", "shim") {
    $c = Join-Path $SearXNG $d
    if (Test-Path $c) { Remove-Item -Recurse -Force $c }
  }
  Deplacer-Contenu $ext (Join-Path $SearXNG "src")
  Remove-Item -Recurse -Force $ext
  $env:PIP_CACHE_DIR = Join-Path $Tmp "pip-cache"
  $env:PYTHONNOUSERSITE = "1"
  Executer $Py @("-m", "pip", "install", "--no-warn-script-location", "--target", (Join-Path $SearXNG "lib"),
    "-r", (Join-Path $SearXNG "src\requirements.txt"))
  # Rustine : module Unix « pwd » importé par SearXNG, absent sous Windows
  New-Item -ItemType Directory -Force -Path (Join-Path $SearXNG "shim") | Out-Null
  Copy-Item -Force (Join-Path $PSScriptRoot "searxng\pwd.py") (Join-Path $SearXNG "shim\pwd.py")
  if (-not (Test-Path $TemoinSearXNG)) { throw "searx\webapp.py introuvable après l'installation de SearXNG" }
}
# Réglages (créés une fois) : écoute locale seulement, format json pour le MCP, clé aléatoire
$ReglagesSearXNG = Join-Path $Data "searxng\settings.yml"
if (-not (Test-Path $ReglagesSearXNG)) {
  $cle = -join ((1..2) | ForEach-Object { [Guid]::NewGuid().ToString("N") })
  (Get-Content -Raw (Join-Path $PSScriptRoot "searxng\settings.yml")).Replace("CLE_A_REMPLACER", $cle) |
    Set-Content -Path $ReglagesSearXNG -Encoding UTF8
}

# ---------------------------------------------------------------- LibreOffice
# Installation « administrative » du MSI officiel (msiexec /a) : extrait les fichiers
# sans rien installer sur le poste. Profil utilisateur sur la clé (UserInstallation).
$LibreOffice = Join-Path $Apps "libreoffice"
if (A-Installer (Join-Path $LibreOffice "program\soffice.exe")) {
  Etape "LibreOffice"
  $page = Invoke-WebRequest -Uri "https://download.documentfoundation.org/libreoffice/stable/" -UseBasicParsing
  $v = [regex]::Matches($page.Content, 'href="(\d+\.\d+\.\d+)/"') | ForEach-Object { [version]$_.Groups[1].Value } |
    Sort-Object -Descending | Select-Object -First 1
  if (-not $v) { throw "Version de LibreOffice introuvable sur download.documentfoundation.org" }
  Write-Host "  Version : $v"
  $msi = Join-Path $Tmp "LibreOffice_$($v)_Win_x86-64.msi"
  Telecharger "https://download.documentfoundation.org/libreoffice/stable/$v/win/x86_64/LibreOffice_$($v)_Win_x86-64.msi" $msi
  $ext = Join-Path $Tmp "libreoffice"
  if (Test-Path $ext) { Remove-Item -Recurse -Force $ext }
  $p = Start-Process -FilePath "msiexec.exe" -ArgumentList "/a", "`"$msi`"", "/qn", "TARGETDIR=`"$ext`"" -Wait -PassThru
  if ($p.ExitCode -ne 0) { throw "Échec de l'extraction de LibreOffice (msiexec /a, code $($p.ExitCode))" }
  $soffice = Get-ChildItem -Recurse -Filter soffice.exe $ext | Select-Object -First 1
  if (-not $soffice) { throw "soffice.exe introuvable après l'extraction de LibreOffice" }
  Vider $LibreOffice
  New-Item -ItemType Directory -Force -Path $LibreOffice | Out-Null
  Get-ChildItem -Force $soffice.Directory.Parent.FullName | Where-Object { $_.Extension -ne ".msi" } | Move-Item -Destination $LibreOffice
  Remove-Item -Recurse -Force $ext
}

# ---------------------------------------------------------------- Poppler, Pandoc, qpdf
Installer-DepuisGitHub "Poppler (pdftoppm, pdftotext)" "oschwartz10612/poppler-windows" '^Release-.*\.zip$' `
  (Join-Path $Apps "poppler") (Join-Path $Apps "poppler\Library\bin\pdftoppm.exe")
Installer-DepuisGitHub "Pandoc" "jgm/pandoc" 'windows-x86_64\.zip$' `
  (Join-Path $Apps "pandoc") (Join-Path $Apps "pandoc\pandoc.exe")
Installer-DepuisGitHub "qpdf" "qpdf/qpdf" 'msvc64\.zip$' `
  (Join-Path $Apps "qpdf") (Join-Path $Apps "qpdf\bin\qpdf.exe")

# ---------------------------------------------------------------- Skills documents de Claude
# https://github.com/anthropics/skills (Apache 2.0) : docx, xlsx, pptx, pdf, rangées dans
# data\claude\skills (CLAUDE_CONFIG_DIR) : Claude Code les charge dans tous les projets.
$Skills = Join-Path $Data "claude\skills"
if (A-Installer (Join-Path $Skills "docx\SKILL.md")) {
  Etape "Skills de Claude (docx, xlsx, pptx, pdf, webapp-testing)"
  $zip = Join-Path $Tmp "skills.zip"
  Telecharger "https://github.com/anthropics/skills/archive/refs/heads/main.zip" $zip
  $ext = Join-Path $Tmp "skills"
  if (Test-Path $ext) { Remove-Item -Recurse -Force $ext }
  Extraire-Zip $zip $ext
  $src = Get-ChildItem -Directory $ext | Select-Object -First 1
  foreach ($nom in "docx", "xlsx", "pptx", "pdf", "webapp-testing") {
    $de = Join-Path $src.FullName "skills\$nom"
    if (-not (Test-Path (Join-Path $de "SKILL.md"))) { throw "Skill $nom introuvable dans anthropics/skills" }
    $vers = Join-Path $Skills $nom
    if (Test-Path $vers) { Remove-Item -Recurse -Force $vers }
    Copy-Item -Recurse $de $vers
  }
  Remove-Item -Recurse -Force $ext
}

# ---------------------------------------------------------------- Lanceurs
Etape "Lanceurs"
Copy-Item -Force (Join-Path $Lanceurs "*.cmd") $Racine
New-Item -ItemType Directory -Force -Path (Join-Path $Racine "bin") | Out-Null
Copy-Item -Force (Join-Path $Lanceurs "bin\*") (Join-Path $Racine "bin")
Copy-Item -Force (Join-Path $PSScriptRoot "README.md") (Join-Path $Racine "LISEZMOI.md")
Write-Host "  Demarrer.cmd, VSCode.cmd, Terminal-Claude.cmd, env.cmd et bin\ copiés dans $Racine"

# Charge dans cette session PowerShell les variables définies par env.cmd
Etape "Environnement portable"
$envCmd = Join-Path $Racine "env.cmd"
# Guillemets doublés : cmd /c retire la première et la dernière paire
cmd /c "`"`"$envCmd`" && set`"" | ForEach-Object {
  if ($_ -match '^([^=]+)=(.*)$') { [Environment]::SetEnvironmentVariable($Matches[1], $Matches[2], "Process") }
}
Write-Host "  CLAUDE_CONFIG_DIR = $env:CLAUDE_CONFIG_DIR"
Write-Host "  STRATA_BIN = $env:STRATA_BIN"

# ---------------------------------------------------------------- Claude Code (CLI)
Etape "Claude Code (CLI)"
$npm = Join-Path $Node "npm.cmd"
Executer $npm @("install", "-g", "@anthropic-ai/claude-code@latest")
$claude = Join-Path $Data "npm-global\claude.cmd"
Executer $claude @("--version")

# Bibliothèques JavaScript des skills : docx (Word), pptxgenjs (PowerPoint), sharp (images)
Etape "Bibliothèques npm (docx, pptxgenjs, sharp)"
Executer $npm @("install", "-g", "docx", "pptxgenjs", "sharp")

# ---------------------------------------------------------------- Playwright + Chromium
# Navigateurs dans apps\ms-playwright (PLAYWRIGHT_BROWSERS_PATH, défini par env.cmd).
# Chaque Playwright réclame sa propre révision de Chromium : celle du paquet Node,
# celle du serveur MCP et celle du paquet Python sont installées (souvent partagées).
Etape "Playwright (Node, MCP, Python) et Chromium"
Executer $npm @("install", "-g", "playwright", "@playwright/mcp")
$npmBin = Join-Path $Data "npm-global"
Executer (Join-Path $npmBin "playwright.cmd") @("install", "chromium")
Executer (Join-Path $npmBin "playwright-mcp.cmd") @("install-browser", "chromium")
Executer $Py @("-m", "playwright", "install", "chromium")

# Vérifie que la commande strata répond avec l'environnement portable
Etape "Strata (vérification)"
& (Join-Path $env:STRATA_BIN "strata.cmd") --help | Select-Object -First 5
if ($LASTEXITCODE -ne 0) { Write-Warning "strata --help a renvoyé le code $LASTEXITCODE : tester Terminal-Claude.cmd puis « strata launch »" }

# Déclare le serveur MCP de Strata dans Claude Code (portée utilisateur = data\claude).
# « cmd /c strata-mcp » : pas de chemin absolu, strata-mcp.cmd est trouvé via le PATH de env.cmd.
Etape "Strata (MCP dans Claude Code)"
# Retire d'abord une déclaration plus ancienne du même nom, puis déclare l'actuelle
cmd /c "`"`"$claude`" mcp remove --scope user strata >nul 2>nul`""
Executer $claude @("mcp", "add", "--scope", "user", "strata", "--", "cmd", "/c", "strata-mcp")

# Serveur MCP markitdown : convertit docx, pptx, xlsx, pdf en Markdown pour Claude.
# « python » est trouvé via le PATH de env.cmd (apps\python) : pas de chemin absolu.
Etape "markitdown (MCP dans Claude Code)"
cmd /c "`"`"$claude`" mcp remove --scope user markitdown >nul 2>nul`""
Executer $claude @("mcp", "add", "--scope", "user", "markitdown", "--", "python", "-m", "markitdown_mcp")

# Serveur MCP Playwright : Claude pilote Chromium (naviguer, cliquer, capturer l'écran).
# Profil du navigateur sur la clé (PLAYWRIGHT_MCP_USER_DATA_DIR, défini par env.cmd).
Etape "Playwright (MCP dans Claude Code)"
cmd /c "`"`"$claude`" mcp remove --scope user playwright >nul 2>nul`""
Executer $claude @("mcp", "add", "--scope", "user", "playwright", "--", "cmd", "/c", "playwright-mcp", "--browser", "chromium")

# Serveur MCP de recherche web (mcp-searxng) : searxng-mcp.cmd démarre SearXNG au besoin.
# Fonctionne quel que soit le modèle (compte Claude ou modèle local Strata).
Etape "SearXNG (MCP dans Claude Code)"
Executer $npm @("install", "-g", "mcp-searxng")
cmd /c "`"`"$claude`" mcp remove --scope user searxng >nul 2>nul`""
Executer $claude @("mcp", "add", "--scope", "user", "searxng", "--", "cmd", "/c", "searxng-mcp")

# ---------------------------------------------------------------- Extensions VS Code
Etape "Extensions VS Code"
$code = Join-Path $VsCode "bin\code.cmd"
# Office Viewer : aperçu docx, xlsx, pdf... ; Excel Viewer : tableaux xlsx et csv
foreach ($ext in "anthropic.claude-code", "esbenp.prettier-vscode", "cweijan.vscode-office", "GrapeCity.gc-excelviewer") {
  Executer $code @("--install-extension", $ext, "--force")
}

# Réglages VS Code portables (créés une seule fois, jamais écrasés)
$userDir = Join-Path $VsCode "data\user-data\User"
$settings = Join-Path $userDir "settings.json"
if (-not (Test-Path $settings)) {
  New-Item -ItemType Directory -Force -Path $userDir | Out-Null
  @'
{
  "update.mode": "manual",
  "extensions.autoUpdate": false,
  "telemetry.telemetryLevel": "off",
  "terminal.integrated.profiles.windows": {
    "Git Bash (portable)": {
      "path": "${env:PORTABLE_APPS}\\git\\bin\\bash.exe",
      "args": ["--login", "-i"]
    }
  },
  "terminal.integrated.defaultProfile.windows": "Git Bash (portable)"
}
'@ | Set-Content -Path $settings -Encoding UTF8
}

# ---------------------------------------------------------------- Dépôt (facultatif)
if ($AvecDepot) {
  Etape "Dépôt du site"
  $projets = Join-Path $Racine "projets"
  $depot = Join-Path $projets "aikido-kannagara"
  New-Item -ItemType Directory -Force -Path $projets | Out-Null
  $git = Join-Path $Git "cmd\git.exe"
  if (Test-Path (Join-Path $depot ".git")) { Executer $git @("-C", $depot, "pull", "--ff-only") }
  else { Executer $git @("clone", $DepotUrl, $depot) }
}

# ---------------------------------------------------------------- Clic droit (facultatif)
# Seul réglage écrit sur le PC (registre HKCU de l'utilisateur, sans droits admin).
if ($MenuContextuel) {
  Etape "Clic droit « Ouvrir avec VS Code (portable) »"
  Executer (Join-Path $Racine "MenuContextuel.cmd") @("ajouter")
}

Remove-Item -Recurse -Force $Tmp -ErrorAction SilentlyContinue

Etape "Terminé"
Write-Host "  Distribution prête dans $Racine"
Write-Host "  - Demarrer.cmd         : menu (VS Code, terminal, Claude, état des outils)"
Write-Host "  - VSCode.cmd           : VS Code portable avec Claude Code"
Write-Host "  - MenuContextuel.cmd   : clic droit « Ouvrir avec VS Code (portable) » (ajouter / retirer)"
Write-Host "  - Terminal-Claude.cmd  : invite de commandes (claude, git, node, python, strata, soffice...)"
Write-Host ""
Write-Host "  Première utilisation : lancer Terminal-Claude.cmd, taper « claude » et se connecter."
Write-Host "  Strata : « strata launch » pour choisir et lancer un modèle (voir LISEZMOI.md)"
Write-Host "  MCP    : dans Claude Code, /mcp doit montrer strata, markitdown, playwright et searxng connectés"
Write-Host "  Web    : SearXNG démarre tout seul à la première recherche (fenêtre réduite « SearXNG »)"
Write-Host "  Office : les skills docx, xlsx, pptx et pdf sont dans data\claude\skills"
