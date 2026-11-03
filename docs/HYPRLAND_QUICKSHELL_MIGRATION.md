# Hyprland + Quickshell migration — runbook

Read `docs/MIGRATION_STATUS.md` first for current progress and decisions.
This file is the stable instructions. The status file is the mutable state.

## Goal

Replace GNOME on Taihou with Hyprland + Quickshell in one system generation.
Own the shell: bar, dock, launcher, notifications, OSD, lock. The greeter
stays stock (tuigreet) for v1. Later batches add a custom greeter and
dynamic theming.

## Non-goals (v1)

- Custom greeter. tuigreet is enough.
- UWSM. HM's `wayland.windowManager.hyprland.systemd.enable` (default true)
  provides `hyprland-session.target -> graphical-session.target`.
- Plasma / KDE Frameworks packages. Nothing in the app set needs them.
- Replacing GTK apps (Nautilus, Ptyxis, Papers, ...). They are apps, not the
  desktop. They keep working via dconf + gvfs.
- Changes to Hearts or TaihouLite. `modules/gnome.nix` stays for them.

## Locked decisions (with evidence)

1. **nixpkgs packages, no Hyprland/Quickshell flakes.**
   `pkgs.hyprland` 0.56.2 (a newer tagged release than the flake's master
   label), `pkgs.quickshell` 0.3.1 (one patch behind). Same nixpkgs tree as
   the system (Qt/Mesa coherence), cache.nixos.org, zero new inputs.
   Escape hatch: add `hyprland.url = "github:hyprwm/Hyprland"` and override
   `programs.hyprland.package` later if master is ever needed.
2. **Secrets: gnome-keyring, not KWallet.**
   The NixOS module is ~30 lines: daemon + D-Bus + PAM + it registers the
   xdg-desktop-portal Secret backend. No GNOME session deps. KWallet does
   not serve `org.freedesktop.secrets` to libsecret clients (Bitwarden,
   Chrome, Fractal use it directly) — KWallet would break the keyring.
3. **Polkit: hyprpolkitagent.** HM module `services.hyprpolkitagent`
   provides a user service bound to the session target.
4. **Greeter: greetd + tuigreet.** `pkgs.tuigreet` 0.11.1. Fingerprint
   unlock at the login UI is lost (accepted; returns with the custom
   greeter later). fprintd stays for sudo/polkit.
5. **Idle/lock: hypridle + hyprlock.** hyprlock needs
   `security.pam.services.hyprlock`. Keyring auto-unlock at login needs
   `security.pam.services.greetd.enableGnomeKeyring`.
6. **Wallpaper: swww.** swww-daemon restores the last image itself;
   rotation via a fish script on a timer (GNOME parity: 1h interval,
   ~/Pictures/Wallpapers).
7. **Hyprland config format: hyprlang.** HM defaults `configType` to "lua"
   for stateVersion >= 26.05. Force `"hyprlang"`: documented format, stable
   tooling, every example on the wiki applies.
8. **Qt theming: keep `qt.platformTheme.name = "adwaita"`** (QGnomePlatform).
   Works without GNOME because the dconf daemon stays. Revisit qt6ct when
   Qt apps become relevant.
9. **Theme source of truth: `users/retblast/hm/shell-theme.nix`.**
   One HM option `retTheme` (fonts, sizes, colors). Consumers: Quickshell
   (Theme.qml generated from it) and `zed.nix` (which previously read
   dconf and broke when GNOME left). Do not hardcode theme values
   elsewhere.

## GNOME services that had to be re-declared

Verified live on the GNOME session before migration: gvfs (6 user
daemons), dconf, gnome-keyring (org.freedesktop.secrets), gcr-ssh-agent,
power-profiles-daemon, upower, colord. Under Hyprland none of these are
automatic. The `modules/hyprland.nix` NixOS module enables all of them
explicitly.

Removed with the GNOME session and not replaced in v1: evolution backends
(Fractal/Calendar only), tracker/localsearch (Nautilus search degrades
gracefully), IBus (kb_layout = es covers Spanish; keyd handles the AltGr
remap below the compositor), org.freedesktop.ScreenSaver (hypridle
inhibitors take over).

## Target file map

    modules/hyprland.nix                    # NixOS: session, services, greeter
    modules/default.nix                     # import list
    machines/Taihou/default.nix             # DE toggles
    users/retblast/hm/hyprland.nix          # HM: WM config, binds, daemons
    users/retblast/hm/shell-theme.nix       # HM: retTheme option (theme source)
    users/retblast/hm/quickshell/           # HM: quickshell wiring + QML shell
      default.nix
      shell/                                # QML, versioned here
    users/retblast/hm/default.nix           # imports
    users/retblast/hm/deskEnv-config.nix    # GTK/Qt/dconf re-gated off GNOME
    users/retblast/hm/workarounds.nix       # cursor now unconditional
    users/retblast/hm/software-development/zed.nix  # reads retTheme, not dconf

HM pieces gate on `taihouConfig.localModule.hyprland.enable`, following the
pattern used in `deskEnv-config.nix` / `hm/default.nix`.

## Quickshell 0.3.1 API notes (verified from the built qmltypes)

- Core (`import Quickshell`): `ShellRoot`, `PanelWindow` (anchors { left,
  right, top, bottom }, exclusiveZone), `Singleton`, `Variants`,
  `DesktopEntries`, `Quickshell` (configDir), `QsMenuAnchor`.
- `Quickshell.Hyprland`: singleton `Hyprland` with `focusedMonitor`,
  `monitors`, `workspaces`, `toplevels`, `dispatch(string)`,
  `rawEvent(event)`. `HyprlandWorkspace`: id, name, active, focused,
  urgent, monitor. `HyprlandToplevel`: title, activated, urgent,
  `lastIpcObject.class`. `HyprlandMonitor`: name, activeWorkspace, focused.
- `Quickshell.Services.SystemTray`: singleton `SystemTray`, `.items`
  (StatusNotifierItem: id, title, tooltipTitle, icon (string), status,
  hasMenu, onlyMenu, menu; methods activate(), secondaryActivate(),
  display(...)).
- `Quickshell.Services.UPower`: singleton `UPower`, `.displayDevice`
  (percentage, iconName, timeToEmpty, isPresent, state), `.onBattery`.
- `Quickshell.Services.Pipewire`: singleton `Pipewire`,
  `.defaultAudioSink.audio` (volume, muted).
- `Quickshell.Services.Mpris`: singleton `Mpris`, `.players`
  (trackTitle, trackArtist, isPlaying, togglePlaying()).
- `Quickshell.Services.Notifications`: `NotificationServer` singleton,
  signal `notification(toast)`; toast: summary, body, appName, expireTimeout,
  actions[], methods expire(), dismiss(), signal closed(reason).
- `Quickshell.Widgets`: `IconImage`, `WrapperItem`, `WrapperRectangle`.
- `Quickshell.Io`: `Process`, `FileView`, `Socket`.
- QML singletons inside the config dir: `shell/qmldir` declares
  `singleton Theme 1.0 Theme.qml`; Theme.qml is generated from `retTheme`.

## Batches

### Batch 1 — NixOS plumbing (one generation flip)

Files: `modules/hyprland.nix`, `modules/default.nix`,
`machines/Taihou/default.nix`.

`modules/hyprland.nix` provides `options.localModule.hyprland.enable` and
configures, under `mkIf`:

- `programs.hyprland.enable` (portal + xwayland handled by the module),
  `withUWSM = false`.
- `xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ]` (file
  chooser outside Firefox).
- `services.greetd` with tuigreet
  (`--time --remember --cmd start-hyprland`, user "greeter"). start-hyprland
  is the package's launcher (env setup + crash watchdog); launching the
  compositor binary directly makes Hyprland warn at startup.
- Explicit service set: `services.gnome.gnome-keyring.enable`,
  `services.gvfs.enable`, `programs.dconf.enable`,
  `services.upower.enable`, `services.power-profiles-daemon.enable`,
  `services.colord.enable`.
- PAM: `security.pam.services.hyprlock`,
  `security.pam.services.greetd.enableGnomeKeyring`.
- Font rendering parity (was in gnome.nix): `fonts.fontconfig.subpixel`
  rgba none, lcdfilter none.
- Packages: hyprpolkitagent, hypridle, hyprlock, swww, fuzzel, grim, slurp,
  wl-clipboard, cliphist, playerctl, pamixer, brightnessctl, libnotify,
  nautilus, ptyxis, file-roller, papers, blueman.

`machines/Taihou/default.nix`: `localModule.gnome.enable = false;`,
`localModule.hyprland.enable = true;`.

Same generation: `deskEnv-config.nix` GTK/Qt/dconf blocks re-gated
unconditionally (they were keyed on the GNOME toggle and would have
silently disabled GTK theming, icons, and app settings).

Gate:
- eval: greetd enabled, gdm disabled, hyprland enabled, gvfs/dconf/upower
  enabled
- `nix build .#nixosConfigurations.Taihou.config.system.build.toplevel`
  succeeds
- switch + reboot: tuigreet appears, Hyprland starts, TTY works, previous
  generation selectable in GRUB

### Batch 2 — HM Hyprland config

File: `users/retblast/hm/hyprland.nix` (gated on
`taihouConfig.localModule.hyprland.enable`).

- `configType = "hyprlang"`, `systemd.enable = true`.
- Monitors: builtin preferred/auto.
- Input: `kb_layout = es`, natural_scroll + tap for touchpad,
  `sensitivity = -0.7` (tune by feel; GNOME used -0.75).
- Binds: F12 + Super+Return -> ptyxis; Ctrl+Alt+ntilde -> dmmm-mouse-fix;
  Super+E nautilus; Super+D fuzzel; Super+Q kill; Super+L hyprlock;
  Super+M exit; Super+1..0 workspaces; XF86 media/volume/brightness;
  Print (region) / Shift+Print (full) screenshots; Super+V clipboard pick.
- `exec-once`: nm-applet, blueman-applet, swww-daemon.
- `services.hypridle` (HM module): lock after 300s, dpms off after 600s,
  no auto-suspend (GNOME parity: sleep-inactive-ac-type = nothing).
- `programs.hyprlock` (HM module) + `security.pam.services.hyprlock` from
  the NixOS side.
- `programs.fuzzel`, `services.cliphist` (HM modules).
- Cursor: `home.pointerCursor` unconditional (Adwaita, 24) — was gated on
  GNOME and would have been lost.

Gate: login -> usable Hyprland; binds work; screenshot to clipboard;
polkit dialog appears (virt-manager); Chrome/Firefox native Wayland.

### Batch 3 — Quickshell skeleton

Files: `users/retblast/hm/shell-theme.nix`,
`users/retblast/hm/quickshell/`.

- `retTheme`: sans SF Pro Text / mono SF Mono / size 10 / dark palette.
  `zed.nix` rewritten to consume it (drops its dconf dependency).
- QML shell v1 (`configs.shell`, `activeConfig`, systemd service):
  - Bar (top): workspaces, active window, clock, tray, volume, battery.
  - Dock (bottom): favorites + running apps (Hyprland toplevels by class),
    48px, autohide on edge.
  - Toasts: NotificationServer -> simple toasts (no second daemon).
- Gate: daily-drive for a session: bar renders, tray shows nm-applet,
  dock launches/focuses/minimizes, notifications render, no CPU spikes.

### Batch 4 — shell completion

Volume/brightness OSD, launcher panel, wallpaper rotation timer
(swww + fish script, 1h), caffeine toggle in the bar (hypridle stop/start).
Parity checklist fully green.

### Batch 5 — cleanup

- Trim inert dconf keys (dash-to-dock, vitals, caffeine, lockkeys,
  azwallpaper, shell favorites) from `deskEnv-config.nix`.
- Audit `users/retblast/pkgs/*` for GNOME-only leftovers.
- Rebuild, journal, update status file.

### Batch 6+ — future

Custom greeter (Quickshell.Services.Pam, fingerprint returns), dynamic
wallpaper->palette theming (Material-You style), app overview, custom lock
UI, weather widget (geoclue2 present).

## Parity checklist (batch 4 exit criteria)

- [ ] login: tuigreet -> Hyprland -> shell up
- [ ] lock + unlock (hyprlock, PAM)
- [ ] suspend on battery idle off / no suspend on AC (v1: none at all)
- [ ] volume + brightness keys, OSD appears (batch 4)
- [ ] media keys control players (MPRIS)
- [ ] screenshots to clipboard; grim+slurp region select
- [ ] clipboard history works (cliphist)
- [ ] notifications: notify-send -> toast renders; actions clickable
- [ ] tray: nm-applet + blueman icons; menus work
- [ ] dock: launch, focus, minimize; autohide edge-reveal
- [ ] launcher: fuzzel finds apps
- [ ] Nautilus: mounts USB (gvfs), trash works, MTP phone works
- [ ] Chrome + Firefox: portal file picker
- [ ] Steam + gamescope: launch, alt-tab patch intact
- [ ] Bottles/Wine app launches
- [ ] virt-manager: polkit dialog appears (agent active)
- [ ] Bitwarden: keyring unlock works (gnome-keyring PAM)
- [ ] ydotool works; OpenTabletDriver works
- [ ] waydroid window shows
- [ ] dual monitor: correct scale if external connected
- [ ] easyeffects active
- [ ] ollama-intel-gpu user service starts on login
- [ ] keyd: rightalt still produces <>
- [ ] fprintd: sudo fingerprint works
- [ ] fonts: SF Pro Text/SF Mono render with stem darkening, no hinting

## Gotchas (learned from the sweep)

- Bare-key binds need the empty modifier field: `", F12, exec, cmd"`, not
  `"F12, exec, cmd"`. In the malformed form Hyprland reads `exec` as the key
  and `cmd` as the dispatcher ("Invalid dispatcher" error + red error
  overlay at startup). Found live on first boot.
- Hyprland colors only parse RRGGBBAA hex (`rgba(3584e4b2)`), not CSS-style
  comma lists (`rgba(53, 132, 228, 0.7)`). Found live on first boot.
- Launch Hyprland through the package's `start-hyprland` wrapper (env setup
  + crash watchdog). The compositor warns when started directly; found live
  on first boot.
- Quickshell QML gotchas (all found live on first boot):
  - `DesktopEntries` in 0.3.1 returns an empty index on this system
    (probe-verified). Do not build on it until upgraded; favorites/launchers
    carry their own data, launching uses `Quickshell.execDetached`.
  - `IconImage` resolves bare names as relative URLs. Theme icons must go
    through `Quickshell.iconPath(name)` (`image://icon/...`).
  - A `qmldir` in a directory makes it authoritative for its types: every
    component referenced from that directory must be listed in it, or QML
    fails with "X is not a type" in varying order per process.
  - Service types (NotificationServer, ...) have no default property:
    host windows as `property PanelWindow window: PanelWindow { }`, not as
    bare children.
  - Subdirectory widgets do not see the parent dir's singletons: they need
    `import ".."`. Build-time qmllint with the shell dir on the import path
    masks all of the above — only a live
    `quickshell --config <built-dir>` run proves the shell loads.
- HM `configType` defaults to "lua" for stateVersion >= 26.05; force
  hyprlang (decision 7).
- `deskEnv-config.nix` gated gtk/qt/dconf on the GNOME toggle; re-gate
  before the flip or GTK apps lose theming/fonts/settings.
- `zed.nix` reads dconf for font sizes; rewrite against `retTheme`.
- `ollama-intel-gpu.service` is WantedBy graphical-session.target: verify
  it starts under the Hyprland session target.
- Only ONE notification daemon may own org.freedesktop.Notifications.
- greetd greeter user has no fingerprint UI. Accepted for v1.
- gvfs + dconf + upower + PPD + colord: explicit or Nautilus/power/battery
  features silently degrade.
- Mouse speed scale differs between GNOME and Hyprland; tune by feel.
- Do not add KDE Frameworks deps.
- Hyprland 0.56 does not write the compositor log to the file by default:
  `debug.disable_logs` is true out of the box, so the logger drops every
  message the compositor produces. The file still looks alive, because
  the input backend writes through a separate connection to the raw
  logger. The only compositor lines in a session are the ones from the
  start, before the option is read the first time. Set
  `debug.disable_logs = false` (and `debug.disable_time = false` for
  timestamps) in the config when a compositor diagnostic has to be read.
  Found while reading the log for the reap patch.
- Hyprland 0.57 reaps workspaces by reference counting. The workspace
  registry holds weak references; only the active workspace, the windows
  and the persistent flag hold strong ones. An emptied, demoted
  workspace is destroyed right away, so no reap patch is needed.
- Hyprland 0.57 `shouldRenderWindow` returns early when
  `presentation().visibleOnMonitor()` fails, and that check uses the
  un-offset box. A renderer patch that shows a workspace on another
  monitor must run before this check. The workspace query also changed:
  `query().numbered(SWorkspaceNumberedID{...})` for numbers and
  `query().input(...)` for names; `query().id()` and `query().string()`
  are gone.
- `hyprpolkitagent` also ships D-Bus activation in the package, but the HM
  service is the deterministic path.
- **swww is renamed to awww in nixpkgs** (binaries awww / awww-daemon); use `awww`, not `swww`.
- **quickshell PipeWire: PwObjectTracker is mandatory.** Untracked nodes stay unbound: `audio.volumes` empty, volume reads 0, mute writes fail. Track `[Pipewire.defaultAudioSink]`.
- **The volume notify signal is `volumesChanged`** (plural), not `volumeChanged`.
- **PanelWindow has no `opacity` property**; animate a child instead.
- **MoreWaita (active icon theme) does not inherit Adwaita**, so `Quickshell.iconPath()` fails for symbolic UI icons. Use `Theme.adwaitaIcon(name)` (direct file path).
- A directory qmldir is authoritative: every root-level component must be declared in it.
- **Widgets one dir down need `import ".."` to see the Theme singleton**
  — including files that previously did not use Theme. A Tray.qml edit
  added a Theme reference without the import and shipped a broken tray
  ("ReferenceError: Theme is not defined" per delegate). Any widget edit
  that touches Theme must add the import; run the /tmp-rig live load
  before committing QML changes.
- **fuzzel + fractional scaling**: with `dpi-aware = auto/yes` (default)
  at scale 1.25, fuzzel's buffer width comes out fractional (322 logical
  px -> 402.5 buffer px) and rounding clips the right border. Fix:
  `dpi-aware = "no"` (compositor scales a 1x buffer). Two ini traps:
  the option accepts only auto|yes|no — `true`/`false` are **silently
  ignored** (geometry stays identical, no error) — and fuzzel's ini has
  no empty values (`prompt = ""` throws "key/value pair has no value"
  on every launch; a visually empty prompt needs a quoted single space,
  `prompt=" "`). fuzzel reads the ini on every launch: config changes
  need no restart/reload/relogin, only the file swap (HM switch).
- Hyprland binds: bare keys need the empty modifier field (`, F12, ...`); colors are RRGGBBAA only.
- greetd must launch `start-hyprland` (the package wrapper), not the raw compositor binary.
- **`quickshell ipc` needs explicit instance selection with a named
  config.** A bare `quickshell ipc call ...` resolves the default config
  (`~/.config/quickshell/shell.qml`, which does not exist here) and fails
  silently. Use `quickshell -c shell ipc call ...` to match the service
  instance.
- **The systemd user manager lacks WAYLAND_DISPLAY at login.** The
  quickshell unit then dies before Qt can load the wayland platform plugin
  ("Failed to create wl_display" -> "no Qt platform plugin could be
  initialized" -> start-limit-hit); a later manual `systemctl --user
  restart` works because env has landed by then. Fixes: exec-once
  `dbus-update-activation-environment --systemd ...` in the Hyprland
  config + `Environment=WAYLAND_DISPLAY=wayland-1` on the unit.
- **`/run/user/1000/hypr/` keeps stale signature dirs after relogin.**
  `ls | head -1` picks the dead one; use the newest dir (`ls -t`) or the
  one whose `.socket.sock` exists. The manager env's
  HYPRLAND_INSTANCE_SIGNATURE (after the env import) is authoritative.
- **Layer-shell windows swallow pointer input while mapped**, even when fully
  transparent. A always-mapped OSD above the dock made the dock unclickable.
  Unmap unused PanelWindows (`visible` bound to activity); an unmapped
  surface also releases its exclusive zone.
- **adwaita-icon-theme 50.0**: battery level 100 has no `-charging` variant;
  it is `battery-level-100-charged-symbolic` (`-plugged-in` exists at all
  levels).
- **Hyprland 0.56 per-workspace float**: `workspaceopt` is a deprecated
  no-op (warns, does nothing), workspace rules no longer have an
  `all:float` field, `setfloating` is a no-op (returns ok, does nothing),
  dynamic `windowrule float` keywords do not match new windows. The only
  working per-window toggle is `togglefloating`; per-workspace float mode
  is therefore client-side (see the `float-workspace` script).
- **quickshell 0.3.1 `Hyprland.focusedWorkspace` never updates after
  startup** (empirically stale; qmltypes lists it with a change signal, but
  it does not fire). Track the active workspace via `Hyprland.rawEvent`:
  event `name` is the type before `>>`, `data` is the value after it
  (`workspace>>77` -> `"77"`; no separator to strip). `HyprlandToplevel`
  has no typed `class`/`appId`; use `lastIpcObject.class`.
- **quickshell daemonizes**: the launched process exits after forking the
  real instance. Match instances via `pgrep -f <config-path>` and check
  `/proc/<pid>/cmdline`; `hyprctl layers` reports the real pid.
- **quickshell quits when its last layer surface closes** (e.g. after an
  external `closelayer` dispatch). It is a clean exit, not a crash.
- `hyprctl notify <icon> <time_ms> <color> <message>`: the color argument
  must be a plain `rgb(3584e4)` / `rgba(...)` string. Extra tokens (e.g. an
  icon index inside the color string) make Hyprland render the color as
  message text.
- **Qt 6.11 + quickshell 0.3.1: Repeater models crash when reassigned from
  a JS handler** — VDMListDelegateDataType::createMissingProperties
  segfaults during delegate incubation, even with a plain count model and
  no required properties (every notification crashed the shell; reports
  under ~/.cache/quickshell/crashes). A Repeater that only incubates once
  at component creation (static favorites list) is fine. Anything
  reassigned at runtime must create objects imperatively
  (`Component.createObject`, declared as `property Component`) or use a
  real QAbstractListModel.
- **Untracked quickshell Notifications are destroyed** shortly after the
  `notification` handler returns. Every later access then hits a dangling
  QML wrapper ("Property 'expire' of object TypeError ... is not a
  function" — the object stringifies as a TypeError itself), while
  bindings that evaluated while it lived keep rendering stale text.
  Claim each notification with `toast.tracked = true` inside the handler;
  cards then destroy via the `closed(reason)` signal.
- **The package's qmltypes files are the API ground truth**:
  `<quickshell>/lib/qt-6/qml/Quickshell/**/*.qmltypes` lists every
  property, signal and method of the installed version. Check there
  before trusting the docs site (it can serve a different version — it
  defaulted to v0.1.0 content for a 0.3.1 install).
- **The networking module imports as `Quickshell.Networking`** (its qmldir
  declares `module Quickshell.Networking`). `Quickshell.Services.Networking`
  does not exist and fails as "module not installed". Devices come from
  `Networking.devices.values` (`.values` on the object model), device type
  via `DeviceType.Wifi/Wired`, wifi state per network entry in
  `wifiDevice.networks.values` (`connected`, `signalStrength` 0..1).
- **Adwaita symbolic SVGs hardcode `fill="#2e3436"`** (dark grey) —
  invisible on a dark bar. quickshell/default.nix recolors them at build
  time (`iconRecolor` runCommand: copy the status + devices sets, flatten
  devices into status, `chmod -R u+w` first — store files are read-only
  and sed -i fails without it — then sed the fills to the theme fg).
- **notify-send without -t sends expire_timeout = -1** ("the server
  decides"). The shell's Toasts.qml picks the default itself: 5s for
  normal urgency, sticky for critical (GNOME behavior). Clicking a card
  invokes its default action (if any) and dismisses it.
- **Fast QML iteration without a rebuild**: `cp -r <built-config>/ /tmp/x
  && chmod -R u+w /tmp/x`, patch the copy, `quickshell -p /tmp/x`. The
  notification bus goes to whichever instance registers first — stop the
  service (or kill the old test instance) before testing toasts.
- **pgrep/pkill -f self-match**: a -f pattern that appears anywhere else
  in the same bash command line (e.g. the launch line further down)
  matches the wrapper shell's own cmdline, which then kills itself
  mid-script. The `[q]uickshell` bracket trick only protects the pattern
  text itself. Keep kill commands in their own invocation.
- **Never background a launch inside a `&&` chain**: `A && B && setsid
  nohup quickshell ... &` backgrounds the whole list. Inside the async
  subshell, setsid execs quickshell as a foreground child, so the
  subshell waits for quickshell to exit — the caller times out while
  quickshell runs on detached. Background the launch statement alone
  (`... && echo staged; setsid nohup quickshell ... &; sleep ...`).
- **The bluetooth module imports as `Quickshell.Bluetooth`** (singleton
  `Bluetooth`): `Bluetooth.defaultAdapter` (null when no adapter),
  writable `enabled`, `state` enum
  (Disabled/Enabled/Enabling/Disabling/Blocked), devices from
  `Bluetooth.devices.values` with a writable `connected` each. The bar
  widget toggles `adapter.enabled` on left-click and launches
  `blueman-manager` on right-click via `Quickshell.execDetached` (same
  list form the dock uses).
- **quickshell hosts org.kde.StatusNotifierWatcher itself** (the tray is
  client + host in one). Killing tray applets (nm-applet, blueman) is
  permanent unless something D-Bus-activates them again — blueman ships
  org.blueman.Applet.service, so opening blueman-manager can respawn the
  applet. Nothing autostarts applets under this config (no XDG autostart
  machinery active, no systemd user units for them).
- **Nested Hyprland works on 0.56** (Wayland socket handover): run
  `Hyprland -c /tmp/scratch.conf` from a terminal inside the session and
  the second instance renders in a window (toplevel class "aquamarine"),
  registers under `hyprctl instances` with its own socket (wayland-2)
  and its own HYPRLAND_INSTANCE_SIGNATURE. Poke it explicitly with
  `HYPRLAND_INSTANCE_SIGNATURE=<sig> hyprctl ...`.
- **A nested Hyprland hijacks the session env on startup**: it republishes
  its own socket into the systemd user manager and the D-Bus activation
  environment (verified: WAYLAND_DISPLAY flipped to wayland-2 while a
  nested instance ran). Newly activated services would then bind to the
  dead nested socket. Restore after every nested run:
  `dbus-update-activation-environment --systemd WAYLAND_DISPLAY
  HYPRLAND_INSTANCE_SIGNATURE XDG_CURRENT_DESKTOP XDG_SESSION_TYPE`
  with the main session's values. A scratch nested instance also may not
  die on SIGTERM within seconds — use SIGKILL. The `hyprplayground`
  script (HM package) automates the whole flow including the restore.
- **A SIGKILLed Hyprland leaves its runtime dir behind** in
  /run/user/1000/hypr/, so `ls -t | head -1` then points at a dead
  socket. Take the signature from the systemd manager env
  (`systemctl --user show-environment`) or verify .socket.sock exists.
- **`pkgs.writers.writeFishBin` produces a package directory** with the
  script at `bin/<name>`, and the build runs `fish --no-execute` as a
  syntax gate (a fish syntax error fails the toplevel build — useful).
- **Fish 4 rejects a trailing `$` inside a double-quoted string**
  (`":$"` — "Expected a variable name after this $"). Single-quote regex
  patterns and replacement strings in `string replace -r`.
- **hyprgrass does not build against Hyprland 0.56.2 in this nixpkgs
  pin** (ninja failure, verified 2026-10-14). Native
  `gestures.workspace_swipe` (3 fingers) is the working GNOME-parity
  gesture; overview-style swipes wait for an overview (batch 6) or a
  hyprgrass rebuild.
- **Hyprland 0.56 removed the old `gestures {}` block entirely**
  ("config option <gestures:workspace_swipe> does not exist"). Trackpad
  gestures use a dedicated **`gesture` keyword** in the legacy (hyprlang)
  config, parsed by `CConfigManager::handleGesture`:
  `gesture = <fingers>, <direction>, [mod:<mods>] [scale:<f>], workspace|dispatcher|move|resize|special, <dispatcher>, <args>`.
  Directions: left/right/up/down/horizontal/vertical/swipe/pinch*.
  The `workspace` action is the 1:1 drag animation (GNOME-style);
  `dispatcher` dispatches on the gesture. Reverse window cycling is
  `dispatcher, cyclenext, prev` — a `cycleprev` dispatcher does not
  exist.
- **`bind = , swipe:...` is a silent trap**: the bind parser accepts
  `swipe:3:left` as a "keysym", registers an ordinary bind that can
  never fire, and reports "ok" (it even lists in `hyprctl binds`). If
  gestures do not work, check that the config uses the `gesture`
  keyword, not binds.
- `hyprctl dispatchers` needs an argument in 0.56 and is not a reliable
  list; probe candidate dispatchers with `hyprctl keyword bind ...`
  (volatile, validated at add time) and full gesture lines with
  `hyprctl keyword gesture ...`.
- **NEVER shadow PanelWindow's `visible` with a custom property.**
  QsWindow exposes `visible` (isVisible/setVisible — qmltypes-verified);
  a `property bool visible` on the window type decouples the code from
  the real mapping, the window then maps at creation, and a fullscreen
  overlay sits over the desktop eating every click while the toggle IPC
  "works" on the dead shadow. Drive the window's own `visible` directly.
- **Verifying layers**: never grep `hyprctl layers` by exact geometry —
  stacked quickshell instances each claim exclusive zones, shifting every
  other window's geometry (five test instances squeezed a fullscreen
  overlay from 868px to 500px). Grep by namespace + pid, and count live
  instances (`pgrep -x quickshell`) before asserting single-instance
  behavior; `pkill -x quickshell` spares nothing but leaked layer
  surfaces (pid -1 in hyprctl layers) survive until relogin.
- **`hyprctl dispatch exec` prints "ok" for the DISPATCH, not the
  spawned command** — the child's stdout goes to the session, not the
  caller. Assert on effects (layers, files), not on that "ok".
- **Quickshell singletons may need up to three imports**: `Singleton`
  from Quickshell, `color`/`Timer` from QtQuick, FileView/Process from
  Quickshell.Io. The generated Theme.qml needed all three import lines;
  each missing one fails with "<Type> is not a type" at the use site.
- **Quickshell 0.3.1 dynamic-data patterns** (all verified live
  2026-10-14): `FileView.watchChanges` never fires (file creation and
  in-place rewrites both go unnoticed) and adapter `reload()` silently
  does nothing; restarting a finished `Process` from a Timer does not
  re-fire its stdout collector either. The working polling pattern: ONE
  long-lived Process whose command is a fish loop emitting one line per
  read (`while true; cat f | tr -d '\n\r'; echo; sleep N; end`) with a
  `SplitParser` per line. matugen's `--json hex` output nests every token
  as `colors.<token>.dark.color` (the mode is inside the token), and the
  `image` subcommand needs `--prefer`
  (darkness|lightness|saturation|less-saturation|value|
  closest-to-fallback) when stdout is not a terminal.
- **`FileView.text` is a method, not a property** (verified live:
  `fileView.text` returns the function object; `function.length === 0`
  makes length checks silently lie). Read content with
  `fileView.text()`; write with `setText(...)` + `writeAdapter()`; the
  `loaded`/`saved`/`loadFailed` signals fire on bare filesystem paths
  (no URL scheme needed). Verified by a full open/save round-trip.
- **greetd greeter flow with Quickshell.Services.Greetd**: the greeter
  drives the whole PAM conversation through the `Greetd` singleton
  (createSession -> authMessage -> respond -> readyToLaunch -> launch).
  No PamContext needed — greetd owns the PAM stack; fingerprint prompts
  (pam_fprintd) arrive as non-response authMessages. `Greetd.available`
  is false outside a greetd session — gate UI wiring on it so the
  config loads harmlessly for testing.
- **Window overview building blocks (0.3.1)**: `import Quickshell.Wayland`
  re-exports ScreencopyView and ToplevelManager (the underscore subdirs
  are internal). `ScreencopyView.captureSource` takes a wlr-foreign
  `Toplevel` (from `ToplevelManager.toplevels` — a real QAbstractListModel,
  safe as a GridView model), with `live` and `constraintSize`; gate
  `live` to visibility or it captures constantly. `Toplevel.activate()`
  focuses, `close()` closes. Hyprland's own `HyprlandToplevel` (used by
  the dock) is a DIFFERENT type and is not a screencopy source.
- **`IpcHandler` lives in Quickshell.Io**, not the root module — a bare
  `import Quickshell` fails with "IpcHandler is not a type".
- **pgrep -f self-match, third variant**: the pattern must not appear
  anywhere in the same call, including IPC call lines
  (`quickshell -p <path> ipc call ...` contains the launch text). Any
  kill-by-pattern call must be a lone invocation.
- **Lua config migration (0.56+, .conf dies in 0.57)**: HM
  `configType = "lua"` renders `settings` as `hl.<name>(...)` calls, but
  string binds (the hyprlang form) do not map to `hl.dsp` values — the
  body is hand-written Lua via `extraConfig` instead, with `settings`
  left empty. Key mappings: `hl.bind("MODS + KEY", hl.dsp.X(...))`
  (mods join with " + "), `hl.config({ section = {...} })` for option
  blocks, `hl.gesture({ fingers, direction, action })` (action may be a
  Lua closure), `hl.on("hyprland.start", fn)` instead of exec-once (no
  exec_once in the Lua API), `hl.curve`/`hl.animation` for bezier blocks.
  Option keys are dash-normalized to underscores
  (tap_to_click — ConfigManager.cpp:1139). HM's systemd start/shutdown
  hooks render regardless of settings.
- **In Lua config mode, `hyprctl dispatch` wraps its argument as Lua**:
  `hyprctl dispatch movetoworkspace 14` becomes
  `hl.dispatch(movetoworkspace 14)` — a syntax error. The form is
  `hyprctl dispatch 'hl.dsp.window.move({ workspace = "14" })'` (any Lua
  expression that evaluates to a dispatch value). Every script calling
  `hyprctl dispatch` needed this fix: float-workspace
  (`hl.focus({ window = "address:..." })`,
  `hl.dsp.window.float({ action = "toggle" })`), hypridle's dpms
  commands (`hl.dsp.dpms({ action = "off" })`), and gesture closures
  (which should call `hl.dispatch(hl.dsp....)` directly — no hyprctl
  round-trip). `hyprctl keyword` is NOT wrapped and works as before.
  Builder notes: `hl.dsp.window.cycle_next({ next = false })` replaces
  `cyclenext prev`; `hl.dsp.focus` handles direction/monitor/workspace/
  window selectors (`{ window = "address:0x..." }`); a fresh workspace
  created by a move lands on the focused monitor.
- **Lua event gotchas for `hl.on("window.fullscreen")`-style handlers**:
  - `w.fullscreen` is the mode enum, not a flag: FSMODE_NONE=0,
    FSMODE_MAXIMIZED=1, FSMODE_FULLSCREEN=2. A truthiness check fires
    on maximize too; check `== 2` for fullscreen.
  - `window.destroy` hands the handler an already-expiring ref —
    `w.address` can read as nil. Use `window.close` (live window) for
    cleanup keyed by address.
  - The query API is mounted on `hl` directly: `hl.get_workspaces()`,
    `hl.get_windows()`, `hl.get_active_window()`, etc. Workspace
    objects expose `.id`.
  - `hl.dsp.window.move({ workspace = "...", window = w })` accepts the
    window object as the target, so handlers can move a specific
    window instead of the active one.
- **Workspace continuity (packed numbering)**: empty unfocused
  workspaces are destroyed by the compositor automatically (the state
  tracker holds weak refs), so gaps only come from windows sitting on
  stacked ids or far jumps. Enforced at the creation sites:
  SUPER+1..0 binds clamp to `max existing id + 1` (closures in
  hyprland.lua), and the fullscreen handler moves the window to the id
  right after its own (the origin id + 1) and shifts the content above
  the origin one id up. There is no Lua API to remove a workspace —
  removal cannot be forced, only prevented at these sites. The bar
  renders one pill per existing workspace (no numbers).
- **The gesture delta is per event, not cumulative**: the Lua gesture
  event carries the delta of ONE event. The compositor accumulates it
  internally (TrackpadGestures.cpp: m_currentTotalDelta), the binding
  gets the raw value. A drag must add the delta to its own travel, or
  the strip jumps back and forth and never commits.
- **GNOME 50 swipe model** (gnome-shell, js/ui/swipeTracker.js):
  TOUCHPAD_BASE_WIDTH = 400 (a full horizontal swipe is 400 touchpad
  units), TOUCHPAD_BASE_HEIGHT = 300, VELOCITY_THRESHOLD_TOUCHPAD = 0.6,
  EVENT_HISTORY_THRESHOLD_MS = 150, GESTURE_FINGER_COUNT = 3. mutter
  feeds raw libinput swipe deltas (meta-seat-impl.c:
  notify_swipe_gesture_event). Use the 400-unit model: the pixels per
  unit are the screen width / 400 and a swipe commits at a full screen
  of travel or a flick within 150 ms. The dpi of the touchpad cannot be
  read (libinput has no API for it), so a dpi-based factor is guesswork.
- **The commit rules of the GNOME workspace switch**
  (js/ui/workspaceAnimation.js): the release snaps to the nearest
  workspace, so a slow drag commits at half a workspace of travel, and
  a flick commits on its own - the velocity of the last 150 ms projects
  the end position past the snap point (DECELERATION_TOUCHPAD = 0.997,
  the slope is decel / (1 - decel) / 1000). The velocity needs the
  samples of the last EVENT_HISTORY_THRESHOLD_MS: the sum of their
  deltas divided by the period they cover.
- **A forced workspace is drawn on the monitor that owns it**, shifted by
  the render offset (the strip patch). A neighbour of the strip is
  placed with the offset that puts it one band outside the edge of the
  strip: the travel plus the distance from the edge of the strip to the
  position of the monitor that owns the neighbour. The previous
  neighbour needs one screen more: it sits one screen to the left of
  the left edge, otherwise it covers the content of the strip (it is
  drawn on the same monitor). The renderer skips a
  forced workspace that belongs to the monitor it is drawn on, except
  for the active one - the patch has to keep that exception, or the
  neighbour of a single screen is never drawn.
- **The left end of the strip refuses a swipe**: there is no workspace
  before the first one. The check lives in one place (the same limits
  as the slide), so the drag is cancelled and the content released at
  the end instead of showing a rubber band. The right end does not
  refuse: it creates the next workspace.
- **A swipe past the last workspace creates it**: the rule may not
  leave an empty workspace in the middle of the band, so it looks at
  the workspaces that stay in the band. With one monitor a forward
  slide keeps nothing and creates the next workspace, the way GNOME
  does. A rule that looks at the edge of the band instead blocks the
  swipe that would fill that edge, so the forward swipe works only
  once at the end of the list while the backward swipe always works.
  The empty workspace that is left behind dies on its own: the 0.57
  workspace registry holds weak references, and only the active
  workspace, the windows and the persistent flag hold strong ones.
- **The geometry of the band is in logical pixels**: the render offset
  of a workspace is in logical pixels, but the width of the Lua monitor
  object is the pixel size (`m_pixelSize`). The logical size is
  `mon.mode.width` (or `mon.width / mon.scale`). Using the pixel size
  makes the content travel faster than the finger on a scaled monitor
  and puts the neighbour of the band in the wrong place.
- **The neighbour of the band rests at the edge of the band**: its
  offset zero is its own place on its own screen, so animating it to
  zero slides it INTO the screen while the band glides back. The
  release has to send it to the offset it has at the edge of the band,
  which is off the screen. The forced rendering has to survive that
  animation as well: without it the compositor draws the neighbour in
  the normal pass, behind the apps of the current workspace, and the
  slide looks like a switch animation in the background. The next
  gesture clears the flag.
- **A workspace switch warps the render offset**
  (`Animation::Workspace::startAnimation` in
  src/animation/WorkspaceAnimationController.cpp): the offset is set to
  the width of the monitor (plus the gap) and animated to zero. That is
  the slide-in of a normal switch. Anything that draws a workspace at an
  offset (the strip drag) has to make the switch animation continue from
  that offset, or the content jumps to the screen edge and slides home
  from there. The strip patch does that for a forced workspace. The
  switch is triggered twice - the workspace moves, then it is focused -
  so the animation must not restart on the second trigger.
- **The two curves of a switch have to match**: the windows of the
  workspace change their monitor ("windowsMove", inherited from
  "windows") and the workspace moves its render offset ("workspacesIn",
  inherited from "workspaces"). Both run at the same time and are added
  together, so a different speed on the two leaves makes the band
  wobble on the way to its place.
- **A workspace that is not active has an alpha of zero** and the
  renderer skips it. A workspace that has to be visible outside its own
  monitor (the neighbours of the strip) needs its alpha set as well, not
  only the forced rendering.
- **The commit must not animate the render offset itself**: the
  compositor animates the switch, and its curve is the one that carries
  the content to its new place. A second animation on the same variable
  re-targets the running curve, and the content catches in the middle of
  the slide.
- **A workspace that changes monitor is refitted at the switch**
  (`CPlacementController::moveWorkspaceToMonitor`): the layout is
  recalculated for the new monitor, so the windows get the size of the
  new screen and the "windows" animation resizes the content while it
  lands. The strip prepares the layout during the swipe instead:
  `hl.ws.prepare_layout(workspace, monitor)` calculates the work areas
  of the target monitor and uses them for the workspace at its own
  place, so the content keeps its place and only its dimensions change.
  The switch then finds the size it wants already in place and has
  nothing left to refit. Hyprland has one layout per workspace and the
  client gets one size, so the content cannot be scaled for both screens
  at once, the way GNOME scales it in the overview.
- **keyd hides the keyboards from the compositor**: it grabs a device
  and re-emits its events on a virtual keyboard, so with keyd on every
  keyboard the compositor sees one keyboard and cannot tell which
  physical key was used. The layout is global in that case. Scope keyd
  to one keyboard (its id is the kernel name, e.g. "AT Translated Set 2
  keyboard") and the others stay devices of their own. The compositor
  keeps one xkb state per keyboard, and a device rule (`hl.device`,
  name with dashes instead of spaces) sets the layout of that device.
  The `activelayout` event carries the keyboard it belongs to
  ("<keyboard>,<layout>"), so a widget can follow one keyboard only.
- **Quickshell binds a window to a screen when it is created** and keeps
  it there: a window whose screen disappears is gone until the shell
  restarts. Bind the screen instead of leaving it to the default (the
  primary screen): `Quickshell.screens` holds the outputs with their
  `name`, `Hyprland.monitors.values` the monitors with their `name` and
  `description`, and the Hyprland monitor name is the same connector
  name as the output name.
- **The fullscreen model is positional**: the list is a sequence, not a
  set of ids. With w1, w2, w3 and a fullscreen in w2, w2 holds only that
  app: it is fullscreened in place. w2 holds more: the list becomes w1,
  w2 (the other apps), w3 (the fullscreen app), w4 (the old w3
  content) — the content above the origin moves one id up, the app takes
  the origin id + 1, and the strip advances. Unfullscreen reverses all
  of it. The shift uses silent window moves: a move creates a missing id
  on the FOCUSED monitor without activating it, so focus the monitor of
  the source first and restore the focus afterwards.
- **Monitor rules match the EDID description, not the connector name**:
  the connector (`HDMI-A-1`) depends on the port, the description does
  not — `desc:CRT HDMI` identifies the same screen everywhere. The
  automatic layout ordered the screens by connector, which put the CRT
  on the wrong side, so the CRT is placed explicitly at the left edge
  (scale 5/3) and the laptop panel keeps no position: the automatic
  layout puts it to the right of the screens that are placed explicitly,
  and at the origin when the CRT is unplugged. Hyprland has no
  "preferred monitor" rule in Lua: the main display is made by focusing
  the CRT when it appears (`monitor.added`).
  - The offset of a monitor rule wants an **"x"** between the
    coordinates (`position = "0x0"`), not a comma. A comma does not
    parse: the rule reports "error applying field position" and the
    screen keeps its automatic position. The other fields of the rule
    are applied anyway — one bad field does not drop the whole rule.
- **Sliding workspace window (the workspace model)**: monitors are
  ordered by physical position; monitor i shows `base+i-1`. Swipes
  move the whole window and may push the right edge one empty
  workspace past the last populated one, no further. Key primitives
  and traps:
  - `hl.dsp.workspace.move({ workspace, monitor })` transfers
    ownership. The workspace dispatchers are nested under `dsp` like
    the window ones — `hl.workspace` is nil and indexing it throws.
    Moving a monitor's ACTIVE ws makes it "plug the gap": another ws
    on that monitor is activated, else the first free id is created —
    but a dormant ws on it may be picked instead of creating, so
    slide code must claim ownership and re-activate, never assume.
  - `hl.dsp.focus({ workspace = id })` activates the ws on its OWNER
    and focuses that monitor; a missing id is created on the FOCUSED
    monitor (focus a monitor first to place the creation).
  - The dispatchers live under `hl.dsp`. There is no `hl.focus` and no
    `hl.window`: a call to them fails silently, so a script that
    focuses a window and then acts on the focused window acts on the
    window that had the focus. Pass the window to the dispatcher
    instead: `hl.dsp.window.float({ window = "address:0x...", action =
    "toggle" })`.
  - Empty non-active workspaces die at once (weak-ref tracker) —
    a workspace can vanish mid-slide; guard existence before moving
    it and let a later settle re-create the id.
  - Monitor objects expose `.name/.x/.y/.active_workspace`; workspaces
    expose `.id/.windows/.monitor`.
- **QML `Hyprland.dispatch` strings must be Lua-form** in Lua config
  mode — the IPC dispatch wraps its argument as Lua
  (`hl.dispatch(<arg>)`), so `"workspace 3"` is a syntax error. Send
  `` `hl.dsp.focus({ workspace = ${id} })` `` instead. This applies to
  every QML call site and script, same as the hyprctl dispatch rule.
- **`hl.bind` accepts plain Lua closures** as the action (the
  dispatcher builders are just pre-bound closures) — needed for binds
  that compute their target at press time.
- **`Hyprland --verify-config` does NOT execute Lua configs** — it
  reported "config ok" on a file with a hard Lua syntax error. For Lua
  configs the gate is a live nested run (`Hyprland -c file` with the
  `hl.monitor` line stripped — otherwise the nested instance fights the
  real compositor for the DRM output) and READING THE ERROR OVERLAY:
  config errors show only there, not in hyprland.log. Nested instances
  get no IPC socket under a logind session, so binds cannot be counted
  remotely.
  - **Do not run the nested gate while a session is live.** The live
    compositor holds the Wayland socket, so the nested instance falls
    back to the X11 backend, opens the DRM and brings up its error
    overlay on the live session. Its Lua errors are then reported on
    the user's screen ("Lua error (unknown): ..."), and the instance
    ignores SIGTERM — it needs SIGKILL and leaves a log directory
    behind under `/run/user/<uid>/hypr/`. While a session is live, the
    Lua gate is the `luajit -bl` parse plus the live session itself.
    Never trigger a deliberate error in a nested instance either: it
    surfaces on the live screen.
- **`Hyprland --verify-config -c <file>`** parses a config without
  launching — use it as a gate on the generated config before switching
  (hyprlang configs only — see above).
- **A dconf settings trim does not clean the user DB**: `dconf.settings`
  changes only what future `dconf load` runs SET; previously-written keys
  persist in `~/.config/dconf/user` until explicitly removed. Clean dead
  trees with `dconf reset -f <path>` (whole trees are safe once nothing
  reads them; prefer single-key `dconf reset <key>` for shared trees
  like desktop/sound where libcanberra reads sibling keys).
- **`Hyprland --verify-config`** checks a config file for errors without
  launching anything; `hyprctl keyword <setting> <value>` changes
  settings on the live session (lost on reload — by design, good for
  experiments).
- **The strip force-render flag does not survive the commit**: the
  workspace switch animation moves the outgoing workspace one screen
  width away and leaves its render offset there. The strip renderer
  draws a force-rendered workspace on every monitor its offset box
  touches, so a workspace that keeps the flag after the hand-off shows
  up as a ghost window on the neighbouring workspace. Clear the flag
  after `slideStrip()` has started the animation; keep the offsets,
  the animation is using them.
- **Quickshell 0.3.2 does not handle `changeworkspaceid`**: Hyprland
  posts that event when the id of a workspace changes
  (`hl.dsp.workspace.change_id`), but the 0.3.2 event handler ignores
  it. The workspace model keeps the old id, and the next
  `createworkspacev2` at that name corrupts the entry. The patch
  `overlay/patches/quickshell-0.3.2-changeworkspaceid.patch` applies
  the event to the model: it looks the workspace up by address and calls
  `updateInitial` with the new id. The address of an unnamed workspace
  is the id string, so the name follows the id; a renamed workspace
  keeps its name.
- **A renamed workspace has no numbered id**: the Lua `id` field is nil
  for it, not a number. A comparison like `ws.id > 0` raises an error in
  the middle of the callback and skips the rest of it. Test the field
  before comparing it.

## References

- Quickshell docs: https://quickshell.outfoxxed.me
- Hyprland wiki: https://wiki.hypr.land
- Reference implementations (read-only inspiration): caelestia-dots/shell,
  end-4/dots-hyprland.
- Type surface for quickshell 0.3.1 verified from the built package's
  qmltypes files (see API notes above).
