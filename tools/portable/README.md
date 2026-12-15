# Distribution portable : VS Code + Claude Code + Strata

Une installation complète, sans droits administrateur et sans rien écrire sur le
poste, à poser sur une clé USB ou dans un dossier (par exemple `E:\Tools`).
Elle sert à travailler sur le site depuis n'importe quel PC Windows.

| Composant | Rôle | Source |
| --- | --- | --- |
| VS Code (mode portable) | Éditeur, extensions Claude Code et Prettier | update.code.visualstudio.com |
| Node.js LTS | Claude Code, scripts `build-*.js` | nodejs.org |
| Git for Windows portable | Git, et le bash dont Claude Code a besoin sous Windows | github.com/git-for-windows |
| uv | Python géré, installation de Strata | github.com/astral-sh/uv |
| Claude Code | CLI `claude` (paquet npm `@anthropic-ai/claude-code`) | npmjs.com |
| Strata (Klavis) | Routeur MCP : un seul serveur MCP pour Claude, qui donne accès à d'autres | pypi.org/project/strata-mcp |

## Préparer la clé

Depuis le dépôt, dans PowerShell (Windows 10 ou 11, 64 bits) :

```powershell
powershell -ExecutionPolicy Bypass -File tools\portable\installer.ps1 -Destination E:\Tools\ClaudePortable -AvecDepot
```

- `-Destination` : dossier cible (par défaut `E:\Tools\ClaudePortable`).
- `-AvecDepot` : clone aussi le dépôt du site dans `projets\aikido-kannagara`.
- `-MettreAJour` : retélécharge VS Code, Node, Git et uv, et met à jour Claude Code
  et Strata. Les extensions, réglages et connexions sont conservés.

Prévoir environ 1,5 Go et une connexion internet. Relancer le script sans option
complète une installation interrompue.

## Contenu de la clé

```
ClaudePortable\
├── VSCode.cmd            # ouvre VS Code (sur le dépôt s'il est présent)
├── Terminal-Claude.cmd   # invite de commandes : claude, git, node, npm, uv, strata
├── env.cmd               # variables d'environnement, appelé par les deux autres
├── LISEZMOI.md
├── apps\
│   ├── vscode\           # Code.exe + data\ (extensions, réglages VS Code)
│   ├── node\
│   ├── git\
│   └── uv\
├── data\
│   ├── claude\           # CLAUDE_CONFIG_DIR : connexion, réglages, serveurs MCP
│   ├── npm-global\       # claude.cmd
│   ├── uv\               # Python géré et outil strata
│   ├── strata\servers.json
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

L'installateur déclare Strata comme serveur MCP de Claude Code (portée
utilisateur, donc dans `data\claude`). Strata lit sa liste de serveurs dans
`data\strata\servers.json` (variable `STRATA_CONFIG_PATH`), vide au départ.

Ajouter des serveurs, depuis `Terminal-Claude.cmd` :

```
strata add --type http github https://api.githubcopilot.com/mcp/ --header "Authorization:Bearer <jeton>"
strata add --type stdio playwright npx @playwright/mcp@latest
strata list
strata enable <nom>  /  strata disable <nom>  /  strata remove <nom>
```

Puis vérifier dans Claude Code : `claude mcp list`, ou `/mcp` dans une session.

Attention : les jetons passés en `--header` ou `--env` sont écrits en clair dans
`servers.json`. Ne pas prêter la clé, et ne jamais copier ce fichier dans le dépôt.

## Limites connues

- Windows 64 bits uniquement (les lanceurs sont des `.cmd`).
- VS Code n'est pas mis à jour automatiquement (`update.mode: manual`) : relancer
  l'installateur avec `-MettreAJour`.
- Python n'est pas ajouté au PATH. Pour `tools/optimiser_images.py` :
  `uv run --with pillow python tools\optimiser_images.py`.
- Le déploiement (`deploy.sh`) attend une clé SSH : elle n'est pas sur la clé USB,
  et ne doit pas y être sans phrase de passe.
