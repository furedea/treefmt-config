# treefmt-config

Shared [treefmt](https://github.com/numtide/treefmt) modules for furedea repositories. Each module defines the
formatters and the dependency-free linters of one language for nixpkgs' `pkgs.treefmt.withConfig`. A module takes
the repository's `pkgs` and pins no nixpkgs of its own, so tool versions follow the repository's `flake.lock`.

## Usage

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";
    treefmt-config.url = "github:furedea/treefmt-config";
  };

  outputs =
    { self, nixpkgs, treefmt-config }:
    let
      system = "aarch64-darwin";
      pkgs = nixpkgs.legacyPackages.${system};
      treefmt = pkgs.treefmt.withConfig [
        treefmt-config.modules.base
        treefmt-config.modules.docs
        treefmt-config.modules.python
        ./treefmt.nix # repository-specific settings, such as extra excludes
      ];
    in
    {
      formatter.${system} = treefmt;
      checks.${system}.formatting = treefmt.check self;
    };
}
```

`nix fmt` then formats the whole tree, `treefmt <file>` formats one file, and `nix flake check` fails when a file is
not formatted or a linter reports it. treefmt finds the tree root with Git, so run it inside the repository.

## Modules

Formatters run per file in this order: automatic fixes, then formatting, then checks that only report.

| Module       | Files                                 | Tools                                                                          |
| ------------ | ------------------------------------- | ------------------------------------------------------------------------------ |
| `base`       | `*.nix`, every path, GitHub workflows | statix (fix and check), nixfmt, deadnix, ls-lint, actionlint, zizmor (offline) |
| `docs`       | `*.md`, `*.txt`, `*.json`, `*.toml`   | autocorrect, dprint                                                            |
| `shell`      | `*.sh`, `*.bash` (`*.bats`, `*.zsh`)  | shfmt, shellcheck, file length                                                 |
| `python`     | `*.py`, `*.pyi`                       | ruff (fix, format, check), vulture at 100% confidence, file length             |
| `go`         | `*.go`                                | gofumpt                                                                        |
| `rust`       | `*.rs`                                | rustfmt (edition from `rustfmt.toml`, else 2024), file length                  |
| `typescript` | `*.{js,jsx,mjs,cjs,ts,tsx,mts,cts}`   | oxlint (fix and check), oxfmt                                                  |
| `tex`        | `*.tex`, `*.bib`, `*.cls`, `*.sty`    | tex-fmt, chktex                                                                |
| `lua`        | `*.lua`                               | stylua, selene, file length                                                    |

- `base` also excludes the files that treefmt-nix excludes by default (lock files, patches, `go.mod`, `go.sum`, VCS
    files, `LICENSE`) and the files release-please regenerates on every release PR (`CHANGELOG.md` at any depth,
    `.release-please-manifest.json`). ls-lint reads `.ls-lint.yml` from the tree root.
- "file length" fails for a file longer than 500 lines.
- Checks that need the project's dependencies (ty, deptry, pytest, golangci-lint, clippy, tsc, type-aware oxlint)
    are not in treefmt; run them from prek and CI.
- Tool configuration files in the repository (`pyproject.toml`, `.oxlintrc.json`, `stylua.toml`, `selene.toml`,
    `.github/actionlint.yaml`, ...) still apply. selene and vulture read theirs from the tree root.

## Development

`nix flake check` builds the fixture checks in `tests/`: every formatter of every module must reject its
`tests/fixtures/<module>/bad/<formatter>` fixture, rewrite it into `fixed/<formatter>` when that exists, and accept
`tests/fixtures/<module>/good`. The decisions behind this repository are in [docs/adr](docs/adr).
