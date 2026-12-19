# Experimental NVIDIA 580 Deck build

This unofficial KDE build targets the proprietary NVIDIA LTS driver branch. Hardware support requires independent testing. No device has been certified for this custom image.

## Development

The build uses a fresh recursive checkout of ublue-os/bazzite at the SHA in legacy/upstream.lock. The script changes the image matrix in this checkout only. It copies bazzite-nvidia, selects the Deck base, and rejects drift in the generated image, kernel family, module tag or architecture. This inherits the Steam session, SDDM, desktop switching and vendor kernel packages. Upstream package repositories may change independently of the Git commit.

Use the Pascal Deck workflow. The upstream Build Bazzite and Build Live ISOs workflows target other images. The first run tests one OCI build, validates its raw and rechunked forms, and discards the runner. For a local plan check from the fork root on Linux with Python 3 and Git, use a fresh directory.

```bash
root="$PWD"
work=$(mktemp -d)
git clone --no-checkout https://github.com/ublue-os/bazzite.git "$work/upstream"
cd "$work/upstream"
git checkout --detach "$(cat "$root/legacy/upstream.lock")"
git submodule update --init --recursive
python3 "$root/legacy/configure.py"
./build.py matrix
```

Check driver modules against the image kernel with modinfo. A container shares its host kernel, so nvidia-smi on the runner cannot validate the target GPU. Review the printed kernel, Bazzite base tag and user-space driver packages before hardware testing.

## Candidate and installation

Once merged, a manual Pascal Deck run on main with candidate enabled exports the tested image to a one-day Actions artifact. An isolated job signs its immutable registry digest with GitHub OIDC and moves testing only after verification. The installer job uses the matching archive with the official KDE desktop runtime. Save the ISO and SHA256SUMS from the pascal-installer artifact within three days. Retain the immutable run tag and digest for recovery. Package visibility and the installed system's trust policy must be checked before enabling updates. A keyless signature alone does not configure bootc trust.

1. Verify the ISO with sha256sum -c SHA256SUMS or shasum -a 256 -c SHA256SUMS. Test UEFI boot in a disposable x86_64 VM first. A VM cannot prove Pascal compatibility.
2. Keep the existing system disk physically disconnected for installation. Use a dedicated test SSD with no needed data and a separate installer USB. Verify the target model and capacity before confirming any erase. Stop if the installer selects an official image, a different GPU variant or an unexpected disk.
3. On the first boot verify the deployment and driver using bootc status, rpm-ostree status, uname -r, nvidia-smi and vulkaninfo --summary. Record the image digest, kernel, driver and HDMI mode. Confirm that Steam starts in a standalone Gamescope session.
4. Test cold boot three times, controller reconnect, Steam overlay, one native game, one Proton game, HDMI audio, desktop switching both ways, TV power cycling and suspend/resume. Record observed failures individually. Repeat at higher resolutions only after this baseline passes.
5. On black screen, use a spare local VT or existing SSH access. Check loginctl seat-status seat0, kernel logs and /sys/kernel/debug/dri/*/clients during failure. Avoid publishing raw logs. Try forced composition only for a scan-out issue. Do not mask input failures or run Steam as root.
6. Keep the last known working deployment. Verify rollback on the spare SSD through the previous deployment in the boot menu before promoting a build. If the test disk fails to boot, power down, disconnect it and restore the original system drive. Never use the original drive as the rollback test.

## Forced composition

This image starts the steam and ogui-steam sessions with --force-composition. A user process listens for GAMESCOPE_COMPOSITE_FORCE changes on the Xwayland display supplied by Gamescope. It restores 1 if Steam clears the setting. The helper exits when Xwayland closes. This affects games as well as the Steam UI, and may increase GPU usage and latency. It does not change Plasma or nested Gamescope.

For a comparison, create an empty ~/.config/pascal-allow-scanout file and restart Game Mode. Remove that file and restart Game Mode to restore the workaround. The opt-out leaves Steam's own Force Composite preference alone. With a custom XDG_CONFIG_HOME use that directory instead.

CI simulates a client clearing the property under Xvfb. Hardware testing should include an idle cursor, controller navigation, a fullscreen game, and returning from Plasma. Confirm the UI stays visible after the pointer disappears. This is a workaround, not a confirmed driver fix.
