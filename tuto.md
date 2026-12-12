# Tuto — lancer un projet

Ce tuto te guide, **étape par étape, de zéro à un premier produit qui
tourne** : les commandes exactes à taper, et ce que tu dois faire entre
chacune. Pour comprendre à quoi sert chaque fonctionnalité, voir
[`DOCS.md`](DOCS.md) ; pour le détail technique, voir
[`README.md`](README.md).

Le kit est ici. Remplace ce chemin partout si tu l'as ailleurs :

```
~/MyFramework
```

---

## 1. Créer le projet et installer

```bash
mkdir mon-app && cd mon-app
git init -b main
~/MyFramework/install.sh .
```

Attends `OK — 38 cas` en fin de sortie.

> Le dossier est à l'intérieur d'un autre dépôt ? Ajoute-le au `.gitignore` du
> parent : `echo "mon-app/" >> ../.gitignore`

## 2. Ouvrir Claude dans le projet

**`Fichier → Ouvrir le dossier…` → ton projet.** Puis une nouvelle session.

> ⚠️ Dans VS Code, la session suit le **dossier ouvert**, pas ton terminal. Un
> nouveau chat dans la même fenêtre garde l'ancien dossier.

Accepte le hook quand Claude le demande.

**Vérifie :** `/help` doit lister `/start`, `/myteam`, `/apex-converge`.
Sinon `/status` → la ligne `cwd` doit pointer sur ton projet.

## 3. Nommer le projet

Remplace `<NOM DU PROJET>` en première ligne de **`PROJECT.md`**, **`AGENTS.md`**
et **`MEMORY.md`**. Demande-le à Claude, c'est plus rapide :

```
Mets "Relance" comme nom de projet dans PROJECT.md, AGENTS.md et MEMORY.md.
```

Le reste (`Stack`, `Structure`) sera rempli par `/start`. Le tableau
`Commandes`, à l'étape 6.

**Déjà écrit, rien à faire** : les 8 règles produit de `CLAUDE.md` — français,
responsive, accessibilité, RGPD, hébergement UE, pas de donnée client en dev,
isolation multi-tenant, tests sur la logique métier. Détail dans
`.claude/rules/produit.md`.

La section `⚖️ Principes de ce projet`, juste en dessous, reste vide pour
l'instant : `/start` la remplira à l'étape 4, depuis les décisions
d'architecture. Ces trois blocs forment la **constitution** du projet, relue
avant chaque livrable et avant chaque plan d'apex.

## 4. `/start`

```
/start Relance — un outil web qui repère les factures impayées et envoie des
relances automatiques par mail, pour les PME qui font ça à la main.

Stack imposée : SvelteKit + Tailwind, Supabase, Vercel.
```

Précise la stack si tu ne veux pas du défaut Next.js + shadcn.
Déjà décidé de construire ? Ajoute `Ne challenge pas l'idée, commence au PRD.`

**Il s'arrête entre chaque étape :**

```
1. Évaluation de l'idée → assessments/<slug>/, verdict go / à clarifier / kill
2. PRD                  → PRD.md
3. Architecture         → ARCHI.md
4. Découpage            → specs/01-mvp/T0NN-*.md + specs/README.md
```

L'étape 1 déroule cinq temps — cadrage, recherche, définition, mise en forme,
décision — et elle peut conclure **kill**. C'est un résultat, pas un échec : tu
viens d'économiser le reste. Seul un **go** ouvre l'étape 2.

L'étape PRD te pose des questions sur 5 sujets et n'écrit rien tant que tu n'as
pas répondu : problème et vision · utilisateurs · **user stories priorisées
P1/P2/P3** · mesure du succès · **ce que tu ne construis pas en v1**. Réponds
avec des chiffres : un critère de succès sans cible ni méthode de mesure se fait
refuser, et c'est voulu — c'est lui que `/apex-converge` ira vérifier.

L'étape 4 découpe **par user story**, pas par couche technique : Setup →
Foundational → US1 → US2 → US3 → Polish. Finir le groupe US1 te donne quelque
chose d'utilisable ; c'est là que tu peux t'arrêter si le temps manque.

À la fin, `/start` remplit aussi `Stack`, `Structure` et
`⚖️ Principes de ce projet` dans `PROJECT.md`. **Relis-les.**

## 5. Première tâche

Ouvre `specs/README.md`, prends la première tâche de la phase **Setup** :

```
/apex -x -b implémente specs/01-mvp/T001-initialisation-du-projet.md
```

| Option | Effet |
|---|---|
| `-x` | Revue adverse |
| `-b` | Crée une branche git |
| `-t` | Crée et lance les tests — à ajouter quand tu en as |

apex montre son plan avant d'écrire. Lis-le.

Vérifie que ça tourne : `npm install && npm run dev`

## 6. Réinstaller

Le tableau `Commandes` est encore vide — il n'y avait pas de `package.json` à
l'étape 1. **Tant qu'il l'est, apex croit valider et ne lance rien.**

```bash
~/MyFramework/install.sh .
```

Compare le résultat avec ton `package.json`. Ce qui reste en `<à remplir : …>`,
tu le remplis ou tu supprimes la ligne.

## 7. Équipe d'agents *(optionnel)*

Utile si plusieurs domaines séparés — front, API, base, auth. Inutile sur un
petit projet : saute l'étape.

```
/myteam
```

Il propose un découpage : vérifie qu'aucun dossier n'est oublié et qu'aucun
fichier n'appartient à deux agents. Rien d'autre à faire ensuite.

## 8. Le reste

**Une tâche = un apex.** « apex, développe le projet » n'existe pas.

```
/apex -x -t -b implémente specs/01-mvp/T002-schema-base-de-donnees.md
```

Ordre : les phases de `specs/README.md` (Setup → Foundational → US1 → US2 →
US3 → Polish), et à l'intérieur, les dépendances. Les tâches marquées `[P]`
d'une même phase peuvent tourner en parallèle — elles ne partagent aucun
fichier.

Entre chaque tâche :

```bash
npm run typecheck && npm run lint && npm run test
```

Et coche la tâche dans `specs/README.md`.

## 9. Vérifier que le MVP est vraiment fait

Quand la phase **US1** est censée être finie :

```
/apex-converge
```

Elle reprend chaque critère de chaque tâche et le confronte au code — un critère
« fait » sans chemin de fichier est compté comme absent. Puis elle rouvre les
tâches manquantes en série `T9NN`, remet les cases de `specs/README.md`
d'aplomb, et rend un verdict :

- **Convergé** — tous les critères P1 sont faits, et typecheck, lint, tests et
  build sont verts.
- **Non convergé** — la liste des tâches rouvertes. Tu retournes à l'étape 8
  avec elles, puis tu relances.

Elle n'écrit **aucun code** : c'est une mesure, pas une réparation. Et elle
s'arrête au bout de **trois tours** — si le même écart résiste trois fois, le
problème n'est plus dans l'exécution mais dans la spec, et c'est à toi de
trancher.

Le rapport reste dans `specs/convergence/<date>-convergence.md`.

---

## Si ça coince

| Symptôme | Quoi faire |
|---|---|
| `/start` absent de `/help` | `/status` → `cwd` doit être ton projet. Ouvre-le comme dossier VS Code |
| Le garde-fou ne bloque rien | La session a démarré avant l'installation. Relance-la, accepte le hook |
| Claude demande encore l'autorisation | Idem, sinon vérifie le bloc `permissions` de `.claude/settings.json` |
| Commande refusée sans explication | Elle est en liste noire. Regarde ce que tu allais supprimer |
| apex dit « tests OK » sans tests | Tableau `Commandes` vide → refais l'étape 6 |
| apex part sur une broutille | Sois précis. Pour une typo, ne lance pas apex |
| `/apex-converge` dit « rien à converger » | `specs/README.md` ou `specs/01-mvp/` manque — refais l'étape 4 |
| Tout est coché mais converge dit non | C'est exactement son travail. Les cases étaient optimistes, le rapport dit où |
| Claude propose de pousser sur `main` | Refuse |
| « regarde ce qui bug » ne donne rien | apex corrige un bug **nommé**. Donne le symptôme, la repro, l'erreur |

## Les quatre à ne pas rater

1. **Ouvrir Claude sur le dossier du projet** — sinon aucune commande n'existe.
2. **Refaire l'étape 6** — sinon apex valide dans le vide tout le projet.
3. **Une tâche = un apex.**
4. **Lancer l'étape 9 avant de dire que c'est fini** — une case cochée n'est pas
   une preuve.
