#!/usr/bin/env bash
#
# install.sh — Installe MyFramework dans un repo cible.
#
#   ./install.sh /chemin/vers/projet            # noyau
#   ./install.sh /chemin/vers/projet -m hubspot-app-builder
#   ./install.sh --list                         # modules disponibles
#
# N'écrase jamais un fichier existant : signale et laisse la main.

set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET=""
MODULES=()
FORCE=0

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
    -h|--help)   sed -n '3,10p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*)          die "Option inconnue : $1" ;;
    *)           TARGET="$1"; shift ;;
  esac
done

[ -n "$TARGET" ] || die "Usage : ./install.sh <repo-cible> [-m <module>]"
[ -d "$TARGET" ] || die "Dossier introuvable : $TARGET"
TARGET="$(cd "$TARGET" && pwd)"
[ "$TARGET" != "$SRC" ] || die "La cible ne peut pas être MyFramework lui-même."

# copie un fichier sans jamais écraser (sauf --force)
put() {
  local src="$1" dst="$2"
  mkdir -p "$(dirname "$dst")"
  if [ -e "$dst" ] && [ "$FORCE" -eq 0 ]; then
    if cmp -s "$src" "$dst"; then skip "$(realpath --relative-to="$TARGET" "$dst") — déjà à jour"
    else skip "$(realpath --relative-to="$TARGET" "$dst") — existe, conservé (--force pour écraser)"; fi
    return
  fi
  cp "$src" "$dst"; ok "$(realpath --relative-to="$TARGET" "$dst")"
}

echo "${c_b}MyFramework → $TARGET${c_0}"
echo
echo "${c_b}Noyau${c_0}"

put "$SRC/core/CLAUDE.md.template" "$TARGET/CLAUDE.md"
put "$SRC/core/AGENTS.md.template" "$TARGET/AGENTS.md"
put "$SRC/core/MEMORY.md.template" "$TARGET/MEMORY.md"

# Pré-remplit le tableau Commandes depuis le manifeste du projet.
# Sans ça, Claude lance des commandes inventées et "valide" dans le vide.
if python3 "$SRC/core/hooks/detect-commands.py" "$TARGET" --patch "$TARGET/CLAUDE.md" 2>/dev/null; then
  ok "CLAUDE.md — tableau Commandes pré-rempli depuis le projet"
fi

for f in "$SRC"/core/rules/*.md;      do put "$f" "$TARGET/.claude/rules/$(basename "$f")"; done
for f in "$SRC"/core/commands/*.md;   do put "$f" "$TARGET/.claude/commands/$(basename "$f")"; done
put "$SRC/core/hooks/git-guardrail.py" "$TARGET/.claude/hooks/git-guardrail.py"

# skills : dossiers entiers
for d in "$SRC"/core/skills/*/; do
  n=$(basename "$d")
  if [ -d "$TARGET/.claude/skills/$n" ] && [ "$FORCE" -eq 0 ]; then
    skip ".claude/skills/$n/ — existe, conservé"
  else
    rm -rf "${TARGET:?}/.claude/skills/$n"
    mkdir -p "$TARGET/.claude/skills"; cp -R "$d" "$TARGET/.claude/skills/$n"
    ok ".claude/skills/$n/"
  fi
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

# modules
for m in "${MODULES[@]:-}"; do
  [ -n "$m" ] || continue
  echo; echo "${c_b}Module $m${c_0}"
  [ -d "$SRC/modules/$m" ] || die "Module inconnu : $m  (./install.sh --list)"
  if [ -d "$TARGET/.claude/skills/$m" ] && [ "$FORCE" -eq 0 ]; then
    skip ".claude/skills/$m/ — existe, conservé"
  else
    rm -rf "${TARGET:?}/.claude/skills/$m"
    mkdir -p "$TARGET/.claude/skills"; cp -R "$SRC/modules/$m" "$TARGET/.claude/skills/$m"
    ok ".claude/skills/$m/"
  fi
done

echo; echo "${c_b}Vérification${c_0}"
if python3 "$TARGET/.claude/hooks/git-guardrail.py" --selftest; then :; else die "selftest du hook en échec"; fi

cat <<MSG

${c_b}Installé.${c_0} Il reste trois choses à faire, à la main :

  1. Remplir les ${c_b}<…>${c_0} restants de CLAUDE.md, et ${c_b}vérifier le tableau
     Commandes${c_0} — il est pré-rempli depuis ton manifeste, mais un nom faux
     fait « valider dans le vide ». Un template à moitié rempli est pire que
     pas de template.
  2. Ajuster le bloc CONFIG de .claude/hooks/git-guardrail.py
     (PROTECTED, PROMOTIONS, ENFORCE_CONVENTIONAL_COMMITS).
  3. ${c_b}Relancer la session Claude Code${c_0} : les hooks ET les permissions sont
     lus au démarrage. Tant que tu n'as pas relancé, ni le garde-fou git ni la
     liste noire ne sont actifs.

${c_b}Permissions posées${c_0} : Bash, Edit et Write sont autorisés sans confirmation.
Les suppressions destructrices et la réécriture d'historique git sont refusées
en dur. Détail dans .claude/settings.json, contrat dans AGENTS.md.

Détail des garde-fous : $SRC/core/GUARDRAILS.md
MSG
