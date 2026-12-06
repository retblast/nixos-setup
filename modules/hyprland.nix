{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.localModule;
in
{
  options.localModule.hyprland.enable = lib.mkEnableOption "the Hyprland desktop session";

  config = lib.mkIf (cfg.hyprland.enable) {
    # Wayland compositor. The NixOS module wires up the session, portals and
    # xwayland. No UWSM: HM's systemd integration provides the session target.
    programs.hyprland = {
      enable = true;
      withUWSM = false;
    };
    # The Hyprland NixOS module adds its own portal; this one is needed for
    # the file chooser outside of Firefox.
    xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];

    # Services GNOME used to enable implicitly. Without these, keyring unlock,
    # Nautilus mounts/trash, power profiles and battery reporting silently
    # degrade in a standalone Hyprland session.
    services = {
      gnome.gnome-keyring.enable = true;
      gvfs.enable = true;
      upower.enable = true;
      power-profiles-daemon.enable = true;
      colord.enable = true;
    };
    programs.dconf.enable = true;

    security.pam.services.hyprlock = { };

    # Subpixel policy previously set by modules/gnome.nix. The freetype
    # stem-darkening patches and no-hinting are global (machines/common/fonts.nix).
    fonts.fontconfig.subpixel = {
      rgba = "none";
      lcdfilter = "none";
    };

    environment.systemPackages =
      with pkgs;
      [
        # Shell ecosystem
        hyprpolkitagent
        hypridle
        hyprlock

        # Session utilities
        grim
        slurp
        wl-clipboard
        playerctl
        pamixer
        brightnessctl
        libnotify
        power-profiles-daemon
        blueman
        jq

        # Apps previously pulled in by the GNOME module (keep the essentials)
        nautilus
        ptyxis
        file-roller
        papers
        loupe
        fractal
      ];
  };
}
