# Changelog — MyFramework

Un projet installé tourne sur la version du jour de son installation. Chaque
entrée dit donc **quoi faire pour mettre à jour un projet déjà installé**.

Format : [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/),
versionnage [SemVer](https://semver.org/lang/fr/).

## [0.7.0] — 2026-12-12

Deux manques. Le premier : rien dans le kit ne disait à Claude d'écrire **le
plus simple qui marche**, ni de prouver un bug par un test avant de le corriger
— les deux erreurs les plus fréquentes du code généré. Le second : un projet
installé restait figé sur sa version, parce que `CLAUDE.md` mélangeait les
règles du kit et les informations du projet, et qu'on ne pouvait donc jamais
le remplacer. Les quatre réflexes viennent des observations d'Andrej Karpathy
sur les erreurs typiques des LLM qui codent, dans la mise en forme qu'en a
faite le dépôt `multica-ai/andrej-karpathy-skills` — adaptés, pas copiés.

### Ajouté

- **`core/PROJECT.md.template`** — tout ce qui est propre au projet sort de
  `CLAUDE.md` : références, stack, structure, tableau `Commandes`, approbation
  avant merge, garde-fou propre (l'ancien n°6), `⚖️ Principes de ce projet`,
  chemins sensibles, et une nouvelle section **`Dérogations`** pour lever une
  règle produit avec sa raison. Le kit ne réécrit jamais ce fichier.
- **`./install.sh <cible> --update`** — met à jour les fichiers du kit
  (`CLAUDE.md`, `rules/`, `commands/`, hook, skills, modules installés). Un
  manifeste, `.claude/myframework.manifest`, garde l'empreinte de chaque
  fichier tel que le kit l'a posé : `--update` ne remplace que ceux qui n'ont
  **pas été modifiés depuis**. Un fichier retouché est conservé et signalé ; un
  fichier que le kit ne fournit plus est signalé, jamais supprimé. `PROJECT.md`,
  `AGENTS.md`, `MEMORY.md`, `rules/tickets.md`, `git-guardrail.json` et
  `settings.json` ne sont jamais touchés, même avec `--update --force`. Deux
  contenus ne sont jamais écrasés, même avec `--force` : un `CLAUDE.md` à
  l'ancien format et un hook dont la configuration est personnalisée.
- **`core/git-guardrail.json.template`** → `.claude/git-guardrail.json` — la
  configuration du hook git (`protected`, `promotions`,
  `enforce_conventional_commits`, `branch_hint`) sort du script. Avant, elle
  était en tête de `git-guardrail.py` : l'éditer faisait du hook un fichier
  « modifié localement », donc jamais mis à jour par `--update`, et `--force`
  effaçait la configuration. Maintenant le hook est au kit, la configuration au
  projet. Fichier absent ou illisible : valeurs par défaut, sans erreur.
- **`tests/test-install.sh`** — rejoue les scénarios de l'installeur dans un
  dossier temporaire (33 cas). Chaque cas est un bug déjà rencontré.
- **Section `✍️ Écrire du code — quatre réflexes`** dans `CLAUDE.md` :
  réfléchir avant de coder (hypothèses dites, lectures multiples montrées) ·
  le plus simple qui marche (pas d'abstraction pour un seul usage, pas d'option
  non demandée, pas d'erreur gérée pour un cas impossible) · changements
  chirurgicaux (supprimer les orphelins **de son propre** changement, signaler
  le code mort préexistant sans y toucher) · objectif vérifiable (un bug = un
  test qui échoue, puis la correction).
- **`apex`, test de régression d'abord** — pour un bug, et si le projet a des
  tests, le premier changement du plan est un test qui reproduit le bug
  (étape 02 §3b), indépendamment de `-t`. L'étape 03 l'écrit, le lance, exige
  qu'il **échoue pour la raison du bug**, et seulement ensuite corrige. Un test
  qui passe avant la correction arrête l'exécution : il ne prouve rien.

### Modifié

- **`CLAUDE.md` appartient désormais au kit.** Plus aucun placeholder : il
  importe `PROJECT.md` et `MEMORY.md` (lignes `@PROJECT.md`, `@MEMORY.md`),
  donc ils sont chargés à chaque session comme lui. Conséquence : `MEMORY.md`
  coûte du contexte à chaque session — sa règle de tri compte plus que jamais.
- **`apex`, étape 02 — les ambiguïtés en `auto`.** Avant, `-a` prenait l'option
  recommandée en silence. Maintenant, chaque choix fait à la place de
  l'utilisateur s'écrit dans une section `### Assumptions` du plan, et une
  ambiguïté qui change ce que l'utilisateur verra (comportement, UI, données,
  API publique) **arrête et demande**, même en `auto`.
- **Contrôle constitutionnel** — la constitution = garde-fous et règles produit
  de `CLAUDE.md` + principes, garde-fou propre et dérogations de `PROJECT.md`.
  On n'amende plus `CLAUDE.md` : on déroge dans `PROJECT.md`. Repris dans
  `rules/constitution.md`, `rules/produit.md`, `rules/routing.md`, `apex`
  (étape 02), `saas-create-prd`, `saas-create-architecture`,
  `saas-create-tasks`, `apex-converge`, `/start` (l'étape 4b remplit
  `PROJECT.md`) et `/myteam` (la règle d'orchestration s'ancre dans
  `PROJECT.md`).
- **`detect-commands.py`** remplit les cellules encore en `<placeholder>` du
  tableau `Commandes` de `PROJECT.md`, **et rien d'autre** : une ligne ajoutée à
  la main, une note ou une commande déjà saisie ne sont jamais réécrites. Il ne
  tourne plus avec `--update`. Nouveau `--selftest`.
- **`rules/tickets.md` passe côté projet** : il se remplit avec le tracker et
  les labels, donc `--update` ne le remplace plus.
- **Le hook git passe à 38 cas** (29 + 9 sur la lecture de la configuration :
  fichier valide, absent, invalide, clés mal typées).
- **`apex -m`** (`step-03-execute-teams.md`) applique aussi la règle du test de
  régression d'abord : avec une équipe, le test s'écrit et échoue avant que
  quiconque ne touche à la correction.
- **Les skills s'installent fichier par fichier** (et plus en bloc) : un
  fichier ajouté à une skill dans une version suivante arrive sans `--force`.

### Mise à jour d'un projet déjà installé

C'est la dernière mise à jour qui se fait à la main : elle pose le manifeste
qui rend les suivantes automatiques. Ordre à respecter :

1. **Si tu as personnalisé le hook git** (`PROTECTED`, `PROMOTIONS`,
   `ENFORCE_CONVENTIONAL_COMMITS`, `BRANCH_HINT` en tête de
   `.claude/hooks/git-guardrail.py`) : l'installeur ne le remplacera pas, il
   t'affichera les valeurs. Reporte-les dans `.claude/git-guardrail.json`
   (clés `protected`, `promotions` en liste de paires, `enforce_conventional_commits`,
   `branch_hint`), puis `mv .claude/hooks/git-guardrail.py{,.old}` — le hook
   du kit s'installera à la place. Sans personnalisation, rien à faire.
2. **Sors ton `CLAUDE.md` du chemin**, puis lance la mise à jour :

   ```bash
   mv CLAUDE.md CLAUDE.md.old
   ./install.sh /chemin/vers/le/projet --update --force
   ```

   Sans manifeste, le kit ne peut pas savoir si ses fichiers ont été modifiés
   chez toi : `--force` est nécessaire pour prendre les versions 0.7.0 de
   `rules/`, `commands/` et `apex`. **Relis ton diff après** — `--force`
   écrase aussi tes adaptations locales de ces fichiers. Il ne touche en
   revanche **ni `PROJECT.md`, ni `AGENTS.md`, ni `MEMORY.md`, ni
   `rules/tickets.md`, ni `git-guardrail.json`, ni `settings.json`**. Sans le
   `mv`, ton `CLAUDE.md` à l'ancien format n'est **pas** remplacé, même avec
   `--force` : l'installeur ne crée pas `PROJECT.md` et réaffiche ces
   instructions.
3. **Reporte dans `PROJECT.md`** ce que `CLAUDE.md.old` contenait de propre au
   projet : références, stack, structure, tableau `Commandes`, approbation
   avant merge, garde-fou n°6, `⚖️ Principes de ce projet`, chemins sensibles,
   et la section « 🥇 Règle d'or — orchestration par le Lead » si `/myteam` en
   a ajouté une. Une règle produit que tu avais supprimée devient une ligne de
   `Dérogations`, avec sa raison. Claude le fait très bien :
   *« Reporte dans PROJECT.md tout ce que CLAUDE.md.old a de propre au
   projet. »* Puis supprime `CLAUDE.md.old`.
4. **Corrige `AGENTS.md`** : celui d'un projet existant renvoie encore au
   « tableau Commandes de `CLAUDE.md` » et à `CLAUDE.md` pour le « quoi ». Le
   kit ne réécrit pas ce fichier — remplace ces mentions par `PROJECT.md`.
5. **Relance la session Claude Code.**

Ensuite, pour toute version future : `./install.sh <cible> --update`, sans
`--force`.

## [0.6.0] — 2026-09-17

Le kit savait lancer un produit et écrire du code en sécurité. Il ne savait pas
dire si le code écrit correspondait à ce qui avait été spécifié, ni empêcher
une règle du projet de se faire oublier en cours de route. Cinq emprunts au
*Spec-Driven Development* de [github/spec-kit](https://github.com/github/spec-kit),
coulés dans le format du kit — sans son CLI Python, sans ses 45 intégrations et
sans ses quatre niveaux d'extensions.

### Ajouté

- **`/apex-converge`** (`core/commands/apex-converge.md`) — le manque le plus
  net du kit : rien ne relisait le code contre les specs. La command reprend
  chaque critère de chaque tâche, le confronte au code et **exige un chemin de
  fichier** pour tout verdict « fait » — sans preuve, c'est « absent ». Elle
  lance les commandes du projet, classe les écarts par cause (jamais commencé ·
  commencé pas fini · fait autrement · régression), rouvre les tâches
  manquantes en série `T9NN`, remet `specs/README.md` d'aplomb et rend un
  verdict **binaire** : convergé = tous les critères P1 faits **et** typecheck,
  lint, tests, build verts. Elle **n'écrit jamais de code** — un convergeur qui
  répare ce qu'il mesure ne mesure plus rien. Critère d'arrêt : trois tours
  maximum, pas de reboucle sans progrès, un écart qui résiste deux fois remonte
  à l'utilisateur. Rapports datés dans `specs/convergence/`.
- **`/saas-assess`** (`core/commands/saas-assess.md`) — évaluation d'idée en
  cinq temps (*intake → recherche → définition → mise en forme → décision*),
  un arrêt entre chacun, cinq fichiers dans `assessments/<slug>/`, et un verdict
  parmi **go / à clarifier / kill**. Le critère d'abandon s'écrit à l'étape 1,
  **avant** les résultats, et se relit à l'étape 5 — après, il serait renégocié.
  La phase de recherche **applique `saas-challenge-idea`** plutôt que de la
  dupliquer ; celle-ci reste appelable seule pour un avis franc sans trace
  écrite.
- **`core/rules/constitution.md`** — la méthode du contrôle constitutionnel :
  quatre verdicts (✅ · ⚠️ sous condition, qui devient une ligne du livrable ·
  ⛔ on n'écrit pas · ➖ sans objet), ce qu'on fait d'un conflit, et ce qui fait
  un bon principe de projet. La règle ne porte que la **méthode** : les règles
  elles-mêmes restent dans `CLAUDE.md`, seul fichier dont le chargement est
  garanti à chaque session.
- **Section `⚖️ Principes de ce projet`** dans `core/CLAUDE.md.template` — trois
  à sept principes vérifiables, arrêtés au moment de l'architecture, remplis par
  `/start` (étape 4b) depuis `ARCHI.md`. Avec les garde-fous et les règles
  produit, ils forment la **constitution du projet**.

### Modifié

- **`saas-create-prd`** — les fonctionnalités deviennent des **user stories
  priorisées P1/P2/P3**, chacune indépendamment testable, avec des scénarios
  d'acceptation *Given/When/Then* et les cas limites. Les critères de succès
  doivent dire **quoi, combien et mesuré comment** : un critère invérifiable se
  fait refuser, parce que c'est lui que `/apex-converge` ira chercher. Chaque
  exigence fonctionnelle nomme la story qu'elle sert.
- **`saas-create-tasks`** — découpage **par user story, plus par couche
  technique** : Setup → Foundational → US1 (P1) → US2 → US3 → Polish, avec un
  point de contrôle démontrable en fin de phase US1. Les tâches passent de
  `NN-nom.md` à **`T0NN-nom.md`** et portent leur story, leur phase, ce qu'elles
  couvrent et leurs fichiers partagés. Marqueur `[P]` accordé sur un seul test —
  aucun fichier en commun, aucune dépendance — ce dont `apex -m` se sert pour
  assigner les tâches. La série `T9xx` est réservée à `/apex-converge`.
- **`saas-create-architecture`** — lit les priorités des user stories (rien
  n'est sur-dimensionné pour une story P3) et les critères mesurables comme de
  vraies contraintes. Nouvelle phase 4b : contrôle constitutionnel **avant**
  d'écrire `ARCHI.md`, là où se décident la région de chaque service, le
  sous-traitant LLM, l'endroit où vit l'isolation multi-tenant et la testabilité
  de la logique métier. Produit en plus la section `Project Principles`.
- **`apex`, étape 02 (plan)** — contrôle constitutionnel avant que le plan soit
  figé. Un ⚠️ devient un changement de fichier planifié, pas une note ; un ⛔
  bloque le passage à l'étape 03, **même en `auto`** : `-a` renonce aux
  confirmations, pas aux garde-fous.
- **`/start`** — l'étape 1 est désormais `saas-assess` ; seul un **go** ouvre
  l'étape 2. Nouvelle porte d'entrée dans le tableau : une décision `go`
  existante fait démarrer au PRD. L'étape 4b remplit aussi
  `⚖️ Principes de ce projet`. La restitution finale pointe sur
  `/apex-converge`.
- **`core/rules/routing.md`** — le pipeline gagne une étape 6 (convergence) et
  une section sur le contrôle constitutionnel, avec sa limite explicite : **la
  voie directe n'y passe pas**. Le sur-contrôle se fait désactiver aussi vite
  que le sur-routage.
- **`core/CLAUDE.md.template`** — la convergence entre dans le routage comme une
  *mesure*, pas comme une voie. Le contrôle constitutionnel est décrit sous les
  règles produit.
- `README.md`, `tuto.md` (9 étapes au lieu de 8), `core/GUARDRAILS.md` mis à
  jour. Le kit passe de 12 à **15 commands**.

### Mise à jour d'un projet déjà installé

`install.sh` copie les nouveaux fichiers sans écraser les tiens. Relance-le,
puis fais les trois choses qu'il ne peut pas faire :

```bash
./install.sh /chemin/vers/le/projet
```

1. **Les commands et rules existantes ne sont pas écrasées** (`saas-create-prd`,
   `saas-create-tasks`, `saas-create-architecture`, `start`, `routing.md` et
   l'étape `step-02-plan.md` d'apex). Pour prendre les versions 0.6.0 :
   `./install.sh <cible> --force` — **relis ton diff après**, `--force` écrase
   aussi tes adaptations locales. `apex-converge.md`, `saas-assess.md` et
   `constitution.md` sont nouveaux : ils arrivent sans `--force`.
2. **Ajoute la section `⚖️ Principes de ce projet`** dans le `CLAUDE.md` du
   projet, juste après les règles produit — recopie-la depuis
   `core/CLAUDE.md.template`. Sans elle, le contrôle constitutionnel n'a que
   les règles génériques à lire.
3. **Les tâches déjà écrites en `NN-nom.md` n'ont pas besoin d'être renommées.**
   `/apex-converge` lit ce qu'il trouve dans `specs/01-mvp/`. Le format `T0NN`
   ne s'applique qu'aux découpages générés à partir de maintenant — le seul
   point à respecter est de **ne pas utiliser la série `T9xx`**, réservée aux
   tâches rouvertes par la convergence.

## [0.5.0] — 2026-08-27

Remplir `CLAUDE.md` à la main à chaque projet, c'était retaper les mêmes règles
et recopier une stack que la machine venait de décider.

### Ajouté

- **8 règles produit pré-écrites** dans `core/CLAUDE.md.template`, section
  « 📐 Règles produit » : français, responsive mobile-first, accessibilité AA,
  RGPD, hébergement UE, aucune donnée client réelle en dev, isolation
  multi-tenant, tests sur la logique métier. **Plus de placeholder à remplir** :
  ce sont des arbitrages déjà pris, valables pour tout projet.
- **`core/rules/produit.md`** — ce que chacune veut dire concrètement, pour
  qu'on n'ait pas à l'interpréter au moment d'écrire le code : le plancher à
  320 px, les cibles tactiles à 44 px, le contraste 4,5:1 valable aussi en
  `hover` et `disabled`, l'interdiction de la donnée personnelle dans les logs,
  le LLM comme sous-traitant, le cloisonnement en base plutôt qu'en applicatif.

### Modifié

- **`/start` remplit lui-même `CLAUDE.md`** en fin de pipeline (étape 4b) :
  `Stack` et `Structure` dérivées d'`ARCHI.md`, titres des trois fichiers,
  chemins sensibles. Il ne touche pas au tableau `Commandes` — il n'y a pas
  encore de manifeste à lire. Il **signale** les règles produit qui ne
  s'appliquent manifestement pas au projet, sans les supprimer : c'est la
  décision de l'utilisateur.
- Le garde-fou n° 6 devient le **seul** emplacement à remplir : la contrainte
  propre à ce projet, à supprimer s'il n'y en a pas.
- `tuto.md` passe de 8 à **7 étapes** — l'ancienne étape 4 (remplir Stack et
  Structure à la main) n'a plus lieu d'être.

### Mise à jour d'un projet déjà installé

`./install.sh <cible>` apporte `rules/produit.md`. La section « 📐 Règles
produit » vit dans `CLAUDE.md`, jamais écrasé : à recopier depuis
`core/CLAUDE.md.template`, juste après la section « 🥇 Garde-fous ».

## [0.4.0] — 2026-08-26

Un projet installé n'avait qu'un `CLAUDE.md`, et chaque action demandait une
confirmation. Cette version donne au projet ses trois fichiers de tête et
l'autonomie qui va avec — encadrée par des refus durs plutôt que par des
questions.

### Ajouté

- **`core/AGENTS.md.template`** — le contrat d'autonomie livré au projet :
  se relire (typecheck, lint, tests, build verts avant de rendre, puis relire
  son diff), regarder avant de supprimer (ouvrir le contenu, annoncer ce qui
  disparaît), ne jamais toucher `main` (les branches sont le travail d'apex),
  et la règle des secrets — **lisibles, jamais ressortis** : pas de valeur en
  dur, pas de valeur recopiée dans un commit ou un log, tout passe par une
  variable d'environnement dont seul le **nom** va dans `.env.example`.
- **`core/MEMORY.md.template`** — décisions techniques et leur pourquoi, pièges
  déjà payés, contraintes externes, à ne pas refaire. Avec la règle de tri
  (« encore vrai la semaine prochaine, et utile à quelqu'un d'autre ? ») et des
  exemples en commentaire.
- **Permissions dans `core/settings.json`** — `defaultMode: acceptEdits`, allow
  sur Bash, Edit, Write, Read, Glob, Grep : plus aucune confirmation en
  pratique. Et **18 règles `deny`** qui bloquent en dur les suppressions
  destructrices (`rm -rf` et ses variantes, `git clean -fdx`,
  `git reset --hard`, `truncate`, `shred`, `dd`) et la réécriture d'historique
  (`git push --force`, `--delete`, `filter-branch`, `reflog expire`).
- **`AGENTS.md` et `MEMORY.md` à la racine de MyFramework** — le kit est
  lui-même un projet en développement. Le `MEMORY.md` est amorcé avec les sept
  décisions de conception et les cinq pièges réellement payés pendant sa
  construction.

### Modifié

- `core/CLAUDE.md.template` — relie `AGENTS.md` et `MEMORY.md` dès la section
  Références, gagne une section « Autonomie — ce qu'elle implique » (les trois
  obligations qui remplacent les confirmations), et le garde-fou n° 5 sur les
  secrets devient explicite sur le lire/ressortir.
- `install.sh` pose les trois fichiers, et son message final rappelle que les
  permissions comme les hooks ne sont lus **qu'au démarrage** de la session.
- Le message affiché quand un `settings.json` existe déjà mentionne maintenant
  les permissions, pas seulement le hook.

### Mise à jour d'un projet déjà installé

`./install.sh <cible>` ajoute `AGENTS.md` et `MEMORY.md` s'ils n'existent pas.
En revanche `.claude/settings.json` n'est **jamais** écrasé : l'installeur
affiche le bloc `permissions` à fusionner à la main. Puis **relance la session**
— permissions et hooks ne sont lus qu'au démarrage.

## [0.3.0] — 2026-08-26

Les commands ne s'auto-invoquant jamais, la chaîne produit n'était utilisable
qu'en tapant quatre commands dans le bon ordre, de mémoire. Et `apex -m`
ignorait purement et simplement les agents créés pour le projet.

### Corrigé

- **La détection des commandes ne remplit plus que les trous.** Elle écrasait
  le tableau *Commandes* à chaque `install.sh`, y compris les lignes saisies à
  la main. Désormais une ligne sans placeholder est conservée telle quelle, et
  le rapport dit combien ont été gardées. Conséquence utile : on peut relancer
  `./install.sh <cible>` **après** avoir scaffoldé le projet pour récupérer les
  commandes détectées — sur un repo encore vide, il n'y a rien à détecter.

### Ajouté

- **`tuto.md`** — tutoriel pas à pas pour lancer un projet de zéro : les 8
  étapes, les commandes exactes, ce qu'on remplit dans `CLAUDE.md` et à quel
  moment, un exemple fil rouge, un tableau de dépannage. Écrit pour que
  quelqu'un qui n'a jamais vu le kit sache quoi taper.
- **`/start`** — chef d'orchestre du pipeline produit : idée → PRD →
  architecture → tâches, avec un point d'arrêt entre chaque étape. Il détecte
  ce qui existe déjà (`PRD.md`, `ARCHI.md`, `specs/`) et entre au bon maillon
  plutôt que de réécrire. Il s'arrête si l'étape 1 démolit l'idée, et ne
  déborde jamais sur l'implémentation.

### Modifié

- **`apex -m` utilise désormais les agents du projet.** `step-03-execute-teams`
  gagne un **Mode A** : si `.claude/agents/<prefix>-lead.md` existe, apex lit
  les `strict_boundaries` de chaque spécialiste et assigne chaque tâche à celui
  qui possède les fichiers concernés — au lieu de spawner des `implementer`
  génériques. Le Mode B (Agent Teams générique) devient le repli, et il est
  explicitement marqué comme dépendant de
  `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1`, que ce kit ne pose pas : activer une
  fonctionnalité expérimentale est la décision du propriétaire du projet. Sans
  agents ni drapeau, repli sur l'exécution séquentielle.
- **`create-agent-team` → `/myteam`.** Nom raccourci, références propagées dans
  le dispatcher, `routing.md`, `saas-create-tasks` et le README.
- **Description d'apex resserrée** (699 car.) : elle dit maintenant ce pour quoi
  il ne faut **pas** l'appeler — un fichier unique, un renommage, une typo, une
  question — et qu'il corrige un bug nommé sans savoir en chercher. Elle
  renvoie vers `/start` et `/myteam` pour ce qui n'est pas de son ressort.
- **`routing.md`** documente les deux façons de mettre les agents au travail :
  directement via la règle d'orchestration ancrée dans `CLAUDE.md`, ou via
  `apex -m` quand on veut les étapes d'apex autour.

### Mise à jour d'un projet déjà installé

`./install.sh <cible>` apporte `/start`, `/myteam` et le nouvel apex. Deux
gestes restent manuels :

```bash
rm .claude/commands/create-agent-team.md   # remplacé par myteam.md
```

et recopier la section « 🧭 Routage » du template dans le `CLAUDE.md` du projet
— l'installeur ne l'écrase jamais.

## [0.2.0] — 2026-08-26

Le kit ne se déclenchait pas tout seul : les commands n'auto-partent jamais, et
rien dans le fichier toujours chargé ne pointait vers apex. Cette version ajoute
la couche de routage qui manquait.

### Ajouté

- **Dispatcher dans `core/CLAUDE.md.template`** — placé là, et non dans une
  rule, parce que c'est le seul fichier dont le chargement est garanti à chaque
  session. Il tient en **deux règles et deux préalables** :
  - la demande est petite et localisée → voie directe, sans workflow. C'est le
    cas le plus fréquent, et c'est la branche par défaut ;
  - sinon → `apex`, avec les flags choisis selon la situation ;
  - préalable, si on lance un produit sans PRD → la chaîne `saas-*` d'abord ;
  - préalable, si le projet est gros et `.claude/agents/` vide →
    `/create-agent-team` une fois, ce qui rend `apex -m` utilisable.
- **Séquence de diagnostic** pour un symptôme sans bug identifié — reproduction,
  erreurs réelles, puis apex. Comble le trou du pilier « résolution de bug » :
  apex corrige un bug nommé, il n'en cherche pas.
- **`core/rules/routing.md`** — le détail lu à la demande : signaux qui font
  basculer vers apex, choix des flags par situation, pipeline produit avec ses
  conditions de saut, séquence de diagnostic, six cas limites, et
  l'interdiction de mettre `-a` de sa propre initiative.

- **`core/hooks/detect-commands.py`** — détecte les commandes du projet
  (`package.json` avec le bon runner npm/pnpm/yarn/bun, `Makefile`,
  `pyproject.toml`, `Cargo.toml`) et pré-remplit le tableau *Commandes* de
  `CLAUDE.md` à l'installation. Ce qu'il ne trouve pas reste un placeholder
  explicite : un faux nom de commande est pire qu'un trou, parce que Claude
  croirait valider. C'est le tableau que lit `apex` à son `step-04-validate` —
  non rempli, la validation est décorative.

### Notes de conception

- **La voie directe est la branche par défaut, pas une exception.** Un
  dispatcher qui envoie tout dans apex transforme une correction de typo en
  workflow de 10 étapes ; il se fait désactiver en trois jours. Le sur-routage
  est le mode d'échec numéro un, et il n'est pas symétrique du sous-routage :
  partir sur apex pour rien, c'est un coût déjà payé.
- **`create-agent-team` n'est pas une voie d'exécution.** Il ne produit ni
  document ni code, mais des agents. C'est un préalable qu'on exécute une fois
  par projet, pas une alternative à `apex`.
- **Détecter plutôt que rappeler.** Le tableau *Commandes* était documenté
  comme « à remplir à la main », et donc oublié. Même principe que le hook
  git : un mécanisme qui s'exécute bat une consigne qu'il faut penser à suivre.
- **Les défauts globaux d'apex restent tous à `false`.** C'est le dispatcher
  qui choisit les flags selon la situation, plutôt qu'un défaut unique qui
  imposerait une revue adverse à chaque petite correction.

### Corrigé

- `README.md` présentait les étapes 05→08 d'apex comme « la boucle de
  résolution de bug ». Vrai pour un bug décrit, faux pour « trouve les bugs » —
  `step-05-examine` a `prev_step: step-04-validate`, c'est une revue du code
  qu'apex vient d'écrire, pas une chasse dans le repo.

### Mise à jour d'un projet déjà installé

Le dispatcher vit dans `CLAUDE.md`, que l'installeur n'écrase jamais — un projet
existant ne le recevra pas tout seul. Deux options :

```bash
# voir ce qui changerait
diff <(sed -n '/## 🧭 Routage/,/## 🥇 Garde-fous/p' MyFramework/core/CLAUDE.md.template) /dev/null

# puis recopier la section « 🧭 Routage » dans le CLAUDE.md du projet,
# juste avant la section « 🥇 Garde-fous »
```

`rules/routing.md`, lui, s'installe tout seul au prochain `./install.sh <cible>`.

## [0.1.0] — 2026-08-26

Première version. Extraction du kit dev hors de `MyRevOps/`, restructuré en
noyau installable + modules.

### Ajouté

- `install.sh` — installation dans un repo cible, idempotente et non
  destructive. Refuse d'écraser un `.claude/settings.json` existant et affiche
  le bloc `hooks` à recopier. Options `-m/--module`, `--list`, `-f/--force`.
- `core/skills/apex/` — moteur de workflow APEX, 10 étapes, agents parallèles,
  revue adverse.
- `core/commands/` — 11 commands `saas-*` (pipeline idée → PRD → architecture →
  tâches, plus pricing, domaine, landing, légal, logos) et
  `create-agent-team`.
- `core/` socle — `CLAUDE.md.template`, `settings.json`,
  `hooks/git-guardrail.py` (29 cas de test), `rules/git-pr.md`,
  `rules/tickets.md`.
- `modules/hubspot-app-builder/` — développement d'apps HubSpot, installable
  via `-m`.

### Corrigé

- `hubspot-app-builder` déclarait `version:` à la racine du frontmatter au
  lieu de `metadata.version:`, ce que le standard Agent Skills refuse.
- `core/GUARDRAILS.md` documentait une installation par `cp` manuel depuis un
  chemin `~/MySkills/…` qui n'existe plus ; remplacée par `install.sh`.

### Mise à jour d'un projet déjà installé

Sans objet — première version.
