# OMANOVA 0.1.16 · Planning and visibility

## Tonight and Orbit

The star field stays visible in normal mode when following a light or dark desktop theme, even without a pass. The background is decorative. The station marker and track still depend on the prediction. Earth retains its atmospheric glow when the textured globe is available. Dim and red modes keep their subdued graphics.

![Dark desktop theme with no station window](screenshots/0.1.16/dark.png)
![Light desktop theme with no station window](screenshots/0.1.16/light.png)

## Choosing a target

- Best tonight starts with easier targets. Include faint targets to widen the selection. Search still covers the full catalogue.
- Equipment filtering distinguishes naked-eye, binocular, telescope and camera suggestions. Camera results depend on optics, framing and tracking. Excluded targets remain available for inspection.
- Sky Finder can show saved results during refresh for up to two hours when the observing inputs match. Changing the site, night, skyline, terrain or equipment invalidates reuse.
- My Night compares usable times above the saved skyline. It can favour a forecast with at least 20 percentage points less cloud within 10° of maximum usable altitude. Missing peak coverage gives a geometry-only estimate. Fixed events retain their timing.
- The offline guide count excludes unsuitable entries without removing them from My Night.

## Bar, Conditions and sharing

An eligible ISS countdown takes priority over other suggestions within 24 hours. Poor visibility stays labelled. Orbital pauses appear in the tooltip and Resume stays manual. The outlook distinguishes low cloud with the Moon up. Conditions highlights matching dark, Moon-free low-cloud hours.

Tonight and its PNG show the end time alone for ongoing events and identify midnight rollover. The save dialogue now handles typed absolute paths to custom folders.

![Sample overnight card with an uncertain forecast](screenshots/0.1.16/overnight.png)

## Controls and data

- Ctrl+F opens Sky Finder search. Ctrl+1 through Ctrl+6 open the six sections. Ctrl+D cycles normal, dim and red. Focus outlines are stronger and red mode uses a darker palette.
- Four comet tracks cover 12 December 2026 through 26 January 2027 at 00:00 UTC. Maintenance checks the target names returned by JPL and COBS. Brightness estimates are dated and can change.

See the [upgrade instructions](../README.md#upgrading-an-existing-installation) and [data credits](../DATA-SOURCES.md).
