# Run Git hooks with prek

## Context and Problem Statement

Once formatting and dependency-free linting live in treefmt, the pre-commit hook runs `treefmt --fail-on-change` plus
the checks that need a project environment (type checkers, dependency checks), and the commit-msg hook runs
commitlint. The hook runner must work in agent sandboxes and in Git worktrees, and must not move the
environment-bound checks into Nix.

## Considered Options

- prek with `prek.toml`
- lefthook
- git-hooks.nix

## Decision Outcome

Chosen option: "prek", because it reads the pre-commit configuration model from a TOML file, ships in nixpkgs
(0.3.11 in 26.05 reads `prek.toml`), and installs its shims into Git's effective hooks directory, which is the shared
one when installed from a worktree. lefthook before 2.1.6 runs hooks under a pty that agent sandboxes deny, and once
treefmt owns the tool list its per-command configuration has nothing left to describe. git-hooks.nix builds every
hook with Nix, which would pull ty, deptry, and the other checks that need the project's environment into Nix and
duplicate the language lock files.

### Consequences

- Good, because the hook configuration is two entries: `treefmt` on pre-commit and commitlint on commit-msg.
- Bad, because prek writes its own cache (`~/.cache/prek`, or `PREK_HOME`) and `prek install` writes the hooks
    directory, which an agent sandbox must allow or leave to the user.

## More Information

- Plan: [furedea/dotfiles#579](https://github.com/furedea/dotfiles/issues/579).
- [Share formatter definitions as treefmt modules](0001_share_formatter_definitions_as_treefmt_modules.md).
