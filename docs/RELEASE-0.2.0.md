# OMANOVA 0.2.0 · Mission Control

A new Observatory for Omarchy, built with Astra 6.3. Start on **Tonight**, click **Local sky** and follow a station pass across the horizon. Open **Orbit** to see the same pass from above Earth, or add a target from **Sky Atlas** to your observing list.

[View the screenshot gallery](SCREENSHOTS-0.2.0.md) · [Installation and upgrades](../README.md#upgrading-an-existing-installation)

## What changed since 0.1.17

### Tonight and Horizon View

- The new sidebar puts observing tools one click away. Select the OMANOVA logo to collapse it. **Ctrl+K** opens All tools, **Ctrl+F** searches Sky Finder and **Ctrl+D** cycles normal, dim and red display modes. The existing numeric shortcuts remain available.
- Tonight brings the local compass, Earth, station pass, weather, Moon, sunset, sunrise and night timeline together. Scroll down for the detailed outlook and observing opportunities. The page remains useful when no station pass is predicted.
- **Horizon View** opens from the sidebar or the sky compass. Drag through 360°, zoom and use the time slider. Live uses the clock, Explore lets you pan, and Follow keeps a predicted station in view during its pass.
- The horizon scene combines catalogue stars, Solar System positions and the predicted pass with available terrain and manual obstructions. The dusk landscape and decorative stars are illustrative. This is a calculated sky view, not a camera feed or a guarantee of visibility.

### Sky Atlas and Orbit

- Toggle labels and constellation lines independently. Inspect a star or planet, change chart time, use your camera framing controls and add a target directly to My Night.
- Sky Finder puts search and filters first. Wider windows show two results side by side. Shorter times keep the day and time-zone information needed across midnight and clock changes.
- Orbit puts the local path beside the globe or flat map. Jump to rise, peak or set. The time slider now stays aligned with the selected pass when its length changes.
- Live Orbit shows ISS or Tiangong geometry, lighting, range and element age together. Calculated positions depend on current orbital elements. Stale predictions remain subject to the existing safeguards.

### Conditions and Astronomy

- Select an hour to inspect darkness, Moon position and cloud cover. The full forecast table stays available. Missing forecast data stays unknown.
- A phase calendar and separate viewing windows make it easier to plan around the Moon. Planets with upcoming windows appear first, with a 24-hour timeline, bearing and elevation. Conjunctions and Jupiter moon events have their own views.
- Find comets, meteor showers, eclipses and aurora in Astronomy. Eclipse diagrams use calculated overlap at the suggested time with schematic orientation. Always follow the solar safety guidance. The aurora artwork is illustrative, with current model guidance and solar wind readings shown separately.

### Spaceflight and observing

- A shared layout connects the events timeline, launch favourites, webcasts, twilight plumes, Starlink trains and the bright satellite watchlist. Launch alerts remain opt-in. Unconfirmed local visibility stays clearly marked.
- Review My Night alongside its timing chart, plan a session, follow it in Field Mode and record observations. The new layout carries through the journal, CSV export, gear profiles, saved telescope and camera setups, trip comparison, site lists, calendar exports and offline guides.
- Fixed a layout loop that could freeze Destination Sites. Opening My Horizon from the sidebar now starts on the Home horizon.
- Six Settings sections and a redesigned middle-click compact panel share the Observatory's controls and colours. Keyboard focus, narrow-window navigation and theme support have been updated.

## More reliable installation

As [@salmun-nister](https://github.com/salmun-nister) put it in [issue #3](https://github.com/shaggyrs6-netizen/omanova/issues/3), “the shell answers, just slowly”. Thanks for diagnosing the timeout and contributing the retry logic and tests in [PR #4](https://github.com/shaggyrs6-netizen/omanova/pull/4).

The installer now allows 20 seconds per attempt by default and tries up to three times. If Omarchy still hasn't confirmed the widget, follow the printed command to finish worker setup with your original login choice.

## Upgrading

Keep your existing observing data and settings. The redesign does not require a new profile, a change to login startup or the optional wallpaper. Close the Observatory after saving any draft. Use the [upgrade instructions](../README.md#upgrading-an-existing-installation) and reopen the window. If the bar still shows the previous interface, reload the Omarchy shell plugins as described there.

Conditions follows the shared night and location. The astronomy calendars use the active observing site. Check the location and date on each view when planning travel. Recheck weather, orbital age and dated comet coverage before heading out.
