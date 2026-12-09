# Shell scripts.
{ lib, pkgs, ... }:
let
  priority = import ../lib/priority.nix;

  scripts = [
    "*.sh"
    "*.bash"
  ];
in
{
  imports = [ ../lib/file_length.nix ];

  settings.formatter = {
    shfmt = {
      command = lib.getExe pkgs.shfmt;
      options = [ "--write" ];
      includes = scripts;
      priority = priority.format;
    };

    shellcheck = {
      command = lib.getExe pkgs.shellcheck;
      options = [
        "--external-sources"
        "--source-path=SCRIPTDIR"
      ];
      includes = scripts;
      priority = priority.lint;
    };

    file-length.includes = scripts ++ [
      "*.bats"
      "*.zsh"
    ];
  };
}
