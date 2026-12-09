# Lua sources.
{ lib, pkgs, ... }:
let
  priority = import ../lib/priority.nix;
in
{
  imports = [ ../lib/file_length.nix ];

  settings.formatter = {
    # stylua finds the stylua.toml nearest to each file.
    stylua = {
      command = lib.getExe pkgs.stylua;
      includes = [ "*.lua" ];
      priority = priority.format;
    };

    # selene reads selene.toml from the tree root only.
    selene = {
      command = lib.getExe pkgs.selene;
      includes = [ "*.lua" ];
      priority = priority.lint;
    };

    file-length.includes = [ "*.lua" ];
  };
}
