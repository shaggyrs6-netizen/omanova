# Living Desktop · 0.3.0 local preview

Run `mission-control/bin/desktop-preview` in the checkout. This opens a window
with an offline Nashville example. It does not use your profile, change your
wallpaper or create a login entry. Move the pointer to the top centre for controls.

| Key | Action |
| --- | --- |
| 1 | Mission Control. Sky compass, station positions, globe and observing information. |
| 2 | Living Sky. A section of sky facing south by default, with a replay of the sample ISS path. |
| 3 | Orbital. Larger Earth with satellite tracks hidden by default. |
| Left or right | Change the bearing in 45° steps in Living Sky. |
| D | Cycle minimal, standard and detailed information. |
| S | Switch between no satellite overlay, both stations, ISS and Tiangong. |
| C | Toggle constellation lines. |
| Space / H / Escape | Pause motion, show help or close the preview. |

## Desktop preferences

On an installed build, open Settings → Mission Control wallpaper. The optional
renderer is a separate component. If upgrading, restore the ordinary desktop
for this session and use Update Mission Control while the old renderer is stopped.
Existing login preferences are retained. New installations start with both switches off.

Select primary, a connected monitor or all connected displays before starting.
If a selected display is missing, choose Primary. Re-select after a hotplug.
Use the restore window to stop for the current session or turn off wallpaper
and startup together. The wallpaper accepts no clicks or keyboard focus.
The original wallpaper remains underneath.

Desktop accent follows the Omarchy theme's accent in colors.toml when available.
Custom accepts a six-digit hex colour. Dark accents are lifted for contrast.
Living Sky supports eight bearings, constellation lines and illustrative haze.
Detailed mode on wide Mission Control displays includes forecast Kp and solar
wind speed when corresponding opted-in cached readings are available.
Kp is a global index. It cannot confirm local aurora visibility.

## What is calculated

The live renderer reads the active profile through the existing offline bridge.
A five-second data refresh is independent of the animation rate. Missing, old or
future frames withhold data. There is no switch to the sample when live data fails.
The chart looks up with east left. The facing view increases bearing to the right.
The cyan skyline follows the saved terrain and manual horizon. Mountains, haze and
the faint decorative sky are illustrative. Moon size and orientation are schematic.
The globe shows projected ground tracks and uses a rotating camera. The day/night
blend uses the apparent solar vector in Earth-fixed coordinates. Clouds and city
lights are historical imagery. See [credits](../DATA-SOURCES.md).

The offline example uses Nashville at 23:43 UTC on 9 November 2026 with the
test station elements. The sky is a snapshot. Living Sky replays the two-minute
station trail and the globe rotates. Example forecast and launch values are
fictional. The derived HYG chart data in assets/nashville.json is distributed
under [CC BY-SA 4.0](../observatory/final_sky/HYG-LICENSE.md), David Nash / Astronexus.

## Power and validation

Animation limits are 30, 15, 5 fps or Still. Still keeps fresh data. Living Sky
only redraws on data or preference changes in live mode. A separate battery cap
applies on discharge. Each output checks Hyprland every two seconds and suspends
animation and sky polling when the monitor powers off, a lock is reported or a
solitary full-screen application covers the output. Compositors with no compatible
monitor status cannot provide these power signals.

The isolated December 2026 checks used a nested Hyprland session, a virtual
second display, a temporary login configuration and fictional observer data.
The test launcher exercised login, not a physical reboot. A 3-second sample
showed zero wallpaper submissions while the monitor was off, then 91 after
wake at the 30 fps setting. Full-screen coverage also stopped submissions.
These are compositor observations, not battery wattage or an Apple Silicon retest.
The settings and rates can be retested with the offline tests in tests/,
bin/check and the native --qa-power mode.
