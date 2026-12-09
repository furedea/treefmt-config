# Share formatter definitions as treefmt modules for nixpkgs' withConfig

## Context and Problem Statement

Every furedea repository formats and lints its files in three places: lefthook, the CI jobs, and the agent's
post-edit hook. Each place spells out its own tool list and flags, and they already disagree (nixfmt is not in CI,
and autocorrect covers different files in each place). One definition must drive all three, and it must be shared
across repositories without making each repository follow a second nixpkgs.

## Considered Options

- treefmt modules in this repository, evaluated by each repository with nixpkgs' `pkgs.treefmt.withConfig`
- treefmt-nix, with its `programs.*` options
- Keep per-tool commands in each repository's hooks and CI

## Decision Outcome

Chosen option: "treefmt modules for `pkgs.treefmt.withConfig`", because `withConfig` ships with nixpkgs and accepts a
list of modules, so a repository combines the shared modules with its own `treefmt.nix` while every tool comes from
the repository's own nixpkgs; the modules take `pkgs` and pin nothing themselves. treefmt-nix adds a flake input
whose option set, defaults, and release cadence the repositories would also have to follow, for programs that are a
few lines of `settings.formatter` each. Per-tool commands are the duplication this decision removes.

### Consequences

- Good, because `nix fmt`, `checks.formatting`, prek, and the agent hook run the same `treefmt`, so the three places
    cannot drift apart.
- Good, because tool versions follow each repository's nixpkgs, which Renovate already updates.
- Bad, because the modules write each tool's flags themselves instead of reusing treefmt-nix's tested program
    definitions; `tests/default.nix` makes every formatter prove it rejects a bad fixture and accepts a good one.
- Bad, because a plugin that nixpkgs does not ship in a usable version (dprint-plugin-markdown) is pinned here by
    URL and hash.

## More Information

- Plan: [furedea/dotfiles#579](https://github.com/furedea/dotfiles/issues/579).
- [Run Git hooks with prek](0002_run_git_hooks_with_prek.md).
