# Orbital Watch · 0.5.0 preview

Run `./preview-orbital-watch` in a prepared checkout. It uses the sample Observatory and its own HOME, XDG directories and local planning state. The public release and the installed worker are independent. If preparing a fresh checkout, use an isolated XDG_DATA_HOME for `./setup-runtime` first.

## Try the replay

- Tonight opens at the Tiangong pass. Click a line or a marker on Earth. Pin up to four comparison paths, drag Earth, use Rotate or follow the selected spacecraft. Home restores Nashville. Start jumps to the viewing window, Peak to its high point. Play advances the simulation at 1×, 10× or 60×.
- Use All passes to try a +3 or +1 magnitude limit. Both filters also require example cloud cover of 30% or less. Gold time marks use +3. The brighter the light, the lower the number. Unknown brightness is kept out of both filters.
- Overhead matches directions to sunlit candidates at the replay clock. On the sky compass east is on the left. The centre is overhead. Select a dot to inspect a candidate. The Earth display shows ground tracks, not the apparent path through your sky.
- Search Catalogue for ISS or BlueWalker 3 to see an orbit without claiming a viewing window. Each catalogue entry opens the first qualifying interval if available. Tonight shows individual windows.
- Pairs checks for two overlapping tracks within 20° in the local sky. Closest jumps to the nearest sampled approach. Rendezvous rehearsal adds a **fictional** visitor on a delayed station path. Physical proximity or docking cannot be inferred. Rockets includes a tap timer for observed flashes. A gap between flashes does not identify a rotation period.
- Arm a reminder for a bright window and choose Try alert. It rewinds to 15 minutes and one second before the pass and plays through the threshold. Ordinary playback deduplicates reminders. Only About → Enable desktop replay alerts allows local desktop delivery. Closing the preview clears selections and reminders.
- Mission Control opens a companion window with the wallpaper Earth shader, illustrative lighting and the selected paths. Controls and selections are shared with the preview. No wallpaper, login or background service is installed.

## Sample and limits

19–20 December 2026, 16:30–06:30 CST, Nashville. Weather and skyline are illustrative. This is a fixed rehearsal, never a current prediction. Public OMM snapshot from [CelesTrak visual](https://celestrak.org/NORAD/elements/table.php?GROUP=visual) plus [BlueWalker 3](https://celestrak.org/satcat/table-satcat.php?CATNR=53807), retrieved 19 December. The launcher needs no catalogue downloads. CelesTrak data remains subject to its own terms.

Skyfield propagates eligible low Earth orbits using SGP4. The replay excludes unsupported elements and epochs more than six hours ahead or older than 72 hours by the end of the padded track. Each window needs three consecutive ten-second samples in sunlight, Sun altitude at most −6°, and altitude at least 10° or the local obstruction, whichever is higher. One-minute ground positions are interpolated across the dateline. Direction and brightness use the nearest ten-second sample.

The magnitude model uses illustrative per-class or per-object baselines at 1,000 km and 90° phase, inverse-square range and a diffuse sphere phase function. Unknown classes and near-dark phases have no estimate. Do not use the values as calibrated photometry. Attitude, extinction and specular reflections can change visibility. See [SATCON2 observations](https://baas.aas.org/pub/004iuwwu).

For a future live version, connect the authorised provider cache, per-site forecasts and horizon, verify brightness references outdoors and check actual mission status before labelling an approach. The preview does not touch that data.

To refresh the desktop shader after a source change, run Qt's qsb with `--qt6 --qsbversion 64 -o observatory/watch/earth.frag.qsb mission-control/src/earth.frag`.

## Local 0.5.0 live trial

In the installed Observatory, open Orbit → Orbital Watch. Night & location follows the shared Observatory selection. **Plan** shows the selected pass or slider time. **Now** follows the actual clock when the selected night includes it. The previous observing night can still be active before dawn. Next night advances the shared selection. Saved lists objects from the existing watchlist with usable elements.

The live view uses current station elements, the visual catalogue and additional per-ID caches for BlueWalker 3 and custom objects. It respects the existing orbital opt-in and provider pauses. It does not read demonstration orbits, weather or trees. Enabled terrain, manual obstructions and observing height follow the selected site. Only matching, unexpired forecast hours supply cloud data.

New reminders start off. Arm a bright pass at least 15 minutes ahead and keep Observatory open on that night and location. Time scrubbing cannot send live alerts. About offers optional desktop delivery for this session. These reminders do not change existing worker alert preferences. The Mission Control button opens a window and leaves the installed wallpaper alone. Brightness remains illustrative and the rendezvous rehearsal remains simulated.
