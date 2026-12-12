#!/usr/bin/env python3
"""Détecte les commandes du projet cible pour pré-remplir le tableau de PROJECT.md.

Lit package.json / Makefile / pyproject.toml / Cargo.toml et rend un tableau
markdown. Ce qu'il ne trouve pas reste en `<placeholder>` — un faux nom de
commande est pire qu'un trou, parce que Claude croirait valider.

    python3 detect-commands.py [dossier]                  -> tableau sur stdout
    python3 detect-commands.py [dossier] --patch <PROJECT.md> -> remplace la
        section "## Commandes" du fichier. Sort 1 si rien n'a changé.
"""
import json
import re
import sys
from pathlib import Path

# libellé -> noms de scripts acceptés, par ordre de préférence
WANTED = {
    "Dev":       ["dev", "start", "serve", "watch"],
    "Typecheck": ["typecheck", "type-check", "tsc", "types", "check-types"],
    "Lint":      ["lint", "eslint", "check", "ruff", "clippy"],
    "Tests":     ["test", "tests", "jest", "vitest", "pytest"],
    "Build":     ["build", "compile", "dist"],
}


def from_package_json(root):
    f = root / "package.json"
    if not f.is_file():
        return {}, None
    try:
        scripts = json.loads(f.read_text(encoding="utf-8")).get("scripts", {})
    except (json.JSONDecodeError, OSError):
        return {}, None
    if not scripts:
        return {}, None
    runner = "npm run"
    for lock, cmd in (("pnpm-lock.yaml", "pnpm"), ("yarn.lock", "yarn"), ("bun.lockb", "bun run")):
        if (root / lock).is_file():
            runner = cmd
            break
    found = {}
    for label, names in WANTED.items():
        for n in names:
            if n in scripts:
                found[label] = f"{runner} {n}"
                break
    return found, "package.json"


def from_makefile(root):
    f = root / "Makefile"
    if not f.is_file():
        return {}, None
    try:
        targets = set(re.findall(r"^([a-zA-Z][\w-]*):", f.read_text(encoding="utf-8"), re.M))
    except OSError:
        return {}, None
    found = {}
    for label, names in WANTED.items():
        for n in names:
            if n in targets:
                found[label] = f"make {n}"
                break
    return found, "Makefile"


def from_pyproject(root):
    f = root / "pyproject.toml"
    if not f.is_file():
        return {}, None
    txt = f.read_text(encoding="utf-8", errors="ignore")
    found = {}
    if "[tool.ruff" in txt:
        found["Lint"] = "ruff check ."
    if "[tool.mypy" in txt:
        found["Typecheck"] = "mypy ."
    if "[tool.pytest" in txt or "pytest" in txt:
        found["Tests"] = "pytest"
    return found, "pyproject.toml"


def from_cargo(root):
    if not (root / "Cargo.toml").is_file():
        return {}, None
    return {"Typecheck": "cargo check", "Lint": "cargo clippy",
            "Tests": "cargo test", "Build": "cargo build --release"}, "Cargo.toml"


def main():
    args = sys.argv[1:]
    patch_target = None
    if "--patch" in args:
        i = args.index("--patch")
        try:
            patch_target = Path(args[i + 1])
        except IndexError:
            print("--patch attend un chemin", file=sys.stderr)
            return 2
        args = args[:i] + args[i + 2:]
    root = Path(args[0] if args else ".").resolve()
    found, sources = {}, []
    for probe in (from_package_json, from_makefile, from_pyproject, from_cargo):
        got, src = probe(root)
        if got:
            sources.append(src)
            for k, v in got.items():
                found.setdefault(k, v)

    rows = "\n".join(
        f"| {label} | `{found.get(label, f'<à remplir : {label.lower()}>')}` |"
        for label in WANTED
    )
    note = (f"Détecté depuis {', '.join(sources)}." if sources
            else "Aucun manifeste reconnu — à remplir à la main.")
    missing = [l for l in WANTED if l not in found]
    if missing:
        note += f" Non trouvé, à compléter : {', '.join(missing)}."

    block = f"""## Commandes

| Quoi | Commande |
|---|---|
{rows}

> Claude lance ces commandes pour se valider. Si les noms ne sont pas exacts,
> il valide dans le vide — vérifie-les contre ton manifeste.
> {note}
"""

    if patch_target is None:
        print(block, end="")
        return 0

    if not patch_target.is_file():
        return 1
    txt = patch_target.read_text(encoding="utf-8")

    section = re.search(r"^## Commandes\n.*?(?=^## |^---\s*$)", txt, re.S | re.M)
    if section is None:
        return 1

    # Ne remplir QUE les trous. Une ligne déjà saisie à la main (pas de `<`)
    # est conservée telle quelle — la détection ne doit jamais écraser un choix.
    existing = dict(re.findall(r"^\| ([^|]+?) *\| *`([^`]*)` *\|$",
                               section.group(0), re.M))
    kept = 0
    merged = {}
    for label in WANTED:
        cur = existing.get(label, "").strip()
        if cur and "<" not in cur:
            merged[label] = cur
            kept += 1
        elif label in found:
            merged[label] = found[label]
        else:
            merged[label] = f"<à remplir : {label.lower()}>"

    if merged == {l: existing.get(l, "").strip() for l in WANTED}:
        return 1  # rien à changer

    rows2 = "\n".join(f"| {l} | `{merged[l]}` |" for l in WANTED)
    note2 = note + (f" {kept} ligne(s) saisie(s) à la main, conservée(s)." if kept else "")
    block2 = f"""## Commandes

| Quoi | Commande |
|---|---|
{rows2}

> Claude lance ces commandes pour se valider. Si les noms ne sont pas exacts,
> il valide dans le vide — vérifie-les contre ton manifeste.
> {note2}

"""
    patch_target.write_text(txt[:section.start()] + block2 + txt[section.end():],
                            encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
