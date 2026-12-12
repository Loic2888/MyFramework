#!/usr/bin/env bash
#
# Tests de l'installeur — chaque cas est un bug réellement rencontré, ou une
# propriété que CLAUDE.md demande de ne jamais casser.
#
#   bash tests/test-install.sh        # doit finir sur "OK — N cas"
#
# Tout se passe dans un dossier temporaire ; rien n'est installé ailleurs.

set -uo pipefail
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
export NO_COLOR=1
PASS=0; FAIL=0

check() {  # check "libellé" <code de sortie : 0 = ok>
  if [ "$2" -eq 0 ]; then PASS=$((PASS+1)); else FAIL=$((FAIL+1)); echo "FAIL  $1"; fi
}
has()  { grep -qF -- "$2" "$1"; }          # has fichier "texte"
hasnt() { ! grep -qF -- "$2" "$1"; }
inst() { "$SRC/install.sh" "$@" >"$TMP/out.log" 2>&1; }   # sortie dans $TMP/out.log
fresh() { rm -rf "$1" && mkdir -p "$1"; }

# Copie du kit modifiable, pour simuler une version suivante.
kit2="$TMP/kit2"; mkdir -p "$kit2"
(cd "$SRC" && tar --exclude=.git -cf - .) | (cd "$kit2" && tar -xf -)

# ---------------------------------------------------------------- installation
T="$TMP/neuf avec espaces"; fresh "$T"
echo '{"scripts":{"dev":"vite","test":"vitest"}}' > "$T/package.json"
inst "$T" -m hubspot-app-builder
check "installation neuve : fin sur le selftest du hook"        $(has "$TMP/out.log" "OK — 38 cas"; echo $?)
check "PROJECT.md créé, avec les cellules détectées"            $(has "$T/PROJECT.md" '| Dev | `npm run dev` |'; echo $?)
check "CLAUDE.md du kit sans placeholder <NOM DU PROJET>"       $(hasnt "$T/CLAUDE.md" "<NOM DU PROJET>"; echo $?)
check "git-guardrail.json posé"                                 $([ -f "$T/.claude/git-guardrail.json" ]; echo $?)
check "manifeste posé"                                          $([ -f "$T/.claude/myframework.manifest" ]; echo $?)
check "tickets.md et git-guardrail.json hors manifeste"         $(! grep -qE 'tickets.md|git-guardrail.json' "$T/.claude/myframework.manifest"; echo $?)

# ------------------------------------------------------------------ idempotence
cp "$T/.claude/myframework.manifest" "$TMP/manifest.1"
inst "$T"
check "relance : le manifeste ne change pas"                    $(cmp -s "$TMP/manifest.1" "$T/.claude/myframework.manifest"; echo $?)
check "relance : aucun fichier du kit n'est réécrit"            $(! grep -E '✓|mis à jour|remplacé' "$TMP/out.log" | grep -qv "^$"; echo $?)

# ------------------------------------------------- PROJECT.md jamais touché
printf '\n| E2E | `npm run e2e` |\n\nMa note, à moi.\n' >> "$T/PROJECT.md"
sed -i 's/| Test.*/| Tests | `<npm run test>` |/' "$T/PROJECT.md" 2>/dev/null
before="$(sha256sum "$T/PROJECT.md" | cut -d' ' -f1)"
inst "$T" --update
check "--update ne touche pas PROJECT.md (cellule vide, note, ligne ajoutée)" $([ "$before" = "$(sha256sum "$T/PROJECT.md" | cut -d' ' -f1)" ]; echo $?)
inst "$T" --update --force
check "--update --force ne touche pas PROJECT.md"               $([ "$before" = "$(sha256sum "$T/PROJECT.md" | cut -d' ' -f1)" ]; echo $?)
inst "$T"   # relance simple : seules les cellules vides sont remplies, le reste reste
check "relance simple : la note et la ligne ajoutées survivent" $( (has "$T/PROJECT.md" "Ma note, à moi." && has "$T/PROJECT.md" '| E2E |'); echo $?)

# ------------------------------------------------------------ mise à jour du kit
echo "v2" >> "$kit2/core/rules/git-pr.md"
echo "v2" >> "$kit2/core/rules/tickets.md"
echo "v2" >> "$kit2/core/rules/routing.md"
echo "v2" >> "$kit2/core/hooks/git-guardrail.py"
echo "modif projet" >> "$T/.claude/rules/routing.md"
echo "mon tracker" >> "$T/.claude/rules/tickets.md"
"$kit2/install.sh" "$T" --update >"$TMP/out.log" 2>&1
check "fichier du kit non modifié : mis à jour"                 $(has "$T/.claude/rules/git-pr.md" "v2"; echo $?)
check "fichier du kit modifié par le projet : conservé"         $( (has "$T/.claude/rules/routing.md" "modif projet" && hasnt "$T/.claude/rules/routing.md" "v2"); echo $?)
check "…et signalé « modifié localement »"                      $(has "$TMP/out.log" "routing.md — modifié localement"; echo $?)
check "tickets.md est au projet : jamais remplacé"              $( (has "$T/.claude/rules/tickets.md" "mon tracker" && hasnt "$T/.claude/rules/tickets.md" "v2"); echo $?)
check "hook non modifié : mis à jour par --update"              $(has "$T/.claude/hooks/git-guardrail.py" "v2"; echo $?)
rm "$kit2/core/commands/saas-create-logos.md"
"$kit2/install.sh" "$T" --update >"$TMP/out.log" 2>&1
check "fichier retiré du kit : signalé « obsolète »"            $(has "$TMP/out.log" "saas-create-logos.md — n'est plus fourni"; echo $?)
check "…et pas supprimé"                                        $([ -f "$T/.claude/commands/saas-create-logos.md" ]; echo $?)
check "tickets.md jamais signalé « obsolète »"                  $(hasnt "$TMP/out.log" "tickets.md — n'est plus fourni"; echo $?)

# -------------------- ancien CLAUDE.md (avant 0.7.0) : jamais écrasé, même --force
L="$TMP/ancien"; fresh "$L"
printf '# CLAUDE.md — Mon App\n\n## Stack\n\nREGLE-DU-PROJET-A-NE-PAS-PERDRE\n' > "$L/CLAUDE.md"
inst "$L" --update --force
check "ancien CLAUDE.md : conservé avec --update --force"       $(has "$L/CLAUDE.md" "REGLE-DU-PROJET-A-NE-PAS-PERDRE"; echo $?)
check "…PROJECT.md non créé"                                    $([ ! -e "$L/PROJECT.md" ]; echo $?)
check "…et la migration est expliquée, avec le mv"              $(has "$TMP/out.log" "mv CLAUDE.md CLAUDE.md.old"; echo $?)
inst "$L" --force
check "ancien CLAUDE.md : conservé avec --force seul"           $(has "$L/CLAUDE.md" "REGLE-DU-PROJET-A-NE-PAS-PERDRE"; echo $?)
mv "$L/CLAUDE.md" "$L/CLAUDE.md.old"; inst "$L" --update --force
check "après le mv : CLAUDE.md du kit + PROJECT.md créés"       $( ([ -f "$L/CLAUDE.md" ] && [ -f "$L/PROJECT.md" ] && hasnt "$L/CLAUDE.md" "## Stack"); echo $?)
check "…et CLAUDE.md.old intact"                                $(has "$L/CLAUDE.md.old" "REGLE-DU-PROJET-A-NE-PAS-PERDRE"; echo $?)

# --------------- ancien hook (config dedans) : jamais remplacé s'il est personnalisé
H="$TMP/hook"; fresh "$H"; mkdir -p "$H/.claude/hooks"
printf '#!/usr/bin/env python3\nPROTECTED = {"main", "master", "production"}\nPROMOTIONS: set[tuple[str, str]] = set()\nENFORCE_CONVENTIONAL_COMMITS = True\nBRANCH_HINT = "<user>/<id-ticket>-<slug>"\n' > "$H/.claude/hooks/git-guardrail.py"
cp "$H/.claude/hooks/git-guardrail.py" "$TMP/oldhook.bak"
inst "$H" --update --force
check "hook personnalisé : conservé même avec --force"          $(cmp -s "$TMP/oldhook.bak" "$H/.claude/hooks/git-guardrail.py"; echo $?)
check "…les valeurs à reporter sont affichées"                  $(has "$TMP/out.log" 'PROTECTED = {"main", "master", "production"}'; echo $?)
check "…et le hook conservé n'est pas signalé « obsolète »"     $(hasnt "$TMP/out.log" "git-guardrail.py — n'est plus fourni"; echo $?)
mv "$H/.claude/hooks/git-guardrail.py" "$H/.claude/hooks/git-guardrail.py.old"; inst "$H" --update
check "après le mv : hook du kit installé"                      $(has "$H/.claude/hooks/git-guardrail.py" "load_config"; echo $?)
H2="$TMP/hook2"; fresh "$H2"; mkdir -p "$H2/.claude/hooks"
printf '#!/usr/bin/env python3\nPROTECTED = {"main", "master"}\nPROMOTIONS: set[tuple[str, str]] = set()\nENFORCE_CONVENTIONAL_COMMITS = True\nBRANCH_HINT = "<user>/<id-ticket>-<slug>"\n' > "$H2/.claude/hooks/git-guardrail.py"
inst "$H2" --update --force
check "ancien hook non personnalisé : remplacé"                 $(has "$H2/.claude/hooks/git-guardrail.py" "load_config"; echo $?)

# ------------------------------------------------ le hook lit bien le JSON du projet
echo '{"protected":["main","production"]}' > "$T/.claude/git-guardrail.json"
echo '{"tool_name":"Bash","tool_input":{"command":"git push origin production"}}' | python3 "$T/.claude/hooks/git-guardrail.py" >/dev/null 2>&1
check "hook : push sur production bloqué via git-guardrail.json" $([ $? -eq 2 ]; echo $?)

# ------------------------------------------------------------------ selftests
python3 "$SRC/core/hooks/git-guardrail.py" --selftest >/dev/null 2>&1;  check "selftest du hook" $?
python3 "$SRC/core/hooks/detect-commands.py" --selftest >/dev/null 2>&1; check "selftest de detect-commands" $?

if [ "$FAIL" -ne 0 ]; then echo "$FAIL/$((PASS+FAIL)) cas en échec"; exit 1; fi
echo "OK — $PASS cas"
