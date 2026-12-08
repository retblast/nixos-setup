# Mesa 26.3.0 and later contain an i915 GPU hang in the BRW fragment
# output lowering pass.
#
# The commit "brw: reuse jay's lowering fs output pass" (Mesa MR !43984,
# commit bc4f9419ef5b3e037fd15d265bbc113fb8435e54) moved fragment output
# lowering into brw_nir(). The store_render_target_intel handler in
# brw_from_nir() emits SHADER_OPCODE_HALT_TARGET before the first render
# target write, and the demote handler emits a demote halt after it.
# brw_opt_remove_redundant_halts() removes a HALT only when it is directly
# followed by HALT_TARGET, so the render target write between them blocks the
# removal. The program then keeps both the demote halt and the halt target.
# The halt target expands to a HALT and a SYNC.ALLWR, which leaves two HALT
# instructions that target the same label. i915 hangs on that sequence.
# PAYDAY 3 reaches the shooting range with these shaders and the GPU stops
# responding.
#
# The patch drops the demote halt for demote and demote_if. The kill flag
# already predicates the render target writes, so a demoted quad still writes
# nothing and the discard semantics are unchanged. The patch also restores the
# end-of-NIR HALT_TARGET for fragment shaders.
#
# Upstream main still carries the bug as of 2026-12-07, and upstream has no
# fix. Remove this overlay and the patch file once upstream Mesa ships one.
# The version gate keeps older Mesa releases untouched, because they do not
# contain the bug.
let
  mesaIntelPayday3HangfixOverlay = (
    final: prev: {
      mesa =
        if final.lib.versionAtLeast prev.mesa.version "26.3.0"
        then
          prev.mesa.overrideAttrs (old: {
            patches = (old.patches or [ ]) ++ [
              ./patches/mesa-intel-payday3-hangfix.patch
            ];
          })
        else
          prev.mesa;
    }
  );
in
mesaIntelPayday3HangfixOverlay
