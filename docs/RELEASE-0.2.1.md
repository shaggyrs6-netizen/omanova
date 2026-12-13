# OMANOVA 0.2.1 · Mission Control icon fix

If you saw words such as `dashboard` or `search` in place of icons after upgrading to 0.2.0, this update fixes that. **You no longer need to install `ttf-material-symbols-variable`.** If you already have it, leave it in place.

OMANOVA now includes 42 vector icons for navigation, search, observing conditions and other controls. They follow your theme and observing mode. Unknown icon names display a small star so they cannot spill over neighbouring controls.

Thanks to [@devcircus](https://github.com/devcircus) for reporting [issue #5](https://github.com/shaggyrs6-netizen/omanova/issues/5) and identifying the missing font.

## Updating

Save any drafts, then follow the [upgrade instructions](../README.md#upgrading-an-existing-installation). If you still see the previous interface, reload the Omarchy shell as described there. No new settings or changes to login startup are required.

## Verification

Checked Tonight, Conditions, Settings, Sky Finder, the collapsed sidebar and red observing mode in an isolated desktop with Material Symbols unavailable. All 42 icons and the fallback rendered without the font.

[Mission Control gallery](SCREENSHOTS-0.2.0.md) · [Icon credits and licence](../DATA-SOURCES.md)
