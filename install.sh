#!/usr/bin/env bash
#
# install.sh — Installe MyFramework dans un repo cible.
#
#   ./install.sh /chemin/vers/projet            # noyau
#   ./install.sh /chemin/vers/projet -m hubspot-app-builder
#   ./install.sh /chemin/vers/projet --update   # met à jour les fichiers du kit
#   ./install.sh --list                         # modules disponibles
#
# N'écrase jamais un fichier existant : signale et laisse la main.
# --update ne remplace que les fichiers du kit que le projet n'a pas modifiés.

set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET=""
MODULES=()
FORCE=0
UPDATE=0

c_g=$'\033[0;32m'; c_y=$'\033[0;33m'; c_r=$'\033[0;31m'; c_b=$'\033[1m'; c_0=$'\033[0m'
[ -t 1 ] || { c_g=''; c_y=''; c_r=''; c_b=''; c_0=''; }

ok()   { echo "${c_g}  ✓${c_0} $*"; }
skip() { echo "${c_y}  ~${c_0} $*"; }
die()  { echo "${c_r}✗ $*${c_0}" >&2; exit 1; }

while [ $# -gt 0 ]; do
  case "$1" in
    --list)
      echo "${c_b}Modules disponibles${c_0}"
      for d in "$SRC"/modules/*/; do
        [ -d "$d" ] || continue
        n=$(basename "$d")
        printf "  %-24s %s\n" "$n" "$(grep -m1 '^description:' "$d/SKILL.md" 2>/dev/null | cut -c14-100)…"
      done
      exit 0 ;;
    -m|--module) MODULES+=("$2"); shift 2 ;;
    -f|--force)  FORCE=1; shift ;;
    -u|--update) UPDATE=1; shift ;;
    -h|--help)   sed -n '3,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*)          die "Option inconnue : $1" ;;
    *)           TARGET="$1"; shift ;;
  esac
done

[ -n "$TARGET" ] || die "Usage : ./install.sh <repo-cible> [-m <module>]"
[ -d "$TARGET" ] || die "Dossier introuvable : $TARGET"
TARGET="$(cd "$TARGET" && pwd)"
[ "$TARGET" != "$SRC" ] || die "La cible ne peut pas être MyFramework lui-même."

rel() { realpath -m --relative-to="$TARGET" "$1"; }

# Fichier du PROJET (PROJECT.md, AGENTS.md, MEMORY.md, rules/tickets.md,
# git-guardrail.json, settings.json) : posé une fois, jamais
# réécrit ensuite. --force l'écrase à l'installation, mais JAMAIS avec --update :
# « --update --force » force les fichiers du kit, pas ceux du projet.
PROJECT_RELS=""   # fichiers qui ne sont pas (ou plus) au kit : jamais signalés « obsolètes »
put() {
  local src="$1" dst="$2"
  PROJECT_RELS="$PROJECT_RELS$(rel "$dst")"$'\n'
  mkdir -p "$(dirname "$dst")"
  if [ -e "$dst" ] && [ "$UPDATE" -eq 1 ]; then
    if cmp -s "$src" "$dst"; then skip "$(rel "$dst") — déjà à jour"
    else skip "$(rel "$dst") — fichier du projet, non touché"; fi
    return
  fi
  if [ -e "$dst" ] && [ "$FORCE" -eq 0 ]; then
    if cmp -s "$src" "$dst"; then skip "$(rel "$dst") — déjà à jour"
    else skip "$(rel "$dst") — existe, conservé (--force pour écraser)"; fi
    return
  fi
  cp "$src" "$dst"; ok "$(rel "$dst")"
}

# --- Manifeste : l'empreinte de chaque fichier du KIT tel que le kit l'a posé.
# C'est lui qui permet à --update de distinguer « pas touché depuis
# l'installation » (remplaçable) de « modifié par le projet » (conservé).
MANIFEST="$TARGET/.claude/myframework.manifest"
NEW_MANIFEST="$(mktemp)"; trap 'rm -f "$NEW_MANIFEST"' EXIT
VERSION="$(grep -m1 -oE '^## \[[0-9]+\.[0-9]+\.[0-9]+\]' "$SRC/CHANGELOG.md" | tr -d '#[] ' || true)"
VERSION="${VERSION:-inconnue}"

sha() { if command -v sha256sum >/dev/null; then sha256sum "$1" | cut -d' ' -f1
        else shasum -a 256 "$1" | cut -d' ' -f1; fi; }
recorded() { [ -f "$MANIFEST" ] && awk -v p="$1" '$2==p {print $1; exit}' "$MANIFEST" || true; }
record()   { printf '%s  %s\n' "$1" "$2" >> "$NEW_MANIFEST"; }

UPTODATE=0; ADDED=0   # dans un dossier de skill : comptés et résumés, pas listés
QUIET=0

# Fichier du KIT (CLAUDE.md, rules, commands, hooks, skills).
put_kit() {
  local src="$1" dst="$2" r old
  r="$(rel "$dst")"; old="$(recorded "$r")"
  mkdir -p "$(dirname "$dst")"
  if [ ! -e "$dst" ]; then
    cp "$src" "$dst"
    if [ "$QUIET" -eq 1 ]; then ADDED=$((ADDED+1)); else ok "$r"; fi
  elif cmp -s "$src" "$dst"; then
    if [ "$QUIET" -eq 1 ]; then UPTODATE=$((UPTODATE+1)); else skip "$r — déjà à jour"; fi
  elif [ "$FORCE" -eq 1 ]; then
    cp "$src" "$dst"; ok "$r — remplacé (--force)"
  elif [ "$UPDATE" -eq 1 ] && [ -n "$old" ] && [ "$(sha "$dst")" = "$old" ]; then
    cp "$src" "$dst"; ok "$r — mis à jour"
  else
    if [ "$UPDATE" -eq 1 ] && [ -z "$old" ]; then
      skip "$r — sans empreinte (installé avant la 0.7.0) : conservé (--force pour remplacer)"
    elif [ "$UPDATE" -eq 1 ]; then
      skip "$r — modifié localement, conservé (diff avec $src ; --force pour remplacer)"
    else
      skip "$r — existe, conservé (--update pour mettre à jour, --force pour écraser)"
    fi
    [ -z "$old" ] || record "$old" "$r"   # on garde l'empreinte du kit d'origine
    return
  fi
  record "$(sha "$src")" "$r"
}

# Un dossier de skill entier, fichier par fichier.
put_kit_dir() {
  local src="$1" dst="$2" f
  UPTODATE=0; ADDED=0; QUIET=1
  while IFS= read -r f; do
    put_kit "$src/$f" "$dst/$f"
  done < <(cd "$src" && find . -type f | sed 's|^\./||' | sort)
  QUIET=0
  [ "$ADDED" -eq 0 ]    || ok   "$(rel "$dst")/ — $ADDED fichier(s)"
  [ "$UPTODATE" -eq 0 ] || skip "$(rel "$dst")/ — $UPTODATE fichier(s) déjà à jour"
}

echo "${c_b}MyFramework $VERSION → $TARGET${c_0}"
if [ "$UPDATE" -eq 1 ]; then
  if [ -f "$MANIFEST" ]; then
    echo "  version installée : $(sed -n '1s/^# MyFramework //p' "$MANIFEST")"
  else
    echo "${c_y}  !${c_0} aucun manifeste : projet installé avant la 0.7.0. Le kit ne peut"
    echo "    pas savoir si ses fichiers ont été modifiés : il les conserve. Pour les"
    echo "    remplacer : --update --force (fichiers du projet intacts)."
  fi
fi
echo
echo "${c_b}Noyau${c_0}"

# Ancien CLAUDE.md (tout-en-un, avant la 0.7.0) : la stack, les commandes et les
# principes du projet sont dedans. Le nouveau CLAUDE.md n'a pas de section
# « ## Stack » : c'est ce qui les distingue. On n'y touche JAMAIS, même avec
# --force — le remplacer détruirait le contenu du projet.
LEGACY=0
if [ -f "$TARGET/CLAUDE.md" ] && grep -q '^## Stack' "$TARGET/CLAUDE.md"; then
  LEGACY=1
fi

if [ "$LEGACY" -eq 1 ]; then
  skip "CLAUDE.md — ancien format, conservé même avec --force : voir la fin"
  skip "PROJECT.md — non créé tant que CLAUDE.md est à l'ancien format"
  PROJECT_RELS="${PROJECT_RELS}CLAUDE.md"$'\n'
else
  # Fichier du kit : remplacé par --update s'il n'a pas été modifié.
  put_kit "$SRC/core/CLAUDE.md.template" "$TARGET/CLAUDE.md"
  # Fichiers du projet : posés une fois, jamais réécrits.
  put "$SRC/core/PROJECT.md.template" "$TARGET/PROJECT.md"
fi
put "$SRC/core/AGENTS.md.template" "$TARGET/AGENTS.md"
put "$SRC/core/MEMORY.md.template" "$TARGET/MEMORY.md"

# Pré-remplit les cellules encore vides du tableau Commandes depuis le manifeste
# du projet (le reste de PROJECT.md n'est pas touché). Pas en --update :
# PROJECT.md est au projet, et --update n'y touche pas.
# Sans ça, Claude lance des commandes inventées et "valide" dans le vide.
if [ "$UPDATE" -eq 0 ] && [ -e "$TARGET/PROJECT.md" ] \
   && python3 "$SRC/core/hooks/detect-commands.py" "$TARGET" --patch "$TARGET/PROJECT.md" 2>/dev/null; then
  ok "PROJECT.md — cellules vides du tableau Commandes remplies depuis le projet"
fi

# rules/tickets.md se remplit avec le tracker et les labels du projet : il est
# au projet, pas au kit. Les autres rules sont génériques.
for f in "$SRC"/core/rules/*.md; do
  if [ "$(basename "$f")" = "tickets.md" ]; then put "$f" "$TARGET/.claude/rules/tickets.md"
  else put_kit "$f" "$TARGET/.claude/rules/$(basename "$f")"; fi
done
for f in "$SRC"/core/commands/*.md;   do put_kit "$f" "$TARGET/.claude/commands/$(basename "$f")"; done

# Le hook est au kit ; sa configuration est au projet (.claude/git-guardrail.json).
# Avant la 0.7.0, la configuration se trouvait DANS le hook. Un hook dont les
# valeurs ont été personnalisées n'est jamais remplacé, même avec --force : les
# perdre désactiverait en silence une protection (une branche de prod, par ex.).
HOOK="$TARGET/.claude/hooks/git-guardrail.py"
HOOK_HELD=""
if [ -f "$HOOK" ] && grep -q '^PROTECTED = ' "$HOOK"; then
  HOOK_HELD="$(grep -E '^(PROTECTED|PROMOTIONS|ENFORCE_CONVENTIONAL_COMMITS|BRANCH_HINT)[ :=]' "$HOOK" \
    | grep -vxF -e 'PROTECTED = {"main", "master"}' \
                -e 'PROMOTIONS: set[tuple[str, str]] = set()' \
                -e 'ENFORCE_CONVENTIONAL_COMMITS = True' \
                -e 'BRANCH_HINT = "<user>/<id-ticket>-<slug>"' || true)"
fi
if [ -n "$HOOK_HELD" ]; then
  skip ".claude/hooks/git-guardrail.py — configuration personnalisée dans le hook, conservé : voir la fin"
  PROJECT_RELS="${PROJECT_RELS}.claude/hooks/git-guardrail.py"$'\n'
else
  put_kit "$SRC/core/hooks/git-guardrail.py" "$HOOK"
fi
put "$SRC/core/git-guardrail.json.template" "$TARGET/.claude/git-guardrail.json"

for d in "$SRC"/core/skills/*/; do
  put_kit_dir "${d%/}" "$TARGET/.claude/skills/$(basename "$d")"
done

# settings.json : jamais écrasé — il porte les permissions et la config MCP du projet
if [ -e "$TARGET/.claude/settings.json" ]; then
  if grep -q 'git-guardrail' "$TARGET/.claude/settings.json" \
     && grep -q '"deny"' "$TARGET/.claude/settings.json"; then
    skip ".claude/settings.json — hook et permissions déjà en place"
  else
    echo "${c_y}  !${c_0} .claude/settings.json existe mais il lui manque le hook"
    echo "    et/ou le bloc permissions."
    echo "    Fusionne ces clés dedans (ne remplace pas le fichier, tu perdrais"
    echo "    ta config MCP et tes propres permissions) :"
    echo
    sed 's/^/      /' "$SRC/core/settings.json"
    echo
  fi
else
  put "$SRC/core/settings.json" "$TARGET/.claude/settings.json"
fi

# modules — ceux déjà installés sont repris d'office : --update les met à
# jour, et une simple relance les vérifie sans qu'on ait à redonner -m.
for d in "$SRC"/modules/*/; do
  n=$(basename "$d")
  [ -d "$TARGET/.claude/skills/$n" ] || continue
  case " ${MODULES[*]:-} " in *" $n "*) ;; *) MODULES+=("$n") ;; esac
done
for m in "${MODULES[@]:-}"; do
  [ -n "$m" ] || continue
  echo; echo "${c_b}Module $m${c_0}"
  [ -d "$SRC/modules/$m" ] || die "Module inconnu : $m  (./install.sh --list)"
  put_kit_dir "$SRC/modules/$m" "$TARGET/.claude/skills/$m"
done

# Fichiers que le kit avait posés et qu'il ne fournit plus : signalés, jamais
# supprimés — on ne supprime pas dans un repo qu'on ne voit pas.
if [ -f "$MANIFEST" ]; then
  OBS_HEAD=0
  while read -r h p; do
    case "$h" in \#*|"") continue ;; esac
    [ -n "$(awk -v p="$p" '$2==p {print 1; exit}' "$NEW_MANIFEST")" ] && continue
    [ -e "$TARGET/$p" ] || continue
    printf '%s' "$PROJECT_RELS" | grep -qxF -- "$p" && continue   # au projet, ou conservé
    [ "$OBS_HEAD" -eq 1 ] || { echo; echo "${c_b}Obsolètes${c_0}"; OBS_HEAD=1; }
    echo "${c_y}  !${c_0} $p — n'est plus fourni par le kit, à supprimer à la main"
    record "$h" "$p"
  done < "$MANIFEST"
fi

# Le manifeste n'est réécrit que s'il change : une relance ne touche à rien.
{ echo "# MyFramework $VERSION"; sort -k2 "$NEW_MANIFEST"; } > "$NEW_MANIFEST.sorted"
if ! cmp -s "$NEW_MANIFEST.sorted" "$MANIFEST" 2>/dev/null; then
  mkdir -p "$(dirname "$MANIFEST")"; mv "$NEW_MANIFEST.sorted" "$MANIFEST"
  ok ".claude/myframework.manifest — version $VERSION"
else
  rm -f "$NEW_MANIFEST.sorted"
fi

echo; echo "${c_b}Vérification${c_0}"
if python3 "$TARGET/.claude/hooks/git-guardrail.py" --selftest; then :; else die "selftest du hook en échec"; fi

if [ "$LEGACY" -eq 1 ]; then
  cat <<MSG

${c_y}${c_b}CLAUDE.md est à l'ancien format${c_0} (stack, commandes et principes dedans).
Depuis la 0.7.0, CLAUDE.md appartient au kit et le projet vit dans PROJECT.md.
Migration, une fois :

  mv CLAUDE.md CLAUDE.md.old && "$SRC/install.sh" "$TARGET" --update --force

(sans le mv, CLAUDE.md n'est pas remplacé, même avec --force). Puis reporte dans
PROJECT.md ce que CLAUDE.md.old contenait de propre au projet (références,
stack, structure, commandes, garde-fou n°6, principes, chemins sensibles,
section /myteam), et supprime CLAUDE.md.old. Détail : CHANGELOG.md.
MSG
fi

if [ -n "$HOOK_HELD" ]; then
  cat <<MSG

${c_y}${c_b}Le hook git a été personnalisé${c_0} : jusqu'à la 0.7.0, sa configuration était
écrite dans le fichier. Il n'a pas été remplacé — ces valeurs seraient perdues :

$(printf '%s\n' "$HOOK_HELD" | sed 's/^/    /')

Reporte-les dans .claude/git-guardrail.json (clés protected, promotions,
enforce_conventional_commits, branch_hint — voir le fichier), puis :

  mv .claude/hooks/git-guardrail.py .claude/hooks/git-guardrail.py.old
  "$SRC/install.sh" "$TARGET" --update

et supprime git-guardrail.py.old. Détail : CHANGELOG.md, 0.7.0.
MSG
fi

if [ "$UPDATE" -eq 1 ]; then
  cat <<MSG

${c_b}Mis à jour.${c_0} Les fichiers du projet (PROJECT.md, AGENTS.md, MEMORY.md,
rules/tickets.md, git-guardrail.json, settings.json) n'ont pas été touchés. Lis l'entrée $VERSION de CHANGELOG.md
pour ce qui reste à faire à la main, puis ${c_b}relance la session Claude Code${c_0}.
MSG
  exit 0
fi

cat <<MSG

${c_b}Installé.${c_0} Il reste trois choses à faire, à la main :

  1. Remplir les ${c_b}<…>${c_0} de PROJECT.md, et ${c_b}vérifier le tableau
     Commandes${c_0} — il est pré-rempli depuis ton manifeste, mais un nom faux
     fait « valider dans le vide ». Un template à moitié rempli est pire que
     pas de template.
  2. Ajuster .claude/git-guardrail.json (protected, promotions,
     enforce_conventional_commits, branch_hint) et remplir .claude/rules/tickets.md.
     Ces deux fichiers sont à toi : le kit ne les réécrit jamais.
  3. ${c_b}Relancer la session Claude Code${c_0} : les hooks ET les permissions sont
     lus au démarrage. Tant que tu n'as pas relancé, ni le garde-fou git ni la
     liste noire ne sont actifs.

${c_b}Permissions posées${c_0} : Bash, Edit et Write sont autorisés sans confirmation.
Les suppressions destructrices et la réécriture d'historique git sont refusées
en dur. Détail dans .claude/settings.json, contrat dans AGENTS.md.

CLAUDE.md appartient au kit : ${c_b}./install.sh <cible> --update${c_0} le met à jour,
avec rules, commands, hooks et skills. Ce qui est propre au projet va dans
PROJECT.md, que le kit ne réécrit jamais.

Détail des garde-fous : $SRC/core/GUARDRAILS.md
MSG
