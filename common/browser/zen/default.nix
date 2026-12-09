# Zen Browser configuration via zen-browser-flake.
# Binary installed via Homebrew cask; Nix manages config only.
{ inputs, lib, ... }:
{
  imports = [ inputs.zen-browser.homeModules.default ];

  programs.zen-browser = {
    enable = true;
    package = null; # Homebrew cask manages the binary
    profiles.default = {
      isDefault = true;
      settings = import ./settings.nix;
      userChrome = builtins.readFile ./zen-chrome.css;
      userContent = builtins.readFile ./zen-content.css;
      # NOTE: Zen defaults external links to Little Zen unless zen-space-routing.jsonlz4
      # sets defaultRouteExternal.
      # https://github.com/zen-browser/desktop/blob/83224a781bf16bd8e132ded12e8d054f5031db01/src/zen/space-routing/ZenSpaceRoutingManager.sys.mjs#L784-L786
      spaceRouting.defaultExternalRoute = "most-recent-space";
    };
  };

  stylix.targets.zen-browser = {
    profileNames = [ "default" ];
    enableCss = false;
  };

  # Files not covered by zen-browser-flake's HM module
  home.file =
    let
      zenProfile = "Library/Application Support/Zen/Profiles/default";
    in
    {
      "${zenProfile}/zen-keyboard-shortcuts.json".source = ./zen-keyboard-shortcuts.json;
      "${zenProfile}/handlers.json".text = lib.mkDefault (builtins.readFile ./handlers.json);
    };
}
