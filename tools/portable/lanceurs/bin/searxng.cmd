@echo off
rem SearXNG local (metamoteur de recherche) sur http://127.0.0.1:8888
rem Lance a la demande par searxng-mcp.cmd, ou a la main (Demarrer.cmd recherche).
setlocal
call "%~dp0..\env.cmd" || exit /b 1
if not exist "%PORTABLE_APPS%\searxng\src\searx\webapp.py" (
  echo SearXNG n'est pas installe : relancer installer.ps1 1>&2
  exit /b 2
)
rem shim\ : rustine pwd.py (module Unix importe par SearXNG) ; lib\ : ses dependances,
rem separees de apps\python pour ne pas entrer en conflit avec les bibliotheques Office.
set "PYTHONPATH=%PORTABLE_APPS%\searxng\shim;%PORTABLE_APPS%\searxng\src;%PORTABLE_APPS%\searxng\lib"
rem Cache des favicons (tempfile) sur la cle
set "TEMP=%PORTABLE_DATA%\searxng\tmp"
set "TMP=%PORTABLE_DATA%\searxng\tmp"
if not exist "%TEMP%\" mkdir "%TEMP%"
title SearXNG - %SEARXNG_URL%
python -m searx.webapp
