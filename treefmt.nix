# This repository's own additions to the shared modules.
{
  # Bad fixtures are wrong on purpose; tests/default.nix checks them.
  settings.excludes = [ "tests/fixtures/*" ];
}
