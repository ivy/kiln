# Update Hyprland

kiln builds `hyprland` and `aquamarine`, Hyprland's display and input library, from its own specs so that it can patch them. Hyprland's other libraries and tools come from the COPR [lionheartp/Hyprland](https://copr.fedorainfracloud.org/coprs/lionheartp/Hyprland/). The image build fails once the COPR has a newer `hyprland` or `aquamarine` than kiln, which is the time to do this.

1. Pick the release on [Hyprland's releases page](https://github.com/hyprwm/Hyprland/releases), and the newest `aquamarine` it works with. Check that [hyprexpo](https://github.com/sandwichfarm/hyprexpo/tags) has a release for it: a plugin works only in the Hyprland it was built for.
2. In `packages/aquamarine` and `packages/hyprland`, set `Version` in the spec, and keep `Release` ending in `.kiln` and a number, and no lower than the COPR's number for that version. Put the new archive's checksum in `sources`, after comparing the archive with the release's Git tag.
3. Compare the spec with [the COPR's](https://github.com/LionHeartP/hyprlandRPM) for new build requirements. Hyprland links to the system's Lua as `lua.pc`, which the spec adjusts.
4. Rebase the patches beside each spec, and drop the ones upstream has taken. `cursor-while-stuck.patch` is in both and needs both ([why](../spikes/cursor-thread.md)). Update the `aquamarine` release Hyprland's spec requires.
5. Set the same Hyprland version in `packages/hyprexpo/hyprexpo.spec`.
6. Run `bin/kiln-desktop-check --build`, then [try it on a device](experiment-on-a-device.md), where `bin/kiln-stalls HOST --load stuck` shows whether the cursor still moves while Hyprland doesn't.
