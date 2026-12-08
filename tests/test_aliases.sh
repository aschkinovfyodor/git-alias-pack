#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
failures=0

check_contains() {
  local file="$1"
  local text="$2"
  if ! grep -Fq -- "$text" "$repo_root/$file"; then
    echo "missing in $file: $text" >&2
    failures=$((failures + 1))
  fi
}

check_contains ".gitconfig" "path = aliases.gitconfig"
check_contains "aliases.gitconfig" "[alias]"
check_contains "aliases.gitconfig" "push-safe"
check_contains "aliases.gitconfig" "rpc = remote -v"
check_contains "aliases.toml" "[guards]"
check_contains "aliases.toml" "protected_branches"

run_expect() {
  local expected="$1"
  shift
  set +e
  "$@" >/dev/null 2>&1
  local status=$?
  set -e
  if [[ "$status" -ne "$expected" ]]; then
    echo "expected exit $expected, got $status: $*" >&2
    failures=$((failures + 1))
  fi
}

run_expect 0 bash "$repo_root/bin/git-guard-push.sh" --help
run_expect 3 bash "$repo_root/bin/git-guard-push.sh" --force
run_expect 4 bash "$repo_root/bin/git-guard-push.sh" --force-with-lease origin main
run_expect 4 bash "$repo_root/bin/git-guard-push.sh" --force-with-lease origin release/1.0

if [[ "$failures" -ne 0 ]]; then
  echo "$failures check(s) failed" >&2
  exit 1
fi

echo "alias pack checks passed"
