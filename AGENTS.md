# AGENTS.md

## Cursor Cloud specific instructions

### What this repository is
This is a **documentation-only repository** — "A Comprehensive Guide to Cursor AI." It contains:

- Markdown guides under `01-Cursor-for-Everyone/`, `02-Cursor-for-Developers/`, and `workshop/`
- Reusable Cursor rule files under `.cursor/rules/**/*.mdc`
- Image assets under `assets/`
- Top-level `README.md`, `Yolo-README.md`, `CHANGELOG.md`, `LICENSE`

There is **no application, no dependency manifest, and no source code**. There is nothing to
`npm install` / `pip install`, no build step, no test suite, and no configured linter/formatter.
The `workshop/*/README.md` files describe hands-on exercises the reader builds themselves; no code
for them is checked in.

### There is no build / run / test / lint
Do not look for `package.json`, `pyproject.toml`, `Makefile`, a dev server, or CI config — none exist.
Do not fabricate an application or add tooling/dependencies unless a task explicitly asks for it.
Preview `.md` files with any Markdown viewer; `.mdc` rule files are Cursor-specific config, not code.

### Working on the docs
- Follow the repo's own conventions when editing: commit messages follow Conventional Commits
  (see `.cursor/rules/husky/01-commit-message-conventions.mdc`), and Markdown/`.mdc` authoring
  guidance lives in `.cursor/rules/01-mdc-guidelines.mdc`.
- Note: some pre-existing internal links are broken in the docs content (e.g. `README.md` links to
  `.cursor/rules/00-cursor-rules.md` / `01-mdc-guidelines.md` but the files are actually `.mdc`;
  `Yolo-README.md` references renamed MCP folder/file names; `02-Cursor-for-Developers/README.md`
  links `../../README.md`). These are content bugs, not environment problems — only fix them if a
  task specifically calls for it.

### Verifying documentation integrity (optional quality check)
Since navigation between pages is the core function of this guide, the most useful "does it work"
check is validating that internal links and image references resolve. This uses only stdlib Python
(3.12 is preinstalled), installs nothing, and does not modify the repo:

```bash
python3 - <<'PY'
import os, re
ROOT="."; LINK=re.compile(r'(?<!\!)\[[^\]]*\]\(([^)]+)\)'); IMG=re.compile(r'!\[[^\]]*\]\(([^)]+)\)')
ext=("http://","https://","mailto:","#","tel:")
mds=[os.path.join(d,f) for d,_,fs in os.walk(ROOT) if "/.git" not in d for f in fs if f.endswith(".md")]
broken=0
for f in mds:
    base=os.path.dirname(f); t=open(f,encoding="utf-8").read()
    for rx in (LINK,IMG):
        for m in rx.finditer(t):
            tgt=m.group(1).strip().split()[0]
            if tgt.startswith(ext): continue
            p=tgt.split("#")[0]
            if p and not os.path.exists(os.path.normpath(os.path.join(base,p))):
                print("BROKEN",f,"->",tgt); broken+=1
print(f"scanned {len(mds)} files, {broken} broken refs")
PY
```
