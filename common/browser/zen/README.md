# Zen Browser

Config managed by Nix via
[zen-browser-flake](https://github.com/0xc000022070/zen-browser-flake)
with `package = null` (Homebrew cask manages the binary).

## Files

| File | Purpose |
|---|---|
| `default.nix` | Module: imports zen-browser-flake, configures profile, AMO extensions, Stylix target, external-link routing, places files |
| `settings.nix` | `about:config` prefs enforced via `user.js` |
| `amazon.nix` | Work-only: Amazon extension list, container pref, `handlers.json` additions |
| `handlers.json` | File and protocol handlers |
| `zen-chrome.css`, `zen-content.css` | `userChrome.css`, `userContent.css` |

## Common tasks

### Add or change a setting

1. Find the pref name in `about:config`.
2. Add it to `settings.nix`.
3. `darwin-rebuild switch` + restart Zen.

Prefs listed in `settings.nix` are reapplied from `user.js` on every
start. Changing one in `about:config` works until the next restart;
prefs not in `settings.nix` keep whatever value you set.

Removing a pref from `settings.nix` does not reset it: the last value
stays in `prefs.js`. Reset it in `about:config` too.

### Install an extension

AMO extensions are installed by policy from
`programs.zen-browser.policies.ExtensionSettings` in `default.nix`, and AMO
keeps them updated.

1. Read the ID in `about:debugging#/runtime/this-firefox`.
2. Add it to the list in `default.nix`.
3. `darwin-rebuild switch` + restart Zen.

Extension settings are not managed: set them in each extension.
Amazon extensions are not on AMO. Install them by hand (list in `amazon.nix`).

### Update keyboard shortcuts

1. Make changes in Zen's keyboard shortcuts UI.
2. Format and commit the updated file:
   ```sh
   cp ~/Library/Application\ Support/Zen/Profiles/default/zen-keyboard-shortcuts.json \
      ~/.config/nix/common/browser/zen/
   cd ~/.config/nix && jq '.' common/browser/zen/zen-keyboard-shortcuts.json > tmp.json \
      && mv tmp.json common/browser/zen/zen-keyboard-shortcuts.json
   ```
3. `darwin-rebuild switch`.

### Update handlers (file/protocol associations)

1. Change the handler in Zen's settings. Zen replaces the Nix symlink
   with a real `handlers.json`.
2. Copy and format the file:
   ```sh
   jq . ~/Library/Application\ Support/zen/Profiles/default/handlers.json \
      > ~/.config/nix/common/browser/zen/handlers.json
   ```
3. On a work machine, delete the `acme` scheme and the `outlook.office.com`
   mailto handler from the copy: `amazon.nix` adds those.
4. Quit Zen. Delete `handlers.json` in the profile so Home Manager does not
   need to back it up (a leftover `handlers.json.bak` would block the
   switch). Then `darwin-rebuild switch`.

### Bookmarks

Not managed by Nix. Use Firefox Sync or manual export/import.
