# Imaging Studio · 0.4.0 sample

Run `./preview-imaging` from the isolated checkout after setting up the Python environment and DE440s. It opens the sample Observatory in a normal window. The Imaging tab is available in this preview only.

The simulation uses Nashville on 19 December 2026, Central time. Skyfield calculates positions at five-minute intervals from 19:00 to 01:00. The skyline, equipment and cloud cover are examples. The longest continuous dark interval above the simulated skyline and 20° with cloud at most 30% is selected. The display flags a Moon within 35° and a target wider than the short sensor dimension. These are planning aids, not exposure or image-quality predictions. The 30-minute setup allowance is illustrative. The sample nominates Orion by default.

The vivid Orion background is generated artwork for the design study. Switch to DSS2 for the projected frame. The circle is the catalogue extent, not an object contour. The preview's three six-degree TAN survey cutouts (2048 px, J2000, north up, east left) are held locally under `.preview/studio/` and are excluded from the repository. Cutouts were obtained from [CDS HiPS2FITS](https://alasky.cds.unistra.fr/hips-image-services/hips2fits) using CDS/P/DSS2/color and the centres in field/catalog.json. The Digitized Sky Surveys were produced at STScI under US Government grant NAG W-2166 from photographic data obtained with the Oschin Schmidt Telescope and UK Schmidt Telescope. Review redistribution terms before a public release.

Save framing and Save session each keep the latest sample in their own local JSON file. Load saved restores that tab's record. No login hooks, equipment connections or production state are needed.
