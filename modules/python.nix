# Python checks that need no installed dependencies. ty, deptry, and pytest need the project's
# environment and stay in prek and CI.
{ lib, pkgs, ... }:
let
  priority = import ../lib/priority.nix;

  ruff = lib.getExe pkgs.ruff;

  sources = [
    "*.py"
    "*.pyi"
  ];
in
{
  imports = [ ../lib/file_length.nix ];

  settings.formatter = {
    # Explicit file arguments bypass ruff's `exclude` unless `--force-exclude` is given.
    ruff-fix = {
      command = ruff;
      options = [
        "check"
        "--fix-only"
        "--force-exclude"
        "--quiet"
      ];
      includes = sources;
      priority = priority.fix;
    };

    ruff-format = {
      command = ruff;
      options = [
        "format"
        "--force-exclude"
        "--quiet"
      ];
      includes = sources;
      priority = priority.format;
    };

    ruff-check = {
      command = ruff;
      options = [
        "check"
        "--force-exclude"
        "--output-format=concise"
        "--quiet"
      ];
      includes = sources;
      priority = priority.lint;
    };

    # At 100% confidence vulture reports only what one file decides: unreachable code and unused
    # function arguments, which callbacks and overrides may need to name with a leading underscore.
    vulture = {
      command = lib.getExe pkgs.python3Packages.vulture;
      options = [ "--min-confidence=100" ];
      includes = [ "*.py" ];
      priority = priority.lint;
    };

    file-length.includes = [ "*.py" ];
  };
}
