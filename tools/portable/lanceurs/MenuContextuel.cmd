@echo off
rem Ajoute ou retire "Ouvrir avec VS Code (portable)" au clic droit de l'Explorateur
rem Windows, pour l'utilisateur courant de CE PC (registre HKCU, sans droits admin).
rem C'est le seul reglage de la distribution ecrit sur le PC : il est facultatif.
rem
rem   MenuContextuel.cmd ajouter     fichiers, dossiers et fond de dossier
rem   MenuContextuel.cmd retirer
rem   MenuContextuel.cmd actualiser  met a jour les chemins s'il est deja installe
rem                                  (appele par Demarrer.cmd : changement de lettre)
rem Windows 11 : l'entree est dans "Afficher plus d'options" (ou Maj + clic droit).
setlocal
call "%~dp0env.cmd" || exit /b 1
set "CLE=HKCU\Software\Classes"
set "NOM=VSCodePortable"
set "LIBELLE=Ouvrir avec VS Code (portable)"
set "ICONE=%PORTABLE_APPS%\vscode\Code.exe"
set "LANCEUR=%PORTABLE_ROOT%\VSCode.cmd"

if /i "%~1"=="ajouter" goto ajouter
if /i "%~1"=="retirer" goto retirer
if /i "%~1"=="actualiser" goto actualiser
echo Usage : MenuContextuel.cmd ajouter ^| retirer ^| actualiser
exit /b 2

:actualiser
reg query "%CLE%\Directory\shell\%NOM%" >nul 2>nul || exit /b 0
call :ecrire >nul
exit /b 0

:ajouter
call :ecrire || (echo Echec de l'ecriture dans le registre & exit /b 1)
echo Clic droit ajoute : "%LIBELLE%" -^> %LANCEUR%
echo Windows 11 : dans "Afficher plus d'options" (ou Maj + clic droit).
exit /b 0

:retirer
rem Pas de boucle for : "*" y serait pris pour un motif de fichiers
reg delete "%CLE%\*\shell\%NOM%" /f >nul 2>nul
reg delete "%CLE%\Directory\shell\%NOM%" /f >nul 2>nul
reg delete "%CLE%\Directory\Background\shell\%NOM%" /f >nul 2>nul
echo Clic droit retire.
exit /b 0

:ecrire
call :entree "*" element || exit /b 1
call :entree "Directory" element || exit /b 1
call :entree "Directory\Background" fond || exit /b 1
exit /b 0

:entree
rem Explorateur : %%1 = fichier ou dossier clique, %%V = dossier ouvert (clic sur le fond).
rem Fixe ici et non passe en argument : "call" reinterpreterait %%1.
set "ARG=%%1"
if "%~2"=="fond" set "ARG=%%V"
reg add "%CLE%\%~1\shell\%NOM%" /ve /d "%LIBELLE%" /f >nul || exit /b 1
reg add "%CLE%\%~1\shell\%NOM%" /v Icon /d "%ICONE%" /f >nul || exit /b 1
reg add "%CLE%\%~1\shell\%NOM%\command" /ve /d "\"%LANCEUR%\" \"%ARG%\"" /f >nul || exit /b 1
exit /b 0
