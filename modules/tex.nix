# LaTeX sources and bibliographies.
{ lib, pkgs, ... }:
let
  priority = import ../lib/priority.nix;

  # The chktex package alone lacks the chktexrc that defines its default checks.
  texlive = pkgs.texliveInfraOnly.withPackages (packages: [ packages.chktex ]);
in
{
  settings.formatter = {
    tex-fmt = {
      command = lib.getExe pkgs.tex-fmt;
      includes = [
        "*.tex"
        "*.bib"
        "*.cls"
        "*.sty"
      ];
      priority = priority.format;
    };

    # Warning 22 (comment displayed) and 30 (multiple spaces) conflict with tex-fmt's output.
    chktex = {
      command = "${texlive}/bin/chktex";
      options = [
        "--quiet"
        "--nowarn=22"
        "--nowarn=30"
      ];
      includes = [ "*.tex" ];
      priority = priority.lint;
    };
  };
}
