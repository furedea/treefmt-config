# Go formatting. golangci-lint needs the module's dependencies and stays in prek and CI.
{ lib, pkgs, ... }:
let
  priority = import ../lib/priority.nix;
in
{
  settings.formatter.gofumpt = {
    command = lib.getExe pkgs.gofumpt;
    options = [ "-w" ];
    includes = [ "*.go" ];
    priority = priority.format;
  };
}
