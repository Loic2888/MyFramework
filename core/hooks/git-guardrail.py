#!/usr/bin/env python3
"""Garde-fou git — hook PreToolUse (Bash) pour Claude Code.

Bloque, avant execution, dans toute session Claude Code de ce projet :
  1. tout push (direct, forced, delete, mirror) vers une branche protegee ;
  2. tout commit dont le sujet n'est pas au format Conventional Commits.

Ce n'est pas une consigne qu'on peut oublier au bout de 40 messages : le hook
refuse la commande. Le harnais l'execute, pas le modele.

Sortie : exit 2 = commande bloquee (stderr renvoye a Claude) ; exit 0 = autorisee.

Configuration : `.claude/git-guardrail.json`, a cote du dossier hooks. Ce fichier
appartient au projet : le kit le pose une fois et n'y touche plus, donc ce hook
peut etre mis a jour (`install.sh --update`) sans perdre ta configuration. Absent
ou illisible, ce sont les valeurs par defaut ci-dessous qui s'appliquent : on ne
bloque jamais au hasard sur un doute technique.

Installation : voir ../README.md
Verification : python3 .claude/hooks/git-guardrail.py --selftest
"""
from __future__ import annotations  # "str | None" sur python3 < 3.10

import json
import re
import shlex
import subprocess
import sys
import tempfile
from pathlib import Path

# ============================================================
# CONFIGURATION — valeurs par defaut ; le projet les surcharge dans
# .claude/git-guardrail.json (cles : protected, promotions,
# enforce_conventional_commits, branch_hint)
# ============================================================

DEFAULT_CONFIG = {
    # Branches sur lesquelles on ne pousse jamais directement.
    "protected": {"main", "master"},
    # Promotions autorisees, sous la forme (source, destination). Exemple d'un
    # projet ou la prod est un fast-forward de main :
    #   protected  = ["main", "master", "production"]
    #   promotions = [["main", "production"]]
    "promotions": set(),
    # Verifier le format des messages de commit.
    "enforce_conventional_commits": True,
    # Format de branche attendu, affiche dans le message de blocage.
    "branch_hint": "<user>/<id-ticket>-<slug>",
}

CONFIG_FILE = Path(__file__).resolve().parent.parent / "git-guardrail.json"


def load_config(path: Path = CONFIG_FILE) -> dict:
    """Defaults, surcharges par le fichier du projet.

    Fichier absent, JSON invalide, cle du mauvais type : on retombe sur le
    defaut de CETTE cle, sans erreur. Un garde-fou qui plante ou bloque sur un
    fichier mal forme finit desactive.
    """
    cfg = {k: (set(v) if isinstance(v, set) else v) for k, v in DEFAULT_CONFIG.items()}
    try:
        raw = json.loads(path.read_text(encoding="utf-8"))
    except Exception:
        return cfg
    if not isinstance(raw, dict):
        return cfg

    prot = raw.get("protected")
    if isinstance(prot, list) and all(isinstance(b, str) for b in prot):
        cfg["protected"] = set(prot)
    promo = raw.get("promotions")
    if isinstance(promo, list) and all(
        isinstance(p, list) and len(p) == 2 and all(isinstance(x, str) for x in p)
        for p in promo
    ):
        cfg["promotions"] = {(p[0], p[1]) for p in promo}
    enforce = raw.get("enforce_conventional_commits")
    if isinstance(enforce, bool):
        cfg["enforce_conventional_commits"] = enforce
    hint = raw.get("branch_hint")
    if isinstance(hint, str) and hint.strip():
        cfg["branch_hint"] = hint
    return cfg


# ============================================================

TYPES = "feat|fix|docs|style|refactor|perf|test|chore|build|ci|revert"
SEMANTIC = re.compile(rf"^({TYPES})(\([^)]+\))?!?: .+")
# Messages generes par git lui-meme, ou destines a etre absorbes par un squash.
EXEMPT_SUBJECT = re.compile(r"^(Merge |Revert |fixup!|squash!)")

# Options de `git push` qui consomment l'argument suivant.
PUSH_OPTS_WITH_VALUE = {"-o", "--push-option", "--repo", "--receive-pack", "--exec"}
SEGMENT_SPLIT = re.compile(r"&&|\|\||;|\||\n")


def segments(cmd: str) -> list[list[str]]:
    """Decoupe une ligne shell en commandes, chacune tokenisee.

    shlex nous protege des faux positifs : dans `echo "git push origin main"`,
    la chaine citee reste UN token, donc "push" n'apparait pas comme mot.
    """
    out = []
    for raw in SEGMENT_SPLIT.split(cmd):
        raw = raw.strip()
        if not raw:
            continue
        try:
            out.append(shlex.split(raw))
        except ValueError:  # guillemet non ferme, heredoc… : on garde le brut
            out.append(raw.split())
    return out


def norm(ref: str) -> str:
    """Normalise une ref en nom de branche court."""
    ref = ref.lstrip("+")
    for prefix in ("refs/heads/", "heads/"):
        if ref.startswith(prefix):
            return ref[len(prefix):]
    return ref


def push_targets(tokens: list[str], branch: str) -> tuple[list[tuple[str, str]], bool]:
    """Retourne les couples (source, destination) d'un `git push`, et si tout est pousse.

    Un push sans refspec pousse la branche courante vers son homonyme distant.
    """
    i = tokens.index("push") + 1
    positional, delete, everything = [], False, False

    while i < len(tokens):
        tok = tokens[i]
        if tok in ("--delete", "-d"):
            delete = True
        elif tok in ("--all", "--mirror"):
            everything = True
        elif tok in PUSH_OPTS_WITH_VALUE:
            i += 1  # l'option consomme l'argument suivant
        elif not tok.startswith("-"):
            positional.append(tok)
        i += 1

    # Le premier positionnel est le remote (origin, une URL…), le reste des refspecs.
    refspecs = positional[1:] if len(positional) > 1 else []

    if everything:
        return [], True
    if not refspecs:
        return ([(branch, branch)] if branch else []), False
    if delete:
        return [("", norm(r)) for r in refspecs], False

    pairs = []
    for spec in refspecs:
        spec = spec.lstrip("+")
        if ":" in spec:
            src, dst = spec.split(":", 1)
        else:
            src = dst = spec
        src = norm(src)
        pairs.append((branch if src in ("HEAD", "") else src, norm(dst)))
    return pairs, False


def commit_subject(tokens: list[str], raw: str) -> str | None:
    """Extrait le sujet d'un `git commit`, ou None si non verifiable."""
    value = None
    for i, tok in enumerate(tokens):
        if tok in ("-m", "--message") and i + 1 < len(tokens):
            value = tokens[i + 1]
            break
        if tok.startswith("--message="):
            value = tok[len("--message="):]
            break
        if tok.startswith("-m") and len(tok) > 2:
            value = tok[2:]
            break

    # Heredoc (`-m "$(cat <<'EOF' …)"`) : le sujet est la ligne suivant le marqueur.
    if "<<" in raw:
        m = re.search(r"<<-?\s*['\"]?(\w+)['\"]?\r?\n(.*)", raw, re.S)
        if not m:
            return None
        body = m.group(2)
        for line in body.splitlines():
            if line.strip():
                return line.strip()
        return None

    if value is None or value.startswith("$("):
        return None  # rien a verifier, ou valeur calculee a l'execution
    return (value.splitlines() or [""])[0].strip()


def block_push(dst: str, cfg: dict) -> str:
    hint = cfg["branch_hint"]
    return (
        f"BLOQUE — push direct sur `{dst}` interdit.\n"
        f"Convention : 1 ticket = 1 branche = 1 PR.\n"
        f"  git switch -c {hint}\n"
        f"  git push -u origin {hint}\n"
        f"puis ouvre une PR vers `{dst}`.\n"
        f"Ref : CLAUDE.md, section Garde-fous."
    )


def verdict(cmd: str, branch: str, cfg: dict) -> str | None:
    """Message de blocage, ou None si la commande passe."""
    protected, promotions = cfg["protected"], cfg["promotions"]
    for tokens in segments(cmd):
        if "git" not in tokens:
            continue

        if "push" in tokens:
            pairs, everything = push_targets(tokens, branch)
            if everything and protected:
                return (
                    "BLOQUE — `git push --all` / `--mirror` pousse aussi les "
                    f"branches protegees ({', '.join(sorted(protected))}).\n"
                    "Pousse la branche courante nommement."
                )
            for src, dst in pairs:
                if dst in protected and (src, dst) not in promotions:
                    return block_push(dst, cfg)

        if cfg["enforce_conventional_commits"] and "commit" in tokens:
            subject = commit_subject(tokens, cmd)
            if subject and not EXEMPT_SUBJECT.match(subject) and not SEMANTIC.match(subject):
                return (
                    "BLOQUE — message de commit non conforme (Conventional Commits).\n"
                    f'Recu   : "{subject}"\n'
                    f"Attendu : type(scope): sujet — type dans "
                    f"{TYPES.replace('|', ' | ')}\n"
                    "Sujet a l'imperatif, minuscule, sans point final.\n"
                    "Ex : feat(auth): ajoute le refresh de token\n"
                    "Ref : .claude/rules/git-pr.md"
                )
    return None


def current_branch() -> str:
    try:
        return subprocess.run(
            ["git", "branch", "--show-current"],
            capture_output=True, text=True, timeout=5,
        ).stdout.strip()
    except Exception:
        return ""


def selftest() -> None:
    cases = [
        # (commande, branche courante, doit bloquer ?)
        ("git push origin main", "loic/42-x", True),
        ("git push -u origin main", "loic/42-x", True),
        ("git push", "main", True),
        ("git push origin HEAD:main", "loic/42-x", True),
        ("git push origin refs/heads/main", "loic/42-x", True),
        ("git push --force origin main", "loic/42-x", True),
        ("git push origin --delete main", "loic/42-x", True),
        ("git push --all origin", "loic/42-x", True),
        ("git push origin master", "loic/42-x", True),
        # branche qui contient le mot "main" mais n'est pas main
        ("git push -u origin loic/42-fix-main-menu", "loic/42-fix-main-menu", False),
        ("git push -u origin loic/42-x", "loic/42-x", False),
        ("git push", "loic/42-x", False),
        ("git push --force-with-lease", "loic/42-x", False),
        ("git -C /tmp/repo push origin main", "loic/42-x", True),
        # une commande citee n'est pas une commande executee
        ('echo "git push origin main"', "loic/42-x", False),
        ("git push origin loic/42-x && git status", "loic/42-x", False),
        ("git status && git push origin main", "loic/42-x", True),
        # commits
        ('git commit -m "fix: corrige le calcul de TVA"', "loic/42-x", False),
        ('git commit -m "feat(auth): ajoute le refresh"', "loic/42-x", False),
        ('git commit -m "feat!: retire l endpoint v1"', "loic/42-x", False),
        ('git commit -m "corrige le calcul"', "loic/42-x", True),
        ('git commit -m "WIP"', "loic/42-x", True),
        ('git commit -m "Merge branch main"', "loic/42-x", False),
        ("git commit --amend --no-edit", "loic/42-x", False),
        ("git commit -m \"$(printf 'x')\"", "loic/42-x", False),
        # heredoc : sujet lu apres le marqueur
        ('git commit -m "$(cat <<\'EOF\'\nfix: corrige X\n\nCo-Authored-By: Y\nEOF\n)"', "loic/42-x", False),
        ('git commit -m "$(cat <<\'EOF\'\ncorrige X\nEOF\n)"', "loic/42-x", True),
        # non-git
        ("ls -la", "main", False),
        ("npm run build", "main", False),
    ]
    # Toujours avec les valeurs par defaut : le selftest ne doit pas dependre de
    # la configuration du projet (une prod protegee ferait echouer des cas).
    default = load_config(Path("/nonexistent/git-guardrail.json"))
    failed = 0
    total = 0

    def check(label: str, got, expected) -> None:
        nonlocal failed, total
        total += 1
        if got != expected:
            failed += 1
            print(f"FAIL {label} : obtenu={got!r}, attendu={expected!r}")

    for cmd, branch, expected in cases:
        check(f"{cmd!r} sur {branch!r}", verdict(cmd, branch, default) is not None, expected)

    # --- configuration du projet (.claude/git-guardrail.json)
    with tempfile.TemporaryDirectory() as tmp:
        f = Path(tmp) / "git-guardrail.json"

        f.write_text('{"protected": ["main", "production"], '
                     '"promotions": [["main", "production"]], '
                     '"branch_hint": "feat/<id>"}', encoding="utf-8")
        cfg = load_config(f)
        check("config: push direct sur production bloque",
              verdict("git push origin production", "x", cfg) is not None, True)
        check("config: promotion main->production autorisee",
              verdict("git push origin main:production", "x", cfg) is None, True)
        check("config: master n'est plus protegee",
              verdict("git push origin master", "x", cfg) is None, True)
        check("config: branch_hint repris dans le message",
              "feat/<id>" in (verdict("git push origin main", "x", cfg) or ""), True)

        f.write_text('{"enforce_conventional_commits": false}', encoding="utf-8")
        check("config: commits non verifies si desactive",
              verdict('git commit -m "WIP"', "x", load_config(f)) is None, True)

        f.write_text("{ ceci n'est pas du json", encoding="utf-8")
        check("config invalide: defaut, main reste protegee",
              verdict("git push origin main", "x", load_config(f)) is not None, True)

        f.write_text('{"protected": "main", "promotions": [["a"]], '
                     '"enforce_conventional_commits": "oui", "branch_hint": 3}',
                     encoding="utf-8")
        check("config mal typee: valeurs par defaut",
              load_config(f), default)

        f.write_text("[1, 2]", encoding="utf-8")
        check("config qui n'est pas un objet: defaut", load_config(f), default)

    check("config absente: defaut", load_config(Path("/nonexistent/x.json")), default)

    if failed:
        sys.exit(f"{failed}/{total} cas en echec")
    print(f"OK — {total} cas")


def main() -> None:
    if "--selftest" in sys.argv:
        selftest()
        return

    try:
        data = json.load(sys.stdin)
    except Exception:
        sys.exit(0)  # entree illisible : ne jamais bloquer sur un doute technique

    if data.get("tool_name") != "Bash":
        sys.exit(0)

    cmd = (data.get("tool_input") or {}).get("command", "") or ""
    msg = verdict(cmd, current_branch(), load_config())
    if msg:
        print(msg, file=sys.stderr)
        sys.exit(2)
    sys.exit(0)


if __name__ == "__main__":
    main()
