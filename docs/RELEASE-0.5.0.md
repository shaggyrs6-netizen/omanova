# OMANOVA 0.5.0 · Orbital Watch

![Orbital Watch release artwork](screenshots/0.5.0/omanova-0.5.0.webp)

Open **Observatory → Orbit → Orbital Watch**. Start with Tonight to find a pass, or choose Overhead and a compass direction to identify a light you can see now.

## What’s new

- **Selectable ground tracks.** Click a line, marker or object name. Pin up to four comparison tracks alongside your selection, drag Earth, follow a satellite or jump back to your observing site.
- **Tonight and Overhead.** Search by name or NORAD ID. Check start, high point, end, compass bearing, elevation and cloud cover. Now follows the actual clock. Plan lets you explore another time without triggering a reminder.
- **Your site and night.** The shared date and location control uses the selected site’s time zone, observing height, manual obstructions and enabled terrain. The planner uses matching cached weather. Before dawn, Next night takes you to the coming evening.
- **Brightness filters.** Try Naked eye or Brightest for estimates of +3 or +1 magnitude and brighter, respectively, with at most 30% forecast cloud. Both filters exclude unknown brightness or weather. Estimates depend on range and illumination. Spacecraft orientation, reflections and haze can change what you see.
- **More objects.** Explore the visual catalogue, your saved list, BlueWalker 3, BlueBird satellites and rocket bodies when usable orbital elements are available. Counts vary by location, night and data freshness.
- **Mission Control.** Open the companion window to see pinned tracks and the sky compass. Your wallpaper and login settings stay as they are.
- **Optional 15-minute reminders.** Arm an eligible pass individually and keep Observatory open on the same night and site. Enable desktop delivery separately in About if desired. New reminders start off. Existing worker alerts are independent.
- **Pairs and Rockets.** See simultaneous apparent passes within 20° of one another. The rendezvous rehearsal uses a simulated visitor. The tap timer measures the interval between flashes. It cannot establish a rotation period.

## Install or upgrade

Already using a managed installation? Save your work, open **Settings → Updates & runtime → Check for updates** and follow the prompts. Reopen Observatory after installation. The Mission Control companion opens in a window and leaves your wallpaper alone.

For a new installation, download **omanova-0.5.0.tar.gz**, **SHA256SUMS** and **SOURCE-COMMIT.txt** from the same release. In a permanent folder, run

```sh
sha256sum -c SHA256SUMS
tar -xzf omanova-0.5.0.tar.gz
cd omanova-0.5.0
./install
```

Set your observing location and enable orbital downloads. Weather is optional. The naked-eye filters and reminders need a matching, current forecast. New installations leave login startup off.

## Example night

![Five tracks on the Mission Control globe](screenshots/0.5.0/five-orbits.webp)

The cover is illustrated. The screenshots use a Nashville replay with sample clouds and skyline. Five ground tracks on Earth do not mean five objects are visible overhead together.

[All screenshots](SCREENSHOTS-0.5.0.md) · [CelesTrak data and brightness model](../observatory/watch/README.md) · [Upgrade and rollback](../README.md#upgrading-an-existing-installation)

## Testing

384 automated checks passed. The archive passed Omarchy validation, clean installation, upgrade from 0.4.0 and rollback with simulated services. Real-world feedback on pass timing, brightness and alerts is welcome.
