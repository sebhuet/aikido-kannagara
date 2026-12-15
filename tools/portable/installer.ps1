<#
.SYNOPSIS
  Prépare une distribution portable VS Code + Claude Code + Strata (Klavis) sur
  une clé USB ou un dossier quelconque, sans rien installer sur le poste.

.DESCRIPTION
  Télécharge et assemble dans <Destination> :
    apps\vscode   VS Code en mode portable (dossier data\ à côté de Code.exe)
    apps\node     Node.js LTS (zip officiel)
    apps\git      Git for Windows portable (bash requis par Claude Code)
    apps\uv       uv d'Astral : Python géré + installation de Strata
    data\...      réglages Claude, paquets npm, outils uv, config Strata, gitconfig
  puis installe Claude Code (npm), l'extension VS Code Claude Code, Strata
  (strata-mcp) et déclare Strata comme serveur MCP de Claude Code.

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
foreach ($d in "claude", "npm-global", "npm-cache", "uv", "strata") {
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

# ---------------------------------------------------------------- uv
$Uv = Join-Path $Apps "uv"
if (A-Installer (Join-Path $Uv "uv.exe")) {
  Etape "uv (Python géré)"
  $zip = Join-Path $Tmp "uv.zip"
  Telecharger "https://github.com/astral-sh/uv/releases/latest/download/uv-x86_64-pc-windows-msvc.zip" $zip
  Vider $Uv
  Extraire-Zip $zip $Uv
}

# ---------------------------------------------------------------- Lanceurs
Etape "Lanceurs"
Copy-Item -Force (Join-Path $Lanceurs "*.cmd") $Racine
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
Write-Host "  STRATA_CONFIG_PATH = $env:STRATA_CONFIG_PATH"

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

# ---------------------------------------------------------------- Strata
Etape "Strata (Klavis, strata-mcp)"
$uvExe = Join-Path $Uv "uv.exe"
if ($MettreAJour) { Executer $uvExe @("tool", "install", "--force", "--python", "3.12", "strata-mcp") }
else { Executer $uvExe @("tool", "install", "--python", "3.12", "strata-mcp") }
$strataConfig = $env:STRATA_CONFIG_PATH
if (-not (Test-Path $strataConfig)) {
  # Configuration vide : les serveurs s'ajoutent ensuite avec « strata add »
  Set-Content -Path $strataConfig -Value '{ "mcp": { "servers": {} } }' -Encoding ASCII
}

# Déclare Strata dans Claude Code (portée utilisateur = data\claude sur la clé).
# Commande « strata » sans chemin absolu : elle est trouvée via le PATH de env.cmd,
# donc le changement de lettre de lecteur ne casse rien.
cmd /c "`"`"$claude`" mcp get strata >nul 2>nul`""
if ($LASTEXITCODE -ne 0) {
  Executer $claude @("mcp", "add", "--scope", "user", "strata", "--", "strata")
}
else { Write-Host "  Strata est déjà déclaré dans Claude Code" }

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
Write-Host "  - VSCode.cmd           : VS Code portable avec Claude Code et Strata"
Write-Host "  - Terminal-Claude.cmd  : invite de commandes (claude, git, node, uv, strata)"
Write-Host ""
Write-Host "  Première utilisation : lancer Terminal-Claude.cmd, taper « claude » et se connecter."
Write-Host "  Ajouter des serveurs à Strata : strata add --type http <nom> <url>   (voir LISEZMOI.md)"
