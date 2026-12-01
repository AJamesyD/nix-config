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
  # HACK: kiro-cli's toolbox post-install hook runs on every hourly background `toolbox update` and
  # calls `aim capabilities install --default`, which re-adds AIM's enterprise defaults (agent,
  # plugins, MCP servers, toolbox tools) that strict mode then removes on each switch. The opt-out
  # is `capabilitiesPolicy` in ~/.aim/config.json, a file AIM rewrites itself, so nix calls the
  # supported CLI writer instead of owning the file. The top-level policy also makes the agent,
  # plugin and MCP policies effective DISABLED.
  # NOTE: The same hook also runs `aim agents install AtlasAICapabilities` directly, which no
  # policy gates; strict aimPackages removes it again on the next switch.
  # TODO: delete this activation once AmznNix-Community's toolbox module gains an AIM policy
  # option (no upstream issue or PR as of 2026-12-01).
  # NOTE: The opt-out is best-effort. activate runs under `set -eu -o pipefail`, so the aim calls
  # are guarded: a failure (broken, mid-update, lock held) only warns and never aborts the switch.
  # NOTE: awk comes from nixpkgs because the activation PATH (home.emptyActivationPath) has none.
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
      mcpServers = {
        chorus-mcp = { };
        slack-mcp = { };
      };
    };

    brazil-cli = {
      enable = true;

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
      # NOTE: brazilcli's toolbox post-install hook reinstalls gitlfs from the source-team registry
      # whenever it is missing, and Brazil needs Git LFS. Without this, strict mode removes it on
      # every switch and the next hourly background update puts it back.
      gitlfs.enable = true;
      gordian-knot.enable = true;
      ion.enable = true;
      kirocrew.enable = true;
      pipeline.enable = true;
      vault.enable = true;
    };
  };
}
