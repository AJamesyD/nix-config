final: prev:
let
  version = "0.22.1-Beta";
in
{
  # TODO: delete when nixpkgs ships aerospace 0.22.1-Beta or later.
  # https://github.com/NixOS/nixpkgs/pull/601806
  aerospace = prev.aerospace.overrideAttrs (_: {
    inherit version;
    src = prev.fetchzip {
      url = "https://github.com/nikitabobko/AeroSpace/releases/download/v${version}/AeroSpace-v${version}.zip";
      hash = "sha256-t41X97NUwa6KChmLSbnJz1TGHBY04s1eXlzJtFuod+U=";
    };
  });
}
