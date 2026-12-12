# MyFramework

Ce document est **la référence technique du kit** : ce qu'il installe, comment
ses pièces s'articulent, et pourquoi. Pour plus d'informations en mots
simples, sans connaissance technique, voir [`DOCS.md`](DOCS.md) ; pour lancer
un projet pas à pas, voir [`tuto.md`](tuto.md).

Kit Claude Code installable dans n'importe quel repo de code. Il n'est pas
fait pour être utilisé sur place : on l'**installe dans un projet cible**, et
c'est là qu'il travaille.

```bash
./install.sh ~/Projects/mon-app
./install.sh ~/Projects/mon-app -m hubspot-app-builder
./install.sh ~/Projects/mon-app --update      # projet déjà installé
./install.sh --list
```

L'installeur n'écrase jamais un fichier existant, et refuse de remplacer un
`.claude/settings.json` déjà présent — il affiche le bloc à recopier. Il est
idempotent : le relancer ne casse rien.

**Mettre à jour un projet installé.** Le kit sépare ce qui est à lui de ce qui
est au projet. `CLAUDE.md`, `rules/` (sauf `tickets.md`), `commands/`, le hook
et les skills sont au kit ; `PROJECT.md`, `AGENTS.md`, `MEMORY.md`,
`rules/tickets.md`, `git-guardrail.json` et `settings.json` sont au projet.
L'installeur note dans `.claude/myframework.manifest` l'empreinte de chaque
fichier du kit qu'il pose. `--update` remplace un fichier du kit **seulement
s'il n'a pas été modifié depuis** ; un fichier retouché par le projet est
conservé et signalé, un fichier que le kit ne fournit plus est signalé et
jamais supprimé. Les fichiers du projet ne sont jamais touchés, même avec
`--update --force`. Deux contenus ne sont jamais écrasés, même avec `--force` :
un `CLAUDE.md` à l'ancien format (il contient la stack du projet) et un hook
dont la configuration a été personnalisée dans le fichier — les perdre
détruirait le contenu du projet, ou désactiverait en silence une protection.

L'installeur utilise `realpath -m --relative-to`, donc GNU coreutils (Linux,
WSL ; sur macOS : `brew install coreutils`).

> **Première fois ?** [`tuto.md`](tuto.md) déroule un projet complet de zéro,
> étape par étape, avec les commandes exactes à taper et ce que tu dois faire
> entre chacune.

---

## Ce qu'il apporte

Trois piliers, et rien d'autre. Le métier RevOps vit ailleurs, dans
`~/Project-RevOps/MyRevOps/`.

### 1 — Création de projet

**`/start`** conduit le pipeline complet, de l'idée aux tâches, avec un point
d'arrêt entre chaque étape :

```
/start <pitch>
      ↓  saas-assess              5 étapes tracées → go / à clarifier / kill
      ↓  saas-create-prd          PRD lean · user stories P1/P2/P3 · critères mesurables
      ↓  saas-create-architecture archi technique dérivée du PRD + principes du projet
      ↓  saas-create-tasks        specs/01-mvp/T0NN-nom.md, par phases et par story
```

**L'évaluation avant le PRD.** `/saas-assess` déroule *intake → recherche →
définition → mise en forme → décision*, avec un arrêt entre chaque, et laisse
cinq fichiers dans `assessments/<slug>/`. Le verdict est l'un de trois : **go**,
**à clarifier** — une inconnue nommée et l'action qui la lève — ou **kill**,
avec ce qui ferait rouvrir le dossier. Un kill documenté est un résultat : six
mois plus tard, la raison de l'abandon est encore lisible. Sa recherche
concurrentielle applique `saas-challenge-idea`, qui reste appelable seule quand
on veut juste un avis franc.

**Le PRD produit ce qui rend la suite vérifiable** : des user stories portant
une priorité (P1 = le MVP, trois au maximum), chacune indépendamment testable,
et des critères de succès qui disent *quoi*, *combien* et *mesuré comment*.
« Les utilisateurs adorent » n'est pas un critère et se fait refuser.

**Les tâches sont découpées par user story, pas par couche technique** :
Setup → Foundational → US1 (P1) → US2 → US3 → Polish. Finir le groupe US1 livre
quelque chose d'utilisable, au lieu de tout livrer à la fin. Les tâches
parallélisables portent un `[P]` — accordé sur un seul test, *aucun fichier en
commun et aucune dépendance* — et listent leurs fichiers partagés, ce dont
`apex -m` se sert pour assigner chaque tâche à l'agent qui possède ces
fichiers.

`/start` détecte ce qui existe déjà et entre au bon endroit : un `PRD.md`
présent fait démarrer à l'architecture, il ne le réécrit pas. Chaque étape
reste appelable seule.

En parallèle, le tour du produit : `/saas-define-pricing`,
`/saas-find-domain-name`, `/saas-create-headline`,
`/saas-create-landing-copywritting`, `/saas-implement-landing-page`,
`/saas-create-logos`, `/saas-create-legals-docs`.

### 2 — Orchestration d'agents

`/myteam` génère, par conversation de découverte, une équipe pour le projet
cible : **1 orchestrateur** (`<prefix>-lead`, opus, qui ne code jamais) +
**N spécialistes** ayant chacun un périmètre de fichiers strict, plus la rule
`.claude/rules/orchestration-lead.md` qui impose la règle d'or — toute
implémentation passe d'abord par le lead.

**Ces agents se mettent au travail tout seuls.** `/myteam` ancre la règle
d'orchestration dans le `PROJECT.md` du projet : la session principale spawne
alors `<prefix>-lead`, qui spawne ses spécialistes. Aucune skill de plus n'est
nécessaire. Et si tu veux les étapes d'apex autour — plan, validation, revue
adverse — `apex -m` lit `.claude/agents/`, extrait les `strict_boundaries` de
chaque spécialiste et lui assigne les tâches qui touchent ses fichiers.

### 2bis — La convergence

`/apex-converge` répond à une question que le reste du kit ne posait pas :
**est-ce que ce qui est dans `specs/` est réellement dans le code ?**

Une case cochée n'est pas une preuve. La command reprend chaque critère de
chaque tâche, le confronte au code, et exige **un chemin de fichier** pour
chaque verdict `fait` — sans quoi le verdict est `absent`. Elle lance ensuite
les commandes du projet, classe les écarts par cause (jamais commencé · commencé
pas fini · fait autrement · régression), rouvre les tâches manquantes en série
`T9NN`, remet l'index de specs d'aplomb, et rend un verdict **binaire** :

> **Convergé** = tous les critères des tâches **P1** sont `fait`, **et**
> typecheck, lint, tests et build sont verts. Il n'y a pas de « convergé à 95 % ».

Elle **n'écrit jamais de code** : corriger est le travail d'`apex`, sur une
tâche nommée, dans une session à part. Un convergeur qui répare ce qu'il mesure
ne mesure plus rien.

Et elle sait s'arrêter — trois tours maximum, pas de reboucle sans progrès entre
deux rapports, un écart qui revient deux fois remonte à l'utilisateur. Trois
échecs sur le même écart ne sont pas un problème d'exécution, c'est un problème
de spec.

### 3 — Résolution de bug et implémentation

La skill `apex` : méthodologie **A**nalyze · **P**lan · **E**xecute ·
e**X**amine, en 10 étapes à chargement progressif, avec agents parallèles,
auto-validation et revue adverse optionnelle.

```bash
/apex fix login bug                  # basique
/apex -a -x -s fix login bug         # autonome + revue adverse + sauvegarde
/apex -a -m implement full auth      # agent teams (parallèle)
/apex -r 01-auth-middleware          # reprend une tâche
```

Les étapes 05-examine → 06-resolve → 07-tests → 08-run-tests forment la boucle
de correction — pour un bug **déjà nommé et reproduit**. `apex` implémente une
tâche décrite ; il ne part pas à la chasse aux bugs. Un symptôme non identifié
(« regarde ce qui bug ») passe d'abord par la séquence de diagnostic du
routage : reproduction, erreurs réelles, puis seulement apex.

### 0 — Le routage, au-dessus des trois

Sans lui, rien de ce qui précède ne se déclenche tout seul : les commands ne
partent que si on tape `/…`, et une skill ne se charge que si sa description
matche. Le kit installe donc un **dispatcher dans le `CLAUDE.md` du projet** —
le seul fichier dont le chargement est garanti à chaque session.

Il tient en **deux règles** sur la demande :

1. **petite et localisée** (typo, renommage, question) → voie directe, sans
   workflow. **C'est le cas le plus fréquent, et c'est la branche par défaut.**
2. **sinon** → `apex`, avec les flags choisis selon la situation.

Et **deux préalables**, qui ne sont pas des voies mais des choses à faire avant :
lancer un produit sans PRD appelle d'abord la chaîne `saas-*` ; un gros projet
sans `.claude/agents/` appelle `/myteam` une fois, ce qui rend
`apex -m` utilisable ensuite.

La règle qui compte est la première : **entre deux voies, prendre la plus légère
et proposer la plus lourde.** Un routeur qui déclenche dix étapes pour un
renommage se fait désactiver en trois jours — le sur-routage est le mode
d'échec numéro un.

Plus un cas à part : un symptôme sans bug identifié passe par une séquence de
diagnostic (repro, erreurs réelles, bug nommé) avant d'atteindre apex.

Le détail — quels signaux font basculer vers apex, quels flags pour quelle
situation, les cas limites — est dans `rules/routing.md`, lu à la demande.

### La constitution, au-dessus du pipeline

Les garde-fous, les 8 règles produit et les **principes propres au projet**
forment la *constitution* — et elle vit dans `CLAUDE.md` (la partie commune) et
`PROJECT.md` (principes, dérogations), que `CLAUDE.md` importe : les deux sont
chargés à chaque session. Pas de `CONSTITUTION.md` séparé : une constitution
que personne ne charge ne contraint personne.

Ce qui change en v2, c'est qu'elle est **relue comme contrainte** à quatre
moments — avant d'écrire le PRD, avant l'architecture, avant les tâches, et à
l'étape *plan* d'`apex`, donc avant d'écrire du code. Un tableau de dix lignes,
quatre verdicts :

| | |
|---|---|
| ✅ | conforme — et on dit sur quoi on se base |
| ⚠️ | conforme **sous condition**, et la condition devient une ligne du livrable ou une tâche |
| ⛔ | non conforme — **on n'écrit pas**, le conflit remonte à l'utilisateur |
| ➖ | sans objet à cette étape |

Un ⛔ arrête même en `auto` : `-a` renonce aux confirmations, pas aux
garde-fous. Amender la constitution est permis — dans `PROJECT.md`, avec la
raison — la contourner ne l'est pas. Détail : `rules/constitution.md`.

**La voie directe n'y passe pas.** Une typo ne déclenche aucun contrôle : le
sur-contrôle se fait désactiver aussi vite que le sur-routage.

### Le socle, sous les trois

Ce qui rend le reste sûr, et qui s'installe toujours :

| Fichier | Où | Rôle |
|---|---|---|
| `CLAUDE.md` | racine du projet | Le seul dont le chargement est garanti à chaque session : garde-fous, règles produit, routage, et les quatre réflexes d'écriture de code (inspirés de Karpathy). **Appartient au kit**, remplacé par `--update`. Importe `PROJECT.md` et `MEMORY.md`. |
| `PROJECT.md` | racine du projet | Ce qu'est le projet : références, stack, structure, commandes, principes, dérogations. **Appartient au projet**, jamais réécrit. |
| `AGENTS.md` | racine du projet | Le contrat d'autonomie : se relire, regarder avant de supprimer, ne jamais toucher `main`, secrets lisibles mais jamais ressortis |
| `MEMORY.md` | racine du projet | Décisions techniques et leur pourquoi, pièges déjà payés |
| `settings.json` | `.claude/` | Permissions ouvertes (Bash, Edit, Write sans confirmation) + liste noire des opérations irréversibles |
| `hooks/git-guardrail.py` | `.claude/hooks/` | Bloque `git push` sur une branche protégée **avant** exécution. 38 cas de test, `--selftest`. Sa configuration est dans `.claude/git-guardrail.json`, à toi. |
| `rules/git-pr.md` | `.claude/rules/` | Le pourquoi et les cas limites du flux git/PR |
| `rules/tickets.md` | `.claude/rules/` | Convention de tickets, à adapter au tracker |
| `rules/routing.md` | `.claude/rules/` | Le détail du routage : signaux, flags, cas limites |
| `rules/produit.md` | `.claude/rules/` | Les 8 règles produit en détail — français, responsive, a11y, RGPD, UE, données de dev, multi-tenant, tests |
| `rules/constitution.md` | `.claude/rules/` | Ce qu'est la constitution du projet, et le contrôle qui la fait appliquer |
| `hooks/detect-commands.py` | — | Pré-remplit le tableau *Commandes* à l'installation, depuis le manifeste du projet |

Le garde-fou lit les refspecs plutôt que de chercher « main » dans la ligne :
une branche `fix-main-menu` passe, `git push origin HEAD:main` est bloqué. Voir
[`core/GUARDRAILS.md`](core/GUARDRAILS.md) pour la liste exacte de ce qui est
bloqué, et pour les limites — elles sont dites franchement.

---

## Structure

```
MyFramework/
├── install.sh              installe le kit dans un repo cible
├── tuto.md                 lancer un projet de zéro, pas à pas
├── DOCS.md                 toutes les fonctionnalités, en mots simples
├── CHANGELOG.md            versionné, parce que distribué
├── CLAUDE.md               travailler SUR le framework
└── core/                   toujours installé
    ├── CLAUDE.md.template  → le CLAUDE.md du projet cible (au kit, mis à jour)
    ├── PROJECT.md.template → ce qu'est le projet (au projet, jamais réécrit)
    ├── AGENTS.md.template  → le contrat d'autonomie du projet
    ├── MEMORY.md.template  → décisions et pièges du projet
    ├── settings.json       → permissions + branche le hook
    ├── GUARDRAILS.md       doc du socle (ne s'installe pas)
    ├── hooks/              git-guardrail.py
    ├── rules/              git-pr.md · tickets.md · routing.md · produit.md
    │                       · constitution.md
    ├── commands/           les 15 commands
    └── skills/apex/        le moteur de workflow
└── modules/                installés à la demande, via -m
    └── hubspot-app-builder/
```

**`core/` vs `modules/`** : le noyau est vrai pour tout projet de code. Un
module est spécifique à une plateforme et n'a rien à faire dans un projet qui
ne la vise pas — chaque skill installée en trop dégrade la sélection de skill
de Claude sur toutes les autres.

---

## Ce qui n'est délibérément pas dedans

- **`init-product-project`** — reste dans `MyRevOps/`. La skill compte 21
  mentions de Youno et pilote l'org GitHub YounoHQ, Linear et la D.A. Youno.
  Ce n'est pas un composant du framework, c'est un **appelant** : elle crée un
  repo produit, puis y installe ce kit.
- **Les 5 rules de `MyRevOps/.claude/rules/`** — `client-isolation`,
  `brand-youno`, `langue-fr`, `validation-sources`, `naming` cadrent des
  missions clients, pas du code. C'est le *mécanisme* Tier 2 qui est repris
  ici, pas son contenu.
- **Le registre de propositions de `governance/`** — un cycle
  proposition → revue → application n'a de sens qu'à plusieurs. Ici, seul le
  `CHANGELOG.md` est nécessaire : ce qui compte pour un kit distribué, c'est
  de savoir quelle version tourne dans quel projet.

---

## Après l'installation

Trois choses que l'installeur ne peut pas faire à ta place :

1. **Remplir les `<…>` de `PROJECT.md`, et vérifier le tableau
   *Commandes*.** Il est pré-rempli à l'installation depuis ton manifeste, mais
   ce qui n'a pas été trouvé reste un placeholder — et un nom faux fait
   « valider dans le vide ». C'est ce tableau que lance `apex` à son étape de
   validation : non rempli, la validation est décorative.
2. **Ajuster `.claude/git-guardrail.json`** : `protected`, `promotions`,
   `enforce_conventional_commits`, `branch_hint`. Ce fichier est au projet : le
   kit ne le réécrit jamais, donc `--update` peut remplacer le hook sans
   perdre ta configuration. Absent ou illisible, ce sont les défauts.
3. **Relancer la session Claude Code.** Les hooks sont lus au démarrage, et un
   hook nouvellement déclaré demande ta validation avant de s'activer.

### Sur un projet qui part de zéro

L'ordre compte. Un repo vide n'a ni `package.json`, ni stack, ni structure —
il n'y a donc rien à détecter ni à décrire au moment de l'installation :

```
1. mkdir mon-app && cd mon-app
   ./install.sh .                  puis RELANCER la session Claude Code
2. remplir ce qui est déjà connu dans PROJECT.md
   (nom du projet, références, garde-fou propre) — pas la stack, elle n'existe pas
3. /start <pitch>                  → assessments/, PRD.md, ARCHI.md,
                                   specs/01-mvp/T0NN-*.md
4. compléter PROJECT.md            stack et structure, cette fois depuis ARCHI.md
5. apex sur la 1re tâche           la fondation : le squelette du projet
6. ./install.sh .                  à nouveau — le tableau Commandes se détecte
                                   enfin, et tes lignes manuelles sont gardées
7. /myteam                         seulement maintenant : il lui faut du code
                                   à partitionner
8. apex sur chaque tâche restante  une tâche = un apex
9. /apex-converge                  quand la phase US1 est censée être finie :
                                   le code est-il conforme aux critères ?
```

Les étapes 5 et 8 se font **une tâche à la fois**. `apex` implémente une tâche
nommée ; il n'existe pas de « apex, développe le projet ».

L'étape 9 n'est pas une formalité de fin : elle rouvre les tâches non faites, et
on retourne à l'étape 8 avec elles. Trois tours au maximum — au-delà, ce n'est
plus l'exécution qu'il faut corriger, c'est la spec.
