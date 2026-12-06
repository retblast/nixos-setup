{
  taihouConfig,
  pkgs,
  lib,
  ...
}:
let
  hyprlandEnabled = taihouConfig.localModule.hyprland.enable;

  # Screenshots: captured to the clipboard AND saved to disk (GNOME
  # parity: ~/Pictures/Screenshots, timestamped filename).
  screenshot-region = pkgs.writers.writeFishBin "screenshot-region" ''
    set -l geo (slurp)
    if test -n "$geo"
        set -l dir ~/Pictures/Screenshots
        mkdir -p $dir
        set -l f "$dir/Screenshot from "(date +"%Y-%m-%d %H-%M-%S")".png"
        if grim -g "$geo" -t png "$f"
            wl-copy < "$f"
            notify-send -a Screenshot "Region captured" "Saved to $f and copied to clipboard"
        end
    end
  '';

  screenshot-full = pkgs.writers.writeFishBin "screenshot-full" ''
    set -l dir ~/Pictures/Screenshots
    mkdir -p $dir
    set -l f "$dir/Screenshot from "(date +"%Y-%m-%d %H-%M-%S")".png"
    if grim -t png "$f"
        wl-copy < "$f"
        notify-send -a Screenshot "Screen captured" "Saved to $f and copied to clipboard"
    end
  '';

in
{
  wayland.windowManager.hyprland = lib.mkIf hyprlandEnabled {
    enable = true;
    # Lua config: 0.56 warns the hyprlang .conf format dies in 0.57. The
    # body lives in hyprland.lua (hand-written; the settings attrset does
    # not express hl.dsp bind values).
    configType = "lua";
    systemd.enable = true;

    extraConfig = builtins.readFile ./hyprland.lua;
  };

  # Polkit authentication dialog (replaces GNOME's agent). HM binds the user
  # service to the session target.
  services.hyprpolkitagent = lib.mkIf hyprlandEnabled {
    enable = true;
  };

  # Idle management. No auto-suspend at all: GNOME was configured with
  # sleep-inactive-ac-type = nothing.
  services.hypridle = lib.mkIf hyprlandEnabled {
    enable = true;
    settings = {
      general = {
        after_sleep_cmd = "hyprctl dispatch 'hl.dsp.dpms({ action = \"on\" })'";
        ignore_dbus_inhibit = false;
        lock_cmd = "pidof hyprlock || hyprlock";
      };
      listener = [
        {
          timeout = 300;
          on-timeout = "hyprlock";
        }
        {
          timeout = 600;
          on-timeout = "hyprctl dispatch 'hl.dsp.dpms({ action = \"off\" })'";
          on-resume = "hyprctl dispatch 'hl.dsp.dpms({ action = \"on\" })'";
        }
      ];
    };
  };

  programs.hyprlock = lib.mkIf hyprlandEnabled {
    enable = true;
    settings = {
      general = {
        # hyprlock 0.9.x: disable_loading_bar, grace and no_fade_in no
        # longer exist (loading bar removed in 0.8.0; grace and the
        # fade-in are CLI flags now: --grace, --no-fade-in).
        hide_cursor = true;
      };

      # Fingerprint at the lock screen through hyprlock's own handling:
      # it shows the ready message, manages the reader, and cancels
      # the verify when the user starts typing. Without this, the raw
      # pam_fprintd prompt blocks the stack until the reader times
      # out (~30s), which made post-failure unlocks take up to a
      # minute (journal 2026-10-18).
      auth = {
        fingerprint = {
          enabled = true;
        };
      };

      background = [
        {
          path = "screenshot";
          blur_passes = 2;
          blur_size = 8;
        }
      ];
      input-field = [
        {
          size = "300, 40";
          outline_thickness = 2;
          dots_size = 0.2;
          font_family = "SF Pro Text";
          placeholder_text = "Password...";
          position = "0, 0";
          halign = "center";
          valign = "center";
        }
      ];
    };
  };

  systemd.user = lib.mkIf hyprlandEnabled {
    services = {
      # Night light for the Hyprland session.
      gammastep = {
        Unit = {
          Description = "Night light (color temperature schedule)";
          PartOf = [ "hyprland-session.target" ];
          After = [ "hyprland-session.target" ];
        };
        Service = {
          ExecStart = "${pkgs.gammastep}/bin/gammastep -l -12.05:-77.04 -t 6500:4000";
          Restart = "on-failure";
          RestartSec = 3;
          TimeoutStopSec = "2s";
        };
        Install.WantedBy = [ "hyprland-session.target" ];
      };
    };
  };

  home.packages = lib.mkIf hyprlandEnabled [
    pkgs.rshell
    screenshot-region
    screenshot-full
  ];
}
