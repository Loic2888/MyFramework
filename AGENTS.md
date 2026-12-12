# AGENTS.md — MyFramework

Comment on modifie **le kit lui-même**. Ce que le kit contient et comment on
l'installe : [`README.md`](README.md). Les contraintes de fond :
[`CLAUDE.md`](CLAUDE.md). Ce qui a déjà fait mal : [`MEMORY.md`](MEMORY.md).

À ne pas confondre avec `core/AGENTS.md.template`, qui est le contrat livré
**aux projets** installés. Celui-ci vaut pour ce dépôt.

---

## 1. La règle qui prime sur toutes les autres

**Ce que tu écris ici sera copié dans des repos que tu ne verras jamais.**

Un chemin en dur, une mention d'entreprise, une référence à un fichier local :
ça marche chez toi et ça casse chez le suivant, silencieusement. Contrôle
obligatoire avant de rendre :

```bash
grep -rniE 'youno|/home/[a-z]+|~/(Projects|MySkills)' core/ modules/ install.sh
```

Sortie vide, sinon on ne rend pas.

Corollaire moins évident : **un fichier référencé doit exister après
installation**. Une command qui pointe vers `~/Projects/autre-repo/…` envoie
Claude lire du vide, et il improvisera sans le dire. Vérifie que chaque chemin
cité par une command, une rule ou une skill est bien installé chez la cible.

---

## 2. Classement des fichiers

### 🔴 Distribué — le plus haut niveau de prudence

Tout ce qui atterrit chez la cible : `core/**`, `modules/**`, `install.sh`.
Une erreur ici se réplique dans chaque projet installé, et n'y sera corrigée
qu'à la prochaine réinstallation.

→ Test d'installation obligatoire (§4). Entrée dans `CHANGELOG.md` obligatoire.

### 🟠 Structurant

`README.md`, `tuto.md`, `CLAUDE.md`, `AGENTS.md`, `MEMORY.md`, `CHANGELOG.md`.
Ne s'installent pas, mais ce sont eux qui font que le kit est compris.

→ Vérifie que chaque nom de fichier et chaque commande citée existe vraiment.

### 🟢 Courant

Commentaires, reformulations, corrections de typo dans la doc.

---

## 3. Les invariants à ne pas casser

Trois propriétés portent la confiance dans ce kit. Les casser vaut régression,
même si « ça marche ».

**`install.sh` est idempotent.** Le relancer sur une cible déjà installée ne
change rien et n'affiche que « déjà à jour ».

**`install.sh` est non destructif.** Aucun fichier existant n'est écrasé sans
`--force`, et `.claude/settings.json` n'est **jamais** écrasé, même avec
`--force` : il porte les permissions et la config MCP du projet. La détection
de commandes ne remplit que les trous, jamais une ligne saisie à la main.

**Le garde-fou git passe ses 38 cas.** Il s'exécute avant chaque commande bash
dans tous les projets installés. Toute modification du parsing s'accompagne
d'un cas de test.

Deux principes de conception à ne pas renverser sans y réfléchir :

- **Le hook lit les refspecs**, il ne cherche pas « main » dans la ligne. C'est
  ce qui laisse passer une branche `fix-main-menu`.
- **Entrée illisible = commande autorisée.** Il ne bloque jamais sur un doute
  technique. Un garde-fou qui bloque au hasard finit désactivé.

---

## 4. Se relire — la séquence complète

```bash
# 1. syntaxe
bash -n install.sh
python3 -c "import ast,sys;[ast.parse(open(f).read()) for f in sys.argv[1:]]" core/hooks/*.py
python3 -c "import json;json.load(open('core/settings.json'))"

# 2. frontmatter YAML de chaque skill et command
python3 - <<'PY'
import pathlib, yaml
for f in sorted(pathlib.Path('.').glob('core/**/*.md')) + sorted(pathlib.Path('.').glob('modules/**/*.md')):
    t = f.read_text(encoding='utf-8', errors='ignore')
    if t.startswith('---') and '\n---' in t[3:]:
        try: yaml.safe_load(t.split('---', 2)[1])
        except Exception as e: print('INVALIDE', f, '→', str(e).split('\n')[0])
PY

# 3. garde-fou
python3 core/hooks/git-guardrail.py --selftest        # attendu : OK — 38 cas

# 4. installation réelle, deux fois
rm -rf /tmp/fwtest && mkdir -p /tmp/fwtest
./install.sh /tmp/fwtest -m hubspot-app-builder        # doit finir sur OK — 38 cas
./install.sh /tmp/fwtest                               # doit être 100% « déjà à jour »

# 5. contamination
grep -rniE 'youno|/home/[a-z]+|~/(Projects|MySkills)' core/ modules/ install.sh
```

**Le point 2 n'est pas optionnel.** Un `: ` dans une `description` en scalaire
YAML nu casse le parsing, et la skill ne se charge plus — sans erreur visible.
Le piège a déjà été payé deux fois. D'où les guillemets doubles, sur une seule
ligne.

---

## 5. Ajouter quelque chose

**Dans `core/` — décision coûteuse.** Chaque command et chaque skill du noyau
atterrit dans *tous* les projets et se dispute la sélection de Claude avec les
autres. Justifie que c'est vrai pour n'importe quel projet de code.

**Dans `modules/` — le défaut.** Spécifique à une plateforme, un écosystème,
un outil. Dans le doute, c'est un module.

**Une skill** suit le standard Agent Skills : `name` égal au nom du dossier,
`description` entre guillemets doubles sur une ligne (1 à 1024 caractères,
avec les déclencheurs *et* ce pour quoi il ne faut pas l'appeler),
`metadata.version`. `SKILL.md` sous 500 lignes, le détail dans `references/`.

**Une command** ne s'auto-invoque jamais. Si tu veux qu'une chose parte toute
seule, c'est une skill — ou une ligne dans le dispatcher de
`core/CLAUDE.md.template`.

---

## 6. Versionner

Le kit est distribué : un projet installé tourne sur la version du jour de son
installation. Toute modification de `core/` ou d'un module ajoute une entrée
dans [`CHANGELOG.md`](CHANGELOG.md), **avec ce qu'il faut faire pour mettre à
jour un projet déjà installé** — c'est la seule information que l'utilisateur
ne peut pas déduire seul.

Attention au cas fréquent : les fichiers racine (`CLAUDE.md`, `AGENTS.md`,
`MEMORY.md`) ne sont jamais écrasés. Une amélioration qui les touche ne
parviendra pas aux projets existants sans un geste manuel — dis lequel.

---

## 7. Checklist avant de rendre

- [ ] La séquence de relecture §4 est passée, en entier
- [ ] Aucun chemin de machine, aucune mention d'entreprise
- [ ] Chaque fichier référencé existe après installation
- [ ] Les trois invariants §3 tiennent toujours
- [ ] `CHANGELOG.md` à jour, avec la marche à suivre pour les projets existants
- [ ] `MEMORY.md` alimenté si un piège a été payé
- [ ] Rien n'a été poussé
