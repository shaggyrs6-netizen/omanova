# OMANOVA 0.7.0 · My Universe

Where were you when you first saw Saturn’s rings? Open **My Universe** under **Observing** to revisit the night, find your notes and see what you might like to look for next.

![OMANOVA 0.7.0 My Universe with the First Light telescope patch](screenshots/0.7.0/OMANOVA-0.7.0.png)

## Start with one sighting

Open **Astronomy Passport**, choose an object you’ve seen and select **Log sighting**. Check the place, date and local time in the draft, add a note and save. Your first observation unlocks **First Light**. If you already keep an observing log in OMANOVA, My Universe reads it automatically.

## Three ways to explore your log

- **Overview** counts distinct objects, observing dates and places. Filter by year or location, revisit recent discoveries and explore the Messier sky map. A second look at the same object adds another memory without inflating your object count. With an empty journal you’ll see targets to explore.
- **Astronomy Passport** tracks 238 targets in eight collections. Browse all 110 Messier objects, planets, satellites, constellations, meteor showers, lunar phases, rare events and spaceflight. Switch between **All**, **Seen** and **Unseen**. Open a recorded observation or send a supported target to Sky Finder or My Night.
- **My Journey** puts your saved locations on an offline world map. Select a pin or a dated entry, revisit the original notes, mark a favourite or link a photograph on your computer. Unlinking leaves the original photo intact.

![Astronomy Passport with the Andromeda Galaxy selected and Galaxy Hunter earned](screenshots/0.7.0/02-passport.png)

## Collect 12 mission patches

Open **Overview → Mission patches → View all** to see the requirements and your progress. Spot both the ISS and Tiangong for **Station Spotter**, record five different galaxies for **Galaxy Hunter**, or link a photograph for **Cosmic Photographer**.

Select an earned patch to save a 306 × 306 PNG. **Save review as PNG** captures your Overview for the selected year and location. Both exports stay in your observing-log folder, normally `~/.local/share/omasky/observing-log/`. Check the image for details you want to keep private before sharing it.

## How counting works

- The year and place filters apply to totals and patch progress. Choose **All years** and **All locations** to see your whole journal.
- Nights use the calendar date recorded in each entry. Observations either side of midnight can count as two dates.
- Saving a location alone doesn’t count as visiting it. Places without saved coordinates remain searchable through the location filter. Missed Field Mode attempts are excluded.
- Recording a target from its passport card gives the log a consistent name. Free-text entries can remain outside a collection if the name is ambiguous.

## Fixes included

- New profiles now register the first sighting immediately, without reopening the Observatory.
- The patch gallery waits for the image to finish saving. Exported patches retain their artwork and round proportions at different gallery widths.


## Live Orbit and satellite downloads

Live Orbit follows the selected ISS or Tiangong position on the globe, even when the station is on the far side of Earth. Choose **Centre on site** for the local perspective, **Follow station** to return, or **Flat map** for the entire track. Check the elevation before heading outside.

The Observatory flags paused or stale orbital data even when the worker is running. Live Orbit explains why positions are hidden and links to **Downloads**. Elements older than 48 hours stay hidden. **Refresh locally** only recalculates from cache. When downloads pause, review the problem and use **Resume orbital updates** after any cooldown.

Starlink Trains now matches launch IDs against a shared recent-launch catalogue. Missing members leave visibility unconfirmed without querying individual deployment files. CelesTrak HTTP errors still pause downloads for manual review.

![Live Orbit following the ISS from a test location](screenshots/0.7.0/09-live-orbit.png)

## Updating

Open **Settings → Updates & runtime** and check for updates. Reopen the Observatory after installing. For manual installation and worker restart instructions, see the [installation guide](https://github.com/shaggyrs6-netizen/omanova#install).

## Verification

415 automated checks passed on the package. Clean setup and Omarchy validation passed. The upgrade from 0.6.0 and rollback were exercised in isolation with a substitute service manager. Desktop tests used fictional observations, including a fresh journal and three exported patches.

[See the nine screenshots](SCREENSHOTS-0.7.0.md)
