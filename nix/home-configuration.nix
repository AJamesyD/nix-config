{ withSystem, inputs, ... }:
let
  inherit (inputs) self home-manager nixpkgs;
  inherit (nixpkgs) lib;

  genModules =
    hostName:
    { homeDirectory, username, ... }:
    { config, pkgs, ... }:
    {
      imports = [
        (../hosts + "/${hostName}")
      ];

      home = {
        inherit homeDirectory;
        inherit username;

        sessionVariables = {
          # NOTE: May have to chmod +x -R terminfo definitions (not sure why)
          TERMINFO_DIRS = "${config.home.profileDirectory}/share/terminfo:/etc/terminfo:/lib/terminfo:/usr/share/terminfo";
          # NOTE: flake config name, for tooling (e.g. nixd LSP config)
          _NIX_HOSTNAME = hostName;
        };
      };

      nix = {
        enable = true;
        package = pkgs.nixVersions.latest;
        registry = {
          self.flake = self;
          nixpkgs.flake = nixpkgs;
          p.flake = nixpkgs;
        };
        settings = {
          flake-registry = "${config.xdg.configHome}/nix/registry.json";
          # `<nixpkgs>` (nix-shell -p, nix repl '<nixpkgs>') resolves via the registry above,
          #   so it matches the flake's pinned nixpkgs. Upstream Nix leaves nix-path empty.
          nix-path = [ "nixpkgs=flake:nixpkgs" ];
          trusted-users = [ username ];
        };
      };

      programs = {
        home-manager = {
          enable = true;
        };
      };

      targets.genericLinux.enable = true;

      xdg = {
        enable = true;
        dataFile.nixpkgs.source = nixpkgs;
      };
    };

  genConfiguration =
    hostName:
    { hostPlatform, type, ... }@attrs:
    withSystem hostPlatform (
      { pkgs, ... }:
      home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        modules = [
          (genModules hostName attrs)
          inputs.nix-index-database.homeModules.default
          { programs.nix-index-database.comma.enable = true; }
          inputs.stylix.homeModules.stylix
          inputs.amzn-community.homeModules.default
          inputs.sops-nix.homeManagerModules.sops
          inputs.rex.homeManagerModules.default
        ];
        extraSpecialArgs = {
          hostType = type;
          inherit hostName;
          inherit (inputs) self;
          inherit inputs;
        };
      }
    );
in
lib.mapAttrs genConfiguration (lib.filterAttrs (_: host: host.type == "home-manager") self.hosts)
