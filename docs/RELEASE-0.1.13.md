# OMANOVA 0.1.13

This release fixes five problems found during the review of 0.1.12.

- **INDI Stop during Go To.** Request stop stays available while Go To or a position read is running. It cancels a pending slew request before sending an abort. The isolated INDI simulator verified cancellation during preparation and a delayed coordinate send, and aborting a slew already in progress. Physical mount testing remains open.
- **Saved My Night picks.** If a catalogue target is missing in this version, the pick remains in the plan with an **Unavailable in this version** label. The other picks still load.
- **Full constellation search.** Sky Finder accepts full names and abbreviations. For example, **Cygnus** and **Cyg** both find the North America Nebula and the other targets in that constellation.
- **Clearance in daylight or twilight.** My Horizon labels the light at the estimated time an object clears the skyline. The time is a geometric estimate.
- **CelesTrak recovery.** **Settings → Downloads** shows the HTTP error and affected feed. A CelesTrak HTTP error pauses requests across stations, the watchlist and Starlink. Server errors require a cooldown of at least 15 minutes, or longer if the server requests it. After investigating, use **Resume orbital updates**. Cached passes retain their freshness limits. [CelesTrak usage policy](https://celestrak.org/usage-policy.php)

## Install or upgrade

Download **omanova-0.1.13.tar.gz** and verify it with **SHA256SUMS**, or use **Settings → Updates & runtime** on a managed installation. [Install and upgrade instructions](../README.md#upgrading-an-existing-installation)

[View the sample screenshot gallery and cover](SCREENSHOTS-0.1.13.md). The live PNG export check remains pending until Tonight offers a live pick.
