# Prose and data files: Markdown, plain text, JSON, and TOML.
{ lib, pkgs, ... }:
let
  priority = import ../lib/priority.nix;

  plugins = pkgs.dprint-plugins;

  # nixpkgs ships dprint-plugin-markdown 0.20.0, which lacks `listIndentKind`.
  markdownPlugin = plugins.mkDprintPlugin {
    pname = "dprint-plugin-markdown";
    version = "0.29.0";
    url = "https://plugins.dprint.dev/markdown-0.29.0.wasm";
    hash = "sha256-cUrqdVXdmDGGG+Rm2osmstkjFtPN5VDvPh9jsx9OowI=";
    description = "Markdown code formatter";
    initConfig = {
      configExcludes = [ ];
      configKey = "markdown";
      fileExtensions = [ "md" ];
    };
    updateUrl = "https://plugins.dprint.dev/dprint/markdown/latest.json";
  };

  # Nix builds set HOME to a directory that does not exist, where dprint cannot create the
  # cache of compiled plugins.
  dprint = pkgs.writeShellApplication {
    name = "dprint-cached";
    runtimeInputs = [ pkgs.dprint ];
    text = ''
      if [[ -z ''${DPRINT_CACHE_DIR:-} && ! -d ''${HOME:-} ]]; then
        DPRINT_CACHE_DIR=$(mktemp -d)
        export DPRINT_CACHE_DIR
      fi
      exec dprint "$@"
    '';
  };

  dprintConfig = (pkgs.formats.json { }).generate "dprint.json" {
    json.indentWidth = 2;
    toml = { };
    markdown = {
      listIndentKind = "pythonMarkdown";
      textWrap = "maintain";
    };
    plugins = [
      "${plugins.dprint-plugin-json}/plugin.wasm"
      "${plugins.dprint-plugin-toml}/plugin.wasm"
      "${markdownPlugin}/plugin.wasm"
    ];
  };
in
{
  settings.formatter = {
    autocorrect = {
      command = lib.getExe pkgs.autocorrect;
      options = [ "--fix" ];
      includes = [
        "*.md"
        "*.txt"
      ];
      priority = priority.fix;
    };

    dprint = {
      command = lib.getExe dprint;
      options = [
        "fmt"
        "--config=${dprintConfig}"
      ];
      includes = [
        "*.json"
        "*.md"
        "*.toml"
      ];
      priority = priority.format;
    };
  };
}
