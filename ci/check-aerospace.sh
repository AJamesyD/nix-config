#!/usr/bin/env bash
# Check that the command strings in the m3-work-laptop AeroSpace settings name
# things that exist: subcommands, their flags and absolute paths.
#
# NOTE: nix only proves the TOML was written. A wrong subcommand, flag or path
#   is accepted at build time and fails silently when the key is pressed.
#
# NOTE: needs only the aerospace binary, not a running server or a GUI session.
#   Run on aarch64-darwin, where the package builds. Positional args are
#   forwarded to nix, as in eval-hosts.sh.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

flake=.#darwinConfigurations.m3-work-laptop.config.services.aerospace
aerospace=$(nix build --no-link --print-out-paths "$flake.package" "$@")/bin/aerospace

# Every string AeroSpace runs: bindings, window rule commands and callbacks.
commands=$(nix eval --json "$flake.settings" "$@" | jq -r '
	[.mode[].binding, [."on-window-detected"[].run], ."on-focus-changed",
	 ."on-focused-monitor-changed", ."on-mode-changed", ."exec-on-workspace-change"]
	| .. | strings')

# One "<subcommand> <args>" line per AeroSpace command. exec-and-forget lines
# run in a shell, so only an explicit "aerospace <subcommand>" inside them counts.
invocations=$(
	{
		grep -v '^exec-and-forget' <<<"$commands" | sed -E 's/ ?(&&|\|\||;) ?/\n/g'
		grep -oE 'aerospace [a-z][a-z-]*[^;&|)"]*' <<<"$commands" | sed 's/^aerospace //'
	} | grep -E '^[a-z][a-z0-9-]*( |$)' | sort -u
)

status=0
while read -r subcommand args; do
	if ! help=$("$aerospace" "$subcommand" --help 2>&1); then
		echo "FAIL unknown subcommand: $subcommand"
		status=1
		continue
	fi
	while read -r flag; do
		if ! grep -qF -- "$flag" <<<"$help"; then
			echo "FAIL $subcommand has no flag $flag"
			status=1
		fi
	done < <(grep -oE -- '--[a-z][a-z-]*' <<<"$args")
done <<<"$invocations"

# A bare word that starts a shell command inside exec-and-forget must resolve on PATH.
while read -r word; do
	command -v "$word" >/dev/null || { echo "FAIL not a command: $word" && status=1; }
done < <(
	grep '^exec-and-forget' <<<"$commands" | sed -E 's/^exec-and-forget //; s/ ?(&&|\|\||;) ?/\n/g' |
		sed -E 's/^[({ ]+//; s/ .*//' | grep -E '^[a-z][a-z0-9-]*$' | sort -u
)

# Only paths that exist on every machine: the nix store, Homebrew and the base system.
# A path to a tool nix does not install (e.g. /run/current-system/sw/bin/sketchybar) fails here.
while read -r path; do
	case $path in
	/nix/store/*) [[ -x $path ]] || { echo "FAIL missing $path" && status=1; } ;;
	/opt/homebrew/bin/* | /usr/bin/* | /bin/*) ;;
	*) echo "FAIL path outside nix store, Homebrew and system: $path" && status=1 ;;
	esac
done < <(grep -oE '/(nix|opt|run|usr|bin)/[^ "$)]+' <<<"$commands" | sort -u)

# launchd, exec-and-forget and SketchyBar each start with their own PATH, so a
# tool is named by absolute path, never bare. Lua strings are read as quoted text.
bare='(^|[[:space:](|&;])(aerospace|sketchybar|borders)[[:space:]]'
lua_strings=$(grep -rhoE '"[^"]*"' hosts/m3-work-laptop/sketchybar --include='*.lua' || true)
if grep -nE "$bare" <<<"$commands"$'\n'"$lua_strings"; then
	echo "FAIL bare tool name above, use an absolute path"
	status=1
fi

echo "checked $(wc -l <<<"$invocations" | tr -d ' ') aerospace invocations"
exit "$status"
