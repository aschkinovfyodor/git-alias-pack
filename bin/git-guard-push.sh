#!/usr/bin/env bash
set -euo pipefail

protected="${PROTECTED_BRANCHES:-main master release/*}"
allow_force="${ALLOW_FORCE_PUSH:-0}"
force_plain=0
force_lease=0
dry_run=0
remote_seen=0
refspec=""
declare -a push_args=()

usage() {
  cat >&2 <<'USAGE'
Usage: git-guard-push.sh [git push options] [remote] [refspec]

Rejects plain --force/-f. Allows --force-with-lease outside protected branches.
Set ALLOW_FORCE_PUSH=1 to permit protected-branch force operations.
USAGE
}

while (($#)); do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    --force|-f)
      force_plain=1
      push_args+=("$1")
      shift
      ;;
    --force-with-lease|--force-with-lease=*)
      force_lease=1
      push_args+=("$1")
      shift
      ;;
    --dry-run|-n)
      dry_run=1
      push_args+=("$1")
      shift
      ;;
    --)
      shift
      push_args+=("$@")
      break
      ;;
    -*)
      push_args+=("$1")
      shift
      ;;
    *)
      if (( remote_seen == 0 )); then
        remote_seen=1
      elif [[ -z "$refspec" ]]; then
        refspec="$1"
      fi
      push_args+=("$1")
      shift
      ;;
  esac
done

if (( force_plain )) && [[ "$allow_force" != "1" ]]; then
  echo "guard: plain --force is disabled; use --force-with-lease" >&2
  exit 3
fi

target_branch="${refspec##*:}"
if [[ -z "$target_branch" || "$target_branch" == "$refspec" ]]; then
  target_branch="$refspec"
fi
target_branch="${target_branch#+}"
target_branch="${target_branch#refs/heads/}"
if [[ -z "$target_branch" ]]; then
  target_branch="$(git symbolic-ref --quiet --short HEAD 2>/dev/null || true)"
fi
if [[ -z "$target_branch" ]]; then
  echo "guard: cannot determine target branch" >&2
  exit 2
fi

is_protected() {
  local branch="$1"
  local pattern
  local -a protected_patterns=()
  IFS=' ' read -r -a protected_patterns <<< "$protected"
  for pattern in "${protected_patterns[@]}"; do
    case "$branch" in
      $pattern) return 0 ;;
    esac
  done
  return 1
}

if (( force_lease || force_plain )) && is_protected "$target_branch"; then
  if [[ "$allow_force" != "1" ]]; then
    echo "guard: force push to protected branch '$target_branch' is blocked" >&2
    exit 4
  fi
fi

if (( dry_run )); then
  force_mode="none"
  if (( force_plain )); then
    force_mode="plain"
  elif (( force_lease )); then
    force_mode="lease"
  fi
  echo "guard: target branch $target_branch" >&2
  echo "guard: force mode $force_mode" >&2
fi

exec git push "${push_args[@]}"
