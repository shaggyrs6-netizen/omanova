# <img src="assets/omanova-logo.svg" width="48" height="36" alt=""> OMANOVA

![OMANOVA 0.7.0 · My Universe](docs/screenshots/0.7.0/OMANOVA-0.7.0.png)

*Release artwork. [My Universe gallery](docs/SCREENSHOTS-0.7.0.md) · [The Week Ahead gallery](docs/SCREENSHOTS-0.6.0.md) · [Orbital Watch gallery](docs/SCREENSHOTS-0.5.0.md) · [Imaging Studio screenshots](docs/SCREENSHOTS-0.4.0.md) · [Desktop gallery](docs/SCREENSHOTS-0.3.0.md) · [Observatory gallery](docs/SCREENSHOTS-0.2.0.md) · [Star-chart data attribution](observatory/final_sky/HYG-LICENSE.md).*

OMANOVA is a local astronomy Observatory and bar widget for Omarchy Quattro.
Left-click the widget to open the resizable Observatory. Middle-click for the
compact fallback. Set your observing location manually under **Settings**.

## New in 0.7.0 · My Universe

Where were you when you first saw Saturn’s rings? Open **Observing → My Universe** to explore your local observing log.

- **Overview** shows the objects, nights and places you’ve recorded. Explore the Messier sky map and save a PNG review.
- **Astronomy Passport** tracks 238 targets across eight collections. Choose an unseen target, add it to My Night or log a sighting to earn your first mission patch. There are 12 to collect.
- **My Journey** connects dated observations to an offline map. Revisit notes, mark favourites and link local photos.

**Live Orbit** now follows the ISS or Tiangong around the globe. Switch to your observing site or a flat map. If orbital data expires, the app explains why and links to Downloads. Starlink Trains now checks a shared catalogue for recent launches.

[Download 0.7.0](https://github.com/shaggyrs6-netizen/omanova/releases/tag/v0.7.0) · [Release notes](docs/RELEASE-0.7.0.md) · [Nine screenshots](docs/SCREENSHOTS-0.7.0.md)

![Astronomy Passport showing the Andromeda Galaxy in a sample journal](docs/screenshots/0.7.0/02-passport.png)

## The Week Ahead

Which night is worth staying up for? Open **The Week Ahead** under Tonight to compare seven nights, see when targets clear your skyline and check whether a trip would buy you more observing time.

Choose from eight observing modes, save a night or export it as a calendar file, printable guide or PNG. Weather downloads stay opt-in. A fresh destination forecast remains available after reopening. The new Moon graphics follow the calculated phase and illumination.

[Download 0.6.0](https://github.com/shaggyrs6-netizen/omanova/releases/tag/v0.6.0) · [Release notes](docs/RELEASE-0.6.0.md) · [Six screenshots](docs/SCREENSHOTS-0.6.0.md)

![The Pleiades above a sample site's skyline](docs/screenshots/0.6.0/01-overview.png)

## Orbital Watch

What's moving across your sky? Open **Orbit → Orbital Watch** to check for bright passes above your skyline. Pick a track on the rotating Earth and pin four more to compare. Use **Overhead** to narrow the list by compass direction. Optional 15-minute reminders work while Observatory is open.

[Download 0.5.0](https://github.com/shaggyrs6-netizen/omanova/releases/tag/v0.5.0) · [Release notes](docs/RELEASE-0.5.0.md) · [Screenshots](docs/SCREENSHOTS-0.5.0.md)

![Mission Control with the ISS and four pinned tracks in a sample replay](docs/screenshots/0.5.0/five-orbits.webp)

## Imaging Studio

Open **Observing → Imaging** to frame Orion, Andromeda or the Pleiades with your camera, find a window above your local horizon and plan exposures. Practise with the red timer and compare linked photos in My Sessions. Includes the 0.3.2 download recovery work.

[Release notes](docs/RELEASE-0.4.0.md) · [Imaging guide](observatory/imaging/README.md) · [Third-party DSS2 fields and usage terms](observatory/imaging/survey/README.md)

> **0.3.1 · Wallpaper login compatibility** fixes Start at login on systems without `omarchy-control`. [Release notes](docs/RELEASE-0.3.1.md) · [Living Desktop](docs/RELEASE-0.3.0.md) · [Changelog](CHANGELOG.md)

Open **My Night → Plan My Night**. Choose your available time and kit, review up to 12 stops and save the itinerary offline or follow it in red Field Mode. Use **I saw it**, **Couldn’t see it** or **Skip**. Saved observations stay local. Rebuild the plan after two hours.

Optional spoken directions are off by default and require local `flite` and `pw-play` commands. To practise with sample data and a 10× clock, run `./preview-session` after setup. [Practice guide](docs/SESSION-PREVIEW.md)

> The Omarchy marketplace listing is managed separately from GitHub releases. See the [upgrade instructions](#upgrading-an-existing-installation) if you installed the marketplace version.

## Mission Control live wallpaper

**Mission Control** shows the globe, ISS and Tiangong tracks and your evening timeline. **Living Sky** shows where to look over an illustrated landscape. **Orbital** opens on a quiet sunrise.

Run `mission-control/bin/desktop-preview` for an offline sample in its own window. Press 1, 2 or 3 to switch designs and Escape to close. [Controls, artwork and data limits](mission-control/LIVING-DESKTOP.md)

**Upgrading from 0.2.1 or 0.3.0?** Restore your normal desktop for this session, upgrade the app and then choose **Update Mission Control** in Settings. The separate renderer needs its own update. Version 0.3.1 supports wallpaper login on systems without `omarchy-control`. If 0.3.0 left a disabled entry, turn on **Start at login** again after updating Mission Control.

Open **Settings → Mission Control wallpaper**. **Set up Mission
Control** builds the optional component for your user. Then choose **Turn
wallpaper on**. **Start at login** is a separate opt-in and the wallpaper
starts on the primary monitor by default. Select a named display or all connected displays before starting. Choose **Turn wallpaper off** to restore your
normal wallpaper and switch off Mission Control startup, or use **Restore
desktop** in the Mission Control window for this session only.

Choose Smooth (30 FPS), Balanced (15 FPS), Battery saver (5 FPS), or Still.
The default battery limit caps animation at 5 FPS when a system battery is
discharging. Still pauses animation and keeps live data refreshing. Existing
older wallpaper installations can use **Update Mission Control** in Settings
while the wallpaper is stopped. The login preference is preserved.

If you use the Omarchy Pulse live wallpaper and Mission Control opens with an
empty background layer, stop Pulse before starting Mission Control again.

On Omarchy, the optional setup needs the Qt build tools. If they are missing,
you can install them yourself before using the setup button:

```sh
sudo pacman -S --needed gcc make qt6-base qt6-declarative qt6-wayland layer-shell-qt qt6-shadertools
```

Alternatively, run `./install-mission-control` from the release checkout,
then reopen the Observatory. The standard OMANOVA installer leaves this
component optional. [Setup details and limits](docs/RELEASE-0.1.7.md).

## Navigation and runtime status

Use the sidebar to move between tools. Select the logo to collapse it or
press **Ctrl+K** for All tools. Open **Horizon View** to explore calculated
positions against an illustrated landscape. Choose **Live**, **Explore** or
**Follow** and use the time slider to inspect a predicted pass.

Page keys are stable; existing event and IPC numeric references remain adapters.
A narrow window uses a page selector rather than squeezing every tab into view.

**Ctrl+F** opens Sky Finder and selects the search text. **Ctrl+1** through
**Ctrl+6** open Tonight, Sky Atlas, Live Orbit, My Night, Log and Settings respectively. Tab moves focus
between controls. Sky Finder can show saved windows during recalculation when
the night, site, horizon, terrain, equipment profile and catalogue match.
It discards results that are two hours old or future-dated.

Overview now shows the selected observing night: cached Sun/Moon geometry,
sunset/sunrise, hourly cloud coverage where a matching fresh forecast exists,
and up to five equipment/interest-matching opportunities. Best-ranked first,
then time order. The strip is context, not a visibility score; active-location
horizons are not applied to the strip. Unknown/stale forecast gaps stay explicit.
No extra network requests are made by this view. “Why this pick?” expands ranking
explanations; safety and stale-data warnings remain visible.

Shared page headings, themed pass sliders and padded compact content improve
consistency. The display selector is always available; **Ctrl+D** cycles normal,
dim and red inside the Observatory. Settings retains explicit appearance choices.
Sky Finder estimate details can be expanded without hiding stale/visibility labels.

Settings shows installed-file and running-snapshot build identities, timestamps,
planning freshness and a refresh-status control. A current snapshot means it is
less than three minutes old, not proof that a process is still running or every
feed is fresh. Mismatched builds ask for a worker restart. Build records are local
metadata (`.omanova-build.json`), not an authenticity/security guarantee.
`worker.py runtime-info` reports build identity without reading/writing observing
settings or starting downloads. Missing identities remain “not reported”.

Saved locations, logs, horizons, favourites, exports and guides are preserved.
These features do not enable feeds, alerts or login startup. Marketplace updates
remain a separate, currently held action.

## I saw it and local CSV export (0.1.4)

**I saw it** is available on Overview and unified
Events cards. It opens an editable observation draft with the object name,
active observing-place name and actual click time (including its UTC offset).
It never uses the predicted pass time as proof that you observed it. Check the
fields, add notes and press **Save observation** explicitly. No coordinates or
prediction verdict are automatically saved as a confirmed sighting.

An unfinished draft survives switching Observatory pages while the window stays
open. Another event asks whether to keep or replace it; it cannot silently
replace your unfinished entry. Save before closing the Observatory window.

In **Log → Observing Log**, **Export saved entries to CSV** creates a unique file
under `~/.local/share/omasky/observing-log/exports/` (or the matching XDG data
root). It exports all saved rows: identifier, observation timestamp with offset,
object, place and notes. Unsaved drafts are excluded. CSV contains private place
names/notes; export is local and sharing is a separate action. Files are UTF-8
with a spreadsheet-friendly BOM, quoted CSV with multiline/Unicode support,
private permissions and exclusive creation. Formula-like cells receive a leading
apostrophe in the export; original log entries are unchanged. No older export is
overwritten, and corrupt logs are retained rather than replaced.

This uses the existing log format and storage. No account connection, upload,
new download consent, worker alert or autostart change. Marketplace submissions
remain on hold; GitHub releases are separate.

## Features and options

| Area | What it offers |
| --- | --- |
| Overview, Sky View and Conditions | ISS and Tiangong countdown, pass compass and scrubber, viewing direction and elevation, forecast and source age. |
| Events | Local station opportunities, all predicted passes, and a separate launch schedule with timing precision and webcast links when supplied. |
| Orbit / Live Orbit | Retained pass tracks and scrubbing plus current calculated ISS/Tiangong footprints, horizon/sunlight state, range and element ages. |
| Star Chart | 920 bright stars and Sun/Moon/five planets; time/location/horizon controls, plus an opt-in current-time satellite layer with trails, filtering and details. |
| In-app updates | Explicit stable-release checks, notes, verified download/install, saved-data/local-edit protection and previous-install recovery. |
| Polar Alignment | True pole direction/altitude and Polaris or southern reference offset in an upright sky diagram; EQ mount/star-tracker orientation, not an optical reticle or automatic alignment. |
| Station Transits | Fresh-element, exact-site Sun/Moon alignments over up to 24 h; separate close approaches and unconfirmed point-station disc crossings, timing and solar safety. No reliable ground corridor or sighting guarantee. |
| Moon | Phase graphic, illumination, rise and set, named next full Moon, supermoon or micromoon class and local darker-sky windows. |
| Meteor Showers | Peaks, local viewing times, radiant direction and Moon interference. |
| Planets & Conjunctions | Naked-eye planet highlights, local times and directions, and close pairings. |
| Comets | Dated catalogue, local windows and finder coordinates, with rough equipment guidance. |
| Eclipses | Solar and lunar eclipses through 2029, local windows and solar-viewing safety links. |
| Launch Plumes | Twilight geometry when a sourced timed trajectory exists. Otherwise visibility is unconfirmed. |
| Watchlist and Starlink Trains | Potential sunlit passes for bright satellites and recently tracked Starlink groups. Missing train data leaves visibility unconfirmed. |
| Aurora | NOAA-based model sightlines, a separate global Kp outlook and recent upstream solar-wind context. Missing or stale data is uncertain. |
| Dark-Sky Sites | Regional sample catalogue for Middle Tennessee and nearby states, with driving estimates, access and darkness evidence. |
| Trip Planner & My Horizon | Destination/date comparison with Home, both time zones, manual obstruction profiles and observing height. Opt-in terrain estimates combine with manual obstructions; an isolated preview remains available. |
| Observing Log | Explicit-save I saw it drafts, local entries with object/place/time/notes and private CSV export. |
| Appearance | Follow the desktop theme or use Observatory colours; readable normal/dim/red modes in both windows. |
| Launch Following | Up to five favourites, opted-in delay/hold/explicit scrub alerts, change history and supplied webcast links. Monitoring requires the Observatory open. |
| My Equipment and Sky | Naked eye, binoculars, telescope and camera preferences, manual sky quality, optional capabilities and explained filtering across Overview/calendar/cards. |
| Calendar Export | Local .ics snapshots from active or Trip locations, named-zone context and per-session optional reminders; manual import. |
| Offline Cards | Private, immutable night guides with times, directions and equipment; self-contained HTML, print styling and stale-data warnings. |
| Destination Sites | 12 curated examples across four countries, straight-line km/miles distances from active or Trip locations and dated official access evidence. |
| Sky Finder | Five constellation landmarks, 109 Messier targets and 149 selected NGC/IC targets, local windows, compass, Sun/Moon context, equipment and saved-horizon guidance. |
| Settings and alerts | Saved and temporary locations, explicit city/postcode search, feed controls, custom watchlists and opt-in observing alerts with configurable lead times and quiet hours. |

## Screenshots

[0.1.7 gallery: Mission Control, orbital tracks and wallpaper settings](docs/SCREENSHOTS-0.1.7.md).

[0.1.6 gallery: My Night, Sky Finder and camera framing](docs/SCREENSHOTS-0.1.6.md).
[0.1.5 gallery: updater and live sky satellites](docs/SCREENSHOTS-0.1.5.md). The older galleries below retain all earlier features.

[Browse the 0.1.4 gallery](docs/SCREENSHOTS-0.1.4.md) for all four final views, usability and log export. The [0.1.3 feature gallery](docs/SCREENSHOTS-0.1.3.md) covers the earlier
observing tools, display modes and terrain. The [0.1.2 gallery](docs/SCREENSHOTS.md) retains 21 actual app captures,
including terrain estimation, observing height, Trip Planner, sky events,
satellite tracking, settings and the local log. Screenshots use public sample
locations and labelled demonstration data, not live forecasts or private observations.

| Sky Finder | Launch following |
| --- | --- |
| [![Sky Finder directions and equipment](docs/screenshots/0.1.3/sky-finder-detail.png)](docs/SCREENSHOTS-0.1.3.md#sky-finder-detail) | [![Launch favourites and opt-in alerts](docs/screenshots/0.1.3/launch-following.png)](docs/SCREENSHOTS-0.1.3.md#launch-following) |

| Terrain skyline and manual obstructions | Home versus destination |
| --- | --- |
| [![Terrain estimate with separate manual trees and buildings](docs/screenshots/terrain-horizon.png)](docs/SCREENSHOTS.md#terrain-horizon) | [![Trip comparison with both time zones](docs/screenshots/trip-comparison.png)](docs/SCREENSHOTS.md#trip-comparison) |
| ISS and Tiangong ground tracks | Moon and named full Moons |
| [![Station ground track and observer](docs/screenshots/orbit.png)](docs/SCREENSHOTS.md#orbit) | [![Moon phase and next named full Moon](docs/screenshots/moon.png)](docs/SCREENSHOTS.md#moon) |

## Unified observing plan

Overview and the bar select a next opportunity from local station/satellite,
Moon, meteor, planet/conjunction, comet, eclipse, plume, train and aurora
windows. Events offers a combined timeline with type/range filters; the
original station/launch detail view remains available. Globally interesting
launches without local geometry stay unconfirmed and cannot become a viewing
recommendation. Geometric-only and stale entries remain inspectable.

Ranking exposes its timing, elevation, weather, event-rarity and brief-window
weights, so an all-evening target does not automatically crowd out a short pass.
User interests and minimum elevation filter recommendations. Weather is
assessed for the entire event window using the same forecast rules as station
passes; poor conditions remain visible but do not receive a recommendation.
Missing forecasts stay uncertain. Experimental plume/train/aurora guidance
keeps its caveats. Suggested look times accompany their bearings.

The hidden worker starts a separate bounded planner process so station
refreshes remain responsive. Local geometry normally refreshes every thirty
minutes (five minutes with aurora enabled); event weather and freshness are
reassessed every minute. Source adapters retain their own rate limits and
opt-ins. Planning data is local, and a changed location invalidates old results.
The individual astronomy tabs retain their detailed geometry displays.

Optional city/postcode search sends the entered query to Open-Meteo only
when **Search online** is pressed. It never reads or sends the existing
observer coordinates. Results fill the form; saving remains explicit. Place
data are based on GeoNames. No automatic geolocation is performed.

## Install

Requires Omarchy Quattro with its Quickshell and Hyprland session, system
Python 3.12 or later with compatible wheels, Git, curl, uv, jq, flock, and
`notify-send` for optional desktop alerts. The setup installs the exact
Python package versions in [requirements.txt](requirements.txt) and downloads
the NASA/JPL DE440s ephemeris over HTTPS with a SHA-256 check.

From a terminal, choose a permanent directory for the checkout:

```sh
git clone --branch v0.7.0 https://github.com/shaggyrs6-netizen/omanova.git
cd omanova
./install
```

The installer asks before installing uv if needed. It prepares the runtime,
adds the matching widget and starts the hidden worker for this session.
To also enable login startup, use `./install --autostart`. New installs
keep autostart off without that option. Open Settings to enter a location
and opt into the feeds you want.

For manual setup, run `./setup-runtime` and
`omarchy plugin add https://github.com/shaggyrs6-netizen/omanova.git --enable`.
To run the worker in a terminal, stop the service first, then use this
command and press Ctrl+C to stop:

```sh
OPENBLAS_NUM_THREADS=1 .venv/bin/python worker.py watch
```

### Optional background worker

To run without a terminal window, stop the foreground worker first. Install
the bundled user unit from the runtime checkout. If the destination already
exists, keep your existing unit and review it before making any changes.

```sh
unit_dir="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
if [ ! -e "$unit_dir/omanova-worker.service" ] && [ ! -L "$unit_dir/omanova-worker.service" ]; then
    install -Dm644 systemd/omanova-worker.service "$unit_dir/omanova-worker.service"
fi
systemctl --user daemon-reload
systemctl --user start omanova-worker.service
```

- **Start automatically at login:** `systemctl --user enable --now omanova-worker.service`
- **Stop and turn off login startup:** `systemctl --user disable --now omanova-worker.service`
- **Read the log:** `journalctl --user -u omanova-worker.service`

Starting the service alone runs it for the current user session. Use either
the service or the foreground worker. Keep your normal data-home setting
available to the systemd user manager if you use a custom `XDG_DATA_HOME`.

For an offline first look, run `./preview-observatory` from the checkout.
The fixture uses public example locations.

### Guided setup

From a permanent runtime checkout, `./install` prepares the Python
environment and ephemeris, adds and enables the matching widget, installs
the user service and starts the hidden worker. Existing login preferences
are preserved unless you explicitly enable autostart.

The installer installs the widget from the runtime checkout's Git commit
(or the matching version tag for a release archive), and checks the widget
files match before enabling it. It waits for the worker to write a fresh
snapshot before reporting success. Stop an old foreground worker before
using it. Existing runtime
links or customised service units require review before switching them.
Custom `XDG_CONFIG_HOME` locations are currently unsupported by Omarchy's
plugin installer; leave it unset or set to `$HOME/.config`.

### Upgrading an existing installation

**Coming from the marketplace's 0.1.1 snapshot?** Use the terminal steps
below in your original runtime checkout. That version has no in-app updater.
On a newer managed install, **Settings → Check for updates** can apply a
published release after you confirm it.

Back up `~/.local/share/omasky/` (locations, preferences and observing log)
and `~/.local/share/omanova-trips/` if present (trip settings, manual horizons
and terrain cache). For 0.1.3 also retain `omanova-launch-follow`,
`omanova-equipment`, `omanova-calendar`, and `omanova-offline` beneath the same
data root: these contain favourites, preferences, exports and saved guides.
Substitute `$XDG_DATA_HOME` if you use a custom data root.

1. Stop the worker and close the Observatory. Use Ctrl+C for the foreground
   worker or `systemctl --user stop omanova-worker.service` for the service.
2. Keep the runtime checkout in place. Fetch the tags, check out the new
   release tag from a clean worktree, and run `./install` there. This upgrades
   the matching widget and starts the hidden worker; existing login startup
   preferences are preserved. Modified or diverged widget checkouts are
   refused so local changes can be reviewed first. If dependency setup fails,
   the installer restores the previous Python environment and attempts to
   restart a previously active worker. The checkout still points at the tag
   you selected. Use the previous tag and repeat these steps if the current
   code cannot run with that environment.
3. Run `omarchy restart shell` to clear cached bar code, then reopen the
   Observatory. A plugin rescan alone may leave the old bar code running.
4. If you prefer a foreground worker, stop the service and run the foreground
   command above. Starting or stopping the service leaves its login startup
   setting in place.

If upgrading from Omasky 0.1.0, point the checkout's remote at the renamed
repository before fetching. Disable the old widget with
`omarchy plugin disable io.github.shaggyrs6-netizen.omasky`, then use the
install command above to add the new widget instead of updating it.
The data directory retains its original `omasky` name so existing locations,
preferences and observing logs remain available.

## Remove

If you set up Mission Control, first turn off the wallpaper and clear
**Start at login** under **Settings → Mission Control wallpaper**.
Confirm both are off. This also applies when restoring an older version
without wallpaper controls. From your Omarchy desktop terminal, you can
do both in one step:

```sh
wallpaper="${XDG_DATA_HOME:-$HOME/.local/share}/omasky/mission-control/bin/wallpaper"
"$wallpaper" normal
```

Continue after the command reports `running` and `autostart` as false.
If the controller reports an error, resolve it before removing the app.
The optional renderer can be left on disk for reuse, or you can move its
`mission-control` directory out of the data root once it is off. Keep the
rest of the data root to retain your observing information.

Stop the foreground worker with Ctrl+C or disable and stop the background
service as described above. Close the Observatory, then run:

```sh
omarchy plugin remove io.github.shaggyrs6-netizen.omanova
```

The plugin command leaves your local log and profiles in
`${XDG_DATA_HOME:-$HOME/.local/share}/omasky`. To retire the runtime too,
check that its `runtime` link points to this checkout, then unlink it and
move the checkout out of the way. Keep the data directory to retain your log.

## Data and privacy

Location, logs and caches stay local. The location form sends private fields
to the worker over standard input. Only opted-in Open-Meteo requests
send observer coordinates, rounded to two decimal places. Orbital requests,
launch schedules and NOAA guidance send no observer coordinates. Launch
Library 2 and NOAA downloads each require their own opt-in under Settings.
Launch downloads cover schedules and Starlink deployment lookups. Reopen
the Observatory for launch changes or reopen the Aurora tab for aurora
changes. Paused feeds may show cached data. External links open on demand. See
[Data sources and licence notes](DATA-SOURCES.md).

### Maintenance

The dated comet catalogue expires on 26 January 2027 at 00:00 UTC. Dark-sky
access and travel estimates need occasional review. Launch schedules may use
cached data if a refresh fails. Weather and astronomy are estimates and
local terrain or obstructions can change what you see.

## Preview on Omarchy

From this directory, run:

```sh
./preview
```

This opens a separate Wayland window with the actual widget and panel. Click the
bar label to open the native popout, or use the full panel already in the window.
The countdown uses a frozen 9 November 2026 clock. The preview has two named
public test locations, Nashville and Sydney. Use Settings to switch locations
or enter a temporary one. Close the window or press Ctrl+C in the terminal
to finish. The preview uses only fixture elements and local state in
`.preview/`. Its orbital and weather network controls are disabled.

## Checks

```sh
OPENBLAS_NUM_THREADS=1 .venv/bin/python -m unittest discover -s tests -v
```

The ISS test compares Nashville pass rise, culmination and set against a
one-second interpolation of NASA/JSC's independently supplied trajectory.
Tolerance is 15 seconds, 1° peak elevation and 3° bearing. The Tiangong test
compares the Sydney pass to a separate one-second scan using the same published
CelesTrak elements. Additional cases cover partial shadow, high daylight
passes, low passes, stale and expired elements, event-time weather and UTC
midnight, rounding and opt-in, temporary locations, and a throttled feed.

The Wayland smoke test exercised the fixture label, popout open/close, compass,
temporary location and restoration to a saved location. This uses an isolated
preview bar host. The widget and Observatory also ran in a live Omarchy session.

For a clean manifest validation, run `./stage-plugin .preview/plugin-check`
with a new destination. It copies only the manifest and runtime QML, then
runs Omarchy’s validator. The Python runtime stays outside the plugin folder.
The setup script links the runtime from the OMANOVA data directory.

## Runtime

The workspace-local `.venv` is prepared with the pinned dependencies in
`requirements.txt`. If rebuilding, create a virtual environment with
`uv venv --python /usr/bin/python .venv` and install with
`uv pip install --python .venv/bin/python -r requirements.txt`.
Obtain the ephemeris from
[JPL DE440s](https://ssd.jpl.nasa.gov/ftp/eph/planets/bsp/de440s.bsp) and place it
in `assets/de440s.bsp`. The tested SHA-256 is
`c1c7feeab882263fc493a9d5a5b2ddd71b54826cdf65d8d17a76126b260a49f2`.

The worker supports `refresh` for one pass and `watch` for an independent
foreground refresh loop or the optional user service. In live mode it
uses `${XDG_DATA_HOME:-$HOME/.local/share}/omasky` by default. A worker lock
serialises refreshes and edits. Settings and snapshots are written atomically
and remain private to the local user. A temporary location lasts until
selecting or saving another place. Times display in the desktop's system zone.

Orbital downloads and weather both start off. Enabling orbital downloads
permits one CelesTrak station-group request every two hours. It sends no
observer coordinates. Non-200 responses pause the adapter. Investigate first,
then use **Settings → Downloads → Resume orbital updates** or the worker's
`resume-orbits` command once the cooldown clears. A 5xx response requires at
least 15 minutes. A longer Retry-After takes precedence. Enabling weather also
requires network refresh and sends the active location rounded to two decimal
places to Open-Meteo. It uses hourly data around the actual viewing interval
and marks expired or incomplete coverage uncertain. The free hosted forecast
API is for non-commercial use. The feeds require no account or API key.

### When a download fails

Open **Settings → Downloads** to see the last successful download, error
category and next scheduled attempt in your PC's time zone. **Refresh now**
checks due sources and recalculates the snapshot. It cannot bypass a
cooldown. The compact Conditions panel and bar tooltip also flag problems.

If the network is still starting, failed DNS lookups and connections that
could not be established retry after 1, 5, 15, 30 and 60 minutes, then
return to the normal interval. Temporary weather outages and timeouts use
the same schedule, subject to Retry-After. Trip forecasts are checked when
the destination is requested. Orbital timeouts keep the normal interval
because the provider may already have received the request. A non-200
CelesTrak response pauses all its downloads until manual review and Resume.
Failed downloads never extend the age of cached observations or forecasts.

Orbit geometry is provisional. The initial visibility heuristic uses a 10°
elevation floor and a Sun altitude of −6° or lower. Uncertain weather can
still appear in the bar with an explicit uncertain state. Poor conditions and
elements over 72 hours from the pass stay off the bar. Elements over seven
days from the pass are excluded. Nearby obstructions, actual cloud breaks and
recent station manoeuvres can affect the result.

## Lunar artwork

The lunar surface uses [frame 0059](https://svs.gsfc.nasa.gov/vis/a000000/a005500/a005587/frames/730x730_1x1_30p/moon.0059.jpg)
from [Moon Phase and Libration, 2026](https://svs.gsfc.nasa.gov/5587/),
courtesy of NASA’s Scientific Visualization Studio. OMANOVA applies the
calculated illumination and phase direction to a fixed north-up view.
The illustration does not simulate libration or the Moon’s local tilt.

## Fixture provenance

- [CelesTrak stations GP JSON](https://celestrak.org/NORAD/elements/gp.php?GROUP=stations&FORMAT=JSON),
  retrieved on 9 November 2026. Only the ISS and Tianhe records are retained
  locally in the fixture. See the [provider usage policy](https://celestrak.org/usage-policy.php).
- [NASA Spot the Station trajectory](https://www.nasa.gov/spot-the-station/),
  with five sample vectors from the 6 November 2026 NASA/JSC/FOD/TOPO OEM.
  The comparison uses the trajectory feed and does not duplicate NASA's
  published city-specific sighting filters.
- [Daylight](https://github.com/nixfred/daylight.omarchy) is the interaction
  reference. OMANOVA's QML and drawings are separate implementations.

## Observatory redesign preview

Run `./preview-observatory` for the resizable native window. It uses the same
offline orbital fixtures as the original preview, with a synthetic area
forecast for the public Nashville fixture. The countdown and forecast are
examples for design review.

Overview shows the first-look direction and viewing window. In Sky View,
drag the slider or focus it and use the arrow keys to move through the pass.
Conditions shows the forecast ranges used to assess the viewing window.
Narrow windows stack the sections vertically. The preview uses its own
workspace state and leaves the live bar and worker in place.

Run `./preview-observatory --live` to read the same local snapshot as the
live bar in a separate window. The window only reads snapshots. To refresh
them, keep the worker running. A stale badge appears
when a live snapshot is more than three minutes old. Launch without
`--live` to return to the fixture preview.

The live OMANOVA widget opens or focuses the Observatory on left-click.
Middle-click opens the compact panel for location and feed settings, and
the same panel opens if the launcher exits with an error. From a terminal,
`omarchy-shell io.github.shaggyrs6-netizen.omanova compact` also opens the compact panel.
The bar shows a status between passes. If poor weather leaves no recommended
pass, it can show the next ISS countdown with a **Poor visibility** label.
Stale predictions remain available as geometry without a viewing recommendation.

## Events preview

Run `./preview-events --live` and select **Events** to use the current station snapshot
and a Launch Library 2 schedule. Launch data is cached separately in the
workspace and checked on opening, at most hourly. No observer coordinates
are sent to the launch feed. Use `./preview-events --fixture` for offline
station predictions and sample launch statuses.

Local opportunities use predicted station geometry and weather; All station
passes also shows unsuitable or stale passes and explains why. Selecting a
station pass opens its track in Sky View. Rocket launches stay separate and
display local visibility as unconfirmed until trajectory data supports it.
The preview does not change the bar, its launcher, or the live worker.

Events is available in the Observatory opened by the live bar. The launch
schedule is checked when the window starts, with the same separate cache
and rate limit as the preview. Middle-click still opens the compact panel.

## Orbit preview

Run `./preview-orbit --live` for a separate map window using the saved
observer and cached CelesTrak station elements. It recomputes the track at
launch, offline. Choose ISS or Tiangong, pick a pass, then scrub from
geometric rise to set. Ground distance is an approximate surface arc to
the station footprint. Line-of-sight range is the distance to the station.
Viewing windows describe geometry and illumination. Weather remains in
Events and Conditions.

Use `./preview-orbit --fixture` for a public Nashville test point and fixed
clock. The preview state is private and stays in the ignored workspace
preview directory. Neither preview mode changes the bar or starts a worker.
The offline basemap uses [Natural Earth 1:110m land](https://www.naturalearthdata.com/downloads/110m-physical-vectors/110m-land/).

Orbit is also available in the Observatory opened from the bar. Opening
the tab recalculates tracks locally from the cached station elements.

## Notification preview

Run `./preview-notifications` to test opt-in desktop alerts against offline
ISS and Tiangong fixtures. Enable the preview checkbox, choose a scenario
and select **Simulate pass**. A favourable pass sends one desktop notification
labelled Preview. Repeat it to test deduplication, or select a poor, missing,
stale or ended scenario to test suppression. Closing the window ends the
trial. The live worker does not consume these settings or the preview ledger.

Live alerts are opt-in under **Conditions → Observing alerts**. Settings
selects event types, a 1–120 minute lead (default 15), weather threshold,
minimum elevation and optional quiet hours in system local time. Defaults
retain station-only alerts with favourable weather; broader alerts require
explicit selection. Unconfirmed visibility never triggers an alert. The
worker reassesses once per minute, suppresses stale or already-started
windows, and deduplicates overlapping windows for the same object/location.
Alert times describe the viewing-window start; suggested bearing/elevation
include their own look time. Local history is in `observing-alerts.json`.
Existing station alert history is respected during upgrades.

## Moon preview

Run `./preview-moon --live` for offline Moon phase, illumination, rise and
set, and darker-sky viewing windows at the saved observing point.
`./preview-moon --fixture` uses a fixed clock and public Nashville point.
Viewing windows require the Moon to be at least 5° up and the Sun at or
below −6°. They describe geometry without weather or terrain. The preview
calculates at launch. Both the standalone preview and the Observatory
show common North American full-Moon names, including the Harvest
Moon nearest the September equinox, the following Hunter’s Moon, and the
second full Moon in a local calendar month as a monthly Blue Moon. It measures
geocentric distance at exact full phase. The nearest tenth of the distance
range between the surrounding perigee and apogee is a supermoon, and the
farthest tenth is a micromoon. See [Royal Observatory Greenwich’s naming
calendar](https://www.rmg.co.uk/stories/space-astronomy/full-moon-calendar-2026)
and [the orbit-relative distance rule](https://www.timeanddate.com/astronomy/moon/super-full-moon.html).

Moon is available in the Observatory opened from the bar. Opening the tab
recalculates the phase diagram, illumination and viewing windows locally.

## Meteor shower preview

Run `./preview-meteors --live` from Wayland for the saved observing point, or
`./preview-meteors --fixture` for the fixed Nashville example. The separate
window calculates offline and does not require the foreground worker.

The bundled selection covers twenty peaks from November 2026 through December 2027,
using the [2026 IMO calendar](https://www.imo.net/files/meteor-shower/cal2026.pdf)
and [2027 IMO calendar](https://www.imo.net/files/data/calendar/cal2027.pdf).
It shows the published activity dates, active-now status and peaks separately
from local dark viewing windows within
roughly a day either side. Windows require a Sun altitude of −18° or lower
and a radiant altitude of 20° or higher. Radiant coordinates are fixed at
their peak values for this short span. The Moon rows show illumination at the
highest radiant and any stretches with the Moon below the horizon. Weather,
terrain and local light pollution are outside the calculation.

## Planets and conjunctions preview

Run `./preview-planets --live` to calculate from the saved observing point,
or `./preview-planets --fixture` for the frozen Nashville example. The
standalone preview uses the existing JPL ephemeris offline. It covers the
five naked-eye planets over the next 24 hours, plus planet–planet and
Moon–planet close approaches over 30 days.

Each pairing separates Earth-centred closest approach from a local viewing
window and suggested time. Pairing limits are 5° between planets and 8°
for Moon–planet pairs. Local windows require the Sun to be at least 6° below
the horizon and each target at least 10° up. The model uses sky geometry.
Clouds, obstructions and sky brightness can change what you see.

## Seeing and transparency

**Conditions → Show atmospheric details** shows the next 24 forecast hours when weather downloads are enabled and the forecast is current. The seeing indicator uses surface and upper-air winds as a rough proxy for turbulence. The transparency indicator uses cloud, humidity, surface visibility and precipitation. Neither changes the station-pass verdict.

## Sky Finder observing instruments

Open **Sky Atlas → Sky Finder → Observing instruments**. The catalogue includes
109 Messier targets and five landmarks, with local observing windows,
horizon checks and direct saving to My Night. [OpenNGC data credits](observatory/field/OPENNGC.md)

- **Skyglow estimate.** Supply the single-band World Atlas 2015 GeoTIFF and have
  the GDAL command-line utilities (`gdalinfo` and `gdallocationinfo`) on your PATH.
  Finder samples the atlas locally for the active, Home or destination site.
  The result is modelled artificial zenith luminance in mcd/m² from a historical
  atlas. The estimate is separate from today's Moon, clouds and direct glare.
  Your manual sky quality setting still controls suggestions.
  [Atlas data and terms](https://doi.org/10.5880/GFZ.1.4.2016.001)
- **Plate solving.** Install Astrometry.net (`solve-field` and `wcsinfo`) and its
  indexes for your field of view. Choose a local FITS, PNG or JPEG image up
  to 100 MiB. The tool reports field centre, pixel scale and orientation. Your
  original image stays in place. Processing and temporary output are local.
  [Astrometry.net setup](https://astrometry.net/doc/readme.html)
- **Telescope.** Run an INDI server at `127.0.0.1:7624` and have
  `indi_getprop` and `indi_setprop` available. Align and connect the mount
  in your INDI controller and confirm the correct active observing site.
  Enter the exact device name, choose a deep-sky target, then confirm each
  Go To. The tool checks astronomical darkness, 20° minimum elevation and
  your saved horizon. Stay with the telescope and use the controller's
  mount limits and emergency stop. Verify movement and stop requests on
  the mount. [INDI setup](https://docs.indilib.org/getting-started/)

## Phone astrophotography guide

Open **Tonight → Phone photography guide** to browse subjects, or choose **How
to photograph this** on an observing opportunity, Sky Finder target, selected
Star Chart object or offline observing card. Choose iPhone, Google Pixel,
Samsung Galaxy or another Android phone. The guide gives a lens and mode,
starting settings, equipment and what to expect. Camera controls vary by model.
Existing observing times and directions appear where the source supports them.
The guide opens locally and can be used without camera access or a network.

New **Offline Cards** HTML exports include the target’s phone instructions.
Previously exported HTML files keep their original content. The Sun and solar
eclipses show safety guidance instead of ordinary night-sky camera settings.

## Tonight summary and local image export

The top of Tonight shows a currently eligible observing pick and its forecast
confidence, or a dark, low-cloud hour when no target matches. Missing or stale
data keep the summary uncertain. The main actions work from the keyboard.
**Share as image** previews and saves a local PNG. The card includes the
observing window and any relevant target guidance, and leaves out the saved
location name and coordinates.

Dew risk uses forecast air temperature minus dew point at two metres, through
the existing Open-Meteo weather opt-in. A gap of 2°C or less is flagged as high,
and a gap up to 4°C as possible. Optics can cool faster than the air. Missing
fields in older forecasts remain unknown. Conditions and Tonight display the
estimate independently of the viewing forecast.

In **Settings → Observing preferences**, enable **Only alert for clear, dark
viewing windows** and save the preferences to restrict opted-in observing
alerts. This mode requires fresh favourable weather and the Sun at least 18°
below the horizon at the window start and suggested look time. The existing
event type, lead time, altitude, quiet hours and deduplication rules also apply.

**Open in Stellarium** sends the selected Messier identifier to `127.0.0.1:8090`
when Stellarium is running with its Remote Control plugin enabled. The handoff
sends the object identifier and centring command. Your location and clock
settings are never included. [Stellarium Remote Control](https://stellarium.org/doc/head/remoteControlApi.html)

**Astronomy → Planets → Jupiter’s moons** lists approximate Galilean moon and shadow
transits over three days using the pinned PyMeeus library and the existing
local JPL ephemeris. The local filter uses twilight or darker (Sun below −12°),
Jupiter at least 20° up and your saved horizon. Shadow times are approximate
disk-centre projection crossings and do not give precision contact times.
[PyMeeus reference](https://pymeeus.readthedocs.io/en/latest/bodies/JupiterMoons.html)

## Comet preview

Run `./preview-comets --live` for the saved observing point or
`./preview-comets --fixture` for the frozen Nashville example. This
standalone preview contains four selected targets. Its
[JPL Horizons](https://ssd.jpl.nasa.gov/horizons/) geocentric position snapshot
covers 12 December 2026 at 00:00 UTC through 26 January 2027 at 00:00 UTC.
Positions and qualified dated brightness reports were refreshed on 12 December 2026.
Fixture mode retains its separately frozen November catalogue.
It uses two-hour observer tables (quantities 1 and 2) and interpolates
coordinates locally. Observing windows require astronomical darkness and
at least 20° elevation. Finder coordinates are J2000.

Equipment tiers use dated visual or CCD reports from the
[Comet Observation Database](https://cobs.si/recent/) as rough dark-sky
guidance. Clouds, skyglow and the diffuse coma affect actual visibility.
The Comets page and Settings → Updates & runtime warn beginning 14 days before the bundled catalogue expires. The preview sends no observing coordinates
and does not refresh automatically.

## Eclipse preview

Run `./preview-eclipses --live` for the saved observing point or
`./preview-eclipses --fixture` for Nashville. The separate preview searches
the local JPL ephemeris through 2029. Solar windows use local apparent
Sun/Moon disc overlap. Lunar windows use Earth's shadow contacts and the
local lunar horizon. Times assume an unobstructed horizon and are approximate.

The solar cards link to [NASA's eclipse safety guide](https://science.nasa.gov/eclipses/safety/).
The preview runs offline and does not require the foreground worker.

## Settings and compact panel preview

Run `./preview-settings` in Wayland. It opens the Observatory on Settings
using sample Nashville and Sydney profiles. Try saved or temporary locations,
the orbital-download switch, weather opt-in and a one-off refresh. Select
**Show compact panel preview** to try the same controls in the restyled panel.

The two windows share isolated fixture state under `.preview/settings`.
Download choices can be exercised there without making network requests.
The installed bar and its compact fallback remain separate.

## Twilight launch plume preview

Run `./preview-plumes --live` to check the next ten Launch Library 2 entries.
The window has a separate simulated example. Run `--fixture` for an entirely
offline demonstration. The launch feed receives no observer coordinates.

The preview requires a fresh schedule, a go-for-launch status and a minute-
or second-level planned liftoff. For a real viewing window, a reviewed
`observatory/plumes/verified-tracks.json` entry must match the launch UUID and
exact schedule timestamp. Each entry has `net` (normalised UTC timestamp),
`source` (HTTPS link to the mission-specific trajectory evidence) and
`points` (ordered arrays of elapsed seconds, WGS84 latitude and longitude in
degrees, and altitude in kilometres). Include only points where exhaust is
being produced. A pad location, generic flight profile or exclusion polygon
does not establish a timed plume track.

Samples must be sunlit, at least 5° above the observer's horizon and
against a sky with the Sun at or below −6°. Runs need two consecutive
qualifying samples no more than 20 seconds apart. The output describes the
sampled geometry at the planned liftoff, with no prediction of plume
brightness or persistence. Missing, stale or mismatched evidence leaves
visibility unconfirmed. No real trajectories are bundled.

## Bright satellite watchlist preview

Run `./preview-satellites --live` for the saved observing point or
`--fixture` for the frozen Nashville example. Settings starts with seven
objects and lets you save up to twenty named NORAD IDs. The current orbit
validator supports low-Earth orbits; higher or highly eccentric orbits are
reported unavailable. Known bright objects use CelesTrak's visual catalogue;
custom objects use bounded per-ID queries and keep brightness unconfirmed. It honours
the existing orbital-download setting and sends no observing coordinates.

Filter by satellite or see all upcoming windows. A window needs sunlight
on the satellite, a local Sun altitude at or below −6°, and a satellite
elevation of at least 10°. Forecasts span up to three days and exclude
windows ending more than 72 hours from the orbital epoch. The list gives
geometry, with no model for apparent magnitude, local obstructions or weather.

## Starlink trains preview

Run `./preview-trains --live` for the saved observing point or `--fixture`
for the simulated Nashville example. The separate preview honours orbital
download consent. Recent successful Starlink launches come from Launch
Library 2, with tentative launches read from the existing cached schedule.
OMANOVA matches Launch Library's international launch designator against
CelesTrak's shared Last 30 Days catalogue, cached for at least two hours.
Missing launch IDs or members leave visibility unconfirmed without a separate
request for a potentially missing deployment file. HTTP errors still pause
CelesTrak downloads until manual review in Settings → Downloads. Deployment-stack
or single-satellite placeholders alone cannot establish a train.

The experimental screen checks launches up to 14 days old and the next 24
hours of viewing geometry. It uses orbital epochs within 36 hours of each
sample. A candidate needs at least three simultaneously sunlit members at
least 15° up in a six-degree radius around one member, with the local Sun
at or below −6°. It requires consecutive ten-second samples. This screens
for compact geometry and does not estimate apparent magnitude or guarantee
that the group appears as a line. Missing data leaves visibility unconfirmed.
Calculations are local and the sources receive no observing coordinates.

## Aurora preview

Run `./preview-aurora --live` for the saved observing point or `--fixture`
for the simulated storm. The separate window uses NOAA SWPC's public
OVATION grid and planetary Kp forecast. The source receives no observing
coordinates. **Refresh forecast** checks the feeds on demand.

The local screen tests model cells at an assumed 110 km emission altitude,
requiring multiple cells at least 3° above an unobstructed horizon and a
local Sun at or below −12°. Its suggested direction is a model sightline,
with no local probability or cloud prediction. Old or missing model runs
are marked uncertain. The next three dark periods show the strongest
overlapping global Kp block, as context for when to recheck OVATION.

## Dark-sky sites preview

Run `./preview-dark-sites` in Wayland. It opens a standalone list of five
observing destinations near Mount Juliet, sorted by estimated road distance.
The drop-in filter hides sites that require a programme or booking. Links
open the public destination pin, access information and darkness evidence.

The bundled catalogue was checked on 9 November 2026. Road mileage and
driving times come from OSRM/OpenStreetMap, using the public town centre as
origin and no live traffic. Ratings distinguish site measurements, park-wide
classifications and sites without a verified numerical rating. The preview
reads its catalogue offline and does not use the saved observing address.

## Observing log preview

Run `./preview-observing-log` in Wayland. Enter what you saw, where you
were, the local date and time, and optional notes. The form starts with
the current desktop time. Saved entries are sorted by observation time
and preserve the UTC offset that applied when entered.

The preview keeps entries in a private, persistent file under
`.preview/observing-log/data/`. It makes no network requests and does not
read the live observing location or write to the live Observatory.

## Trip Planner & My Horizon

The live Observatory includes a **Trip Planner** tab with destination/date
selection, **My horizon**, and Home/destination comparison. Trip settings
are stored privately under `$XDG_DATA_HOME/omanova-trips/` (normally
`~/.local/share/omanova-trips/`), separately from saved observing locations
and the observing log. Editing Home here changes the trip copy only.
Horizon masks currently affect trip comparisons, not worker alerts.
Forecast consent resets when the Observatory reopens.

The standalone preview remains available for isolated testing:


Run `./preview-trip-planner` for a separate window, or add `--fixture` for
public sample locations. Choose a destination and 1–14 observing nights,
check both IANA time zones, then **Save & compare**. Each observing night
runs from local noon to the following local noon at each place. Viewing
times show both zones, dates and UTC offsets, including daylight saving.

Home starts as a read-only copy of your saved location; its initial time
zone comes from this computer and should be checked. Destination lookup
is explicit and online; manual coordinates and time-zone entry also work.
Forecast downloads start off and require a separate opt-in. Forecasts use
rounded coordinates and cover only available near-term dates.

In **My horizon**, add named trees/buildings by true compass bearing and
height in degrees. North-crossing sectors and overlapping obstructions
are supported. Each place keeps its own mask. These manually estimated
masks trim target windows; they do not change astronomical darkness or
remove the Moon's contribution to sky brightness.

The comparison calculates Moon and five bright-planet windows, darkness
and Moon-free darkness. Fresh cached station elements can supply pass
windows within their validity range; this preview does not download new
elements. Meteor entries show activity dates, not a radiant prediction.
Cached launches remain context with local visibility unconfirmed. Missing
or stale data must not be interpreted as a visibility promise.

Trip settings, horizons and results stay locally in `.preview/trip-user/`
(fixture mode uses `.preview/trip-fixture/`). **Save & compare** persists
edits; forecast consent resets when reopening. The preview does not alter
live locations, the observing log, bar integration, worker or autostart.

## Terrain horizon estimates

Terrain and observing height are available under **Trip Planner → My horizon**
in the Observatory. Downloads remain explicit and manual obstructions are preserved.

For isolated testing, run `./preview-terrain` (or `--fixture` for public sample locations). It opens
an isolated window and copies the existing trip settings read-only on first
use, including manual tree/building sectors. Live locations, the observing
log, bar, worker and autostart are not changed. State stays in the ignored
`.preview/terrain-user/` directory; fixture state is separate.

Under **My horizon**, choose Home or destination, enter observing height
above ground in metres and press **Apply height**. The default is 1.7 m;
include any balcony/platform height. Existing manual obstruction angles are
kept and should be checked from the new height. Enable the one-time terrain
download and press **Estimate terrain**. If the tiles/profile are cached,
estimation works offline without download consent. An amber skyline shows
the estimate; manual sectors remain cyan. **Use estimated terrain in
comparison** controls the extra layer, and **Save & compare nights** stores
the choice. The larger of the manual and terrain angles blocks each bearing.

The provider receives coarse 1° tile identifiers, not names or exact
coordinates. Calculation is local, with at most 16 bounded tile downloads
and a 180-second overall attempt limit. Downloads and forecasts are separate
opt-ins; neither is scheduled by this preview. Cache/profile keys include
location and observing height. Changing height invalidates the selected
estimate without deleting manual sectors or the old cached estimate.

This first version samples from 100 m to 50 km every 100 m at 0.5° bearing
steps, using nominal 1 arc-second Skadi grids. It accounts for spherical
Earth curvature, with no atmospheric-refraction correction. Narrow ridges,
nearby ground features and mountains beyond 50 km can be missed. Data age
and source accuracy vary; sample spacing is not an accuracy guarantee.
Coverage is bounded to 70°S–70°N. Missing/invalid tiles never become a flat
skyline: the operation reports unavailable and keeps manual obstructions.
Enabled terrain with a missing profile blocks comparison until recalculated
or disabled. Trees, roofs and actual visibility still need local judgement.

Data source/attribution: [Terrain Tiles](https://registry.opendata.aws/terrain-tiles/),
[provider notices](assets/terrain-attribution.txt) and [data sources](DATA-SOURCES.md).

## Desktop theme support and isolated preview

OMANOVA includes **Settings → Appearance → Follow desktop theme** to the
Observatory and compact panel. It starts with the original Observatory
colours unless explicitly enabled. Theme colours are read from Omarchy's
current `colors.toml`; watched file changes and a two-second reread handle
symlink replacement during theme switches. Unavailable/incomplete colours
fall back to the original palette. No shell configuration or desktop theme
is changed. Text, controls and status roles are contrast-adjusted; labels
remain alongside observing verdicts. Moon surface illustrations keep their
scientific shading, and terrain also uses a dashed line to distinguish it
from manual obstructions.

Run `./preview-theme` in this checkout. It uses isolated public fixture data
under `.preview/settings/`, and appearance is saved only there. Choose
**Follow desktop theme**, then try **Your desktop theme**, **Sample light**
and **Sample dark**. Sample buttons only appear in this isolated trial and
do not change the desktop. Use **Show compact panel preview** to check the
fallback too. Toggle off to return to Observatory colours. Appearance mode
is stored separately from observing settings in `appearance.json`; there is
no worker restart or network request for this choice.

The same theme support is included in the installed Observatory and compact
panel. Sample theme controls are confined to the standalone preview. The
original 0.1.2 release remains immutable; marketplace publication is separate.

Validation: `node tests/theme-colors.test.cjs` checks the actual colour parser
and contrast maths; `.venv/bin/python -m unittest discover -s tests` covers
appearance persistence without changing observing files and the existing
regressions. Native fixture checks cover theme-file/symlink changes,
fallback, mode persistence, both panels and screen loading.

## Launch Following

The Observatory's **Launch Following** tab stores real favourites separately
under `$XDG_DATA_HOME/omanova-launch-follow/` (normally
`~/.local/share/omanova-launch-follow/`). New/migrated installations start
with downloads and schedule alerts off. Explicit live choices persist across
Observatory sessions; a new session establishes fresh baselines rather than
sending missed alerts. These controls are separate from local-viewing alerts.

Monitoring remains active while the Observatory is open, including when
other tabs are selected, and stops on close. This feature does not add a
worker service or change login autostart. The standalone preview below remains
isolated, with its own sample/live favourites and session-reset opt-ins.

## Launch-following preview (local development)

Run `./preview-launch-follow` to open a separate window. It inherits this
branch's accepted theme support; it does not change the live Observatory,
worker, location, viewing alerts or autostart. Standalone previews keep sample
data and preferences separate from the integrated Observatory.

**Try the sample:** favourite the Falcon 9 demonstration, opt into desktop
alerts, then press **Delay 40 minutes**, **Hold** or **Explicit scrub**.
Repeating an unchanged scenario does not send another alert. **Change history**
shows what changed and whether delivery succeeded. Other scenarios demonstrate
cancellation, date-only timing, a missing feed entry and a provider outage.
The sample webcast button opens the YouTube homepage as a labelled example;
it is not a real mission broadcast. No synthetic desktop notification is sent
until alerts are explicitly enabled and an eligible sample change is requested.

Select **Live schedule · opt-in** to try actual missions, then enable launch
downloads and **Check schedule**. Favourite up to five launches; provider-supplied
HTTPS webcast links open only when clicked. A missing webcast is stated rather
than invented. This is launch-schedule following, not a claim that the launch
can be seen locally. Global schedule following needs no observing coordinates.

Downloads and master alerts start off on every launch of the preview. Favourites
and history persist separately for sample and live modes under the ignored,
private `.preview/launch-follow/` directory. The first fresh live observation
after restarting/re-enabling alerts establishes a baseline; it does not replay
missed alerts. Unfavouriting cancels pending alerts for that mission. Turning
alerts off clears pending deliveries and continues recording changes while
download monitoring remains enabled.

Upcoming LL2 data is cached for 15 minutes; favourites outside that feed are
checked individually at most hourly. This preview makes at most nine requests
per rolling hour, including errors; other applications share the provider's
quota. The window checks cached/eligible data once per minute while monitoring
is enabled, and stops when closed. Network failures preserve cached favourites;
HTTP 429 adds a one-hour cooldown. This is not a real-time launch-control feed.

A later precise NET is a **delay**. Other time/precision changes are labelled
**schedule changed**. A **hold** remains distinct from a scrub. Scrub/cancellation
alerts require explicit source status wording; a time shift, missing feed entry,
expired monitoring gap or provider failure never establishes a scrub. If LL2
only reports a hold or revised time, that is all the app can report. Completed
or in-flight mission updates do not become schedule alerts. Failed desktop
notifications are retried at most three times, and old pending updates expire.

Private requests travel to the local backend on bounded stdin. Provider data
and webcast URLs are validated. Live/simulated alerts are labelled Preview, and
simulated alerts are additionally marked simulated. The existing local worker
and its alert history are separate. This window creates no service, autostart,
schedule or background monitor outside its own lifetime.

Validation: tests cover consent, favourites, baseline/persistence, delay/status
classification, stale/out-of-order observations, deduplication, delivery retry,
source disappearance/outage, terminal missions, request caching/budgets,
corrupt-state preservation and notification/URL safety. Native fixture tests
exercise the actual QML/backend roundtrip without sending a desktop popup.

### My Equipment and Sky and isolated preview

Run `./preview-equipment`. This trial is based on the locally accepted desktop
theme and launch-following work. It does not install anything, change the
live bar/worker or enable autostart.

Choose any combination of **Naked eye, Binoculars, Telescope and Camera**.
Describe the sky manually as **Not sure, Bright/urban, Moderate/suburban or
Dark/rural**. This is a preference, not a measured Bortle/SQM rating. Turning
**Filter suggestions** off shows the complete imported list; **Include uncertain
matches** and **Inspect filtered-out entries** let you see what the rules could
not establish. Each card explains its equipment match and any blockers. Counts
cover all imported rows; at most 200 cards are displayed.

The initial 14 public examples use a fixed, clearly labelled sample clock.
Try telescope-only versus naked eye for the meteor shower, camera-only for the
photography exercise, and dark versus bright skies for the faint comet. The
solar example remains safety-restricted for every generic equipment choice.
Poor-weather, stale and unconfirmed examples remain inspectable without
becoming eligible. The fictional examples are not current predictions.

**Live suggestions · read-only** reads the existing local `planner.json` every
30 seconds. It makes no network requests and does not modify source forecasts,
predictions, alerts, locations, logs or recommendations. Missing/expired source,
forecast or look-direction data remain uncertain. Equipment matching can only
remove eligibility inherited from the planner; it cannot promote an event the
planner did not recommend. The optional live mode is for checking your existing
suggestions with these filters; it is not a new astronomy calculator.

Profiles, source choice and sample state persist only in the private ignored
`.preview/equipment/` directory. The profile contains gear, sky description and
filter switches, with no coordinates or place name. Only the appearance mode is
copied for visual consistency. Requests use bounded stdin rather than private
process arguments. Closing the preview stops its periodic reads.

These are conservative overview rules. Optional aperture, field of view,
binocular power and camera context are recorded; field of view can inform
Sky Finder framing. Quantitative sensitivity/exposure and camera sensors
are not modelled.
Comet tiers use existing dated planner guidance; unknown aperture/brightness
stays uncertain, and camera capability is not inferred. Wide-field meteor
watching does not match telescope/binocular-only profiles. Solar observing
requires appropriate dedicated protection; general kit selection cannot
establish safe equipment. See [NASA skywatching guidance](https://science.nasa.gov/skywatching/faq/)
and [NASA solar eclipse safety](https://science.nasa.gov/eclipses/safety/).


#### Integrated Equipment and Sky

The Observatory now includes **My Equipment and Sky** alongside Launch Following.
The installed view uses actual local planner suggestions only and saves its
profile in `~/.local/share/omanova-equipment/profile.json` (or XDG_DATA_HOME).
Equipment and sky selections filter this view, Overview suggestions and new
calendar/card selections. They do not change global planner rankings, the
bar or viewing-alert eligibility. The same EquipmentPage
and backend power the standalone trial. Live state cannot select sample data.
Choices persist between tabs and Observatory sessions. Unknown or stale data
retain the preview's cautious treatment. Refresh reads stop when this tab is
unloaded; opening it refreshes immediately. A failed profile read leaves the
rest of the Observatory available without silently replacing that profile.

The integrated view uses your saved profile; the standalone preview retains
its own profile and examples.

### Calendar export and isolated preview

Run `./preview-calendar`. Choose events and save a local `.ics` file, then
import it yourself using your calendar's import command. This does not connect
a calendar account, send invitations, publish a feed or change the live app.
This standalone preview has its own private export directory and samples.

**Try it:** use the labelled public examples, choose a date range/event type,
select individual entries or **Select shown**, and press **Export selected**.
Open **Show filters, uncertain entries & reminders** for additional controls.
The export receipt shows the exact file path; **Open export folder** opens the
folder without importing anything. Use a separate test calendar for samples.
Sample event titles and filenames explicitly say SIMULATED. The examples use
a fixed demonstration clock and are not current predictions.

Switch to **Live events · read-only** for the existing local planner catalogue.
No new astronomy/weather downloads occur. Refresh reads that file again; export
also rechecks it and rejects stale, ended or missing events. Up to 500 catalogue
entries are listed and 50 can be exported per file. Date/type filters control
the display; previously selected hidden entries remain selected and are counted
explicitly. **Select shown** replaces the selection with the current visible,
selectable entries, capped at 50. Clear selection removes every selection.

Uncertain visibility, poor/mixed/unknown forecasts, solar safety review, missing
look geometry and non-recommended planner rows require **Allow uncertain / poor /
safety-review entries**. Their labels, source guidance and safety notes travel
with the event; export is not an observing recommendation. Stale/past events,
planner source failures and global launches lacking local-window/precision data
remain unavailable even with that checkbox enabled. Equipment preferences apply to new real-event selections; the standalone
sample exercises retain their clearly labelled fixture rules.

All calendar entries are tentative, private-classified and transparent to
free/busy. Private classification is a calendar hint, not encryption or an
access-control guarantee. Location names, addresses and coordinates are omitted.
Files and receipts remain under ignored private `.preview/calendar/`; export
files use mode 0600 and unique exclusive-create filenames. Importing a file to
a cloud calendar is a separate action you choose outside this preview.

UTC event times preserve the instant across desktop/calendar time zones and DST.
The preview displays desktop local and UTC times; the importing calendar uses
its own display zone. Reminders default off; optional 5/15/30/60-minute DISPLAY
alarms take effect only after import, subject to your calendar's behaviour.
A reminder whose trigger has already passed is omitted and explained.
No actual desktop notification is sent by this trial.

This is a **one-off snapshot**, not a calendar subscription or synchronisation.
Changes to weather, pass geometry or schedules do not update/cancel imported
entries. Recheck OMANOVA before observing. UIDs remain stable for the same
source location/event identity, with separate sample/live namespaces; importer
behaviour varies and repeated imports or changed event IDs may create duplicates.
The integrated tab also supports Trip Home/destination from a saved matching
comparison. Online calendar connections are not included.

The writer follows [RFC 5545](https://www.rfc-editor.org/rfc/rfc5545.html), with
CRLF, escaped text, UTF-8-safe 75-octet folding, UTC DTSTART/DTEND, DTSTAMP and
opaque UIDs. Tests cover timing, DST, safety/uncertainty, stale revalidation,
consent, injection prevention, file permissions, privacy and selection limits.

#### Integrated Calendar Export

The Observatory now has a **Calendar Export** tab. It uses the same page and
export writer as the standalone preview, with active-location planner or saved
Trip Home/destination comparison data. Files
and receipts are kept under `~/.local/share/omanova-calendar/` (or XDG_DATA_HOME),
with exports in its `exports/` folder. No simulated exports or preview receipts
are migrated into that folder.

Reminders start off whenever the tab opens; selecting a reminder affects the
current export session only. Earlier receipts never enable future reminders.
The live directory rejects sample data. Closing or leaving the tab discards
selection/reminder choices; exported files remain local. Export remains an
explicit click followed by manual calendar import, with no account connection,
invitations, subscriptions or automatic updates. Marketplace publication
remains separate.

### Offline observing cards and isolated preview

Run `./preview-offline`. Choose the night and guide time zone, build the viewing
list, select cards and **Save night guide**. Start with public examples; the
optional **Live list · read-only** reads the existing active-location planner.
It downloads nothing, does not change the live Observatory/worker and does not
connect or upload to a service. Preview samples stay separate from your
integrated saved-guide library.

A night means **local noon to the following noon**, including early evening and
next morning. The IANA time zone (for example America/Chicago) is explicit and
DST-aware. Changing date/zone filters existing windows; it does not calculate a
new location, recompute future ephemerides or fill gaps in the catalogue. Empty
nights say so. Source windows are clipped to the chosen night; a source look
point outside that segment is marked unavailable rather than extrapolated.

Each card records local/UTC times, the time to which its compass direction,
azimuth and altitude apply, conservative equipment guidance and limitations,
source references, visibility uncertainty, weather as captured, and safety
notes. Equipment uses the existing rules; aperture, tracking, exposure, brightness
and field-of-view assumptions are not invented. Solar cards retain safety review
and never claim ordinary optics are safe. New real-event selections use the
equipment profile. The integrated tab can use Trip Home/destination windows
already clipped by saved manual/enabled terrain horizons; it does not export
raw horizon profiles or change existing archived guides.

Saved guides are immutable snapshots in ignored private
`.preview/offline/guides/<unique-id>/`: `deck.json` and a self-contained
`guide.html`. Use **Saved guides** to reopen a guide in the native preview,
**Open offline HTML / print** to open the portable file, or **Open saved folder**
to find both files. No live source is read when reopening, including periodic
age checks. The HTML has inline styles/script and no external resources/fonts,
images, fetches or clickable source links. It can be read in a local browser
without OMANOVA or internet, and includes print styling.

Timing and weather age independently. A conservative **two-hour snapshot
recheck deadline**, shortened by any earlier source expiry, is an app policy,
not an astronomical accuracy guarantee. Weather freshness becomes unknown or
stale after its independent six-hour age limit. Ended, stale-at-capture,
incomplete, future-clock and unknown-data states remain explicit; there is no
GO or confirmed sighting claim. Stale/incomplete source records need explicit
**Allow stale / incomplete records · inspect only** consent before saving.
Global launch schedules without local observing windows are not selectable.
Printed copies cannot update: each includes saved/source/forecast times and
recheck deadlines. Browser age checks rely on its clock and JavaScript; a
noscript warning explains the fallback. Recheck before observing even within
the stated age limits.

Public examples use a fixed, labelled sample clock and retain SIMULATED labels
in the native view and HTML. Real saved data omit observer names, addresses,
coordinates and raw location IDs. Files are mode 0600 in private guide folders;
no live state, settings, logs or personal horizon data are copied. Up to 300
matching catalogue rows are shown, 50 cards can be saved per guide, and the
library lists the newest 50 guides; older files remain intact. New saves use
exclusive unique folders and never overwrite an existing guide. There are no
calendar alarms, desktop notifications, automatic updates, subscriptions or
service/autostart changes.

Validation covers DST, date segmentation, look-time validity, equipment/solar
safety, timing/weather age, source expiry, save consent, snapshot immutability,
no live/network access on reopen, privacy, HTML escaping/CSP, private files and
corrupt-file preservation. The standalone JS tests exercise the actual saved
HTML's aging script with advancing clocks. The full Python suite and native
QML save/reopen roundtrip are recorded in the ignored preview evidence folder.

#### Integrated Offline Cards

The Observatory now includes **Offline Cards**. It uses the shared native page
and existing immutable snapshot/HTML writer. Live guides and their library are
stored under `~/.local/share/omanova-offline/guides/` (or XDG_DATA_HOME), separate
from the standalone trial. Real active-location planner or matching saved Trip
comparison data are accepted; samples remain in the standalone preview.

Saved guides remain available when the current planner is missing or malformed.
Reopening a saved guide still reads only saved files and the device clock;
timing/weather age warnings and safety notes are unchanged. No guide is saved,
refreshed or overwritten automatically. Selection and inspect-stale consent
reset on tab load. Closing/leaving the tab ends its saved-age checks, and
existing guides remain local. No worker, autostart, bar or compact-panel change
is needed. Publication and marketplace submission changes remain separate.


## Observing tools, destinations and saved horizons

This is the agreed stopping point for the app/widget feature pass. Desktop-shell
work remains deferred. See **0.1.3** in CHANGELOG.md for the combined change
list. The original 0.1.2 tag/assets and existing marketplace listing remain
unchanged.

Use **normal / dim / red display** above the Observatory tabs or in Settings.
Contrast stays readable, labels carry status meaning and normal restores your
chosen desktop/Observatory theme. Compact fallback uses the same appearance
file. Screen brightness, other apps and the desktop theme are not changed.
New portable HTML guides also include their own display controls; old immutable
guides are not rewritten.

**Destination Sites** compares the active location, Trip Home or Trip destination
with a curated list of 12 examples in the USA, UK, New Zealand and Australia.
The initial 500 km view can expand to all examples. Distance is great-circle,
not driving distance/time. Point coordinates are approximate references; official
pages and local signs determine actual access. Evidence dates and older-than-90-
day warnings remain visible. The original regional Dark-Sky Sites page remains.
No coordinates are sent for distance calculation, and no routing API is used.

**Sky Finder** includes Orion/Alnilam, Lyra/Vega, Ursa Minor/Polaris, Ursa Major/
Dubhe and Carina/Canopus as constellation anchors, plus 109 Messier targets.
Search by name, Messier number or constellation, then add any result to My Night.
Finding hints suggest a starting point and equipment without predicting brightness. The finder calculates windows at least 20°
up and above the saved horizon,
using twilight for bright anchors and astronomical darkness for deep-sky targets.
The compass depicts one target at its own suggested time, not a simultaneous
whole-sky chart. No full constellation outlines, tracking/alignment solution,
weather download or actual sighting guarantee is claimed. Ended windows, aged
results, unknown brightness and Moon context are explicit. Geometry uses the
existing checksum-bound NASA kernel and rounded J2000/ICRS catalogue positions.
Catalogue references: NASA Astrophotography Guide (Messier list) and CDS Sesame/
SIMBAD (named-star and M31 coordinates); only a small numerical subset is bundled.

Darkness estimates report Sun-below-minus-18-degree hours and Moon-free hours.
They are not an address-derived Bortle/SQM measurement or cloud assessment.
Equipment sky description remains manual. Optional equipment details accept
aperture 20–600 mm, field of view 0.01–180 degrees, binocular power 2–30x and
unknown/wide-field/tracked camera context. Field size can be compared with a
finder target's extent; aperture/power do not invent a sensitivity threshold.

Equipment/sky filters now apply to Overview suggestions and new calendar/card
selections. Excluded entries remain inspectable; turn Filter suggestions off
in Equipment and Sky if you explicitly want an unfiltered selection. This does
not override stale/poor/safety gates, change worker alerts or remove the bar's
next-pass fallback. Existing saved cards retain their captured equipment advice.

For trip exports, **Save & compare nights** in Trip Planner first, then choose
**Trip Home** or **Trip destination** in Calendar Export or Offline Cards. These
sources contain the compared Moon/planet windows and station passes supported
by cached elements, clipped by saved manual and enabled terrain horizons.
Legacy/mismatched comparisons must be recomputed; changed place/date/height/
horizon/terrain inputs cannot silently reuse old geometry. There are no implicit
weather/terrain/orbital downloads. Calendar rows show the destination-zone label
as well as UTC; importing calendars use their own display zone. Offline cards
adopt the trip column's zone/night and preserve the original context. Trip
station forecast coverage remains unknown where not supplied; no GO is inferred.

The existing guided installer, hidden worker and optional autostart are retained.
No new background process or autostart setting is introduced by field tools.
The current archive uses its matching version tag for the widget. Existing
v0.1.2 assets/tag are retained. Marketplace approval of an older snapshot does
not cover these additions; any marketplace update needs a separate request.


## Final sky tools (0.1.4)

Under **Sky Atlas**, open **Star Chart** or **Polar Alignment**. Under
**Orbit**, open **Live Orbit** or **Transits**.
Choose Active location, Trip Home or Trip destination; use Trip Planner to
set destinations and manual/terrain horizons. Nothing changes your active
location merely by inspecting a destination. No new downloads or alerts.

Star Chart / Polar Alignment accept an ISO date/time with timezone (the input
hint uses UTC `Z`). Blank means now. The result shows the selected place's
zone and UTC; a chart is frozen at that time until refreshed. Star charts use
an equidistant projection looking up, north top/east left. They show geometric
above-horizon objects, saved obstructions, a small selection of original
constellation guide lines and catalogue proper motion. Tap a star/planet for
true bearing/elevation. Daylight warnings are explicit; this is an orientation
map, not telescope pointing, a weather assessment or a visibility promise.
The adapted HYG v4.0 numerical subset is CC BY-SA 4.0, credited separately
from MIT application code in [HYG attribution](observatory/final_sky/HYG-LICENSE.md).

Polar Alignment shows true north/south, pole altitude equal to absolute
latitude, the date-corrected pole-reference offset and an upright local sky
diagram. Polaris is not exactly at the north pole; southern Sigma Octantis
(Polaris Australis) is faint. Near-equatorial and optical rotation/inversion
limits are explicit. This is for EQ tracking axes, not ordinary alt-az use.
Use your mount manual for its reticle/alignment procedure; no mount driver,
plate solving or hardware movement is provided.

Live Orbit recomputes cached SGP4 positions every ten seconds while that view
is open, including the surrounding orbit, bearing/elevation/slant range and
sunlight/sky-brightness flags. Elements older than 48 h or more than 6 h in
the future have their marker withheld; failed or old calculations are flagged.
These are calculated positions, not telemetry. The ordinary Orbit view keeps
its pass selection and scrubber. Saved obstructions/weather remain separate
from Live Orbit's geometric horizon flag.

Station Transits runs only when **Search next 24 hours locally** is pressed.
It uses cached ISS/Tiangong elements no older than 24 h (at each candidate),
rejects elements over 1 h in the future, and searches from now to the smaller
of 24 h or the element-age cutoff. Each station's coverage is explicit.
It searches exact-site above-horizon intervals, refines angular minima and
reports close approaches within 2 degrees separately from model disc crossings.
Crossings show point-station model ingress/egress/duration. Sun/Moon directions
are apparent and topocentric; station light time is included. Saved horizons
and a 5-degree elevation threshold apply. Output is numerically refined to
2 ms but **does not have calibrated real-world timing or location accuracy**.
Public GP elements can be wrong by kilometres. All crossings remain unconfirmed;
there is no reliable ground corridor, observed-transit validation, silhouette
model or solar-safe equipment inference. Recheck independent current transit
predictions before travelling or observing; no result is not proof of absence
elsewhere. Calculations older than five minutes are marked inspect-only.

**Solar safety:** never look through unfiltered binoculars, a telescope or
a camera at the Sun. Use appropriate purpose-made filters secured over the
front of every optical instrument and follow manufacturer guidance. Eclipse
glasses alone are unsafe through optics.

Guided setup records the exact installed source commit before starting the
worker. Release archives include `SOURCE-COMMIT.txt`; Settings compares
installed/running versions and revisions. Upgrade with `./install`, then
reload the shell/reopen the window as described above. New installs retain
default-off optional autostart; upgrades preserve the existing choice.

## In-app updates and live satellite layer (0.1.5)

Version 0.1.5 adds **Settings → OMANOVA updates** and a **Live satellites**
layer inside Star Chart. Existing 0.1.4 assets are retained. Marketplace remains
on hold. [Feature screenshot gallery](docs/SCREENSHOTS-0.1.5.md).

**Updates:** checks are manual, use the official repository's latest stable
GitHub release and are cached for five minutes. No startup/background update
checks, prereleases or moving-branch installs. Review release notes, save any
open forms, then explicitly choose **Download & install**. An unsaved observing
log draft blocks install/recovery. The same or older public version cannot
replace local development changes.

The updater checks the asset SHA-256, archive version/source identity and every
non-hidden source file against the official release tag; it prepares pinned
Python dependencies and the checksum-bound kernel in a separate runtime. The
managed source/widget baseline refuses later local edits. The old runtime and
widget are retained, user data stays in place, the existing bar identity and
login-startup preference are preserved, and only an already-active managed
worker is restarted. The known older alias-based worker unit is supported with
the default data directory and is kept as-is. A foreground worker, custom
worker unit, or service override still requires review. A check reports a worker
configuration blocker before offering the install. No privilege elevation or
automatic uv/package-manager install occurs.
Checksums are integrity checks, not independent publisher signatures.

Failures after activation restore the former alias/widget. An interrupted
update offers **Restore previous installation**; a completed update can also be
restored while the managed files remain unmodified. For a rollback to a version
without Mission Control, first turn its wallpaper and login startup off as
described under [Remove](#remove). Update work survives closing
the UI; keep the login session active. On success close/reopen Observatory and
reload the shell to refresh the bar. Local receipts, logs and retained files are
under `~/.local/share/omasky/updates/` (or the matching data root). There is no
background cache/recovery cleanup. The guided installer records the initial
managed baseline; older/unregistered/custom installations require review rather
than being overwritten. The supported Omarchy configuration location remains
`~/.config`, even though the Observatory has its own temporary Quickshell config.

### One-time upgrade for the older alias-based worker service

If your installed updater stops with **Worker unit differs** and you use the
older standard service, run the updater from the newer release once. Download
the tagged release archive and `SHA256SUMS` from GitHub, verify them with
`sha256sum -c SHA256SUMS` in the download directory, then extract the archive.
Save your changes and close Observatory. From the extracted release directory:

```sh
omanova_state="${XDG_DATA_HOME:-$HOME/.local/share}/omasky"
omanova_python="$omanova_state/runtime/.venv/bin/python"
"$omanova_python" ./update_manager.py --state "$omanova_state" check
```

If the check shows the expected newer version and `"canInstall": true`, start
the update explicitly and use `status` to see its result:

```sh
"$omanova_python" ./update_manager.py --state "$omanova_state" launch
"$omanova_python" ./update_manager.py --state "$omanova_state" status
```

Stay signed in and wait for the result before refreshing the shell and
reopening Observatory. The existing service and login startup setting are
preserved. Use the in-app updater for later releases. A customised install or
worker service still needs review.

### Live satellites

Open Sky Atlas → Star Chart and switch **Live satellites · Off**
to **On**. It uses current time, recalculating every five seconds while the chart
is open. Switch between **Potentially visible only** and **All above horizon**.
Tap a diamond for true bearing/elevation, slant range in your preferred units,
element age and visibility caveats. A short trail covers 30 seconds before to
90 seconds after the calculation. Selection survives the refresh. Turn it off
to stop the layer calculations and choose a static chart time.

ISS/Tiangong and selected watchlist entries use existing cached elements only;
this layer never downloads data, enables a source, sends your location or
changes saved observing settings. Use existing Settings/Watchlist controls to
obtain missing data. Active, Trip Home and destination choices and their saved
manual/terrain horizons apply. Elements beyond 48 h old or 6 h future are
withheld, as are layer calculations older than 15 seconds. “Potential” means
sunlit, at least 10° up, above saved obstructions and Sun at/below −6°;
brightness/weather and actual visibility remain unconfirmed. Nothing can become
GO from this layer. Zero markers is explained; nothing is invented when cached
data are missing. The toggle is session-local and starts off on opening the view.

Development testing uses isolated synthetic fixtures for updates and failures;
normal acceptance uses the maintainer's live copy when authorised, preserving
saved data, worker/autostart choices and the compact fallback. No fixture
upgrade or synthetic observation is written into the real user data.

### My Night and timing charts (local development)

Open **My Night**, or choose **Add to My Night** on Tonight, Events or
Sky Finder. Choose your active location, Trip Home or Trip destination and a
local date, then press **Set night**. One saved list holds up to 24 picks.
Catalogue targets recalculate for the chosen place and night. Timed events
keep their original location and window.

The chart shows altitude against the saved horizon, darkness and the selected
window. Cached hourly cloud cover appears when available. Begin, Best and End
are approximate local times with UTC offsets. The best sample is the highest
eligible point, with weather listed separately. A timed event without a path
shows only its source window. Stale or ended events remain inspectable.
Geometry does not guarantee a sighting.

**Save offline guide** saves only your eligible picks, subject to the existing
equipment filters, in the Offline Cards library. **I saw it** opens a log
draft for the saved observing location. Review the place and actual sighting
time before saving. No new downloads or worker changes are needed.

### Field-of-view overlays

On a deep-sky target in **Sky Finder** or **My Night**, choose **Show
field-of-view overlay**. The solid ring uses the true field of view from
**My Equipment and Sky**. The dashed ring is the target’s approximate
catalogue width. The diagram shows both centred at the same angular scale
and calls out tight fits separately. Choose **Calculate from telescope and
eyepiece** and enter the telescope focal length, eyepiece focal length and
eyepiece apparent field. **Use estimated field** saves the estimate and
retains the specs locally. **Save manual field** lets you use a measured
angle or clear the field. Give a telescope and eyepiece combination a name
and choose **Save and use setup** to keep up to 12 named setups. Choose an
observing setup from the overlay in either view. **Manual / last estimate**
returns to the previous unnamed field.

Choose **Calculate camera frame** to save a named camera setup using the
sensor's active width and height in millimetres and the actual focal length.
Select the camera setup from the same overlay dropdown to see the rectangular
field in degrees. The centred sketch compares the short side of the frame
with a circular approximation of target size. Camera angle, lens distortion
and the target's actual shape affect real framing.

On **Star Chart**, switch **Camera framing** on and choose a saved camera.
Select a catalogue target or tap the whole-sky chart to centre the frame.
Use the rotation slider or **+90°** to adjust its position angle east from
celestial north. The whole-sky footprint and magnified camera view update
together. The magnified view draws approximate catalogue outlines and shows
which bright chart stars and deep-sky centres lie inside the frame.
