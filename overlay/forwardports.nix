let
  forwardportsOverlay =
    { inputs, system, ... }:
    (final: prev: {
      stable = import inputs.nixpkgs-stable {
        inherit system;
        config.allowUnfree = true;
        overlays = [
          (import ./mesa-intel-payday3-hangfix.nix)
        ];
      };
      usable-whisperx = import inputs.nixpkgs-usable-whisperx {
        inherit system;
        config.allowUnfree = true;
      };
      usable-easyeffects = import inputs.nixpkgs-usable-easyeffects {
        inherit system;
        config.allowUnfree = true;
      };
      usable-opencode = import inputs.nixpkgs-fixed-opencode {
        inherit system;
        config.allowUnfree = true;
        overlays = [
          (import ./mesa-intel-payday3-hangfix.nix)
        ];
      };
    });
in
forwardportsOverlay
