@echo off
rem Ouvre une invite de commandes avec l'environnement portable charge :
rem claude, node, npm, git, uv et strata y sont disponibles.
call "%~dp0env.cmd"
if exist "%PORTABLE_ROOT%\projets\aikido-kannagara" cd /d "%PORTABLE_ROOT%\projets\aikido-kannagara"
echo Environnement portable charge depuis %PORTABLE_ROOT%
echo Commandes : claude, node, npm, git, uv, strata
cmd /k
