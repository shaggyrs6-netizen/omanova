# The Week Ahead · 0.6.0 local preview

Run `./preview-week` in the prepared Week Ahead worktree. This uses a separate HOME and XDG data directories and the Observatory settings fixture. It does not install a widget, subscribe to providers or change the running worker.

## Try it

1. Select Thursday on Overview, then try Timeline and Compare locations. The illustrative Orion window is 19:40–23:15 at Home and 19:10–00:30 at Lakeside. Distance is approximate straight-line distance. Change the target, destination, unit or day to compare again.
2. Change the equipment selector. The eight profiles are temporary. Open **Briefing & export** to switch from the illustrated example to calculated sky positions or turn off the sample forecast. Use the arrows for the adjacent weeks. No automatic recommendation is made when weather is missing.
3. **Plan this night** lists other sample opportunities, saves a local plan and offers My Night or a matching tool. My Night recalculates its own timing for the selected target and example site. Trip Planner receives sample places and dates. Those two handoffs update only this preview's fixture state. Imaging Studio receives the selected deep-sky composition and timeline. Specialised pages with independent samples such as Orbit, Events and Planets open their own examples.
4. Export a tentative calendar file, a printable HTML field guide or the current view as a PNG. Files are local to `.preview/week/exports/`. The calendar has no alarms. Nothing is imported or sent.
5. Try the briefing, opt-in alert simulations, dim/red modes and compact preview in Briefing & export. Scroll down to review saved plans. Briefings use the PC clock while the preview is open and run at most once per day per preview session. Test alerts simulates weather changes, a plan at risk, a rare event or the best night. No real notifications or scheduling service.

## Scope and interpretation

This is a design rehearsal using 14 December 2026 to 3 January 2027, three example locations and a common Central time axis from 18:00 to 06:00. Five-minute sampling chooses the longest continuous clear interval above the example skyline. It is not a full-year or worldwide forecast engine.

Calculated sky uses local DE440s, Skyfield and the built-in object catalogue. The programme checks Moon illumination, target altitude, darkness, meteor activity and close Moon/planet pairings. Mockup week also overrides selected positions and Moon visibility to recreate the design. All weather, light pollution classes, obstructions, launches, aurora and satellite examples are illustrative. Provisional forecasts are distinguished from missing data. Images are illustrations and survey examples, not site panoramas. The M31 cutout is subject to the [existing DSS2 terms](../imaging/survey/README.md).

Before a live trial, integrate real per-site weather with sufficient forecast coverage, apply saved equipment and horizons, support the site's local night bounds and time zone, check freshness of event sources and handle missing or stale data explicitly. Keep preview data and all alert preferences separate from the installed profile.
