# Fixture checks for every module in `modules`:
#
# - `<module>-accepts-formatted`: each formatter of the module matches at least one file of
#   `fixtures/<module>/good` and passes on it, and then the whole module passes on it.
# - `<module>-<formatter>-rejects-bad`: the formatter alone fails on `fixtures/<module>/bad/<formatter>`.
#   When `fixtures/<module>/fixed/<formatter>` exists, the files the formatter rewrote must equal it,
#   which shows that automatic fixes are applied.
# - `base-excludes-release-please`: base with docs leaves `fixtures/base/release-please` unchanged.
# - `base-ls-lint-skips-ignored-trees`: ls-lint reads no tree that `.ls-lint.yml` ignores.
# - `base-ls-lint-reports-ancestor-directory`: ls-lint still reports a bad directory name above the
#   parent of a file.
# - `base-ls-lint-counts-ungiven-siblings`: an `exists` rule counts the files ls-lint was not given.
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

  # Two symlinks to `..` in every tree that `.ls-lint.yml` ignores make a walk into any of them
  # exponential, so ls-lint finishes within the timeout only if it reads none of them.
  lsLintInTrapped =
    { name, fixture }:
    script:
    runInFixture {
      inherit name;
      module = modules.base;
      fixture = fixtures + "/base/${fixture}";
      script = ''
        for tree in .git node_modules target .direnv result; do
          mkdir -p "$tree"
          ln -s .. "$tree/loop-a"
          ln -s .. "$tree/loop-b"
        done
        ${script}
      '';
    };

  lsLintSkipsIgnoredTrees = lsLintInTrapped {
    name = "base-ls-lint-skips-ignored-trees";
    fixture = "good";
  } "timeout 60 treefmt --ci --formatters ls-lint";

  # The bad name is on a grandparent of the only file, which ls-lint checks only when given it.
  lsLintReportsAncestorDirectory =
    lsLintInTrapped
      {
        name = "base-ls-lint-reports-ancestor-directory";
        fixture = "bad/ls-lint";
      }
      ''
        if timeout 60 treefmt --ci --formatters ls-lint 2>&1 | tee ../log; then
          echo "ls-lint accepted src/Bad_Dir" >&2
          exit 1
        fi
        grep -F 'src/Bad_Dir failed' ../log
      '';

  # Given one file, ls-lint still counts the siblings it was not given for an `exists` rule.
  lsLintCountsUngivenSiblings = runInFixture {
    name = "base-ls-lint-counts-ungiven-siblings";
    module = modules.base;
    fixture = fixtures + "/base/ls-lint-exists";
    script = ''
      treefmt --ci --formatters ls-lint docs/a.md
      rm docs/b.md
      if treefmt --ci --formatters ls-lint docs/a.md 2>&1 | tee ../log; then
        echo "ls-lint did not count the siblings of docs/a.md" >&2
        exit 1
      fi
      grep -F 'exists:3 (found 2)' ../log
    '';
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
  base-ls-lint-skips-ignored-trees = lsLintSkipsIgnoredTrees;
  base-ls-lint-reports-ancestor-directory = lsLintReportsAncestorDirectory;
  base-ls-lint-counts-ungiven-siblings = lsLintCountsUngivenSiblings;
}
