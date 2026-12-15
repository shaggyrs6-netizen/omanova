# OMANOVA 0.3.0 · Living Desktop

Bring the Observatory onto your Omarchy desktop. Follow a station around Earth, watch it cross your local sky or keep a quiet orbital sunrise behind your windows. The wallpaper is optional. You can still use the bar and Observatory on their own.

[See the three desktops](SCREENSHOTS-0.3.0.md) · [Controls and data sources](../mission-control/LIVING-DESKTOP.md) · [Install and upgrade](../README.md#upgrading-an-existing-installation)

## Three ways to see the sky

- **Mission Control** pairs a rotating Earth with a local sky compass, ISS and Tiangong tracks and a timeline in the observing site's time zone. After midnight the timeline switches to a rolling view. Wider displays in detailed mode can show available aurora and solar wind readings.
- **Living Sky** draws calculated objects and a station path over an illustrated landscape. Choose one of eight bearings, add constellation lines and adjust haze. The observing horizon applies to the calculations. The hills are scenery, not a surveyed skyline.
- **Orbital** puts an animated coastal sunrise behind your windows. Turn on a station overlay to switch to the projected globe. The sunrise is artwork, not a camera feed.

## Motion, controls and power

- The globe, tracks and markers move together. Between five-second updates the renderer interpolates one-second predictions for each station. Old positions disappear after 15 seconds. Missing or stale elements are withheld. A plotted orbit does not guarantee that you can see the station.
- Choose both stations, either station or neither. Adjust detail, accent colour, event information and the display. Select Primary, a connected output or all displays before starting.
- Choose 30, 15 or 5 fps, or Still. Still continues refreshing data. A separate battery limit defaults to 5 fps. On supported Hyprland outputs, animation and sky polling pause when the display is off, locked or covered by a reported solitary full-screen window.
- Qt Shader Tools enables the accelerated Earth lighting at build time. A software path remains available. The wallpaper reads local OMANOVA data and does not enable downloads or change your observing settings.

## Try it and upgrade

1. For an offline sample in a normal window, run `mission-control/bin/desktop-preview` from the source directory with the [build dependencies](../README.md#mission-control-live-wallpaper) installed. Press 1, 2 or 3 to switch, F for full screen, H for help and Escape to exit.
2. If you already use the wallpaper, select **Restore desktop** first. Follow the [app upgrade steps](../README.md#upgrading-an-existing-installation), then reopen the Observatory.
3. In **Settings → Mission Control wallpaper**, choose **Set up Mission Control** or **Update Mission Control**. The wallpaper renderer is built separately from the Observatory. Upgrading the app alone leaves the previous renderer in place.
4. Choose a style and select **Turn wallpaper on**. Wallpaper and **Start at login** are separate opt-ins, both off on a fresh install. Updating the renderer retains the login preference.
5. **Restore desktop** stops the current session. **Turn wallpaper off** also disables wallpaper startup. For an app rollback, stop the wallpaper first. **Restore previous installation** restores the managed app and worker, not the separately built renderer.

If another live wallpaper such as Pulse occupies the same layer, stop it before trying this one. Battery performance depends on the display, graphics driver and hardware.
