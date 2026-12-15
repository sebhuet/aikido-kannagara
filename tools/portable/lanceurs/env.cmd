@echo off
rem Environnement de la distribution portable (VS Code, Claude Code, Strata, outils Office).
rem Tous les chemins partent du dossier de ce fichier : la cle USB peut changer
rem de lettre de lecteur sans rien casser. Appele par les autres lanceurs.

rem Racine = dossier de ce fichier, en chemin complet (%~dp0 est deja resolu,
rem meme si le lanceur est appele depuis un autre dossier ou par un raccourci).
set "PORTABLE_ROOT=%~dp0"
if "%PORTABLE_ROOT:~-1%"=="\" set "PORTABLE_ROOT=%PORTABLE_ROOT:~0,-1%"
set "PORTABLE_APPS=%PORTABLE_ROOT%\apps"
set "PORTABLE_DATA=%PORTABLE_ROOT%\data"
if not exist "%PORTABLE_APPS%\" (
  echo [env.cmd] apps\ introuvable dans %PORTABLE_ROOT% : relancer installer.ps1 1>&2
  exit /b 1
)

rem --- Node.js et paquets npm globaux (Claude Code) ---
set "NPM_CONFIG_PREFIX=%PORTABLE_DATA%\npm-global"
set "NPM_CONFIG_CACHE=%PORTABLE_DATA%\npm-cache"

rem --- Claude Code : reglages, session et serveurs MCP sur la cle ---
set "CLAUDE_CONFIG_DIR=%PORTABLE_DATA%\claude"
set "CLAUDE_CODE_GIT_BASH_PATH=%PORTABLE_APPS%\git\bin\bash.exe"

rem --- Git : configuration globale sur la cle (nom, e-mail, etc.) ---
set "GIT_CONFIG_GLOBAL=%PORTABLE_DATA%\gitconfig"
rem Depots sur une cle (exFAT, autre proprietaire) : Git refuse sinon de les ouvrir
rem ("dubious ownership"). Reglage passe par l'environnement, sans fichier.
set "GIT_CONFIG_COUNT=1"
set "GIT_CONFIG_KEY_0=safe.directory"
set "GIT_CONFIG_VALUE_0=*"

rem --- Python portable (bibliotheques Office et PDF) ---
rem Toujours "python -m module" : les .exe de Scripts\ gardent un chemin absolu.
set "PYTHONNOUSERSITE=1"
set "PYTHONUTF8=1"
rem require() des paquets npm globaux (docx, pptxgenjs, sharp) depuis n'importe quel dossier
set "NODE_PATH=%NPM_CONFIG_PREFIX%\node_modules"

rem --- Playwright : navigateurs (Chromium) et profil du serveur MCP sur la cle ---
set "PLAYWRIGHT_BROWSERS_PATH=%PORTABLE_APPS%\ms-playwright"
set "PLAYWRIGHT_MCP_USER_DATA_DIR=%PORTABLE_DATA%\playwright\profil"

rem --- SearXNG : recherche web locale (serveur MCP searxng) ---
set "SEARXNG_URL=http://127.0.0.1:8888"
set "SEARXNG_SETTINGS_PATH=%PORTABLE_DATA%\searxng\settings.yml"

rem --- LibreOffice : profil sur la cle (variable de bootstrap lue par soffice) ---
set "LO_PROFIL=%PORTABLE_DATA%\libreoffice"
set "LO_PROFIL=%LO_PROFIL:\=/%"
rem (un chemin avec espaces n'est pas encode en %%20 : eviter les espaces dans la racine)
set "UserInstallation=file:///%LO_PROFIL%"
set "LO_PROFIL="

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

rem Ordre : python avant LibreOffice (program\ contient aussi un python.exe)
set "PATH=%PORTABLE_ROOT%\bin;%PORTABLE_APPS%\python;%PORTABLE_APPS%\node;%NPM_CONFIG_PREFIX%;%PORTABLE_APPS%\git\cmd;%STRATA_BIN%;%PORTABLE_APPS%\vscode\bin;%PORTABLE_APPS%\uv;%PORTABLE_APPS%\pandoc;%PORTABLE_APPS%\qpdf\bin;%PORTABLE_APPS%\poppler\Library\bin;%PORTABLE_APPS%\libreoffice\program;%PATH%"
exit /b 0
