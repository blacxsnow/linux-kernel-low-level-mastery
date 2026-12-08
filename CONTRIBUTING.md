# Contributing

Thanks for taking a look. This is primarily a personal study vault, but corrections,
clarifications, and well-scoped improvements are welcome.

## Before you open a PR

1. **Check the kernel version.** Source line numbers refer to **Linux 7.3.8**.
   If you are updating to a newer kernel, say so explicitly and re-grep the anchors.
2. **Keep the style.** Obsidian wikilinks, YAML frontmatter, Mermaid diagrams,
   callouts, and the existing folder structure.
3. **One topic per PR.** Don't mix a typo fix with a new lab.
4. **No personal data.** Don't add names, emails, hostnames, device serials, IPs,
   tokens, or absolute home paths.
5. **No copied third-party text.** Short quotations with attribution are fine.
   Do not paste book chapters or proprietary course material.
6. **Kernel excerpts.** If you add a Linux source excerpt, keep it short, attribute
   it, and note that it is GPL-2.0-only.

## Licensing of contributions

By submitting a contribution you agree that:

- prose, diagrams, and notes are licensed under **CC BY-SA 4.0**;
- original code and scripts are licensed under the **MIT License**;
- you have the right to submit the material.

See [`LICENSE.md`](LICENSE.md).

## Validation

Before pushing, run:

```bash
# every wikilink should resolve
python3 - <<'PY'
import os, re
root = '.'
files = [os.path.join(d, f) for d, _, fs in os.walk(root)
         if '/.obsidian' not in d for f in fs if f.endswith('.md')]
names = {os.path.basename(f)[:-3] for f in files}
bad = []
for f in files:
    text = re.sub(r'```.*?```', '', open(f, encoding='utf-8').read(), flags=re.S)
    for m in re.finditer(r'\[\[([^\]]+)\]\]', text):
        t = m.group(1).split('|')[0].split('#')[0].strip()
        if t and t not in names:
            bad.append((f, t))
print('unresolved:', bad or 'none')
PY

# code fences should be balanced
grep -rc '```' --include='*.md' . | awk -F: '$2 % 2 {print "odd fence:", $1}'
```

## Commit messages

Use the imperative mood:

```
fix: correct do_exit line reference
docs: clarify EEVDF slice semantics
lab: add io_uring echo server
```

## Reporting issues

Open an issue with:

- the note path;
- the kernel version you checked;
- what is wrong and what you expected;
- a command or source reference if possible.

Corrections are credited in [`CREDITS.md`](CREDITS.md) when appropriate.
