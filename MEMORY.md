# MEMORY.md — MyFramework

Ce qui a été décidé pour le kit, et ce qui a déjà fait mal. Le suivi des
versions est dans [`CHANGELOG.md`](CHANGELOG.md) ; ici, on garde le **pourquoi**.

**La règle du tri** : est-ce que ce sera encore vrai la semaine prochaine, et
est-ce que quelqu'un d'autre en aurait besoin ? Deux oui, ça s'écrit.

---

## Décisions de conception

- **2026-08-26** — Le kit vit séparé du workspace métier `MyRevOps/`. Les deux
  ont des garde-fous incompatibles — isolation client d'un côté, pas-de-push et
  tests de l'autre — et surtout, chaque skill chargée en trop dégrade la
  sélection de skill de Claude sur toutes les autres.
- **2026-08-26** — `core/` contre `modules/` : le noyau atterrit dans tous les
  projets, un module s'installe à la demande. Dans le doute, c'est un module.
  Même raison — le coût d'une skill inutile n'est pas le disque, c'est le bruit
  de sélection.
- **2026-08-26** — Le dispatcher de routage vit dans `core/CLAUDE.md.template`,
  pas dans une rule. `CLAUDE.md` est le seul fichier dont le chargement est
  garanti à chaque session ; les `rules/` sont lues à la demande. Ce qui ne peut
  pas être raté va dans `CLAUDE.md`, le détail va dans les rules.
- **2026-08-26** — La voie directe est la **branche par défaut** du dispatcher,
  pas une exception. Un routeur qui envoie tout dans apex transforme une
  correction de typo en workflow de 10 étapes, et se fait désactiver en trois
  jours. Le sur-routage n'est pas symétrique du sous-routage : partir sur apex
  pour rien, c'est un coût déjà payé.
- **2026-08-26** — Les défauts globaux d'apex restent tous à `false`. C'est le
  dispatcher qui choisit les flags selon la situation, plutôt qu'un réglage
  unique qui imposerait une revue adverse à chaque correction mineure.
- **2026-08-26** — Détecter plutôt que rappeler. Le tableau *Commandes* était
  documenté « à remplir à la main », donc oublié — et un tableau vide rend la
  validation d'apex décorative. Même principe que le hook git : un mécanisme qui
  s'exécute bat une consigne qu'il faut penser à suivre.
- **2026-08-26** — Permissions ouvertes avec liste noire, plutôt que
  `bypassPermissions`. En bypass on perd aussi les refus ; avec
  `acceptEdits` + `allow` large + `deny` ciblé, on a le silence **et** les
  blocages durs sur l'irréversible.

---

## Pièges déjà payés

- **2026-08-26** — Un `: ` dans une `description` de frontmatter casse le YAML.
  Le scalaire nu ne l'accepte pas : la skill ne parse plus, donc ne se charge
  plus, **sans erreur visible**. Le linter bash ne le détecte pas, il lit en
  regex. Écrire la description entre guillemets doubles, sur une seule ligne —
  un bloc `>-` multi-lignes casserait le linter à son tour. **Payé deux fois**,
  dont une en resserrant la description d'apex juste après avoir documenté le
  piège.
- **2026-08-26** — `create-agent-team` calibrait son style sur
  `~/Projects/saas-konsole` et `~/Projects/Amaury-Ecommerce`, deux repos absents
  de la machine. Elle demandait donc à Claude de lire des fichiers inexistants,
  qui aurait improvisé sans le dire. D'où le contrôle de contamination, et la
  règle : tout fichier référencé doit exister après installation.
- **2026-08-26** — `apex -m` ignorait complètement les agents créés par
  `/myteam` : il spawnait `subagent_type: "implementer"` en dur, et le chemin
  `.claude/agents` n'apparaissait nulle part dans apex. Deux systèmes parallèles
  qui se croyaient complémentaires. Corrigé par le Mode A / Mode B.
- **2026-08-26** — La détection des commandes écrasait le tableau à chaque
  `install.sh`, y compris les lignes saisies à la main — ce qui contredisait la
  promesse « non destructif ». Une fonctionnalité de confort qui casse un
  invariant est une régression, même quand elle rend service.
- **2026-08-26** — L'index des tâches produit par `saas-create-tasks` s'appelle
  `specs/README.md`, pas `specs/01-mvp/00-overview.md`. Le mauvais nom était
  passé dans `/start` **et** dans `tuto.md` avant vérification. Toujours ouvrir
  la command pour lire le nom réel du fichier qu'elle écrit.

---

## À ne pas refaire

- **Ne pas ajouter de skill au noyau « parce qu'elle peut servir ».** Chacune
  se dispute la sélection avec les autres, dans tous les projets installés. Le
  bon réflexe est le module.
- **Ne pas remplacer une consigne par une consigne plus insistante.** Quand
  quelque chose est systématiquement oublié, la réponse est un mécanisme —
  hook, détection, valeur par défaut — pas une phrase en gras de plus.
- **Ne pas activer une fonctionnalité expérimentale à la place de
  l'utilisateur.** `apex -m` en mode générique demande
  `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1` : le kit ne pose pas ce drapeau,
  c'est la décision du propriétaire du projet.

---

## Contraintes connues

- **Les fichiers racine ne sont jamais écrasés** par `install.sh` :
  `CLAUDE.md`, `AGENTS.md`, `MEMORY.md`. Toute amélioration qui les touche
  n'atteindra pas les projets déjà installés sans un geste manuel, à documenter
  dans le `CHANGELOG`.
- **Une command ne s'auto-invoque jamais.** Seules les skills sont matchées sur
  leur `description`. Pour qu'un agent applique une command, il faut lui dire de
  lire le fichier et de le suivre.
- **La chaîne `saas-*` suppose Next.js et shadcn/ui** — surtout
  `saas-create-architecture` et `saas-implement-landing-page`. Sur une autre
  stack, la méthode reste valable, les choix techniques non.
