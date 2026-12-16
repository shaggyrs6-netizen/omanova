# OMANOVA 0.3.1 · Wallpaper login compatibility

Thanks to **[@joelohrdev](https://github.com/joelohrdev)** for finding and reporting [issue #6](https://github.com/shaggyrs6-netizen/omanova/issues/6) on Omarchy 4.6.1 and tracing it to the missing `omarchy-control` command.

## What changed

- **Start at login** and **Turn wallpaper off** now work when `omarchy-control` is absent. Mission Control uses its own XDG autostart entry and verifies the saved setting.
- If 0.3.0 left a disabled entry behind, you can enable it without editing any files.
- Where Omarchy Control is installed, it still handles the change. OMANOVA respects refusals and protects custom or linked entries.
- Wallpaper login remains optional and independent of the observing worker.

## If you already use the wallpaper

1. Choose **Restore desktop** for this session if the wallpaper is running.
2. Update OMANOVA to **0.3.1** and reopen the Observatory.
3. Under **Settings → Mission Control wallpaper**, choose **Update Mission Control**. This updates the separate wallpaper component.
4. Turn on **Start at login** if you want the wallpaper to start at your next sign-in. **Turn wallpaper off** also disables future starts.

## Checks

The isolated tests covered the native controls with and without `omarchy-control`, upgrading the 0.3.0 component, recovery of the disabled entry and systemd login service generation. A physical sign-in on the reporter’s Omarchy 4.6.1 setup remains unconfirmed.
