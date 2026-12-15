# Data sources and credits

The MIT licence covers the original OMANOVA code and documentation. Provider
data and dependencies retain their own terms. OMANOVA is an independent project.

| Source | Use |
| --- | --- |
| [Google Material Symbols](https://github.com/google/material-design-icons) | Material Symbols Outlined 2.874, copyright 2025 Google LLC. Selected glyphs converted to SVG paths with the vertical axis flipped for Qt. [Apache License 2.0](qml/Omanova/MATERIAL-SYMBOLS-LICENSE.txt). |
| [CelesTrak](https://celestrak.org/usage-policy.php) | Station, bright-satellite and Starlink orbit elements. The station and satellite fixtures are small dated excerpts for reproducible tests. |
| [NASA Earth Observatory, Black Marble 2016](https://science.nasa.gov/earth/earth-observatory/earth-at-night/maps/) | Historical night lights from Suomi NPP VIIRS, NASA Earth Observatory images by Joshua Stevens, using data from Miguel Román, NASA GSFC. [Map source](https://assets.science.nasa.gov/dynamicimage/assets/science/esd/eo/images/imagerecords/144000/144898/BlackMarble_2016_01deg.jpg). |
| [NASA Spot the Station](https://www.nasa.gov/spot-the-station/) | NASA/JSC trajectory samples for an independent ISS pass regression check. |
| [NASA/JPL Solar System Dynamics](https://ssd.jpl.nasa.gov/faq.html) | DE440s ephemeris and the dated Horizons positions in the comet catalogue. |
| [Open-Meteo](https://open-meteo.com/en/terms) | Opt-in forecasts and explicitly requested city/postcode search using [GeoNames](https://www.geonames.org/) place data via the [geocoding API](https://open-meteo.com/en/docs/geocoding-api). The free hosted service is for non-commercial use. |
| [The Space Devs](https://thespacedevs.com/llapi) | Launch Library 2 schedule. The test schedule and plume trajectory are fictional. |
| [NOAA Space Weather Prediction Center](https://www.swpc.noaa.gov/) | OVATION aurora model and Kp outlook. |
| [Natural Earth](https://www.naturalearthdata.com/about/terms-of-use/) | Public-domain 1:110m land data for the orbit map. |
| [International Meteor Organization](https://www.imo.net/resources/calendar/) | Factual meteor-shower dates and radiant data. |
| [COBS Comet Observation Database](https://cobs.si/help/data_policy/) | Selected magnitude estimates and observing dates, attributed by comet page, observation date and observer code. This extracted data in `observatory/comets/catalog.json` remains under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/). Values are presented with OMANOVA’s formatting and NASA/JPL positional data. |
| [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) and [OSRM](https://project-osrm.org/) | Dated routing estimates from a public town centre to the regional dark-sky sites. Park and sky-quality evidence is linked per site. |
| [Royal Observatory Greenwich](https://www.rmg.co.uk/stories/space-astronomy/full-moon-calendar-2026) and [timeanddate](https://www.timeanddate.com/astronomy/moon/super-full-moon.html) | Common full-Moon names and the orbit-relative distance rule used for size classes. |

Python dependencies are installed separately with uv. The plugin uses the
Omarchy shell and Quickshell interfaces. The cover was generated for OMANOVA.

CelesTrak adapters cache a given query for at least two hours and stop
requesting it on an HTTP error. The pause applies to CelesTrak requests
from stations, custom watchlist objects and Starlink trains. Investigate the
reported error, then use **Settings → Downloads → Resume orbital updates**.
The command-line equivalent is `.venv/bin/python worker.py resume-orbits`.
Server errors require at least 15 minutes, and the app honours a longer
Retry-After. Cached elements retain their normal freshness limits.
[CelesTrak usage policy](https://celestrak.org/usage-policy.php)

The 12 December comet refresh used Horizons geocentric observer
tables (quantities 1 and 2), through 26 January 2027 at 00:00 UTC, and qualified COBS
API observations. Brightness estimates are adapted from the [COBS Comet Observation Database](https://www.cobs.si/help/data_policy/) and retain its [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/) terms. `observatory/comets/refresh_catalog.py` is an explicit
maintainer staging command, not an automatic user download. It validates
target identities at both providers, timestamps, coverage, response bounds and coordinates before writing a new
file. Existing frozen comet fixtures are preserved separately for regression
checks. Meteor activity dates and selected 2027 peaks use IMO calendar Table 5.

## Terrain horizon estimates

The opt-in terrain preview uses [Mapzen / Tilezen Terrain Tiles on AWS](https://registry.opendata.aws/terrain-tiles/),
Skadi one-degree HGT tiles. [Format](https://github.com/tilezen/joerd/blob/master/docs/formats.md),
[source coverage](https://github.com/tilezen/joerd/blob/master/docs/data-sources.md) and
[provider attribution/licences](https://github.com/tilezen/joerd/blob/master/docs/attribution.md).
Each estimate retains its calculation time and tile identifiers; calculation/download
time is not the survey date. Regional source accuracy and vintage vary. Nominal
1 arc-second sampling does not imply one-metre positional or vertical accuracy.
Derived skyline profiles remain local. Provider data is not covered by OMANOVA's MIT licence.
The complete provider attribution notice is included in `assets/terrain-attribution.txt`
and the interface links to the provider's licence page.


## 0.1.4 star chart, poles and station transits

- HYG v4.0 bright-star numerical subset, David Nash / Astronexus, CC BY-SA
  4.0, source revision c7f7f883fe678cc7680169a50ccd7dcc49b060ce. Original file
  hash is in `observatory/final_sky/stars.json`; attribution/adaptation details
  in `observatory/final_sky/HYG-LICENSE.md`. J2000 coordinates/proper motion;
  original limited constellation lines, no imported artwork. No runtime fetch.
- Existing JPL DE440s and SGP4/GP station data reused, no new feed opt-ins.
  Skyfield apparent topocentric Sun/Moon/station rays; no calibrated transit
  accuracy or ground corridor. Numerical validation is not an observed test.
- Vallado et al., AIAA 2006-6753 SGP4 verification vector:
  https://celestrak.org/publications/AIAA/2006-6753/ .
- Coordinate/propagation methods: https://rhodesmill.org/skyfield/stars.html ,
  https://rhodesmill.org/skyfield/earth-satellites.html .
- Polar orientation guidance: https://www.celestron.com/pages/all-star-polar-alignment .
  Diagram is upright sky, not an optical reticle.
- Solar optical safety: https://science.nasa.gov/eclipses/safety/ .

Sky Finder’s expanded Messier and selected NGC/IC data are derived from [OpenNGC](https://github.com/mattiaverga/OpenNGC) under CC BY-SA 4.0. See [subset attribution](observatory/field/OPENNGC.md). Skyglow estimation reads a user-supplied [World Atlas 2015 GeoTIFF](https://doi.org/10.5880/GFZ.1.4.2016.001) locally. The atlas is a separate download subject to the provider's terms.

Jupiter moon geometry uses PyMeeus 0.5.12 (LGPL-3.0) and Jean Meeus E5 calculations. Local altitude and darkness use the existing JPL ephemeris. PyMeeus is a pinned, separately installed dependency. [Library source and licence](https://github.com/architest/pymeeus).

## Optical and solar-wind context

Conditions uses the existing [Open-Meteo weather opt-in](https://open-meteo.com/en/docs). Seeing is a coarse wind proxy using 10 m, 850 hPa and 200 hPa speeds. Transparency is a weather proxy using cloud, relative humidity, horizontal visibility and precipitation. Neither is a calibrated prediction of seeing in arcseconds, atmospheric extinction or background sky brightness. Missing values and forecasts six hours old or older do not produce an estimate.

Aurora displays the active-source [NOAA SWPC solar wind](https://www.spaceweather.gov/products/solar-wind) plasma and magnetic readings using the existing Aurora download opt-in. The request carries no observing coordinates. The page caches validated readings for its five-minute refresh interval and hides samples 15 minutes old or older based on the observation timestamp. Wind and magnetic measurements can come from different primary sources. These figures do not change the local aurora verdict.
