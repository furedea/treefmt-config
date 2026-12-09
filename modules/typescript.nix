# JavaScript and TypeScript. Type-aware oxlint and tsc need node_modules and stay in prek and CI.
{ lib, pkgs, ... }:
let
  priority = import ../lib/priority.nix;

  oxlint = lib.getExe pkgs.oxlint;

  sources = [
    "*.js"
    "*.jsx"
    "*.mjs"
    "*.cjs"
    "*.ts"
    "*.tsx"
    "*.mts"
    "*.cts"
  ];
in
{
  settings.formatter = {
    oxlint-fix = {
      command = oxlint;
      options = [ "--fix" ];
      includes = sources;
      priority = priority.fix;
    };

    oxfmt = {
      command = lib.getExe pkgs.oxfmt;
      options = [ "--write" ];
      includes = sources;
      priority = priority.format;
    };

    oxlint = {
      command = oxlint;
      options = [ "--deny-warnings" ];
      includes = sources;
      priority = priority.lint;
    };
  };
}
