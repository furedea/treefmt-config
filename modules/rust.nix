# Rust formatting. clippy needs the crate's dependencies and stays in prek and CI.
{ lib, pkgs, ... }:
let
  priority = import ../lib/priority.nix;

  # rustfmt also rewrites the out-of-line modules of a file it is given, even ones treefmt did
  # not select, so format each file through stdin with the rustfmt.toml nearest to it.
  # rustfmt does not read the edition from Cargo.toml either way.
  rustfmt = pkgs.writeShellApplication {
    name = "rustfmt-each";
    runtimeInputs = [ pkgs.rustfmt ];
    text = ''
      nearest_config() {
        local _directory
        _directory=$(dirname "$1")
        while true; do
          for _name in rustfmt.toml .rustfmt.toml; do
            if [[ -f $_directory/$_name ]]; then
              echo "$_directory/$_name"
              return
            fi
          done
          [[ $_directory == . || $_directory == / ]] && return
          _directory=$(dirname "$_directory")
        done
      }

      status=0
      formatted=$(mktemp)
      for file in "$@"; do
        config=$(nearest_config "$file")
        if rustfmt --edition 2024 ''${config:+--config-path "$config"} <"$file" >"$formatted"; then
          cmp --quiet "$formatted" "$file" || cat "$formatted" >"$file"
        else
          echo "rustfmt failed on $file" >&2
          status=1
        fi
      done
      rm -f "$formatted"
      exit "$status"
    '';
  };
in
{
  imports = [ ../lib/file_length.nix ];

  settings.formatter = {
    rustfmt = {
      command = lib.getExe rustfmt;
      includes = [ "*.rs" ];
      priority = priority.format;
    };

    file-length.includes = [ "*.rs" ];
  };
}
