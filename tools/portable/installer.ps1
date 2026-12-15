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
    data\...      réglages Claude, paquets npm, profils et modèles Strata, gitconfig
  puis installe Claude Code (npm), l'extension VS Code Claude Code, et déclare le
  serveur MCP de Strata dans Claude Code (lanceur bin\strata-mcp.cmd).

  Tout est relatif au dossier de destination : la clé peut changer de lettre.
  Relancer le script complète une installation existante ; -MettreAJour
  retélécharge les applications.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tools\portable\installer.ps1 -Destination E:\Tools\ClaudePortable -AvecDepot
#>
[CmdletBinding()]
param(
  [string]$Destination = "E:\Tools\ClaudePortable",
  [switch]$MettreAJour,
  [switch]$AvecDepot,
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

function Vider($dossier) {
  # Conserve data\ de VS Code (extensions et réglages) lors d'une mise à jour
  if (Test-Path $dossier) {
    Get-ChildItem -Force $dossier | Where-Object { $_.Name -ne "data" } | Remove-Item -Recurse -Force
  }
}

New-Item -ItemType Directory -Force -Path $Racine, $Apps, $Data, $Tmp | Out-Null
foreach ($d in "claude", "npm-global", "npm-cache", "strata\profiles", "strata\connections", "strata\home") {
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

# ---------------------------------------------------------------- Lanceurs
Etape "Lanceurs"
Copy-Item -Force (Join-Path $Lanceurs "*.cmd") $Racine
New-Item -ItemType Directory -Force -Path (Join-Path $Racine "bin") | Out-Null
Copy-Item -Force (Join-Path $Lanceurs "bin\*.cmd") (Join-Path $Racine "bin")
Copy-Item -Force (Join-Path $PSScriptRoot "README.md") (Join-Path $Racine "LISEZMOI.md")
Write-Host "  VSCode.cmd, Terminal-Claude.cmd, env.cmd copiés dans $Racine"

# Charge dans cette session PowerShell les variables définies par env.cmd
Etape "Environnement portable"
$envCmd = Join-Path $Racine "env.cmd"
# Guillemets doublés : cmd /c retire la première et la dernière paire
cmd /c "`"`"$envCmd`" && set`"" | ForEach-Object {
  if ($_ -match '^([^=]+)=(.*)$') { [Environment]::SetEnvironmentVariable($Matches[1], $Matches[2], "Process") }
}
Write-Host "  CLAUDE_CONFIG_DIR = $env:CLAUDE_CONFIG_DIR"
Write-Host "  STRATA_BIN = $env:STRATA_BIN"

function Executer($exe, [string[]]$arguments) {
  & $exe @arguments
  if ($LASTEXITCODE -ne 0) { throw "Échec : $exe $($arguments -join ' ')" }
}

# ---------------------------------------------------------------- Claude Code (CLI)
Etape "Claude Code (CLI)"
$npm = Join-Path $Node "npm.cmd"
Executer $npm @("install", "-g", "@anthropic-ai/claude-code@latest")
$claude = Join-Path $Data "npm-global\claude.cmd"
Executer $claude @("--version")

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

# ---------------------------------------------------------------- Extensions VS Code
Etape "Extensions VS Code"
$code = Join-Path $VsCode "bin\code.cmd"
foreach ($ext in "anthropic.claude-code", "esbenp.prettier-vscode") {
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

Remove-Item -Recurse -Force $Tmp -ErrorAction SilentlyContinue

Etape "Terminé"
Write-Host "  Distribution prête dans $Racine"
Write-Host "  - VSCode.cmd           : VS Code portable avec Claude Code"
Write-Host "  - Terminal-Claude.cmd  : invite de commandes (claude, git, node, strata)"
Write-Host ""
Write-Host "  Première utilisation : lancer Terminal-Claude.cmd, taper « claude » et se connecter."
Write-Host "  Strata : « strata launch » pour choisir et lancer un modèle (voir LISEZMOI.md)"
Write-Host "  MCP    : dans Claude Code, /mcp doit montrer « strata » connecté"
