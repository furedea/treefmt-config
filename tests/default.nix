# Fixture checks for every module in `modules`:
#
# - `<module>-accepts-formatted`: each formatter of the module matches at least one file of
#   `fixtures/<module>/good` and passes on it, and then the whole module passes on it.
# - `<module>-<formatter>-rejects-bad`: the formatter alone fails on `fixtures/<module>/bad/<formatter>`.
#   When `fixtures/<module>/fixed/<formatter>` exists, the files the formatter rewrote must equal it,
#   which shows that automatic fixes are applied.
# - `base-excludes-release-please`: base with docs leaves `fixtures/base/release-please` unchanged.
#
# Each formatter must have exactly one bad fixture, so a new formatter cannot ship without
# evidence that it rejects bad input.
{
  lib,
  pkgs,
  modules,
}:
let
  fixtures = ./fixtures;

  treefmtWith = module: pkgs.treefmt.withConfig module;

  formatterNames = module: lib.attrNames (treefmtWith module).config.settings.formatter;

  badFixtureNames = name: lib.attrNames (builtins.readDir (fixtures + "/${name}/bad"));

  # Runs `script` inside a git checkout of `fixture`, as treefmt walks git-tracked files.
  runInFixture =
    {
      name,
      module,
      fixture,
      script,
    }:
    pkgs.runCommandLocal name
      {
        nativeBuildInputs = [
          pkgs.gitMinimal
          (treefmtWith module)
        ];
        env = {
          LANG = "C.UTF-8";
          LC_ALL = "C.UTF-8";
        };
      }
      ''
        cp -r ${fixture} project
        chmod -R u+w project
        cd project
        git init --quiet --initial-branch main
        git add .
        ${script}
        touch "$out"
      '';

  acceptsFormatted =
    name: module:
    runInFixture {
      name = "${name}-accepts-formatted";
      inherit module;
      fixture = fixtures + "/${name}/good";
      script = ''
        for formatter in ${lib.escapeShellArgs (formatterNames module)}; do
          echo "== $formatter"
          treefmt --ci --formatters "$formatter" 2>&1 | tee log
          if ! grep -Eq 'emitted [1-9][0-9]* files' log; then
            echo "$formatter matched no file of the good fixture" >&2
            exit 1
          fi
        done
        echo "== all formatters"
        treefmt --ci
      '';
    };

  rejectsBad =
    name: module: formatter:
    let
      fixed = fixtures + "/${name}/fixed/${formatter}";
    in
    runInFixture {
      name = "${name}-${formatter}-rejects-bad";
      inherit module;
      fixture = fixtures + "/${name}/bad/${formatter}";
      script = ''
        if treefmt --ci --formatters ${lib.escapeShellArg formatter}; then
          echo "${formatter} accepted the bad fixture" >&2
          exit 1
        fi
      ''
      # Compare tracked files only, as tools may leave caches such as .ruff_cache behind.
      + lib.optionalString (builtins.pathExists fixed) ''
        diff <(cd ${fixed} && find . -type f | sed 's|^\./||' | sort) <(git ls-files | sort)
        git ls-files -z | while IFS= read -r -d "" file; do
          diff ${fixed}/"$file" "$file"
        done
      '';
    };

  # release-please rewrites its changelogs and manifest on every release PR, so base must keep them
  # unchanged even next to docs, whose dprint would reformat Markdown and JSON.
  baseExcludesReleasePlease = runInFixture {
    name = "base-excludes-release-please";
    module = [
      modules.base
      modules.docs
    ];
    fixture = fixtures + "/base/release-please";
    script = "treefmt --ci";
  };

  checksFor =
    name: module:
    let
      formatters = formatterNames module;
      badFixtures = badFixtureNames name;
    in
    assert lib.assertMsg (formatters == badFixtures)
      "module ${name}: bad fixtures ${toString badFixtures} do not match formatters ${toString formatters}";
    {
      "${name}-accepts-formatted" = acceptsFormatted name module;
    }
    // lib.listToAttrs (
      map (formatter: {
        name = "${name}-${formatter}-rejects-bad";
        value = rejectsBad name module formatter;
      }) formatters
    );
in
lib.concatMapAttrs checksFor modules
// {
  base-excludes-release-please = baseExcludesReleasePlease;
}
