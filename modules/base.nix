# Tools every furedea repository needs: Nix, file names, and GitHub Actions.
{ lib, pkgs, ... }:
let
  priority = import ../lib/priority.nix;

  # statix takes a single target, so fix and then check each file in turn.
  statix = pkgs.writeShellApplication {
    name = "statix-each";
    runtimeInputs = [ pkgs.statix ];
    text = ''
      status=0
      for file in "$@"; do
        statix fix "$file"
        statix check "$file" || status=1
      done
      exit "$status"
    '';
  };

  # ls-lint checks a directory name only when given its path, so add every ancestor directory of
  # each file. Whatever paths it gets, ls-lint walks the whole tree and expands each ignore glob such
  # as `**/node_modules` over all of it, ignored trees included. So it runs on a stand-in tree of
  # empty entries: the entries of the ancestor directories, which keeps `exists` counts intact.
  lsLint = pkgs.writeShellApplication {
    name = "ls-lint-paths";
    runtimeInputs = [ pkgs.ls-lint ];
    text = ''
      declare -A ancestors=()
      paths=()
      for file in "$@"; do
        paths+=("$file")
        directory=$(dirname "$file")
        while [[ -z ''${ancestors[$directory]:-} ]]; do
          ancestors[$directory]=1
          [[ $directory == . ]] || paths+=("$directory")
          directory=$(dirname "$directory")
        done
      done

      # macOS mktemp ignores TMPDIR without a template.
      stand_in=$(mktemp -d "''${TMPDIR:-/tmp}/ls-lint.XXXXXX")
      trap 'rm -rf "$stand_in"' EXIT
      shopt -s dotglob nullglob
      directories=("$stand_in")
      files=()
      for directory in "''${!ancestors[@]}"; do
        for entry in "$directory"/*; do
          if [[ -d $entry && ! -L $entry ]]; then
            directories+=("$stand_in/$entry")
          else
            files+=("$stand_in/$entry")
          fi
        done
      done
      printf '%s\0' "''${directories[@]}" | xargs -0 mkdir -p
      if ((''${#files[@]} > 0)); then
        printf '%s\0' "''${files[@]}" | xargs -0 touch
      fi

      ls_lint --workdir "$stand_in" "''${paths[@]}"
    '';
  };

  workflows = [
    ".github/workflows/*.yml"
    ".github/workflows/*.yaml"
  ];
in
{
  # The same defaults as treefmt-nix, plus release-please's output: generated or VCS files that no
  # formatter should touch.
  settings.excludes = [
    "*.lock"
    "*.diff"
    "*.patch"
    "package-lock.json"
    "go.mod"
    "go.sum"
    ".gitattributes"
    ".gitignore"
    ".gitmodules"
    ".hgignore"
    ".svnignore"
    "LICENSE"
    # release-please regenerates these on every release PR, in the root and in each package path.
    # treefmt's `*` also matches `/`.
    "CHANGELOG.md"
    "*/CHANGELOG.md"
    ".release-please-manifest.json"
  ];

  settings.formatter = {
    statix = {
      command = lib.getExe statix;
      includes = [ "*.nix" ];
      priority = priority.fix;
    };

    nixfmt = {
      command = lib.getExe pkgs.nixfmt;
      includes = [ "*.nix" ];
      priority = priority.format;
    };

    deadnix = {
      command = lib.getExe pkgs.deadnix;
      options = [ "--fail" ];
      includes = [ "*.nix" ];
      priority = priority.lint;
    };

    ls-lint = {
      command = lib.getExe lsLint;
      includes = [ "*" ];
      priority = priority.lint;
    };

    actionlint = {
      command = lib.getExe pkgs.actionlint;
      # Pin the shellcheck that checks `run:` scripts instead of taking whatever is on PATH.
      options = [
        "-shellcheck=${lib.getExe pkgs.shellcheck}"
        "-pyflakes="
      ];
      includes = workflows;
      priority = priority.lint;
    };

    # Offline audits only; the online audits stay in the reusable gha-audit workflow.
    zizmor = {
      command = lib.getExe pkgs.zizmor;
      options = [
        "--offline"
        "--no-progress"
        "--format=plain"
      ];
      includes = workflows ++ [
        "action.yml"
        "action.yaml"
        "*/action.yml"
        "*/action.yaml"
      ];
      priority = priority.lint;
    };
  };
}
