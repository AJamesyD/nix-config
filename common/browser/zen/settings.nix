# Zen Browser about:config preferences enforced via user.js.
# Extracted from prefs.js: only intentional settings, not session state.
# zen.view.window.scheme comes from stylix.polarity; a second definition would conflict.
{
  # -- Zen-specific --
  "zen.tabs.vertical.right-side" = true;
  "zen.view.compact.enable-at-startup" = true;
  "zen.view.compact.hide-toolbar" = true;
  "zen.view.compact.toolbar-flash-popup" = true;
  "zen.view.use-single-toolbar" = false;
  "zen.view.experimental-no-window-controls" = true;
  "zen.view.grey-out-inactive-windows" = false;
  # Milliseconds the compact toolbar stays after the pointer leaves.
  "zen.view.compact.toolbar-hide-after-hover.duration" = 500;
  "zen.theme.gradient.show-custom-colors" = true;
  "zen.watermark.enabled" = false;

  # -- Browser behavior --
  "browser.contentblocking.category" = "strict";
  "browser.download.useDownloadDir" = false;
  # Zen turns form history off by default; keep it on.
  "browser.formfill.enable" = true;
  # 0 = dark toolbar theme (1 light, 2 system).
  "browser.theme.toolbar-theme" = 0;
  # Zen hides the bookmarks toolbar by default ("never").
  "browser.toolbars.bookmarks.visibility" = "always";
  "browser.urlbar.suggest.clipboard" = false;

  # -- Privacy & Security --
  "dom.security.https_only_mode" = true;
  "network.dns.disablePrefetch" = true;
  # No speculative preconnects (URL bar, Places hover, rel=preconnect).
  "network.http.speculative-parallel-limit" = 0;
  "network.prefetch-next" = false;

  # -- Extensions --
  "extensions.formautofill.addresses.enabled" = false;
  "extensions.formautofill.creditCards.enabled" = false;

  # -- General preferences --
  # Skip the one-time flash of the find field when the findbar first opens.
  "accessibility.typeaheadfind.flashBar" = 0;
  "findbar.highlightAll" = true;
  # Sites that support prefers-color-scheme render dark.
  "layout.css.prefers-color-scheme.content-override" = 0;
  # Stops Mozilla from remotely rolling out feature changes (Nimbus).
  "nimbus.rollouts.enabled" = false;

  # -- Power optimization --
  # Throttle background tab JS timers from 1s to 10s to cut CPU wake-ups
  # across many open tabs. Failure mode: stale data until the tab is focused.
  "dom.min_background_timeout_value" = 10000;

  # -- Memory optimization --
  # Fewer site-isolated content processes (default 4) and fewer prelaunched
  # ones (default 3) to cut per-process memory, at the cost of weaker crash
  # isolation between sites.
  "dom.ipc.processCount.webIsolated" = 2;
  "dom.ipc.processPrelaunch.fission.number" = 1;
  # Firefox unloads tabs only under low memory; this lowers the minimum idle
  # time before a tab is eligible from 10 to 5 minutes (in ms).
  "browser.tabs.min_inactive_duration_before_unload" = 300000;
  # Pages kept in the back/forward cache (default -1 = scaled to RAM).
  "browser.sessionhistory.max_total_viewers" = 4;
  # Back/forward history per tab (default 50).
  "browser.sessionhistory.max_entries" = 25;
  # Closed tabs kept for undo (default 25).
  "browser.sessionstore.max_tabs_undo" = 10;
}
