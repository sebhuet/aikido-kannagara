@echo off
rem Serveur MCP de Strata (stdio) pour Claude Code : installer, lancer, arreter et
rem surveiller Strata depuis Claude. Declare par l'installateur avec :
rem   claude mcp add --scope user strata -- cmd /c strata-mcp
rem Rien ne doit s'afficher ici sur la sortie standard : c'est le canal du protocole.
setlocal
call "%~dp0..\env.cmd"
if not defined STRATA_BIN (
  echo strata-mcp : Strata n'est pas installe, relancer installer.ps1 1>&2
  exit /b 2
)
for %%I in ("%STRATA_BIN%\..") do set "STRATA_SRC=%%~fI"
set "PYTHONUTF8=1"
rem Mode Control : le Python prive du paquet Strata, sans .venv ni pip
set "STRATA_CONTROL_INSTALL=1"
"%STRATA_SRC%\python\python.exe" "%PORTABLE_APPS%\strata\mcp\strata_mcp.py" --root "%PORTABLE_APPS%\strata\install" --src "%STRATA_SRC%"
exit /b %ERRORLEVEL%
