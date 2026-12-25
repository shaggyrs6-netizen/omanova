.pragma library
function select(rows, now, stale, interests, match, end) {
    if(stale || !Number.isFinite(now)) return [];
    const eligible = rows.filter(r => r.recommended && r.visibility === "possible" &&
        Number.isFinite(Date.parse(r.end)) && Date.parse(r.end)>now &&
        Date.parse(r.start)<end && interests.includes(r.kind) && match(r));
    eligible.sort((a,b) => b.score-a.score || Date.parse(a.start)-Date.parse(b.start));
    if(!eligible.length) return [];
    const first=eligible.shift();
    eligible.sort((a,b) => Date.parse(a.start)-Date.parse(b.start) || b.score-a.score);
    return [first].concat(eligible).slice(0,5);
}
function orbitStatus(data, now) {
    if (!data || data.demo || !data.place) return "";
    if (data.settings?.online && data.orbitalPause?.paused) return "Orbits paused";
    if (data.stationEpochs) {
        const ages = ["25544", "48274"].map(id => (now-Date.parse(data.stationEpochs[id]))/3600000);
        if (ages.some(age => !Number.isFinite(age))) return data.settings?.online ? "Orbits missing" : "Orbits off";
        if (ages.some(age => age < -6)) return "Orbit time invalid";
        if (ages.some(age => age > 48)) return "Orbits stale";
    }
    if (data.settings?.online && data.orbit_error) return "Orbit update failed";
    return "";
}
function runtimeStatus(data, now, fixture) {
    if(fixture) return "Sample data";
    if(!data) return "Waiting for worker data";
    const age=now-Date.parse(data.generated);
    if(!Number.isFinite(age)) return "Snapshot time invalid";
    if(age<0) return "Snapshot clock mismatch";
    if(age>180000) return "Snapshot stale · check worker";
    return orbitStatus(data, now) || "Snapshot current";
}
function sameBuild(a,b) {
    if(!a || !b) return null;
    return a.version===b.version && a.build===b.build &&
        (!a.revision || !b.revision || a.revision===b.revision);
}

function hasLowCloud(hour, weatherCurrent) {
    return weatherCurrent && Number.isFinite(hour.cloud) && hour.cloud >= 0 && hour.cloud <= 30;
}

function isDarkLowCloud(hour, weatherCurrent) {
    return hour.light === "dark" && hour.moonUp === false && hasLowCloud(hour, weatherCurrent);
}

function brief(picks, strip, now, stale, weatherCurrent) {
    if (stale) return {status: "Stale data · check the worker before planning", summary: "", window: "", dew: ""};
    if (picks.length) {
        const best = picks[0];
        const label = best.conditions?.label;
        const weather = weatherCurrent && ["Favourable", "Mixed"].includes(label)
            ? label + " forecast" : "Forecast uncertain";
        return {
            status: weather === "Favourable forecast" ? "Worth a look" : "Potential viewing",
            summary: best.name + " · " + weather,
            window: new Date(best.start).getTime() <= now ? "Ongoing until" : "Suggested window",
            start: best.start, end: best.end, safety: best.safety || "",
            direction: best.look?.direction || "", elevation: best.look?.el,
            dew: weatherCurrent ? best.conditions?.dewRisk || "" : ""
        };
    }
    const hours = strip?.hours || [];
    const clear = hours.find(hour => Date.parse(hour.time) >= now && isDarkLowCloud(hour, weatherCurrent));
    if (clear) return {status: "A dark, low-cloud hour", summary: "Moon below the horizon · no matching target suggested",
        window: "From", start: clear.time, dew: clear.dewRisk || ""};
    return {status: "No current observing pick", summary: weatherCurrent ? "Explore all events and check their conditions."
        : "Forecast unavailable · explore all events for geometry and timing.", window: "", dew: ""};
}

function nightOutlook(snapshot, strip, now, stale) {
    if (!snapshot)
        return { label: "Waiting for data", shortLabel: "Wait", detail: "Start the OMANOVA worker for a local outlook." };
    if (stale)
        return { label: "Data stale", shortLabel: "Stale", detail: "Night outlook withheld until the worker updates." };
    if (!snapshot.place)
        return { label: "Set location", shortLabel: "Setup", detail: "Choose an observing location in Settings." };

    const age = now - Date.parse(strip?.generated);
    const end = Date.parse(strip?.end);
    if (strip?.location_id !== snapshot.place.id || !Array.isArray(strip.hours) ||
            !(age >= 0 && age < 180000) || !(end > now))
        return { label: "Sky outlook pending", shortLabel: "Wait", detail: "Waiting for the current night at this location." };

    const forecastAge = now - Date.parse(strip.weatherFetched);
    const weatherOn = snapshot.settings?.weather === true;
    const forecastCurrent = weatherOn && forecastAge >= 0 && forecastAge < 21600000;
    // Retain the current hourly sample until the next hour starts.
    const hours = strip.hours.filter(hour => {
        const time = Date.parse(hour.time);
        return time > now - 3600000 && time < end;
    });
    const dark = hours.filter(hour => hour.light === "dark");
    const cloudKnown = hour => forecastCurrent && Number.isFinite(hour.cloud) && hour.cloud >= 0 && hour.cloud <= 100;
    const forecastDetail = weatherOn ? "Cloud forecast missing, expired or incomplete." : "Weather downloads are off.";
    const basis = "Hourly estimate in system time. Local obstructions can affect what you see.";

    if (!dark.length) {
        const label = hours.length ? "No dark hours left" : "Next night pending";
        return { label, shortLabel: hours.length ? "Light" : "Wait",
            detail: hours.length ? "No astronomical darkness in the remaining hourly samples. " + basis
                                 : "Waiting for the next night’s outlook." };
    }

    // Share the same low-cloud and Moon threshold as the Observatory brief.
    const lowCloud = dark.find(hour => isDarkLowCloud(hour, cloudKnown(hour)));
    const timeLabel = hour => Date.parse(hour.time) < now ? "" : " · " + hour.label;
    if (lowCloud)
        return { label: "Dark & low cloud" + timeLabel(lowCloud), shortLabel: "Dark",
            detail: "Moon below the horizon · " + Math.round(lowCloud.cloud) + "% cloud forecast. " + basis };

    const moonUp = dark.every(hour => hour.moonUp === true);
    if (moonUp && dark.every(hour => hasLowCloud(hour, forecastCurrent)))
        return { label: "Low cloud · Moon up", shortLabel: "Moon",
            detail: "At most 30% cloud forecast in all remaining dark samples. Moon above the horizon. " + basis };

    const moonDown = dark.find(hour => hour.moonUp === false);
    const moonDetail = moonUp ? "Moon up in the remaining dark samples. "
        : moonDown ? "Moon below the horizon in the " + moonDown.label + " hourly sample. "
                   : "Moon position unknown. ";
    if (dark.every(hour => cloudKnown(hour) && hour.cloud >= 70))
        return { label: "Cloudy dark hours", shortLabel: "Cloud",
            detail: "At least 70% cloud forecast in all remaining dark samples. " + moonDetail + basis };

    const detail = moonDetail + (dark.every(cloudKnown) ? "Check the hourly cloud forecast in Observatory. " : forecastDetail + " ") + basis;
    if (moonUp)
        return { label: "Moon up in dark hours", shortLabel: "Moon", detail };
    const qualifier = dark.every(cloudKnown) ? " · Check clouds" : weatherOn ? " · Clouds unknown" : " · Weather off";
    return { label: "Dark" + timeLabel(dark[0]) + qualifier, shortLabel: "Dark", detail };
}

// A countdown describes pass geometry. It never promotes a pass to a recommendation.
function nextIss(events, now, stale, observing, idle = false) {
    if (stale || !Number.isFinite(now) || (observing && !observing.interests?.includes("station"))) return null;
    let result = null;
    for (const event of events) {
        if (event.source_id !== 25544 || event.confidence === "Stale orbit") continue;
        for (const window of event.windows || []) {
            const start = Date.parse(window.start?.time), end = Date.parse(window.end?.time);
            if (!(start < end && end > now && (idle || start <= now + 86400000)) ||
                !(window.peak?.el >= (observing?.minimum_elevation ?? 10)) ||
                (result && start >= result.start)) continue;
            const age = now - Date.parse(window.conditions?.fetched);
            const label = age >= 0 && age < 21600000 ? window.conditions.label : "Uncertain";
            result = {event, window, start, label};
        }
    }
    return result;
}

function briefTiming(brief, strip, now) {
    if (!brief.start || !strip) return "";
    function local(value) {
        const time = Date.parse(value);
        const hour = strip.hours.find(h => Date.parse(h.time) <= time && time < Date.parse(h.time)+3600000);
        if (!hour || !Number.isFinite(hour.utcOffsetMinutes)) return null;
        const iso = new Date(time+hour.utcOffsetMinutes*60000).toISOString();
        return {day:iso.slice(0,10), clock:iso.slice(11,16), zone:hour.zoneAbbr || strip.zone};
    }
    const start = local(brief.start), end = local(brief.end);
    const current = local(new Date(now).toISOString());
    if (start && end && start.day === end.day && start.zone === end.zone && Date.parse(brief.start)>now) {
        const date = current?.day === start.day ? "" : start.day+" ";
        const range = start.clock === end.clock ? start.clock : start.clock+"–"+end.clock;
        return brief.window+" "+date+range+" "+end.zone;
    }
    function stamp(value, reference) {
        const point = local(value);
        if (!point) return new Date(value).toISOString().slice(0,16).replace("T"," ")+" UTC";
        return (reference?.day === point.day ? "" : point.day+" ")+point.clock+" "+point.zone;
    }
    if (brief.end && Date.parse(brief.start)<=now) return "Ongoing until "+stamp(brief.end,current);
    return brief.window+" "+stamp(brief.start,current)+(brief.end ? " – "+stamp(brief.end,start) : "");
}

// Fetch age is separate from the age of each station's orbital elements.
function downloadStatus(data, now, stale, weather, format) {
    const prefs = data?.settings || {};
    const info = (text, warning=false) => ({text, warning});
    if (!data) return info("Waiting for worker data");
    if (data.demo) return info("Sample data · downloads off");
    if (weather && !prefs.weather) return info("Weather off");
    if (!prefs.online) return info("Downloads off");
    if (!data.place) return info("Set an observing location");
    const key = weather ? "weather" : "orbit";
    const fetched = Date.parse(data[key+"_fetched"]);
    const next = Date.parse(data[key+"_next"]);
    const age = now - fetched;
    const expired = weather && age >= 6*3600000;
    const invalid = !Number.isFinite(age) || age < 0;
    let text = invalid ? "No usable download time" : "Downloaded " + format(fetched);
    if (expired) text += " · forecast expired";
    if (stale) return info(text+" · check worker",true);
    if (!weather && data.orbitalPause?.paused) return info(text+" · manual resume required",true);
    const error = data[key+"_error"];
    if (error) text += " · "+error;
    if (Number.isFinite(next))
        text += next <= now ? " · update due" : (error ? " · retry after " : " · next check after ")+format(next);
    return info(text, invalid || expired || !!error);
}
