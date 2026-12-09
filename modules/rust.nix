# Rust formatting. clippy needs the crate's dependencies and stays in prek and CI.
{ lib, pkgs, ... }:
let
  priority = import ../lib/priority.nix;
in
{
  imports = [ ../lib/file_length.nix ];

  settings.formatter = {
    # rustfmt does not read the edition from Cargo.toml when it is given files.
    rustfmt = {
      command = lib.getExe pkgs.rustfmt;
      options = [
        "--edition"
        "2024"
      ];
      includes = [ "*.rs" ];
      priority = priority.format;
    };

    file-length.includes = [ "*.rs" ];
  };
}
