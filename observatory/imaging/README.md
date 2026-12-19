# Imaging Studio · 0.4.0 sample

Run `./preview-imaging` from the isolated checkout after setting up the Python environment and DE440s. It opens the sample Observatory in a normal window. The Imaging tab is available in this preview only.

The simulation uses Nashville on 19 December 2026, Central time. Skyfield calculates positions at five-minute intervals from 19:00 to 01:00. The skyline, equipment and cloud cover are examples. The longest continuous dark interval above the simulated skyline and 20° with cloud at most 30% is selected. The display flags a Moon within 35° and a target wider than the short sensor dimension. These are planning aids, not exposure or image-quality predictions. The 30-minute setup allowance is illustrative. The sample nominates Orion by default.

The vivid Orion background is generated artwork for the design study. Switch to DSS2 for the projected frame. The circle is the catalogue extent, not an object contour. The preview's three six-degree TAN survey cutouts (2048 px, J2000, north up, east left) are held locally under `.preview/studio/` and are excluded from the repository. Cutouts were obtained from [CDS HiPS2FITS](https://alasky.cds.unistra.fr/hips-image-services/hips2fits) using CDS/P/DSS2/color and the centres in field/catalog.json. The Digitized Sky Surveys were produced at STScI under US Government grant NAG W-2166 from photographic data obtained with the Oschin Schmidt Telescope and UK Schmidt Telescope. Review redistribution terms before a public release.

Save framing and Save session each keep the latest sample in their own local JSON file. Load saved restores that tab's record. No login hooks, equipment connections or production state are needed.

## Exposure, Field Mode and My Sessions

The preview opens on Exposure. The imaging tabs share a target and camera.
In a narrow window use the tab selector. All data stays below the separate
preview folder. Live profiles, observing logs and services are never imported.

- Choose a subject, device and mount. The ten guides give starting points.
  Adjust shutter, ISO, f-stop, frame count and gap. Integration excludes the
  gaps. Elapsed sequence time includes every gap except after the last frame.
  Fit time uses the current deep-sky window. The nine other modes are technique
  exercises without event forecasts. Manual examples depend on the controls
  your camera actually exposes. Phone advice uses OMANOVA's local guide.
- Camera profiles save a named sensor size, pixel width and effective focal
  length. Four stock profiles assume 6,000 horizontal pixels for demonstration.
  A fixed tripod recommendation uses a two-pixel drift estimate at the target
  declination. Scale is approximately 206265 × pixel pitch / focal length in
  matching units. Image quality, alignment and tracking errors need test shots.
  The six-degree diagonal limit matches these local survey examples.
- Under Night Planner, Multi-target fits one block per target inside the
  selected range with at least 10 minutes between targets. It maximises
  the number of targets, then favours altitude, lower cloud, Moon separation
  and equipment fit. Review close Moon and crop warnings before saving.
- Field Mode times a practice sequence. Focus view covers the preview window.
  Use 1× or 10× while paused. The optional local completion sound uses
  pw-play. A run saves every five simulated seconds and on pause or checklist
  changes. Reopen Field Mode to resume a saved run. Finish logs completed
  practice frames, even if you finish early. No camera or mount is controlled.
- My Sessions stores plans, practice runs, setup, notes and local references to
  JPEG, PNG and WebP files in library.json. Unlink removes a reference only.
  Two linked photos enable side-by-side comparison, including across sessions.
  Default target thumbnails are illustrations or survey views.
  Physical telescope connections and actual exposure verification remain separate.

## 0.4.0 local live trial

In the installed Observatory use Imaging under Observing. Night & location is shared with Tonight and My Night. Start and end labels follow the observing site's civil clock. After midnight the default may be the night which began yesterday. Use Next night to move forward. A five-minute UTC grid spans the evening to morning twilight with a margin on both sides.

Live calculations read matching local weather from the active site or trip cache, combine enabled terrain and manual sectors, and use the saved observing height. Past time, missing weather, daylight, blocked targets and cloud above 30% cannot produce an automatic recommendation. The target list is still the three local survey fields. The initial selection favours the longest qualifying interval. Review ranges and practice runs are still possible without a forecast. The plan is not a guarantee of clear skies.

Saved camera frames from Equipment are read without changing the profile. If none exist, an explicit example is available. Use Exposure → Camera profiles to add a Studio-specific setup including pixel count. A missing pixel count disables the drift calculation. Unknown tracking defaults to a fixed tripod. Live plans, runs, linked photo paths and local survey cutouts live under the XDG data directory in omanova-imaging. The preview retains its own files. The survey cutouts must be staged separately for this local trial.
