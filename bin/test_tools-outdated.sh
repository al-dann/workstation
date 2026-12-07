#!/usr/bin/env bash
# test_tools-outdated.sh — offline tests for bin/tools-outdated's decision logic (judge,
# age_days, semver_desc): the script is sourced, "now" is fixed, upstream data is inline.
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null  # sourced for its functions; checked on its own
source "$here/tools-outdated"
set +e
pass=0
fail=0

check() { # check <name> <output> <expected substring>
  if printf '%s\n' "$2" | grep -qF -- "$3"; then
    pass=$((pass + 1))
  else
    fail=$((fail + 1))
    printf 'FAIL %s: expected %s, got: %s\n' "$1" "$3" "$2"
  fi
}

export TOOLS_OUTDATED_NOW=1796256000 # 2026-12-03T00:00:00Z
# shellcheck disable=SC2034  # read by judge (sourced)
days=7
old=2026-11-20T10:00:00Z   # 12 days before "now"
young=2026-12-01T10:00:00Z # 1 day before

out=$(printf 'v1.2.0\t%s\n' "$old" | judge t v1.2.0)
check "pin is newest" "$out" "ok     t"

out=$(printf 'v1.3.0\t%s\nv1.2.0\t%s\n' "$old" "$old" | judge t v1.2.0)
check "older newer release: bump" "$out" "bump   t                              v1.2.0 -> v1.3.0 (2026-11-20)"

out=$(printf 'v1.3.0\t%s\nv1.2.0\t%s\n' "$young" "$old" | judge t v1.2.0)
check "newer but young: wait" "$out" "wait   t                              v1.2.0; newer: v1.3.0 (1 d old)"

out=$(printf 'v1.4.0\t%s\nv1.3.0\t%s\nv1.2.0\t%s\n' "$young" "$old" "$old" | judge t v1.2.0)
check "bump past a young release" "$out" "v1.2.0 -> v1.3.0 (2026-11-20); waiting: v1.4.0 (1 d old)"

out=$(printf '' | judge t v1.2.0)
check "nothing upstream" "$out" "?      t"

# Lines without a time ask the date function, only for versions above the pin.
asked=$(mktemp)
trap 'rm -f "$asked"' EXIT
fake_time() { # runs in a subshell: record the calls in a file
  echo "$1" >>"$asked"
  echo "$old"
}
judge t v1.2.0 fake_time >/dev/null < <(printf 'v1.3.0\nv1.2.0\nv1.1.0\n')
check "date function: newer only" "asked:$(tr '\n' ' ' <"$asked")" "asked:v1.3.0 "
check "PICKED in the current shell" "picked:$PICKED" "picked:v1.3.0"

check "PyPI time with microseconds" "age:$(age_days 2026-11-26T00:00:00.123456Z)" "age:7"
check "age at exactly the cooldown" "$(printf 'v2.0.0\t2026-11-26T00:00:00Z\nv1.0.0\n' | judge t v1.0.0)" "bump"

out=$(printf 'v1.10.0\nv1.9.0\nv1.10.0-rc1\nv2.0.0-beta\nnightly\n' | semver_desc v | tr '\n' ' ')
check "semver order, no pre-releases" "$out" "v1.10.0 v1.9.0 "
out=$(printf 'r9\nr42\nr41\n' | semver_desc r | tr '\n' ' ')
check "r-tags" "$out" "r42 r41 r9 "

# The pins written in the docs are still where tools-outdated looks: moving or rewording
# a line there must fail here, not turn into a silent "?" line.
# shellcheck disable=SC2034  # read by doc_pin (sourced)
repo="$(cd "$here/.." && pwd)"
check "Go pin in the docs" "pin:$(go_pin)" "pin:go1."
check "Nerd Font pin in the docs" "pin:$(font_pin)" "pin:v"
check "lf icons pin in the docs" "pin:$(lf_pin)" "pin:r"
out=$(grep -ho 'pre-commit==[0-9.]*' "$repo/README.md" "$repo"/docs/*.md | sort -u)
check "pre-commit pin in the docs" "pin:$out" "pin:pre-commit=="
out=$(pin_found t "")
check "missing pin: ? line" "$out" "?      t"

printf '%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
