{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.localModule.performance.memory;
in
{
  options.localModule.performance.memory = {
    zswap = {
      enable = lib.mkEnableOption "zswap";
      size = lib.mkOption {
        default = 16384;
        type = lib.types.nullOr lib.types.int;
        description = "Size of the swap partition for zswap.";
      };
      encryption = lib.mkEnableOption "encryption for the swap device. This disables hibernation.";
      hibernation = {
        enable = lib.mkEnableOption "hibernation support when using zswap.";
        device = lib.mkOption {
          default = null;
          type = lib.types.nullOr lib.types.str;
          description = "Device where the swap file is at.";
        };
        resumeOffset = lib.mkOption {
          type = lib.types.int;
          description = "Offset to set for resume_offset";
        };
      };
    };
    zram = {
      enable = lib.mkEnableOption "zram with LZ4 and secondary ZSTD compression";
      size = lib.mkOption {
        default = 100;
        description = "Size (in % of ram) of the zram device. Default size is the same as the machine's ram.";
        type = lib.types.ints.between 1 999;
      };
      level = lib.mkOption {
        default = 3;
        description = "ZSTD recompression level. Higher levels use more CPU.";
        type = lib.types.ints.between 1 15;
      };
    };
  };

  config = lib.mkIf (cfg.zswap.enable || cfg.zram.enable) {
    boot = {
      # resumeDevice = lib.mkIf (cfg.zswap.hibernation.enable) cfg.zswap.hibernation.device;
      kernelParams = [
        # Zswap settings
        "zswap.compressor=zstd"
        "zswap.zpool=zsmalloc"
        "zswap.max_pool_percent=35"
        "zswap.accept_threshold_percent=90"
      ]
      ++ lib.optionals (!cfg.zram.enable) [ "zswap.enabled=Y" ]
      ++ lib.optionals (cfg.zswap.encryption) [ "nohibernate" ]
      ++ lib.optionals (cfg.zswap.hibernation.enable) [
        # Parameters needed to use hibernation
        "resume=${cfg.zswap.hibernation.device}"
        "resume_offset=${toString cfg.zswap.hibernation.resumeOffset}"
        # "hibernator.compressor=lz4"
      ];
    };
    swapDevices = lib.optionals (cfg.zswap.enable) [
      {
        device = if config.fileSystems."/".fsType == "btrfs" then "/swap/swapfile" else "/swapfile";
        # TODO: make this adaptive!
        size = cfg.zswap.size;
        discardPolicy = "both";
        randomEncryption = {
          enable = lib.mkIf (cfg.zswap.encryption) true;
          allowDiscards = true;
          keySize = 256;
        };
      }
    ];
    zramSwap = {
      enable = cfg.zram.enable;
      memoryPercent = cfg.zram.size;
      algorithm = "lz4";
    };

    # Configure the secondary compressor through zram-generator.
    services.zram-generator.settings.zram0 = { compression-algorithm = lib.mkForce "${config.zramSwap.algorithm} zstd(level=${toString cfg.zram.level})"; };
  };
}
