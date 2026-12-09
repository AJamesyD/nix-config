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
      # Zen puts compact mode on Cmd+S; move it to Cmd+Opt+C so Cmd+S saves the page.
      keyboardShortcuts = [
        {
          id = "key_savePage";
          key = "s";
          modifiers.accel = true;
        }
        {
          id = "key_openAddons";
          key = "a";
          modifiers = {
            accel = true;
            shift = true;
          };
        }
        {
          id = "zen-compact-mode-toggle";
          key = "c";
          modifiers = {
            accel = true;
            alt = true;
          };
        }
        {
          id = "zen-workspace-forward";
          key = "e";
          modifiers = {
            accel = true;
            alt = true;
          };
        }
        {
          id = "zen-workspace-backward";
          key = "q";
          modifiers = {
            accel = true;
            alt = true;
          };
        }
        {
          id = "zen-toggle-sidebar";
          key = "b";
          modifiers.alt = true;
        }
      ]
      # Unbind Ctrl+1..0 (Zen's switch-to-space-N).
      ++ map (n: {
        id = "zen-workspace-switch-${toString n}";
        disabled = true;
      }) (lib.range 1 10);
    };

    # NOTE: the Amazon add-ons are not on AMO (see amazon.nix).
    # https://mozilla.github.io/policy-templates/#extensionsettings
    policies.ExtensionSettings =
      lib.genAttrs
        [
          # uBlock Origin
          "uBlock0@raymondhill.net"
          # Dark Reader
          "addon@darkreader.org"
          # Vimium
          "{d7742d87-e61d-4b78-b8a1-b469842139fa}"
          # Refined GitHub
          "{a4c4eda4-fb84-4a84-b4a1-f7c1cbf2a1ad}"
          # Tampermonkey
          "firefox@tampermonkey.net"
          # Auto Tab Discard
          "{c2c003ee-bd69-42a2-b0e9-6f34222cb046}"
          # one-sec
          "one-sec@one-sec.app"
          # Multi-Account Containers
          "@testpilot-containers"
        ]
        (id: {
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/${id}/latest.xpi";
          installation_mode = "normal_installed";
        });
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
      "${zenProfile}/handlers.json".text = lib.mkDefault (builtins.readFile ./handlers.json);
    };
}
