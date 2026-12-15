@echo off
rem Ouvre VS Code portable avec Claude Code (et strata dans le terminal).
rem Sans argument : ouvre le depot du site s'il est dans projets\aikido-kannagara.
call "%~dp0env.cmd"

set "CIBLE=%~1"
if "%CIBLE%"=="" if exist "%PORTABLE_ROOT%\projets\aikido-kannagara" set "CIBLE=%PORTABLE_ROOT%\projets\aikido-kannagara"

if "%CIBLE%"=="" (
  start "" "%PORTABLE_APPS%\vscode\Code.exe"
) else (
  start "" "%PORTABLE_APPS%\vscode\Code.exe" "%CIBLE%"
)
