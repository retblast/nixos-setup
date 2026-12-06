{
  prev,
}:
with prev.lib.kernel;
{
  # Fix for Steam's laggy overlay
  TRANSPARENT_HUGEPAGE_TMPFS_HUGE_NEVER = prev.lib.mkForce no;
  TRANSPARENT_HUGEPAGE_TMPFS_HUGE_ADVISE = yes;

  # Default ZSTD level
  CRYPTO_ZSTD_DEFAULT_LEVEL = freeform "1";

  # Tickless idle
  NO_HZ_IDLE = yes;
  NO_HZ_FULL = prev.lib.mkForce no;

  # for scx
  BPF_JIT_ALWAYS_ON = prev.lib.mkForce yes;

  # Debug options: off for performance.
  PROVE_LOCKING = no;
  DEBUG_ATOMIC_SLEEP = no;
  DEBUG_LOCKDEP = no;

  # Zswap stuff
  ZSWAP_SHRINKER_DEFAULT_ON = yes;
  ZSMALLOC_STAT = yes;
  ZSMALLOC_CHAIN_SIZE = freeform "10";

  # mgLRU statistics support
  LRU_GEN_STATS = yes;

  # Compile optimized for this CPU
  X86_NATIVE_CPU = yes;

  # Extra zram stuff
  ZRAM_MEMORY_TRACKING = yes;
  ZRAM_TRACK_ENTRY_ACTIME = yes;

  # Module compression
  MODULE_COMPRESS_XZ = prev.lib.mkForce no;
  MODULE_COMPRESS_ZSTD = yes;

  # Hibernation compressor
  HIBERNATION_COMP_LZ4 = yes;
  HIBERNATION_DEF_COMP = freeform "lz4";

  # Number of supported CPUs
  NR_CPUS = prev.lib.mkForce (freeform "16");
}
// (import ./debloating {
  inherit prev;
})
