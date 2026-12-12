# Plan My Night and Field Mode · local trial

Run `./preview-session` from this checkout with the existing runtime prerequisites.
The launcher uses isolated sample data under `.preview/field-trial`. It opens on
the Nashville sample night of 9 November 2026. This is a simulated observing
session. No commands go to a telescope, camera or the live worker.

Choose a session length or a custom local start and finish within a noon-to-noon
night. A repeated or missing local time at a clock change is rejected. The
planner prioritises eligible station events and searches a starter list of
bright stars, planets, Moon, deep-sky objects and saved targets. It uses
five-minute samples for flexible stops. Scores use altitude, ease, selected
kit, forecast cloud, Moon glare and saved picks. The Nashville sample includes
illustrative skyline sectors. A missed target at the same place can get a
retry preference in low cloud above 35 degrees.

Select a row for its direction and skyline. Toggle the tick to include or
omit a stop. Add to My Night preserves previous picks and uses the usual
best-time calculation. Save offline keeps the scheduled slots in sample cards.

Start Field Mode to rehearse in red at ten times normal speed. Each action
jumps to the start of the next selected stop. Seen and missed actions record
a sample observation at the suggested viewing time. Skip adds no log entry.
Escape returns to the plan. Voice starts off. Local speech needs Flite and
pw-play. The developer trial can use an isolated copy of Flite under
`.preview/lab/speech/usr`. No voice package is bundled or fetched at startup.

This trial does not enable live scheduling. Remaining work includes live
clock and freshness checks, richer observing records with optical setups,
seeing and photos, and outdoor pointing and audio checks.
