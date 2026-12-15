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

rem --- uv (Python gere) et Strata ---
set "UV_TOOL_DIR=%PORTABLE_DATA%\uv\tools"
set "UV_TOOL_BIN_DIR=%PORTABLE_DATA%\uv\bin"
set "UV_PYTHON_INSTALL_DIR=%PORTABLE_DATA%\uv\python"
set "UV_CACHE_DIR=%PORTABLE_DATA%\uv\cache"
set "UV_PYTHON_PREFERENCE=only-managed"
set "STRATA_CONFIG_PATH=%PORTABLE_DATA%\strata\servers.json"

set "PATH=%PORTABLE_APPS%\node;%NPM_CONFIG_PREFIX%;%PORTABLE_APPS%\git\cmd;%PORTABLE_APPS%\uv;%UV_TOOL_BIN_DIR%;%PORTABLE_APPS%\vscode\bin;%PATH%"
