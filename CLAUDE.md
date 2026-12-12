# CLAUDE.md — MyFramework

Tu travailles **sur** un kit distribué, pas sur un projet. Ce que tu écris ici
sera copié dans des repos que tu ne verras pas, et y restera longtemps.

Ce que fait le kit et comment on l'installe : [`README.md`](README.md).

## La règle qui découle de « distribué »

**Rien de spécifique à un projet, à une entreprise, à une machine.** Pas de
« Youno », pas de chemin en dur vers `~/Projects/…`, pas de nom de client, pas
de token, pas de portail. Si un exemple a besoin d'un nom, c'est `mon-app` ou
`acme`.

Contrôle avant de rendre :

```bash
grep -rniE 'youno|/home/[a-z]+|~/(Projects|MySkills)' core/ modules/ install.sh
```

## Frontière core / modules

- `core/` — vrai pour **tout** projet de code. Y ajouter quelque chose est une
  décision coûteuse : chaque command et chaque skill du noyau atterrit dans
  tous les projets et se dispute la sélection de Claude avec les autres.
- `modules/` — spécifique à une plateforme ou un écosystème. Dans le doute,
  c'est un module.

Un module est une skill autonome, au format Agent Skills standard, installée
par `./install.sh <cible> -m <nom>`.

## Modifier l'installeur

`install.sh` a trois propriétés à ne jamais casser :

1. **Idempotent** — le relancer sur une cible déjà installée ne change rien et
   ne dit que « déjà à jour » (ou « existe, conservé » pour un fichier du
   projet déjà rempli).
2. **Non destructif** — il n'écrase aucun fichier existant sans `--force`, et
   il n'écrase **jamais** `.claude/settings.json`, même avec `--force` : ce
   fichier porte les permissions et la config MCP du projet. Il affiche le
   bloc `hooks` à recopier, et c'est tout.
3. **Kit et projet séparés** — `CLAUDE.md`, `rules/` (sauf `tickets.md`),
   `commands/`, le hook et les skills sont au kit ; `PROJECT.md`, `AGENTS.md`,
   `MEMORY.md`, `rules/tickets.md`, `git-guardrail.json` et `settings.json`
   sont au projet. `--update` ne remplace un fichier du kit que si son
   empreinte égale celle du manifeste (`.claude/myframework.manifest`),
   c'est-à-dire s'il n'a pas été modifié ; il ne touche **jamais** un fichier
   du projet, même avec `--force`, et ne supprime rien. D'où deux règles :
   **aucun placeholder** dans un fichier du kit (tout ce qu'un projet doit
   remplir va dans un fichier du projet), et **aucune configuration dans un
   fichier du kit** — c'est pourquoi la config du hook est dans
   `git-guardrail.json` et pas en tête du script.
   Deux contenus ne sont **jamais** écrasés, même avec `--force` : un
   `CLAUDE.md` à l'ancien format (il contient la stack du projet) et un hook
   dont la configuration a été personnalisée dans le fichier. Les perdre
   désactiverait une protection ou détruirait le contenu du projet sans bruit.

Après toute modification :

```bash
bash -n install.sh
rm -rf /tmp/fwtest && mkdir -p /tmp/fwtest
./install.sh /tmp/fwtest -m hubspot-app-builder    # doit finir sur "OK — 38 cas"
./install.sh /tmp/fwtest                           # doit être 100% "déjà à jour"
./install.sh /tmp/fwtest --update                  # idem, et PROJECT.md intact
bash tests/test-install.sh                         # doit finir sur "OK — N cas"
python3 core/hooks/detect-commands.py --selftest   # doit afficher "OK — detect-commands"
```

`tests/test-install.sh` rejoue les scénarios de `--update` dans un dossier
temporaire : fichier du kit mis à jour ou conservé, fichier retiré signalé,
ancien `CLAUDE.md` et hook personnalisé protégés, `PROJECT.md` intact. Chaque
cas est un bug déjà rencontré : tout bug d'installeur trouvé ensuite y ajoute
le sien.

## Modifier le garde-fou git

`core/hooks/git-guardrail.py` est la pièce la plus sensible du kit : il
s'exécute avant **chaque** commande bash, dans tous les projets installés.

```bash
python3 core/hooks/git-guardrail.py --selftest     # doit afficher "OK — 38 cas"
```

Toute modification du parsing s'accompagne d'un cas de test. Deux principes
posés à la conception, à ne pas renverser sans y réfléchir :

- **Le hook lit les refspecs**, il ne cherche pas le mot « main » dans la
  ligne. C'est ce qui laisse passer une branche `fix-main-menu`.
- **Entrée illisible = commande autorisée.** Il ne bloque jamais sur un doute
  technique. Un garde-fou qui bloque au hasard finit désactivé.

## Modifier une skill

Format Agent Skills : `name` (= nom du dossier, kebab-case), `description`
(1-1024 caractères, sur **une seule ligne**, entre guillemets doubles),
`metadata.version`.

Piège déjà payé : un `: ` dans une `description` en scalaire nu casse le YAML
et la skill ne se charge plus. D'où les guillemets doubles.

`SKILL.md` reste sous 500 lignes ; le détail part dans `references/`,
l'exécutable dans `scripts/`.

## Versionner

Le kit est distribué : un projet installé tourne sur la version du jour de son
installation. Toute modification de `core/` ou d'un module ajoute une entrée
dans [`CHANGELOG.md`](CHANGELOG.md), avec ce qu'il faut faire pour mettre à
jour un projet déjà installé — c'est la seule information que l'utilisateur ne
peut pas déduire seul.

## Garde-fous

1. **Aucun push, aucune PR, aucun déploiement** sans demande explicite dans le
   message courant.
2. **Aucun secret**, aucun chemin absolu de machine, aucune donnée client.
3. **Ne jamais installer sur une cible sans le dire** — `install.sh` écrit dans
   un autre repo que celui-ci.
