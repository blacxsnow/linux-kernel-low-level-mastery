#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Reproduce the metrics used in Source-Analysis/01.
# Usage: ./reproduce-metrics.sh /path/to/linux-7.3.8
set -euo pipefail

SRC="${1:-$HOME/src/linux-7.3.8}"
cd "$SRC"

echo "== version =="
head -6 Makefile

echo
echo "== size =="
du -sh .
find . -type f | wc -l

echo
echo "== code volume =="
for ext in c h S rs py pl sh; do
  n=$(find . -name "*.$ext" -type f | wc -l)
  l=$(find . -name "*.$ext" -type f -print0 | xargs -0 cat 2>/dev/null | wc -l)
  printf '%-4s files=%-8s lines=%s\n' "$ext" "$n" "$l"
done

echo
echo "== top-level dirs =="
du -sh */ 2>/dev/null | sort -rh | head -20

echo
echo "== file types =="
find . -type f | sed 's/.*\.//' | sort | uniq -c | sort -rn | head -20

echo
echo "== architectures =="
ls arch

echo
echo "== kconfig / make / docs =="
printf 'Kconfig: %s\n' "$(find . -name 'Kconfig*' | wc -l)"
printf 'Makefile/Kbuild: %s\n' "$(find . \( -name Makefile -o -name Kbuild \) | wc -l)"
printf 'RST docs: %s\n' "$(find Documentation -name '*.rst' | wc -l)"

echo
echo "== key line counts =="
wc -l init/main.c kernel/fork.c kernel/sched/core.c mm/memory.c \
      fs/read_write.c fs/namei.c include/linux/sched.h \
      include/linux/mm_types.h include/linux/fs.h 2>/dev/null
