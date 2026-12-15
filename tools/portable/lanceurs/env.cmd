@echo off
rem Environnement de la distribution portable (VS Code + Claude Code + Strata).
rem Tous les chemins partent du dossier de ce fichier : la cle USB peut changer
rem de lettre de lecteur sans rien casser. Appele par les autres lanceurs.

set "PORTABLE_ROOT=%~dp0"
if "%PORTABLE_ROOT:~-1%"=="\" set "PORTABLE_ROOT=%PORTABLE_ROOT:~0,-1%"
set "PORTABLE_APPS=%PORTABLE_ROOT%\apps"
set "PORTABLE_DATA=%PORTABLE_ROOT%\data"

rem --- Node.js et paquets npm globaux (Claude Code) ---
set "NPM_CONFIG_PREFIX=%PORTABLE_DATA%\npm-global"
set "NPM_CONFIG_CACHE=%PORTABLE_DATA%\npm-cache"

rem --- Claude Code : reglages, session et serveurs MCP sur la cle ---
set "CLAUDE_CONFIG_DIR=%PORTABLE_DATA%\claude"
set "CLAUDE_CODE_GIT_BASH_PATH=%PORTABLE_APPS%\git\bin\bash.exe"

rem --- Git : configuration globale sur la cle (nom, e-mail, etc.) ---
set "GIT_CONFIG_GLOBAL=%PORTABLE_DATA%\gitconfig"

rem --- Strata (https://github.com/Niko1221/Strata) : tout sur la cle ---
rem Le dossier de version est note dans version.txt par l'installateur : la jonction
rem terminal\current a un chemin absolu, cassee si la lettre de la cle change.
set "STRATA_BIN="
set "STRATA_VERSION="
if exist "%PORTABLE_APPS%\strata\terminal\version.txt" (
  set /p STRATA_VERSION=<"%PORTABLE_APPS%\strata\terminal\version.txt"
)
if defined STRATA_VERSION set "STRATA_BIN=%PORTABLE_APPS%\strata\terminal\%STRATA_VERSION%\bin"
rem STRATA_DATA_DIR : dossier de l'installateur ; run configs dans install\, modeles dans models\
rem STRATA_COMPONENTS_DIR : moteur telecharge au premier lancement (sinon %LOCALAPPDATA%)
rem STRATA_SETTINGS_FILE : reglages (sinon %APPDATA%) ; Strata n'adopte pas une install du PC
set "STRATA_DATA_DIR=%PORTABLE_APPS%\strata"
set "STRATA_COMPONENTS_DIR=%PORTABLE_APPS%\strata\components"
set "STRATA_SETTINGS_FILE=%PORTABLE_DATA%\strata\settings.json"
set "STRATA_PROFILE_DIR=%PORTABLE_DATA%\strata\profiles"
set "STRATA_CONNECTION_DIR=%PORTABLE_DATA%\strata\connections"
set "STRATA_HOME=%PORTABLE_DATA%\strata\home"

set "PATH=%PORTABLE_ROOT%\bin;%PORTABLE_APPS%\node;%NPM_CONFIG_PREFIX%;%PORTABLE_APPS%\git\cmd;%STRATA_BIN%;%PORTABLE_APPS%\vscode\bin;%PATH%"
