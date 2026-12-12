# MyFramework — le guide pour tous

Ce guide explique, sans jargon, **tout ce que tu peux faire avec MyFramework**.
Pas besoin de savoir coder pour le lire. Pour la version technique, voir
[`README.md`](README.md) ; pour lancer un projet pas à pas, voir
[`tuto.md`](tuto.md).

---

## En une phrase

MyFramework est une **boîte à outils pour Claude Code**, l'assistant qui écrit
du code. Une fois installée dans un projet, elle donne à Claude une méthode de
travail, des commandes prêtes à l'emploi et des règles de sécurité — un peu
comme un **manuel de l'employé** qu'on remet à un nouveau collaborateur très
rapide mais qui ne connaît pas encore la maison.

Sans elle, Claude fait de son mieux, au cas par cas. Avec elle, il suit
toujours les mêmes étapes, vérifie son travail et ne fait pas de bêtise
irréversible.

---

## Les mots à connaître

| Mot | Ce que ça veut dire |
|---|---|
| **Claude Code** | L'assistant IA qui lit et écrit le code de ton projet. Tu lui parles en français, comme à un collègue. |
| **Projet** | Le dossier qui contient ton application (site, logiciel, outil…). |
| **Commande** | Un mot qui commence par `/` que tu tapes à Claude, par exemple `/start`. Chaque commande déclenche une mission précise. |
| **PRD** | Le *cahier des charges* : ce que le produit doit faire, pour qui, et comment on saura qu'il est réussi. |
| **Architecture** | Le *plan de construction* technique : quelles briques, comment elles s'assemblent. |
| **Tâche** | Un petit morceau de travail, assez petit pour être fait en une fois. |
| **MVP** | La première version utilisable du produit, avec seulement l'essentiel. |
| **Branche `main`** | La version officielle du code. On n'y touche jamais directement : on travaille à côté, puis on fait valider. |
| **Agent** | Une « copie » de Claude spécialisée sur une partie du projet. Plusieurs agents peuvent travailler en même temps. |

---

## Comment ça marche au quotidien

**Tu n'as pas besoin de retenir les commandes.** Tu peux simplement dire à
Claude ce que tu veux, en langage normal. Le kit lui apprend à choisir
lui-même la bonne façon de faire (voir [L'aiguillage
automatique](#9--laiguillage-automatique)).

Les commandes sont là pour quand tu veux **forcer** une mission précise.

---

## 1 — Installer le kit dans un projet

**À quoi ça sert :** équiper un projet avec toute la boîte à outils.

**Comment :** une seule commande, lancée une fois :

```bash
~/MyFramework/install.sh .
```

Le point `.` veut dire « ici, dans le dossier où je suis ».

**Ce qu'il faut savoir :**
- L'installation **n'efface jamais rien** de ce qui existe déjà.
- On peut la relancer sans risque, autant de fois qu'on veut.
- Après l'installation, il faut **fermer et rouvrir Claude Code** pour qu'il
  prenne en compte les nouvelles règles.
- Pour voir les modules optionnels disponibles : `install.sh --list`.

---

## 2 — Tester une idée avant de se lancer

Avant de dépenser du temps et de l'argent, on vérifie que l'idée tient la
route.

### `/saas-assess` — l'évaluation complète

Claude passe ton idée au crible en **5 étapes**, en s'arrêtant à chaque fois
pour que tu valides :

1. **Comprendre** l'idée (pour qui, quel problème).
2. **Rechercher** : concurrents, marché, ce qui existe déjà.
3. **Définir** précisément ce que serait le produit.
4. **Mettre en forme** le tout.
5. **Décider**, avec l'une de ces trois réponses :
   - ✅ **Go** — on y va.
   - ❓ **À clarifier** — il manque une info précise, et Claude dit comment
     l'obtenir.
   - ❌ **Kill** — on abandonne, en écrivant pourquoi et ce qui ferait changer
     d'avis.

Tout est gardé par écrit. Six mois plus tard, tu sais encore pourquoi tu as
dit oui ou non.

### `/saas-challenge-idea` — l'avis franc

Une version courte : Claude fait une recherche sur la concurrence et te donne
un **avis honnête, sans langue de bois**, sur ton idée.

---

## 3 — Lancer un produit de A à Z : `/start`

**C'est la commande principale.** Tu donnes ton idée en une ou deux phrases,
et Claude enchaîne tout le travail de préparation :

```
/start une appli pour que les coiffeurs gèrent leurs rendez-vous
```

| Étape | Ce que Claude produit | Pour toi, ça veut dire |
|---|---|---|
| 1. Évaluation | Dossier `assessments/` | Est-ce que l'idée vaut le coup ? |
| 2. Cahier des charges | `PRD.md` | Ce que le produit fera, classé par priorité |
| 3. Plan de construction | `ARCHI.md` | Comment il sera construit techniquement |
| 4. Liste des tâches | Dossier `specs/` | Le travail découpé en petits morceaux |

**Claude s'arrête entre chaque étape** pour que tu relises et valides. Rien ne
part sans ton accord.

**Bon à savoir :**
- Si une étape est déjà faite (par exemple, tu as déjà un PRD), Claude ne la
  refait pas : il reprend là où tu en es.
- Chaque étape peut aussi être lancée seule :
  `/saas-create-prd`, `/saas-create-architecture`, `/saas-create-tasks`.

**Ce qui rend le PRD solide :**
- Les fonctionnalités sont classées **P1** (indispensable pour le MVP, 3
  maximum), **P2** (important) et **P3** (bonus).
- Chaque objectif doit être **mesurable**. « Les utilisateurs vont adorer »
  est refusé ; « 80 % des inscrits prennent un rendez-vous la première
  semaine » est accepté.

**Ce qui rend les tâches utiles :** elles sont découpées **par fonctionnalité
visible**, pas par couche technique. Résultat : dès que les tâches de la
première fonctionnalité sont finies, tu as **quelque chose d'utilisable**, au
lieu d'attendre la toute fin.

---

## 4 — Préparer le lancement commercial

Une série de commandes pour tout ce qui entoure le produit. Chacune peut être
lancée quand tu veux.

| Commande | Ce qu'elle fait |
|---|---|
| `/saas-define-pricing` | Propose une **grille de prix**, après avoir étudié les prix des concurrents et la valeur apportée. |
| `/saas-find-domain-name` | Trouve des **noms de domaine** (l'adresse du site, ex. `monappli.fr`) et vérifie s'ils sont libres. |
| `/saas-create-headline` | Écrit des **titres accrocheurs** pour la page d'accueil. |
| `/saas-create-landing-copywritting` | Rédige **tous les textes** de la page de présentation, pensés pour convaincre. |
| `/saas-implement-landing-page` | **Construit** la page de présentation elle-même, prête à mettre en ligne. |
| `/saas-create-logos` | Dessine **20 propositions de logo** et les présente sur une page pour comparer. |
| `/saas-create-legals-docs` | Rédige la **politique de confidentialité** et les **conditions d'utilisation**, conformes au RGPD. |

> ⚠️ Les documents juridiques sont une très bonne base, mais ils doivent être
> relus par un professionnel avant publication.

---

## 5 — Construire et corriger le code : `apex`

**À quoi ça sert :** réaliser une tâche de développement proprement — ajouter
une fonctionnalité, corriger un bug connu, réorganiser du code.

**Comment :** tu nommes la tâche, Claude fait le reste.

```
/apex ajouter la connexion avec Google
/apex corriger le bug du panier qui se vide
```

**Ce que fait Claude, dans l'ordre :**

1. **Analyser** — il lit le code concerné pour comprendre l'existant.
2. **Planifier** — il écrit la liste précise des fichiers à modifier et
   comment.
3. **Exécuter** — il écrit le code.
4. **Vérifier** — il lance lui-même les contrôles automatiques (tests,
   vérifications) et corrige ce qui ne passe pas.

C'est la différence avec un assistant « normal » : **il ne s'arrête pas à
« j'ai écrit le code »**, il vérifie que ça marche.

### Les options d'apex

On peut ajouter des lettres après `/apex` pour changer son comportement :

| Option | En clair |
|---|---|
| `-a` | **Autonome** : Claude ne demande pas de confirmation à chaque étape. Les règles de sécurité restent actives. |
| `-x` | **Relecture critique** : une seconde passe où Claude cherche activement les failles de son propre travail. |
| `-s` | **Sauvegarde** : garde un compte-rendu écrit de chaque étape. |
| `-t` | **Tests** : écrit aussi des tests automatiques pour le nouveau code. |
| `-e` | **Économie** : travaille plus sobrement, pour consommer moins. |
| `-b` | **Branche** : travaille à côté de la version officielle, jamais dessus. |
| `-pr` | **Demande de validation** : à la fin, prépare une demande de relecture du code (une « pull request »). |
| `-k` | **Découpage** : découpe le travail en sous-tâches avec leur ordre. |
| `-m` | **Équipe** : plusieurs agents travaillent en parallèle (voir section 6). |
| `-r` | **Reprendre** une tâche interrompue. |
| `-i` | **Menu** : choisir les options dans un menu plutôt que de les taper. |

Exemple : `/apex -a -x -s ajouter la connexion avec Google` = en autonomie,
avec relecture critique, et compte-rendu sauvegardé.

### Ce qu'apex ne fait pas

- **Il ne part pas à la chasse aux bugs.** Si tu dis « regarde ce qui ne
  marche pas », Claude commence par reproduire le problème et trouver sa
  cause. Apex n'intervient qu'ensuite, sur un bug identifié.
- **Il ne développe pas tout le projet d'un coup.** Une tâche = un apex.

---

## 6 — Une équipe d'agents : `/myteam`

**À quoi ça sert :** pour un gros projet, faire travailler **plusieurs Claude
en même temps**, chacun sur sa partie.

**Comment :** tape `/myteam`. Claude te pose des questions sur ton projet, puis
crée une équipe :

- **Un chef d'équipe** (le « lead ») — il répartit le travail mais **n'écrit
  jamais de code lui-même**.
- **Des spécialistes** — chacun a son territoire (par exemple : l'affichage,
  la base de données, les paiements) et **n'a pas le droit de toucher aux
  fichiers des autres**. Ça évite qu'ils se marchent dessus.

Une fois l'équipe créée, elle se met au travail toute seule quand tu demandes
quelque chose : le chef reçoit la demande et la confie au bon spécialiste.

> 💡 À faire **après** que le projet a un peu de code : il faut quelque chose
> à répartir.

---

## 7 — Vérifier que c'est vraiment fini : `/apex-converge`

**À quoi ça sert :** répondre honnêtement à la question « **est-ce que tout ce
qui était prévu a vraiment été fait ?** »

Une case cochée dans une liste ne prouve rien. Cette commande reprend
**chaque objectif de chaque tâche** et va vérifier dans le code s'il est
réellement là. Pour dire « fait », Claude doit montrer **où** c'est fait —
sinon, c'est compté comme « absent ».

**Le résultat est binaire :**
- ✅ **Convergé** : toutes les fonctionnalités indispensables (P1) sont faites
  **et** tous les contrôles automatiques passent.
- ❌ **Non convergé** : les tâches manquantes sont **rouvertes** et listées,
  pour être reprises avec apex.

Il n'existe pas de « fini à 95 % ».

**Bon à savoir :**
- Cette commande **ne corrige rien elle-même** : elle mesure. Un contrôleur
  qui corrige ce qu'il contrôle ne contrôle plus rien.
- Elle s'arrête après **3 tours**. Si un même problème revient trop souvent,
  c'est que la tâche était mal décrite : elle te le signale au lieu de tourner
  en rond.

---

## 8 — Les règles du projet (la « constitution »)

Chaque projet a ses règles de base, écrites dans les fichiers `CLAUDE.md` (les
règles communes à tous les projets) et `PROJECT.md` (celles de ton projet), que
Claude relit à chaque session. Elles réunissent trois choses :
les garde-fous de sécurité, les 8 règles produit ci-dessous, et les règles
propres à ton projet.

### Les 8 règles produit, appliquées par défaut

1. **Français** — l'application est en français.
2. **Mobile d'abord** — elle s'affiche bien sur téléphone, tablette et
   ordinateur.
3. **Accessibilité** — utilisable par les personnes en situation de handicap
   (malvoyants, navigation au clavier…).
4. **RGPD** — respect de la loi européenne sur les données personnelles.
5. **Données en Europe** — l'hébergement et les données restent dans l'Union
   européenne.
6. **Pas de vraies données clients pendant le développement** — on travaille
   avec des données fictives.
7. **Séparation des clients** — un client ne peut jamais voir les données
   d'un autre.
8. **Tests** — les calculs et règles importantes sont vérifiés automatiquement.

### Quand Claude les vérifie

À quatre moments clés : avant d'écrire le cahier des charges, avant le plan de
construction, avant la liste des tâches, et avant d'écrire du code. Pour
chaque règle, il note :

| | |
|---|---|
| ✅ | Conforme |
| ⚠️ | Conforme **à condition** de faire quelque chose — qui est alors ajouté au travail |
| ⛔ | **Non conforme** — Claude s'arrête et te demande quoi faire |
| ➖ | Pas concerné à cette étape |

Un ⛔ arrête Claude **même en mode autonome**. Tu peux changer une règle (en
écrivant pourquoi), mais Claude ne peut pas la contourner.

Pour les petites demandes (corriger une faute de frappe…), aucune
vérification : ce serait une perte de temps.

---

## 9 — L'aiguillage automatique

**À quoi ça sert :** que tu n'aies pas à choisir la bonne méthode toi-même.

Quand tu fais une demande, Claude se pose une seule question : **est-ce petit
et précis ?**

- **Oui** (une faute de frappe, renommer quelque chose, une question) → il le
  fait **directement**, sans procédure. C'est le cas le plus fréquent.
- **Non** → il utilise **apex**, avec les bonnes options.

Et deux cas particuliers :
- Tu veux lancer un **nouveau produit** sans cahier des charges → il te
  propose d'abord `/start`.
- Tu as un **gros projet** sans équipe d'agents → il te propose `/myteam`.

Sa règle d'or : **entre deux méthodes, prendre la plus légère et proposer la
plus lourde.** Il ne déclenche pas dix étapes pour corriger une virgule.

---

## 10 — Les garde-fous de sécurité

Le kit empêche Claude de faire des choses **graves et irréversibles**, même
par erreur. Ces protections sont **automatiques** : elles ne dépendent pas de
la bonne volonté de Claude.

**Ce qui est bloqué :**
- **Modifier directement la version officielle** du code (`main`). Claude doit
  toujours travailler à côté et faire valider.
- **Écraser l'historique** du code ou **supprimer** des versions sur le
  serveur.
- **Supprimer en masse** des fichiers ou des dossiers.
- **Effacer définitivement** des données ou un disque.
- **Les messages d'enregistrement mal formés** : chaque enregistrement du code
  doit dire clairement de quel type de changement il s'agit (correction,
  nouveauté…).

**Ce qui reste autorisé sans demander :** lire, écrire et modifier les fichiers
du projet, lancer des commandes courantes. Claude travaille vite, mais dans un
périmètre sûr.

**Le contrat d'autonomie** (fichier `AGENTS.md`) ajoute des règles de conduite :
se relire, regarder avant de supprimer, et **ne jamais afficher un mot de passe
ou une clé secrète**, même s'il peut la lire.

---

## 11 — La mémoire du projet

Claude ne se souvient pas d'une session à l'autre. Le fichier `MEMORY.md` sert
de **carnet de bord** : on y note les décisions importantes et **pourquoi**
on les a prises, ainsi que les pièges déjà rencontrés. Claude le consulte pour
ne pas refaire les mêmes erreurs.

---

## 12 — Module optionnel : applications HubSpot

En plus du kit de base, on peut ajouter des **modules** pour des besoins
précis. Il en existe un aujourd'hui :

**`hubspot-app-builder`** — pour créer des **applications pour HubSpot** (le
logiciel de gestion commerciale) : ajouter des encarts dans les fiches
clients, une page de réglages, récupérer des données, et préparer la
publication sur la boutique d'applications HubSpot.

```bash
~/MyFramework/install.sh . -m hubspot-app-builder
```

On ne l'installe que si le projet vise HubSpot : un outil inutile rend Claude
moins précis sur tous les autres.

---

## Le parcours type, du début à la fin

```
1. Installer le kit                 install.sh .  puis rouvrir Claude
2. Lancer le produit                /start <ton idée>
3. Construire la base               apex sur la première tâche
4. Réinstaller le kit               install.sh .  (il détecte maintenant le projet)
5. Créer l'équipe (si gros projet)  /myteam
6. Construire le reste              apex, une tâche à la fois
7. Vérifier que c'est fini          /apex-converge
8. Préparer le lancement            pricing, logo, page d'accueil, mentions légales
```

Le détail de chaque étape, avec les commandes exactes, est dans
[`tuto.md`](tuto.md).

---

## Ce que le kit ne fait pas

Pour être clair sur ses limites :

- **Il ne remplace pas ta relecture.** Claude s'arrête aux étapes clés pour
  que tu valides : prends le temps de lire.
- **Il ne devine pas ce que tu veux.** Plus ta demande est précise, meilleur
  est le résultat.
- **Il ne développe pas tout le projet en une seule commande.** On avance
  tâche par tâche.
- **Certaines règles sont des consignes, pas des blocages.** Les garde-fous de
  sécurité (section 10) sont automatiques ; les règles produit (section 8)
  sont des consignes que Claude suit, mais qu'il pourrait oublier. D'où
  l'importance de `/apex-converge` et de ta relecture.

---

## Récapitulatif de toutes les commandes

| Commande | En une ligne |
|---|---|
| `/start` | Lance un produit de A à Z : évaluation, cahier des charges, plan, tâches. |
| `/saas-assess` | Évalue une idée en 5 étapes et rend un verdict go / à clarifier / kill. |
| `/saas-challenge-idea` | Donne un avis franc sur une idée, après étude de la concurrence. |
| `/saas-create-prd` | Écrit le cahier des charges. |
| `/saas-create-architecture` | Écrit le plan de construction technique. |
| `/saas-create-tasks` | Découpe le travail en tâches. |
| `/apex` | Réalise une tâche de code : analyser, planifier, coder, vérifier. |
| `/apex-converge` | Vérifie que tout ce qui était prévu est vraiment fait. |
| `/myteam` | Crée une équipe d'agents spécialisés. |
| `/saas-define-pricing` | Propose une grille de prix. |
| `/saas-find-domain-name` | Trouve un nom de domaine disponible. |
| `/saas-create-headline` | Écrit des titres accrocheurs. |
| `/saas-create-landing-copywritting` | Rédige les textes de la page d'accueil. |
| `/saas-implement-landing-page` | Construit la page d'accueil. |
| `/saas-create-logos` | Propose 20 logos. |
| `/saas-create-legals-docs` | Rédige confidentialité et conditions d'utilisation. |
