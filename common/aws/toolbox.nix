# NOTE: Tools managed here must NOT also appear in home.packages.
# Toolbox provides Amazon-specific wrappers (credentials, routing).
# Nix manages open-source tools without Amazon integrations.
{
  config,
  pkgs,
  lib,
  ...
}:
let
  # WHY: upstream strict mode cannot remove an MCP server that `aim mcp list -i` prints as
  #   "name: Title" (it word-splits the text). This reads the JSON listing instead, where the
  #   server id is its own field, so a title cannot break the name.
  # WHY: builder-mcp is skipped in case aim ever registers it (today aim does not list it), so
  #   this script can never remove the toolbox copy. chorus-mcp and slack-mcp are kept because they are declared, so they are in the declared list below.
  # WHY: every failure is soft so a broken prune never fails the whole home-manager switch.
  # NOTE: delete this script, aimPruneMcp below and its comment once upstream aim-activation.sh
  #   (AmznNix-Community homeModules/toolbox/tools/aim-activation.sh, strict MCP cleanup loop
  #   `for srv in $(comm ...)`) parses `aim mcp list -i -o JSON`. You can tell it is fixed when
  #   a server printed as "name: Title" is removed by a plain nixswitch without this script,
  #   and the switch log has no "No such MCP server" lines while such a titled server is
  #   installed. The ~12 "Removing agent" junk lines are a separate upstream bug (agent list
  #   parsing) that this script does not fix. They are harmless.
  pruneMcp = pkgs.writeShellApplication {
    name = "aim-prune-mcp";
    runtimeInputs = [
      pkgs.jq
      pkgs.coreutils
    ];
    text = ''
      declared="$1"
      if ! listing="$(aim mcp list -i -o JSON 2>/dev/null)"; then
        echo "aim-prune-mcp: could not list MCP servers, skipping" >&2
        exit 0
      fi
      # WHY: servers that installed agent specs depend on are kept, as upstream does.
      agent_specs=()
      for spec in "$HOME"/.aim/packages/*/agents/*.agent-spec.json; do
        [ -f "$spec" ] && agent_specs+=("$spec")
      done
      if [ "''${#agent_specs[@]}" -gt 0 ]; then
        needed="$(jq -r '.dependencies.mcpRegistry // {} | keys[]' "''${agent_specs[@]}" 2>/dev/null || true)"
      else
        needed=""
      fi
      # WHY: mapfile reads one id per line, so a space in any value cannot split a name.
      mapfile -t doomed < <(
        jq -r --argjson declared "$declared" --arg needed "$needed" '
          ($needed | split("\n")) as $n
          | .installedBundles[]?
          | .bundleId as $id
          | select($id != null and $id != "builder-mcp")
          | select(($declared | index($id)) == null and ($n | index($id)) == null)
          | $id
        ' <<< "$listing" || true
      )
      for srv in "''${doomed[@]}"; do
        echo "aim-prune-mcp: removing undeclared MCP server: $srv"
        aim mcp uninstall "$srv" || echo "aim-prune-mcp: could not uninstall $srv" >&2
      done
    '';
  };
  declaredMcp = builtins.toJSON (builtins.attrNames config.programs.toolbox.aim.mcpServers);
in
{
  # WHY: runs after upstream aimPackages (which installs the declared servers) so only
  #   leftovers are pruned. It needs no sudo: aim writes under the user's home.
  # WHY: gated on aim.strict because removing undeclared servers is what strict mode means.
  #   With strict off, someone may install servers by hand and this must not delete them.
  home.activation.aimPruneMcp = lib.mkIf config.programs.toolbox.aim.strict (
    lib.hm.dag.entryAfter [ "aimPackages" ] ''
      (
        export PATH="$PATH:${config.home.homeDirectory}/.toolbox/bin"
        if command -v aim > /dev/null; then
          run ${lib.getExe pruneMcp} ${lib.escapeShellArg declaredMcp} \
            || echo "aimPruneMcp: prune step failed, continuing" >&2
        fi
      )
    ''
  );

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
      # NOTE: upstream aim-activation.sh word-splits the text of `aim mcp list -i`, so a server
      #   printed as "name: Title" is read as the words "name:" and "Title" and strict mode never
      #   removes it ("No such MCP server"). The aimPruneMcp activation above removes any server
      #   not listed here, so to drop one, delete it from this list and switch.
      #   builder-mcp comes from toolbox (tools.builder-mcp) and is not listed here, so that only
      #   one source installs it.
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
