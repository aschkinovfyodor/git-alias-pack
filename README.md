# git-alias-pack

Curated git aliases plus a guarded push path. The pack is plain git config and one bash script; no package manager or network access is required.

## Quick start

```sh
git clone https://github.com/aschkinovfyodor/git-alias-pack.git
cd git-alias-pack
git config --global include.path "$PWD/.gitconfig"
git push-safe --dry-run
```

Sample output from the dry run:

```text
guard: target branch main
guard: force mode none
Everything up-to-date
```

## How it works

- `.gitconfig` includes `aliases.gitconfig` by relative path.
- `aliases.gitconfig` defines short commands and routes force-capable pushes through `bin/git-guard-push.sh`.
- `aliases.toml` is a review registry; it mirrors the aliases and documents protected branch patterns.
- The guard rejects plain `--force`/`-f` unless `ALLOW_FORCE_PUSH=1`.
- `--force-with-lease` is accepted only for unprotected branches, or when the override is set.

## Include the pack

For a one-off checkout, include the repository config directly:

```sh
git config --global include.path /path/to/git-alias-pack/.gitconfig
```

For a managed dotfiles layout, copy `.gitconfig` and `aliases.gitconfig` into `~/.config/git/` and keep `bin/git-guard-push.sh` beside them. The include path must resolve from the config file location.

## Options and exit codes

The guard passes ordinary `git push` arguments through. It adds only the checks below.

| Control | Meaning |
| --- | --- |
| `PROTECTED_BRANCHES` | Space-separated patterns; defaults to `main master release/*`. |
| `ALLOW_FORCE_PUSH=1` | Permits plain force pushes; use only for recovery. |
| `--dry-run`, `-n` | Forwarded to git; no remote update occurs. |
| Exit `0` | Guard accepted the push. |
| Exit `2` | Target branch could not be determined. |
| Exit `3` | Plain force push was requested without override. |
| Exit `4` | Lease-based force push targets a protected branch. |

## Examples

List aliases and remote endpoints:

```sh
git st
git rpc
```

Create a checkpoint before a risky rebase:

```sh
git wip
git rebase -i origin/main
git unwip
```

Push a feature branch with a lease check:

```sh
git push-safe --force-with-lease origin feature/alias-audit
```

## Project layout

```text
.gitconfig             global-style include entry
aliases.gitconfig      alias definitions loaded by git
aliases.toml           review registry and guard notes
bin/git-guard-push.sh  force-push guard
tests/test_aliases.sh  config and guard checks
```

## Development and tests

Run the checks locally:

```sh
bash -n bin/git-guard-push.sh tests/test_aliases.sh
shellcheck -S error bin/git-guard-push.sh tests/test_aliases.sh
bash tests/test_aliases.sh
```

## Limitations and license

The guard is a local convenience, not a server-side policy. Repository hosting rules still need branch protection. See `LICENSE` for terms.
