@echo off
rem Serveur MCP de recherche web (mcp-searxng) pour Claude Code. Demarre SearXNG
rem dans une fenetre reduite s'il ne repond pas encore. Declare par l'installateur :
rem   claude mcp add --scope user searxng -- cmd /c searxng-mcp
rem Rien ne doit s'afficher sur la sortie standard : c'est le canal du protocole.
setlocal
call "%~dp0..\env.cmd" || exit /b 1
curl.exe -s -o nul --max-time 2 "%SEARXNG_URL%/healthz" 2>nul && goto pret
start "SearXNG" /min "%~dp0searxng.cmd"
rem Attente (jusqu'a 30 s) ; ping sert de pause, "timeout" refuse une entree redirigee
for /l %%i in (1,1,30) do (
  curl.exe -s -o nul --max-time 2 "%SEARXNG_URL%/healthz" 2>nul && goto pret
  ping -n 2 127.0.0.1 >nul
)
echo searxng-mcp : SearXNG ne repond pas sur %SEARXNG_URL% 1>&2
:pret
mcp-searxng
