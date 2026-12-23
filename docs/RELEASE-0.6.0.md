# OMANOVA 0.6.0 · The Week Ahead

Which night is worth staying up for, and would you see more from somewhere else? Open **The Week Ahead** just below Tonight to compare seven observing nights before you set up.

![OMANOVA 0.6.0 cover](screenshots/0.6.0/OMANOVA-0.6.0.png)

## Plan a night

- **Overview** suggests a target for each night. A star marks the best supported choice. The chart puts altitude, skyline, darkness, cloud and moonlight on the same time axis. A weekday or (+1) identifies windows after midnight.
- **Timeline** lines up all seven nights. Select a row to inspect its window or plan a session. The arrows let you explore the following two weeks, including sky geometry beyond the forecast.
- **Compare locations** shows the same target on the same night at your active site and a saved trip location. Check the local times, straight-line distance in miles or kilometres, skyline and usable time. If a forecast is missing, the sky window can still be useful but the planner withholds travel advice.

## Choose what to observe

Best overall uses your saved equipment. Switch to naked eye, binoculars, telescope, astrophotography, smartphone, satellites or spaceflight to explore a different kind of session. Photography favours deep-sky windows of at least 30 minutes when available.

The ranking considers clear duration, altitude, cloud and lunar interference. Well-supported choices take priority over provisional ones. The planner checks saved manual obstructions and enabled terrain. It uses five-minute samples for sky targets. Station windows retain their predicted times and check the skyline at peak. Inspect the whole pass in Orbit.

## Take the plan with you

- **Plan this night** lists alternative targets, direction and elevation. Save a plan locally, add a supported target to My Night or open Imaging Studio for the Orion Nebula, Andromeda Galaxy or Pleiades. Opening Trip Planner fills in a draft date.
- **Briefing & export** includes cached passes, launches and sky events when available. Save a tentative calendar file without alarms, a printable HTML guide or a PNG of the view. Files stay local under the data directory in `omanova-week/exports`.
- The optional briefing runs while the window is open. **Test alerts** simulates changes and checks for duplicates. It does not enable a background notification service.

## A more realistic Moon

The Week Ahead, Tonight, Astronomy and the Mission Control companion use a detailed lunar surface. The illuminated area and direction change through the cycle, including the larger weekly illustrations. The surface stays north-up and does not model local tilt or libration. The surface comes from [NASA’s Scientific Visualization Studio](https://svs.gsfc.nasa.gov/5587/).

![Eight lunar phases](screenshots/0.6.0/Moon-cycle.png)

## What the forecast can tell you

Trip Planner’s optional forecast request applies to one comparison. The Week Ahead now reuses a matching forecast for up to six hours while weather is enabled, even after you reopen the app. Both cards show the fetch time in the local time zone. Opening the week or refreshing from cache does not request destination weather. To get a new forecast, opt in again in Trip Planner when one is due.

The Week Ahead now checks the time as soon as calculations finish. A freshly loaded week can show its best night immediately, without briefly marking the data as expired. The expiry rules for old or future-dated data are unchanged.

Weather remains opt-in. The worker requests nine UTC days to cover seven local nights and the last morning. Coverage depends on the provider. The clear-window rule requires at most 30% cloud, no precipitation and at least 10 km visibility. Missing hours do not count as clear. Forecasts expire after six hours. The week recalculates from local data every ten minutes while open. Use **Refresh from cache** to check again sooner.

A launch time is not confirmation of local visibility. Orbital predictions have a shorter useful range than the weekly calendar. CelesTrak pauses still require manual review and Resume.

## Updating

In the Observatory, open **Settings → Updates & runtime** and check for updates. After installation, reopen the Observatory. If you use the separate Mission Control renderer, restore your normal desktop before updating that component in Settings. For manual installation and worker restart instructions, see the [installation guide](https://github.com/shaggyrs6-netizen/omanova#install).

## Verification

404 automated checks passed. Clean runtime setup, upgrade and rollback were rehearsed with substitute services. Home and destination forecasts were also checked after reopening offline. Physical sleep and outdoor observing checks remain open.

## Screenshot gallery

These captures use sample sites and simulated forecasts. The times illustrate the workflow, not current observing advice.

![Overview and Pleiades window](screenshots/0.6.0/01-overview.png)
![Seven-night timeline](screenshots/0.6.0/02-timeline.png)
![Comparing two sites with local forecast times](screenshots/0.6.0/03-compare.png)
![Alternative targets and planning tools](screenshots/0.6.0/04-plan.png)
![Lunar observing week](screenshots/0.6.0/05-lunar-week.png)
![Current Moon and upcoming phases](screenshots/0.6.0/06-moon-page.png)
