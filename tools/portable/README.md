# Distribution portable : VS Code + Claude Code + Strata

Une installation complète, sans droits administrateur et sans rien écrire sur le
poste, à poser sur une clé USB ou dans un dossier (par exemple `E:\Tools`).
Elle sert à travailler sur le site depuis n'importe quel PC Windows.

| Composant | Rôle | Source |
| --- | --- | --- |
| VS Code (mode portable) | Éditeur, extensions Claude Code et Prettier | update.code.visualstudio.com |
| Node.js LTS | Claude Code, scripts `build-*.js` | nodejs.org |
| Git for Windows portable | Git, et le bash dont Claude Code a besoin sous Windows | github.com/git-for-windows |
| Claude Code | CLI `claude` (paquet npm `@anthropic-ai/claude-code`) | npmjs.com |
| Strata (terminal) | Fait tourner des modèles d'IA ouverts sur la carte graphique du PC, avec une API compatible OpenAI et Anthropic | github.com/Niko1221/Strata |

## Préparer la clé

Depuis le dépôt, dans PowerShell (Windows 10 ou 11, 64 bits) :

```powershell
powershell -ExecutionPolicy Bypass -File tools\portable\installer.ps1 -Destination E:\Tools\ClaudePortable -AvecDepot
```

- `-Destination` : dossier cible (par défaut `E:\Tools\ClaudePortable`).
- `-AvecDepot` : clone aussi le dépôt du site dans `projets\aikido-kannagara`.
- `-MettreAJour` : retélécharge VS Code, Node, Git et Strata, et met à jour Claude Code. Les extensions, réglages et connexions sont conservés.

Prévoir environ 1,5 Go et une connexion internet, plus la place des modèles
Strata (plusieurs dizaines de Go chacun) si on les garde sur la clé. Relancer le script sans option
complète une installation interrompue.

## Contenu de la clé

```
ClaudePortable\
├── VSCode.cmd            # ouvre VS Code (sur le dépôt s'il est présent)
├── Terminal-Claude.cmd   # invite de commandes : claude, git, node, npm, strata
├── env.cmd               # variables d'environnement, appelé par les deux autres
├── bin\strata-mcp.cmd    # serveur MCP de Strata, lancé par Claude Code
├── LISEZMOI.md
├── apps\
│   ├── vscode\           # Code.exe + data\ (extensions, réglages VS Code)
│   ├── node\
│   ├── git\
│   └── strata\           # terminal\<version>\ (strata.cmd, Python privé), components\,
│                         # install\ (configs), models\, mcp\strata_mcp.py
├── data\
│   ├── claude\           # CLAUDE_CONFIG_DIR : connexion, réglages, serveurs MCP
│   ├── npm-global\       # claude.cmd
│   ├── strata\           # settings.json, run-defaults.json, profiles\, connections\, home\, models\
│   └── gitconfig         # configuration Git « globale », propre à la clé
└── projets\aikido-kannagara\   # avec -AvecDepot
```

Tous les chemins sont calculés à partir du dossier de `env.cmd` : la clé peut
changer de lettre de lecteur d'un PC à l'autre.

## Première utilisation

1. Lancer `Terminal-Claude.cmd`.
2. Configurer Git une fois pour la clé :
   ```
   git config --global user.name "Prénom Nom"
   git config --global user.email "adresse@exemple.fr"
   ```
3. Taper `claude` et se connecter (compte Claude ou clé API). La connexion est
   enregistrée dans `data\claude`, donc sur la clé.
4. Lancer `VSCode.cmd` : l'extension Claude Code est dans la barre latérale.

Toujours passer par `VSCode.cmd` ou `Terminal-Claude.cmd` : lancé directement,
`Code.exe` reste portable mais ne voit ni `claude`, ni Git, ni Strata.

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
- Python n'est pas fourni : `tools/optimiser_images.py` reste facultatif dans le build.
- Le déploiement (`deploy.sh`) attend une clé SSH : elle n'est pas sur la clé USB,
  et ne doit pas y être sans phrase de passe.
