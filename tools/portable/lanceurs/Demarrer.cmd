@echo off
rem Lanceur principal, a la racine de la distribution portable.
rem Il repere le dossier d'ou il est lance (%~dp0), charge env.cmd et transmet ces
rem chemins a tout ce qu'il ouvre : VS Code, terminal, Claude Code, Strata, Office.
rem
rem   Demarrer.cmd                   menu
rem   Demarrer.cmd code [dossier]    VS Code (par defaut : projets\aikido-kannagara)
rem   Demarrer.cmd terminal          invite de commandes preparee
rem   Demarrer.cmd claude            Claude Code dans une invite de commandes
rem   Demarrer.cmd etat              chemins detectes et versions des outils
rem   Demarrer.cmd recherche         SearXNG (recherche web locale) dans une fenetre
rem   Demarrer.cmd clic-droit        active ou retire "Ouvrir avec VS Code" (clic droit)
setlocal
call "%~dp0env.cmd" || (pause & exit /b 1)

set "PROJET=%PORTABLE_ROOT%\projets\aikido-kannagara"
if not exist "%PROJET%\" set "PROJET=%PORTABLE_ROOT%"

rem Avertissement : le profil LibreOffice (URL file:///) supporte mal les espaces
if not "%PORTABLE_ROOT%"=="%PORTABLE_ROOT: =%" echo [!] La racine contient des espaces : LibreOffice peut echouer. Prefere par exemple E:\Tools\ClaudePortable
call :derniere_racine
rem Clic droit "Ouvrir avec VS Code (portable)" : chemins remis a jour s'il est active
rem sur ce PC (la lettre de la cle a pu changer). Rien n'est ecrit s'il ne l'est pas.
call "%PORTABLE_ROOT%\MenuContextuel.cmd" actualiser

set "ACTION=%~1"
if /i "%ACTION%"=="code" goto code
if /i "%ACTION%"=="terminal" goto terminal
if /i "%ACTION%"=="claude" goto claude
if /i "%ACTION%"=="etat" goto etat
if /i "%ACTION%"=="recherche" goto recherche
if /i "%ACTION%"=="clic-droit" goto clic_droit
if not "%ACTION%"=="" (echo Action inconnue : %ACTION% & exit /b 2)

:menu
echo.
echo  Distribution portable  -  %PORTABLE_ROOT%
echo  -----------------------------------------------
echo   1  VS Code (Claude Code, Office Viewer)
echo   2  Terminal (claude, git, node, python, strata, soffice, pandoc)
echo   3  Claude Code dans le terminal
echo   4  Etat : chemins et versions
echo   5  SearXNG : recherche web locale (%SEARXNG_URL%)
echo   6  Clic droit "Ouvrir avec VS Code" : activer ou retirer sur ce PC
echo   Q  Quitter
choice /c 123456Q /n /m " Choix : "
if errorlevel 7 exit /b 0
if errorlevel 6 (call :clic_droit & pause & goto menu)
if errorlevel 5 goto recherche
if errorlevel 4 (call :afficher_etat & pause & goto menu)
if errorlevel 3 goto claude
if errorlevel 2 goto terminal
goto code

:code
set "CIBLE=%~2"
if "%CIBLE%"=="" set "CIBLE=%PROJET%"
start "" "%PORTABLE_APPS%\vscode\Code.exe" "%CIBLE%"
exit /b 0

:terminal
start "Terminal portable" /d "%PROJET%" cmd /k "echo Environnement portable : %PORTABLE_ROOT% & echo Commandes : claude, git, node, npm, python, strata, soffice, pandoc, pdftoppm, qpdf"
exit /b 0

:claude
start "Claude Code" /d "%PROJET%" cmd /k claude
exit /b 0

:recherche
start "SearXNG" /min "%PORTABLE_ROOT%\bin\searxng.cmd"
echo SearXNG demarre : %SEARXNG_URL% (fenetre reduite "SearXNG", a fermer pour l'arreter)
exit /b 0

:clic_droit
reg query "HKCU\Software\Classes\Directory\shell\VSCodePortable" >nul 2>nul
if errorlevel 1 (call "%PORTABLE_ROOT%\MenuContextuel.cmd" ajouter) else (call "%PORTABLE_ROOT%\MenuContextuel.cmd" retirer)
exit /b 0

:etat
call :afficher_etat
exit /b 0

:afficher_etat
echo.
echo Racine            %PORTABLE_ROOT%
echo CLAUDE_CONFIG_DIR %CLAUDE_CONFIG_DIR%
echo Strata            %STRATA_BIN%
echo Profil LibreOffice %UserInstallation%
echo.
for %%C in (node git python claude strata pandoc qpdf pdftoppm soffice playwright playwright-mcp mcp-searxng) do (
  where %%C >nul 2>nul && (echo   [ok] %%C) || (echo   [--] %%C introuvable)
)
echo.
python -c "import docx, openpyxl, pptx, markitdown; print('  [ok] bibliotheques Python Office')" 2>nul || echo   [--] bibliotheques Python Office
for /d %%D in ("%PLAYWRIGHT_BROWSERS_PATH%\chromium-*") do echo   [ok] Playwright : %%~nxD
if not exist "%PLAYWRIGHT_BROWSERS_PATH%\" echo   [--] Chromium pour Playwright
reg query "HKCU\Software\Classes\Directory\shell\VSCodePortable" >nul 2>nul && (echo   [ok] Clic droit VS Code active sur ce PC) || (echo   [..] Clic droit VS Code non active : Demarrer.cmd clic-droit)
if exist "%PORTABLE_APPS%\searxng\src\searx\webapp.py" (echo   [ok] SearXNG installe) else (echo   [--] SearXNG)
curl.exe -s -o nul --max-time 2 "%SEARXNG_URL%/healthz" 2>nul && (echo   [ok] SearXNG repond sur %SEARXNG_URL%) || (echo   [..] SearXNG arrete : il demarre a la premiere recherche)
exit /b 0

:derniere_racine
rem Note la racine du dernier lancement : un changement de lettre est signale (tout
rem reste relatif, rien a corriger), utile pour comprendre un probleme eventuel.
set "FICHIER=%PORTABLE_DATA%\derniere-racine.txt"
set "AVANT="
if exist "%FICHIER%" set /p AVANT=<"%FICHIER%"
if defined AVANT if /i not "%AVANT%"=="%PORTABLE_ROOT%" echo [i] Cle deplacee : %AVANT% -^> %PORTABLE_ROOT% (chemins recalcules)
if exist "%PORTABLE_DATA%\" (>"%FICHIER%" echo %PORTABLE_ROOT%)
exit /b 0
