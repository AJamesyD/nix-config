# NOTE: Tools managed here must NOT also appear in home.packages.
# Toolbox provides Amazon-specific wrappers (credentials, routing).
# Nix manages open-source tools without Amazon integrations.
{
  config,
  pkgs,
  lib,
  ...
}:
{
  # HACK: kiro-cli's toolbox hook re-runs `aim capabilities install --default` on each update.
  # AIM rewrites ~/.aim/config.json itself, so set the policy through its CLI, not a file.
  # TODO: delete when programs.toolbox.aim gains a policy option:
  # https://code.amazon.com/packages/AmznNix-Community/blobs/mainline/--/homeModules/toolbox/tools/aim.nix
  home.activation.aimPolicies = lib.hm.dag.entryBetween [ "aimPackages" ] [ "toolboxTools" ] ''
    (
      export PATH="$PATH:${config.home.homeDirectory}/.toolbox/bin"
      if command -v aim > /dev/null; then
        policy="$(aim configure policies | ${lib.getExe pkgs.gawk} '$1 == "policy:" { print $2; exit }')" || true
        if [ "$policy" != "DISABLED" ]; then
          run aim configure policies --policy DISABLED \
            || echo "aimPolicies: could not set AIM capabilities policy to DISABLED" >&2
        fi
      fi
    )
  '';

  programs.toolbox = {
    enable = true;
    strict = true;

    # Specialized modules (handle registries, config files, defaults)
    aim = {
      enable = true;
      strict = true;

      skills = {
        AmazonBuilderCoreAISkillSet = { };
        AutoCRReviewerLocalSkill = { };
        RustAISkillSet = { };
      };
      # NOTE: strict mode parses `aim mcp list -i` by word-splitting, so a server whose list
      #   line has a description ("name: Title") is read as the words "name:", "Title" and is
      #   never uninstalled ("No such MCP server"). Such a server cannot be removed by omitting
      #   it here; run `aim mcp uninstall <name>` once. sage-plus-service-mcp was removed this way.
      #   builder-mcp is not listed on purpose: it comes from toolbox `tools`, and listing it
      #   here would install a second copy.
      mcpServers = {
        chorus-mcp = { };
        slack-mcp = { };
      };
    };

    brazil-cli = {
      enable = true;

      # HACK: AmznNix-Community brazil-cli.nix:124,129 default these to the
      #   deprecated `pkgs.stdenv.isDarwin`, which prints an eval warning.
      #   Same values, set here. Drop once upstream uses `hostPlatform`.
      platformOverlay = {
        enable = pkgs.stdenv.hostPlatform.isDarwin;
        versionSet = if pkgs.stdenv.hostPlatform.isDarwin then "BrazilPlatformOverlay/macos" else null;
      };

      settings = lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
        # NOTE: lowercase `packagecache` is the host-side cache section.
        # Distinct from the module's auto-generated `[packageCache]` (capital C) sandbox section.
        packagecache = {
          cacheRoot = "/Volumes/brazil-pkg-cache";
          visibleCacheRoot = "/Volumes/brazil-pkg-cache";
        };
      };

      # NOTE: Node/ruby for brazil-build (npm-pretty-much / cdk-build), pinned to nixpkgs and
      # set declaratively: brazil.prefs is a read-only nix store symlink, so `brazil setup`
      # (which writes the same keys) fails with EACCES. Keys follow brazil's `[cli "bin"]`
      # scheme: node<major>x and ruby<major><minor>. Add e.g. node26x the same way for a new
      # major. Darwin-only: this host-path override is only needed on macOS; the al2 CDD does
      # not use it.
      runtimes = lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
        node24x = "${pkgs.nodejs_24}/bin/node";
        node22x = "${pkgs.nodejs_22}/bin/node";
        ruby34 = "${pkgs.ruby_3_4}/bin/ruby";
      };
    };

    cr.enable = true;
    eda.enable = true;
    kiro.cli.enable = true;
    # NOTE: toolbox rust-analyzer only supports AL2; nix provides it on darwin.
    rust-analyzer.enable = pkgs.stdenv.hostPlatform.isLinux;

    registries = {
      bh.uri = "s3://buildertoolbox-bh-us-west-2/tools.json";
      cr-guide.uri = "s3://code-review-guide-toolbox-registry/tools.json";
      # NOTE: the only registry that ships gitlfs for macOS (osx_arm).
      source-team.uri = "s3://buildertoolbox-registry-source-team-us-west-2/tools.json";
    };

    tools = {
      ada.enable = true;
      aws-outlook-mcp.enable = true;
      axe.enable = true;
      barium.enable = true;
      bh.enable = true;
      bemol.enable = true;
      builder-mcp.enable = true;
      claude-code.enable = true;
      code-search.enable = true;
      cr-guide.enable = true;
      create.enable = true;
      # NOTE: brazilcli's post-install hook installs gitlfs; strict mode would remove it.
      gitlfs.enable = true;
      gordian-knot.enable = true;
      ion.enable = true;
      kirocrew.enable = true;
      pipeline.enable = true;
      vault.enable = true;
    };
  };
}
