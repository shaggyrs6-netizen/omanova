# OMANOVA 0.1.17 · Plan My Night and Field Mode

Give OMANOVA an hour and a pair of binoculars. It will suggest where to look, when to move on and where an eligible ISS pass fits into the evening. This release includes the improvements developed for 0.1.16, which stayed local. You can update directly from 0.1.15.

[See all eight screenshots](SCREENSHOTS-0.1.17.md) · [Installation and upgrade guide](../README.md#upgrading-an-existing-installation)

## Plan an evening

Open **Plan → My Night → Plan My Night**. Choose 15, 30, 60 or 120 minutes, all night or custom local times. Use **Night & location** in My Night to change the date or site first.

- Pick naked eye, binoculars, telescope or camera. The session starts with the first saved equipment choice where available. Changing the kit or sky quality here leaves your saved profile alone.
- Review up to 12 stops in chronological order. The planner considers a starter selection of stars and deep-sky objects, the Moon, bright planets and saved targets. It checks altitude, your skyline, darkness, forecast cloud where available, Moon glare and equipment fit. It can give a previously missed target another chance in better conditions.
- At the active site, eligible station passes get their fixed slots first. Other targets fit around them. Station passes need current predictions and a compatible equipment choice. Gaps are free time.
- Select a stop for its direction, elevation and skyline. Untick unwanted stops. **Add to My Night** preserves existing picks and recalculates their best times. **Save offline** keeps the scheduled slots in Offline Cards.

## Observe in Field Mode

Select **Start Field Mode** for a full-screen red view with large controls. See the target, bearing, altitude, suggested time, skyline and countdown. Escape returns to the itinerary. Rebuild after two hours or when conditions change. Estimates do not guarantee visibility.

**I saw it** and **Couldn’t see it** record the actual time in your local Observing Log with the target, place, selected kit, planning estimates and optional notes. **Skip** leaves no log entry. Optional voice guidance starts off. It uses local Flite and PipeWire playback and requires both `flite` and `pw-play` on your path. The release archive does not include a speech engine.

For a practice run, use `./preview-session` from a prepared checkout. The Nashville example uses a 10× clock, fictional obstructions and separate sample records. Normal Field Mode uses real time.

## Also included since 0.1.15

- **Tonight and Orbit** keep the star field and textured Earth glow under desktop themes, including nights without a pass. Dim and red modes keep their subdued graphics.
- **Sky Finder** starts with easier targets, keeps faint objects searchable and reuses matching results under two hours old while refreshing. Equipment exclusions are labelled.
- **My Night** can favour a clearer time within 10° of the highest usable point when forecast cloud improves by at least 20 percentage points. Missing peak forecasts leave a geometry-only estimate. Guide counts reflect eligible picks.
- **Bar and Conditions** prioritise eligible ISS countdowns, label poor visibility, show orbital pauses in the tooltip and distinguish low cloud with the Moon up. Resume stays manual. The hourly grid highlights dark, Moon-free hours with low cloud.
- **PNG sharing** handles custom folders and absolute paths. Ongoing events show the end time, next date where needed, time zone and forecast uncertainty.
- **Keyboard and display** improvements include stronger focus outlines and deeper red. Ctrl+F focuses Sky Finder search, Ctrl+1 to Ctrl+6 switch sections and Ctrl+D cycles display modes.
- **Comets** have four refreshed tracks through 26 January 2027 at 00:00 UTC. Maintenance checks both JPL and COBS target identities. Brightness reports remain dated estimates.

## Updating

Use **Settings → Check for updates** on a managed installation. Review the update before applying it. For manual upgrades follow the [checkout instructions](../README.md#upgrading-an-existing-installation), restart the worker and reload the shell. New installations keep login startup and Mission Control wallpaper off by default.

The installer needs internet access for its dependencies and ephemeris. Planning uses local calculations and cached data. There are no new feed permissions. [Data sources and licences](../DATA-SOURCES.md)
