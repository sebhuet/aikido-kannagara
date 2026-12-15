# Distribution portable : VS Code + Claude Code + Strata + outils Office

Une installation complète, sans droits administrateur et sans rien écrire sur le
poste, à poser sur une clé USB ou dans un dossier (par exemple `E:\Tools`).
Elle sert à travailler sur le site depuis n'importe quel PC Windows.

| Composant | Rôle | Source |
| --- | --- | --- |
| VS Code (mode portable) | Éditeur ; extensions Claude Code, Prettier, Office Viewer, Excel Viewer | update.code.visualstudio.com |
| Node.js LTS | Claude Code, scripts `build-*.js` | nodejs.org |
| Git for Windows portable | Git, et le bash dont Claude Code a besoin sous Windows | github.com/git-for-windows |
| Claude Code | CLI `claude` (paquet npm `@anthropic-ai/claude-code`) | npmjs.com |
| Strata (terminal) | Fait tourner des modèles d'IA ouverts sur la carte graphique du PC, avec une API compatible OpenAI et Anthropic | github.com/Niko1221/Strata |
| Python 3.12 | python-docx, openpyxl, python-pptx, pandas, markitdown, pypdf, pdfplumber, reportlab, Pillow | python-build-standalone via uv |
| LibreOffice | Conversion en PDF, recalcul des formules Excel, ouverture des .doc/.xls/.ppt | documentfoundation.org (MSI) |
| Poppler, qpdf | `pdftoppm` (pages en images), `pdftotext`, fusion et découpe de PDF | github.com |
| Pandoc | Markdown ⇄ docx, suivi des modifications | github.com/jgm/pandoc |
| Skills de Claude | docx, xlsx, pptx, pdf : savoir-faire de Claude sur ces formats | github.com/anthropics/skills (Apache 2.0) |
| docx, pptxgenjs, sharp | Bibliothèques JavaScript utilisées par les skills | npmjs.com |
| SearXNG + mcp-searxng | Recherche web locale (métamoteur), utilisable aussi avec le modèle local de Strata | github.com/searxng/searxng |
| Playwright + Chromium | Piloter un navigateur : tests du site, captures, html2pptx ; Node, Python et serveur MCP | playwright.dev |

## Préparer la clé

Depuis le dépôt, dans PowerShell (Windows 10 ou 11, 64 bits) :

```powershell
powershell -ExecutionPolicy Bypass -File tools\portable\installer.ps1 -Destination E:\Tools\ClaudePortable -AvecDepot
```

- `-Destination` : dossier cible (par défaut `E:\Tools\ClaudePortable`).
- `-AvecDepot` : clone aussi le dépôt du site dans `projets\aikido-kannagara`.
- `-MenuContextuel` : ajoute « Ouvrir avec VS Code (portable) » au clic droit de
  l'Explorateur sur ce PC (voir plus bas).
- `-MettreAJour` : retélécharge toutes les applications et les skills, et met à
  jour Claude Code et les bibliothèques. Les extensions, réglages et connexions
  sont conservés.

Prévoir environ 4 Go (dont 1,5 Go pour LibreOffice et 1 Go pour Chromium) et une connexion internet, plus la place des modèles
Strata (plusieurs dizaines de Go chacun) si on les garde sur la clé. Relancer le script sans option
complète une installation interrompue.

## Contenu de la clé

```
ClaudePortable\
├── Demarrer.cmd          # lanceur principal : menu ou action (code, terminal, claude, etat)
├── VSCode.cmd            # raccourci : Demarrer.cmd code
├── MenuContextuel.cmd    # clic droit « Ouvrir avec VS Code (portable) » : ajouter, retirer
├── Terminal-Claude.cmd   # raccourci : Demarrer.cmd terminal
├── env.cmd               # variables d'environnement, appelé par tous les lanceurs
├── bin\                  # strata-mcp.cmd, markitdown(.cmd) : en tête du PATH
├── LISEZMOI.md
├── apps\
│   ├── vscode\           # Code.exe + data\ (extensions, réglages VS Code)
│   ├── node\
│   ├── git\
│   ├── python\           # Python 3.12 + bibliothèques Office (paquets-office.txt)
│   ├── libreoffice\      # program\soffice.exe
│   ├── poppler\, pandoc\, qpdf\, uv\
│   ├── ms-playwright\    # Chromium (PLAYWRIGHT_BROWSERS_PATH)
│   ├── searxng\          # src\ (sources), lib\ (dépendances), shim\pwd.py
│   └── strata\           # terminal\<version>\ (strata.cmd, Python privé), components\,
│                         # install\ (configs), models\, mcp\strata_mcp.py
├── data\
│   ├── claude\           # CLAUDE_CONFIG_DIR : connexion, réglages, serveurs MCP, skills\
│   ├── libreoffice\      # profil LibreOffice (UserInstallation)
│   ├── playwright\profil\  # profil du navigateur du serveur MCP Playwright
│   ├── searxng\          # settings.yml (clé secrète propre à la clé), tmp\
│   ├── derniere-racine.txt  # racine du dernier lancement
│   ├── npm-global\       # claude.cmd
│   ├── strata\           # settings.json, run-defaults.json, profiles\, connections\, home\, models\
│   └── gitconfig         # configuration Git « globale », propre à la clé
└── projets\aikido-kannagara\   # avec -AvecDepot
```

## Le lanceur `Demarrer.cmd`

`Demarrer.cmd` repère le dossier d'où il est lancé (`%~dp0`, chemin complet même
via un raccourci ou depuis un autre dossier) et appelle `env.cmd`, qui en déduit
tous les chemins. Tout ce qu'il ouvre hérite de ces variables : VS Code et son
terminal, Claude Code et le Git Bash qu'il utilise, les serveurs MCP, Strata,
Python, LibreOffice.

```
Demarrer.cmd                  menu
Demarrer.cmd code [dossier]   VS Code (par défaut le dépôt du site)
Demarrer.cmd terminal         invite de commandes préparée
Demarrer.cmd claude           Claude Code dans une invite de commandes
Demarrer.cmd etat             chemins détectés et outils trouvés ou manquants
Demarrer.cmd recherche        démarre SearXNG (recherche web locale)
Demarrer.cmd clic-droit       active ou retire le clic droit « Ouvrir avec VS Code »
```

Aucune configuration ne contient de chemin absolu : la clé peut changer de lettre
d'un PC à l'autre. Les serveurs MCP sont déclarés par nom (`cmd /c strata-mcp`,
`python -m markitdown_mcp`), trouvés via le PATH. Le lanceur signale un
changement de lettre depuis le dernier lancement et une racine contenant des
espaces, que LibreOffice supporte mal.

`env.cmd` autorise aussi Git à ouvrir les dépôts de la clé (`safe.directory`),
sinon refusés sur une clé exFAT (« dubious ownership »).

## Clic droit « Ouvrir avec VS Code (portable) »

Dans l'Explorateur, sur un fichier, un dossier ou le fond d'un dossier ouvert.
Sous Windows 11, l'entrée est dans « Afficher plus d'options » (ou Maj + clic droit).

```
MenuContextuel.cmd ajouter     (ou Demarrer.cmd, choix 6, ou installer.ps1 -MenuContextuel)
MenuContextuel.cmd retirer
```

- C'est le seul réglage de la distribution écrit sur le PC : dans le registre de
  l'utilisateur (`HKCU\Software\Classes\*`, `Directory` et `Directory\Background`,
  clé `VSCodePortable`), sans droits administrateur. Il est donc à activer sur
  chaque PC, et à retirer avant de rendre un PC prêté.
- L'entrée lance `VSCode.cmd` : VS Code s'ouvre avec tout l'environnement portable
  (Claude, Git, Python, Strata...).
- Le registre contient forcément le chemin de la clé (par exemple `E:\...`). À chaque
  lancement, `Demarrer.cmd` le remet à jour s'il est activé sur ce PC : après un
  changement de lettre, il suffit d'ouvrir `Demarrer.cmd` une fois.
- Une petite fenêtre noire apparaît un instant au clic : c'est `VSCode.cmd` qui
  prépare l'environnement.

## Première utilisation

1. Lancer `Demarrer.cmd`, choix 4 (état) : tout doit être `[ok]`. Puis choix 2 (terminal).
2. Configurer Git une fois pour la clé :
   ```
   git config --global user.name "Prénom Nom"
   git config --global user.email "adresse@exemple.fr"
   ```
3. Taper `claude` et se connecter (compte Claude ou clé API). La connexion est
   enregistrée dans `data\claude`, donc sur la clé.
4. Lancer `VSCode.cmd` : l'extension Claude Code est dans la barre latérale.

Toujours passer par `Demarrer.cmd` (ou ses raccourcis) : lancé directement,
`Code.exe` reste portable mais ne voit ni `claude`, ni Git, ni Strata, ni Python.

## Documents Office (docx, xlsx, pptx, pdf)

Dans Claude Code (terminal ou extension VS Code), il suffit de demander, par exemple :
« résume ce compte rendu.docx », « fais un tableau xlsx des inscrits avec les
totaux par cours », « transforme ce texte en présentation de 8 diapos », « fusionne
ces PDF ».

- **Skills** `docx`, `xlsx`, `pptx`, `pdf` (dans `data\claude\skills`) : Claude les
  charge tout seul quand la demande porte sur ces formats. Elles décrivent la bonne
  méthode (suivi des modifications Word, formules Excel recalculées, mise en page
  des diapos, vérification visuelle) et s'appuient sur les outils ci-dessous.
- **Serveur MCP markitdown** : lit un docx, pptx, xlsx ou pdf et le rend en Markdown.
  Aussi en ligne de commande : `markitdown fichier.docx`.
- **Python** : `python -m pip list` pour voir les bibliothèques. Toujours `python -m
  module` plutôt que les `.exe` de `apps\python\Scripts` (chemin absolu figé).
- **LibreOffice** : `soffice --headless --convert-to pdf fichier.pptx` ; profil
  sur la clé (`data\libreoffice`).
- **Poppler** : `pdftoppm -png -r 80 fichier.pdf apercu` pour voir les pages en image.
- **Pandoc** : `pandoc notes.md -o notes.docx --reference-doc=modele.docx`.
- **VS Code** : Office Viewer affiche docx, xlsx et pdf ; Excel Viewer les tableaux
  xlsx et csv, sans quitter l'éditeur.

Ajouter une bibliothèque Python : `python -m pip install --break-system-packages <nom>`.

## Playwright et Chromium

Chromium est installé dans `apps\ms-playwright` (`PLAYWRIGHT_BROWSERS_PATH`) ; rien
n'est écrit dans `%LOCALAPPDATA%\ms-playwright`.

- **Serveur MCP `playwright`** : Claude ouvre des pages, clique, remplit, lit la
  console et prend des captures. Par exemple : « ouvre htdocs/index.html et vérifie
  le menu en largeur mobile ». Son profil de navigateur (cookies, connexions) est
  dans `data\playwright\profil`.
- **Skill `webapp-testing`** : Claude écrit des scripts Playwright en Python pour
  tester une page locale.
- **Scripts** : `playwright` (Node, paquet global, `require("playwright")` grâce à
  `NODE_PATH`) et `python -m playwright` (Python).

Chacun des trois réclame sa propre révision de Chromium : l'installateur les
installe toutes, souvent la même.

## Recherche web : SearXNG

[SearXNG](https://github.com/searxng/searxng) interroge plusieurs moteurs (Google,
Bing, DuckDuckGo, Wikipédia, etc.) depuis le PC, sans compte ni clé d'API. Le
serveur MCP `searxng` ([mcp-searxng](https://www.npmjs.com/package/mcp-searxng))
le met à disposition de Claude Code : outils `searxng_web_search` (recherche) et
`web_url_read` (lecture d'une page).

- **Avec le modèle local de Strata**, c'est le seul moyen de chercher sur le web :
  la recherche intégrée de Claude passe par les serveurs d'Anthropic, et Strata
  écarte cet outil. Avec le compte Claude, les deux coexistent.
- **Démarrage automatique** : à la première recherche, `bin\searxng-mcp.cmd` lance
  SearXNG dans une fenêtre réduite « SearXNG ». La fermer arrête SearXNG. Pour le
  lancer à la main : `Demarrer.cmd recherche`, puis http://127.0.0.1:8888 dans un
  navigateur.
- **Réglages** : `data\searxng\settings.yml` (`SEARXNG_SETTINGS_PATH`). SearXNG
  n'écoute que sur ce PC (127.0.0.1:8888), avec le format JSON activé pour le serveur
  MCP. Les autres réglages sont ceux de SearXNG par défaut.
- **Windows** : SearXNG n'est prévu que pour Linux. Un seul obstacle a été trouvé :
  le module Unix `pwd`, importé mais inutilisé sans Valkey, que la rustine
  `apps\searxng\shim\pwd.py` remplace. Testé sous Linux avec les mêmes réglages :
  SearXNG répond et le serveur MCP fait ses recherches. Pas encore testé sous Windows.
- Les moteurs peuvent limiter les recherches trop rapprochées (CAPTCHA, « too many
  requests ») : SearXNG passe alors aux autres moteurs.

## Strata

[Strata](https://github.com/Niko1221/Strata) fait tourner des modèles d'IA
ouverts (Qwen, Hy, etc.) sur la carte graphique du PC (NVIDIA, AMD, Intel Arc,
Apple). Il sert une API compatible OpenAI et Anthropic, par défaut sur
`http://127.0.0.1:8080`.

L'installateur lance l'installation officielle de Strata (`install.ps1` de la
dernière version), avec deux réglages :

- `STRATA_DATA_DIR` : le terminal Strata est installé dans `apps\strata` sur la clé ;
- `STRATA_NO_PATH=1` : le PATH de l'utilisateur et le registre ne sont pas modifiés.

`env.cmd` place ensuite sur la clé tout ce que Strata écrirait dans le profil
Windows : le moteur (`STRATA_COMPONENTS_DIR`), les réglages (`STRATA_SETTINGS_FILE`),
les profils et `run-defaults.json` (`STRATA_PROFILE_DIR`), les connexions
(`STRATA_CONNECTION_DIR`) et `STRATA_HOME`. Les modèles vont dans `apps\strata\models`.
Avec `STRATA_SETTINGS_FILE`, Strata ignore une éventuelle installation faite
sur le PC et n'utilise que celle de la clé.

Lancer un modèle, depuis `Terminal-Claude.cmd` :

```
strata launch
strata launch --status
strata launch --stop
```

### Serveur MCP de Strata

Le serveur MCP permet à Claude d'installer un modèle, de lancer et d'arrêter
Strata, de lire ses journaux et de mesurer ses performances : outils
`strata_status`, `strata_models`, `strata_scan`, `strata_install`, `strata_start`,
`strata_stop`, `strata_logs`, `strata_benchmark`, `strata_connect_info`,
`strata_remove` et `strata_reset_model`.

- `strata_mcp.py` ne fait pas partie du paquet terminal : l'installateur le prend
  dans les sources de la même version (tag de la dernière release) et le range
  dans `apps\strata\mcp\`.
- Il tourne avec le Python privé du paquet Strata, en mode Control
  (`STRATA_CONTROL_INSTALL=1`) : pas de `.venv`, pas de `pip`.
- Il est déclaré dans Claude Code (portée utilisateur, donc sur la clé) par
  `claude mcp add --scope user strata -- cmd /c strata-mcp`. Sans chemin absolu,
  la déclaration reste valable quand la lettre de la clé change.
- Son état et ses journaux vont dans `apps\strata\install\.strata-mcp\`.

Vérifier dans Claude Code avec `/mcp` (« strata » doit être connecté), puis
demander par exemple « quel est l'état de Strata ? ». `strata_install` demande
une confirmation avant de télécharger un modèle : il pèse 66 Go ou plus.

### Brancher Claude Code sur Strata (facultatif)

```
strata connect claude-code
```

Cette commande affiche les réglages à utiliser : adresse, clé, modèle et taille de
contexte. D'après la documentation de Strata, Claude Code a besoin de
`CLAUDE_CODE_MAX_CONTEXT_TOKENS`. Il vaut mieux recopier ces réglages à la main
dans `data\claude\settings.json`, rubrique `"env"`, plutôt qu'utiliser `--write` :
rien n'indique que `--write` respecte `CLAUDE_CONFIG_DIR`. Il pourrait donc écrire
dans le profil Windows et non sur la clé. Sans ces réglages, Claude Code continue
d'utiliser le compte Claude.

## Limites connues

- Windows 64 bits uniquement (les lanceurs sont des `.cmd`).
- VS Code n'est pas mis à jour automatiquement (`update.mode: manual`) : relancer
  l'installateur avec `-MettreAJour`.
- Strata a besoin d'une carte graphique prise en charge et d'un pilote récent
  (NVIDIA 580 ou plus pour CUDA 13).
- Le serveur MCP a été testé ici sous Linux avec les fichiers du paquet Windows :
  il démarre, liste ses 11 outils et répond à `strata_status`. Il n'a pas été
  testé sous Windows.
- Les skills de `anthropics/skills` évoluent : `-MettreAJour` reprend la dernière
  version de la branche `main`.
- Les noms d'archives de Poppler, Pandoc et qpdf sur GitHub sont cherchés par motif
  (`Release-*.zip`, `*windows-x86_64.zip`, `*msvc64.zip`) : si un projet change ses
  noms, l'installateur s'arrête avec un message clair.
- LibreOffice est extrait par `msiexec /a` (installation « administrative ») :
  rien n'est inscrit dans le registre ni dans le menu Démarrer.
- Le déploiement (`deploy.sh`) attend une clé SSH : elle n'est pas sur la clé USB,
  et ne doit pas y être sans phrase de passe.
