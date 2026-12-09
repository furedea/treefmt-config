# Rust formatting. clippy needs the crate's dependencies and stays in prek and CI.
{ lib, pkgs, ... }:
let
  priority = import ../lib/priority.nix;

  # rustfmt also rewrites the out-of-line modules of a file it is given, even ones treefmt did
  # not select, so format each file through stdin with the rustfmt.toml nearest to it.
  # rustfmt does not read the edition from Cargo.toml either way, so the edition comes from
  # rustfmt.toml or defaults to 2024.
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
        arguments=()
        if [[ -n $config ]]; then
          arguments+=(--config-path "$config")
        fi
        # --edition overrides rustfmt.toml, so pass the default only when the config sets none.
        if [[ -z $config ]] || ! grep --quiet --extended-regexp '^[[:space:]]*edition[[:space:]]*=' "$config"; then
          arguments+=(--edition 2024)
        fi
        if rustfmt "''${arguments[@]}" <"$file" >"$formatted"; then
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
