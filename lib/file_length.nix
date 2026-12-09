# A formatter that fails for a file longer than 500 lines. Language modules import this module
# and add their globs to `includes`; the module system merges the lists.
{ lib, pkgs, ... }:
let
  priority = import ./priority.nix;

  fileLength = pkgs.writeShellApplication {
    name = "file-length";
    text = ''
      max_lines=500
      status=0
      for file in "$@"; do
        lines=$(wc -l < "$file")
        if ((lines > max_lines)); then
          echo "$file: $lines lines (max $max_lines)" >&2
          status=1
        fi
      done
      exit "$status"
    '';
  };
in
{
  settings.formatter.file-length = {
    command = lib.getExe fileLength;
    priority = priority.lint;
  };
}
