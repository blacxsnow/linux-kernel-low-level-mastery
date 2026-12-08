---
title: Kernel Coding Style and Patch Process
tags: [kernel, style, contribution, git]
status: evergreen
---

# 📝 Kernel Coding Style and Patch Process

> [!abstract] The one idea
> Kernel code is read far more than written, and patches are reviewed in public. Style, commit messages, and process are part of the technical work.

---

## 1. Coding style (the essentials)

From `Documentation/process/coding-style.rst`:

| Rule | Detail |
|---|---|
| Indentation | **tabs**, 8 columns |
| Line length | 80 preferred, 100 max |
| Braces | K&R: `if (x) {` same line; functions have `{` on next line |
| Naming | `snake_case`; avoid `CamelCase` |
| Types | `struct foo`, `u32`, `size_t` |
| Comments | `/* ... */`; explain *why*, not *what* |
| Functions | small, one job |
| `goto` | allowed for error unwinding |
| Spaces | after keywords, around binary ops |
| Pointer | `char *p`, not `char* p` |
| Globals | avoid; use `static` |
| `typedef` | only for function pointers / opaque types |

```c
static int foo_probe(struct platform_device *pdev)
{
	struct foo *f;
	int ret;

	f = devm_kzalloc(&pdev->dev, sizeof(*f), GFP_KERNEL);
	if (!f)
		return -ENOMEM;

	ret = foo_init(f);
	if (ret)
		return ret;

	platform_set_drvdata(pdev, f);
	return 0;
}
```

---

## 2. checkpatch

```bash
scripts/checkpatch.pl --no-tree -f drivers/foo/foo.c
git format-patch -1 | scripts/checkpatch.pl --no-tree -
```

It checks whitespace, line length, commit message style, sign-offs, and common bugs. **It is a tool, not a god** — use judgement.

Other tools:

| Tool | Use |
|---|---|
| `clang-format` | optional formatting |
| `coccinelle` (`make coccicheck`) | semantic patches |
| `sparse` (`make C=1`) | type/annotation checks |
| `smatch` | static analysis |
| `cppcheck` | general |
| `make W=1` | extra warnings |

---

## 3. Git workflow

```bash
git clone https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git
cd linux
git remote add stable https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git
git checkout -b my-feature origin/master
# edit
git add -p
git commit -s -v
```

Commit message format:

```
subsystem: short imperative summary

Longer explanation of the problem, the approach, and the effect.
Wrap at 72 columns. Explain *why*, not just *what*.

Fixes: 1234abcd ("subsystem: original change")
Reported-by: Someone <someone@example.com>
Signed-off-by: Your Name <you@example.com>
```

Rules:
- Subject ≤ 50–72 chars, imperative mood ("add", not "added").
- One logical change per patch.
- `Signed-off-by` certifies the Developer's Certificate of Origin.
- `Fixes:` with a 12-char commit id and the original subject.
- `Cc: stable@vger.kernel.org` for stable candidates.

---

## 4. Sending patches

```bash
git format-patch -v2 --cover-letter -o out/
scripts/get_maintainer.pl out/0001-*.patch
git send-email --to=... --cc=... out/*.patch
```

Use `b4` for modern workflows:

```bash
b4 prep -n my-feature
b4 send
```

Mailing lists: `linux-kernel@vger.kernel.org`, subsystem lists, `lore.kernel.org` archives.

---

## 5. Review culture

- Reviewers are volunteers; be patient and respectful.
- Address every comment; reply inline.
- Don't top-post; quote context.
- Keep the change minimal.
- Add tests (kselftests, KUnit).
- Update documentation and DT bindings.
- Expect multiple revisions.

`Documentation/process/submitting-patches.rst` is the bible.

---

## 6. MAINTAINERS

```bash
scripts/get_maintainer.pl drivers/foo/foo.c
```

Lists maintainers, mailing lists, and reviewers. The `MAINTAINERS` file maps files to people.

---

## 7. Stable and CVE process

- Stable trees backport fixes tagged `Cc: stable`.
- `Documentation/process/stable-kernel-rules.rst` defines eligibility.
- Security fixes go through `security@kernel.org` and may get a CVE.
- Embargoed fixes are coordinated with distros.

---

## 8. Testing

| Test | Scope |
|---|---|
| `make kselftest` | user/kernel ABI |
| KUnit | unit tests |
| `xfstests` | filesystems |
| `perf`/`bpftrace` | performance |
| syzkaller | fuzzing syscalls |
| `0-day`/`syzbot` | automated reports |
| `checkpatch`/`sparse` | static |

Add a test whenever possible. "It compiles" is not a test.

---

## 9. Licensing

- Kernel is **GPL-2.0-only** (with some dual-licensed files).
- New files use `// SPDX-License-Identifier: GPL-2.0`.
- `MODULE_LICENSE("GPL")` for modules.
- Don't copy code with incompatible licenses.

---

## 10. Exercises

1. Run `checkpatch.pl` on a deliberately bad patch.
2. Write a proper commit message for a one-line fix.
3. Use `get_maintainer.pl` on a driver.
4. Send a patch to a test mailing list (or `git send-email --dry-run`).
5. Add a KUnit test for a small function.
6. Read `Documentation/process/submitting-patches.rst`.

---

Back: [[Kernel-MOC]] · Next: [[Tooling-MOC]]
