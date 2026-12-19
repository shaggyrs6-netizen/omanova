# OMANOVA 0.4.0 · Imaging Studio

Plan a photograph from your own observing site, check the frame and rehearse the sequence before heading outside.

## Try it tonight

Open **Observatory → Observing → Imaging**. Pick a night and location, then choose Orion Nebula (M42), Andromeda Galaxy (M31) or the Pleiades (M45). These are the three supported deep-sky fields in this release.

- **Overview** finds a continuous window using darkness, altitude, saved horizon and forecast cloud. A warning flags a nearby Moon. If the forecast is missing or out of date, you can still practise without an automatic recommendation.
- **Framing** reads saved camera setups. Rotate the sensor rectangle, check the thirds grid and save the composition. Switch from the Orion illustration to DSS2 for scale. All three survey fields ship with the app.
- **Night Planner** lines up altitude, skyline, darkness, cloud and Moon separation. Adjust the times or use Multi-target to fit more than one subject with time between setups.
- **Exposure** offers ten subject guides, phone and camera advice, named profiles, a fixed-tripod drift estimate and separate totals for exposure time and gaps. If you see an example camera, enter your sensor size, pixel width and effective focal length under Camera profiles.
- **Field Mode** provides a red setup checklist and a practice timer you can pause and resume. It does not trigger a shutter or move a mount.
- **My Sessions** keeps plans, practice runs and notes locally. Link original and processed images for comparison. Files stay in their original folders.

Exposure suggestions need a test frame. Check focus, trailing and highlights on your own equipment. Imaging Studio does not capture, stack or process photos.

## Download reliability

This release includes the 0.3.2 trial changes since public 0.3.1. Failed connections and temporary weather outages retry with increasing delays. Settings → Downloads and compact Conditions show the last download and next check. The bar flags interrupted feeds. Cached forecasts still expire, and CelesTrak HTTP errors still require manual Resume after the cooldown.

## Install or upgrade

For an existing managed install, save your work and use **Settings → Updates & runtime → Check for updates** to check and install. Reopen Observatory after the update. The optional wallpaper component is unchanged from 0.3.1.

For a fresh installation, download the versioned archive, SHA256SUMS and SOURCE-COMMIT.txt together. In that directory run

```sh
sha256sum -c SHA256SUMS
tar -xzf omanova-0.4.0.tar.gz
cd omanova-0.4.0
./install
```

Keep the extracted directory in a permanent location. New installs leave login startup off. Choose a location and opt into weather for forecast-based planning.

[Installation and rollback](../README.md#upgrading-an-existing-installation) · [Five screenshots](SCREENSHOTS-0.4.0.md) · [Imaging guide](../observatory/imaging/README.md) · [Survey data credits](../observatory/imaging/survey/README.md)
