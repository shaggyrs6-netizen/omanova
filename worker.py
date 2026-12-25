"""OMANOVA local worker and settings entry point."""
import argparse
from contextlib import closing, contextmanager
from datetime import UTC, datetime, timedelta
import errno
import socket
from http.client import IncompleteRead
import fcntl
import json
from math import ceil, isfinite
import os
from pathlib import Path
import ssl
import sys
import tempfile
import time
import subprocess
from urllib.error import HTTPError
from urllib.parse import urlencode
from urllib.request import HTTPRedirectHandler, HTTPSHandler, Request, build_opener
from uuid import uuid4

import certifi
from skyfield.api import load, load_file, wgs84

from astronomy import iso, predict, station_rows, utc
from observing_preferences import preferences, validate as validate_preferences
from runtime_identity import identity as runtime_identity
from conditions import FORECAST_FIELDS, classify, opportunities, weather_hours
from observatory.notifications.alerts import decision, deliver, sent_record

ROOT = Path(__file__).resolve().parent
STATIONS_URL = "https://celestrak.org/NORAD/elements/gp.php?GROUP=stations&FORMAT=JSON"
FORECAST_URL = "https://api.open-meteo.com/v1/forecast"
DEFAULT_STATE = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share") / "omasky"
DEMO_NOW = utc("2026-11-09T23:26Z")
EMPTY_SETTINGS = {"profiles": [], "active": None, "temporary": None, "weather": False, "online": False,
                  "alerts": False, "launches": False, "aurora": False, "distance_unit": "km", "observing": {}}
OPT_INS = ("online", "weather", "alerts", "launches", "aurora")
LOCATION_COMMANDS = {"save-stdin": "save", "temporary-stdin": "temporary"}


class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None


def get_json(url, *, max_bytes=524288):
    return json.loads(get_bytes(url, max_bytes=max_bytes))


def get_bytes(url, *, max_bytes):
    opener = build_opener(NoRedirect(), HTTPSHandler(context=ssl.create_default_context(cafile=certifi.where())))
    with opener.open(Request(url, headers={"User-Agent": "OMANOVA/0.1 local prototype"}), timeout=10) as reply:
        if reply.status != 200:
            raise HTTPError(url, reply.status, "Unexpected HTTP status", reply.headers, None)
        content = reply.read(max_bytes + 1)
    if len(content) > max_bytes:
        raise ValueError("Response exceeds size limit")
    return content


def read(path, default):
    try:
        with path.open("rb") as stream:
            content = stream.read(2097153)
        if len(content) <= 2097152:
            return json.loads(content)
    except (OSError, ValueError):
        pass
    return default


def write(path, data):
    with tempfile.NamedTemporaryFile(dir=path.parent, mode="w", encoding="utf-8", delete=False) as stream:
        temp = Path(stream.name)
        try:
            json.dump(data, stream, ensure_ascii=False, allow_nan=False, separators=(",", ":"))
            stream.flush()
            os.fsync(stream.fileno())
            os.replace(temp, path)
        finally:
            temp.unlink(missing_ok=True)


@contextmanager
def lock(state):
    state.mkdir(mode=0o700, parents=True, exist_ok=True)
    with (state / "worker.lock").open("a") as stream:
        fcntl.flock(stream, fcntl.LOCK_EX)
        yield


def settings_at(state):
    data = read(state / "settings.json", {})
    if not isinstance(data, dict):
        data = {}
    settings = {**EMPTY_SETTINGS, **{key: data[key] for key in EMPTY_SETTINGS if key in data}}
    settings.update({key: settings[key] is True for key in OPT_INS})
    settings["observing"] = preferences(settings)
    return settings


def location(settings):
    return settings["temporary"] or next(
        (place for place in settings["profiles"] if place["id"] == settings["active"]), None)


def apply_settings(settings, command, values):
    if command in ("save", "temporary"):
        name, lat, lon, elevation = values
        name = " ".join(name.split())
        try:
            lat, lon, elevation = float(lat), float(lon), float(elevation or 0)
        except ValueError:
            raise ValueError("Enter valid coordinates and elevation") from None
        if not name or len(name) > 48 or not all(map(isfinite, (lat, lon, elevation))):
            raise ValueError("Enter a name and finite coordinates")
        if not (-90 <= lat <= 90 and -180 <= lon <= 180 and -500 <= elevation <= 9000):
            raise ValueError("Check latitude, longitude and elevation ranges")
        existing = next((p for p in settings["profiles"] if p["name"].casefold() == name.casefold()), None)
        if command == "save" and existing and any(
                existing[key] != value for key, value in (("lat", lat), ("lon", lon), ("elevation", elevation))):
            raise ValueError("That name is already saved. Use a different name or a temporary location.")
        place = existing if command == "save" and existing else {
            "id": uuid4().hex, "name": name, "lat": lat, "lon": lon, "elevation": elevation}
        if command == "temporary":
            settings["temporary"] = place
        else:
            if not existing:
                if len(settings["profiles"]) >= 20:
                    raise ValueError("Saved location limit reached")
                settings["profiles"] = [*settings["profiles"], place]
            settings["active"], settings["temporary"] = place["id"], None
    elif command == "use":
        if not any(p["id"] == values[0] for p in settings["profiles"]):
            raise ValueError("Unknown saved location")
        settings["active"], settings["temporary"] = values[0], None
    elif command in OPT_INS:
        settings[command] = values[0] == "on"
    elif command == "distance-unit":
        if values[0] not in ("km", "mi"):
            raise ValueError("Choose kilometres or miles")
        settings["distance_unit"] = values[0]


def forecast_key(place):
    return f"{place['lat']:.2f},{place['lon']:.2f}"


def retry_after(headers, now):
    value = headers.get("Retry-After", "") if headers else ""
    if value.isascii() and value.isdigit() and len(value) <= 9:
        return timedelta(seconds=int(value))
    if value:
        from email.utils import parsedate_to_datetime
        try:
            return max(timedelta(0), parsedate_to_datetime(value) - now)
        except (TypeError, ValueError, OverflowError):
            pass
    return timedelta(0)


def failure_detail(exc):
    """Return safe diagnostics without request URLs, coordinates or server text."""
    reason = getattr(exc, "reason", exc)
    if isinstance(reason, socket.gaierror):
        return "Network name lookup failed", True
    if isinstance(reason, OSError) and reason.errno in {
            errno.ENETUNREACH, errno.EHOSTUNREACH, errno.ECONNREFUSED, errno.ENETDOWN}:
        return "Network connection unavailable", True
    if isinstance(reason, TimeoutError):
        return "Connection timed out", False
    if isinstance(reason, ssl.SSLError):
        return "Secure connection failed", False
    if isinstance(reason, (OSError, IncompleteRead)):
        return "Download interrupted", False
    return "Response failed validation", False


def retry_delay(cache, normal):
    # Only reached after a transient failure. Persist across worker restarts.
    steps = (1, 5, 15, 30, 60)
    count = cache.get("retryCount", 0)
    if type(count) is not int or count < 0:
        count = 0
    cache["retryCount"] = min(count + 1, len(steps))
    return min(normal, timedelta(minutes=steps[count])) if count < len(steps) else normal


def update_source(cache, now, period, fetch, validate, *, stop_on_http=False, recovery=None):
    if cache.get("blocked"):
        return
    try:
        if cache.get("next") and utc(cache["next"]) > now:
            return
    except (TypeError, ValueError):
        pass
    try:
        data = fetch()
        validate(data)
    except HTTPError as exc:
        cache["error"] = f"HTTP {exc.code}"
        exc.close()
        if stop_on_http:
            cache["blocked"] = True
            return
        if recovery == "weather" and exc.code in (408, 500, 502, 503, 504):
            period = retry_delay(cache, period)
        period = max(period, retry_after(exc.headers, now))
    except (OSError, IncompleteRead, ValueError, TypeError, KeyError, OverflowError) as exc:
        cache["error"], before_connection = failure_detail(exc)
        # A timeout after connecting may already have consumed an orbital request.
        if ((recovery == "orbit" and before_connection) or
                (recovery == "weather" and isinstance(exc, (OSError, IncompleteRead))
                 and not isinstance(getattr(exc, "reason", exc), ssl.SSLError))):
            period = retry_delay(cache, period)
    else:
        cache.pop("retryCount", None)
        cache.update(data=data, fetched=iso(now), error="")
    cache["next"] = iso(now + period)


ORBITAL_PAUSE = "celestrak-pause.json"
SERVER_COOLDOWN = timedelta(minutes=15)


@contextmanager
def orbital_guard(state):
    # Separate from the worker/cache locks. Callers can hold one of those
    # while entering this guard; this guard never takes those locks.
    state.mkdir(mode=0o700, parents=True, exist_ok=True)
    with (state / "celestrak.lock").open("a") as stream:
        fcntl.flock(stream, fcntl.LOCK_EX)
        yield


def orbital_pause(state):
    return read(state / ORBITAL_PAUSE, {})


def orbital_feed(state, cache, now, fetch, validate, source):
    """Serialize CelesTrak requests and pause the provider on any HTTP error."""
    def checked_fetch():
        started = time.monotonic()
        try:
            return fetch()
        except HTTPError as exc:
            stopped = now + timedelta(seconds=ceil(time.monotonic() - started))
            minimum = SERVER_COOLDOWN if exc.code >= 500 else timedelta(0)
            cache["blocked"] = True
            write(state / ORBITAL_PAUSE, {
                "paused": True, "error": f"HTTP {exc.code}", "source": source,
                "resumeAfter": iso(stopped + max(minimum, retry_after(exc.headers, stopped))),
            })
            raise

    with orbital_guard(state):
        pause = orbital_pause(state)
        if pause.get("paused"):
            return
        if cache.get("blocked"):
            if not pause.get("resumed"):
                error = cache.get("error") or "Earlier HTTP error"
                # Earlier versions did not record when the request failed.
                wait = SERVER_COOLDOWN if error.startswith("HTTP 5") else timedelta(0)
                write(state / ORBITAL_PAUSE, {
                    "paused": True, "error": error, "source": source,
                    "resumeAfter": iso(now + wait),
                })
                return
            cache.pop("blocked", None)
            cache.pop("next", None)
        update_source(cache, now, timedelta(hours=2), checked_fetch, validate, recovery="orbit")


def resume_orbit_downloads(state, now):
    with orbital_guard(state):
        pause = orbital_pause(state)
        if not pause.get("paused"):
            return
        try:
            until = utc(pause["resumeAfter"])
        except (KeyError, TypeError, ValueError):
            raise ValueError("Could not read the orbital pause. Check the local cache.") from None
        if now < until:
            raise ValueError("CelesTrak cooldown is still active. Try again after the time shown in Downloads.")
        write(state / ORBITAL_PAUSE, {"resumed": iso(now)})


def build_snapshot(state, fixture=False):
    now = DEMO_NOW if fixture else datetime.now(UTC)
    settings = settings_at(state)
    place = location(settings)
    orbit_path, weather_path = state / "orbit.json", state / "weather.json"
    orbit, weather = read(orbit_path, {}), read(weather_path, {})
    if not isinstance(orbit, dict):
        orbit = {}
    if not isinstance(weather, dict):
        weather = {}
    events, hours = [], {}
    ts = load.timescale(builtin=True)
    if fixture:
        orbit = {"data": read(ROOT / "tests/fixtures/stations.json", [])}
    elif settings["online"] and place:
        before = orbit.copy()
        orbital_feed(state, orbit, now, lambda: get_json(STATIONS_URL),
                     lambda data: station_rows(data, ts), "Space stations")
        if orbit != before:
            write(orbit_path, orbit)

    if place and settings["weather"]:
        key = forecast_key(place)
        if weather.get("key") != key:
            weather = {"key": key}
        if settings["online"] and not fixture:
            lat, lon = key.split(",")
            query = urlencode({"latitude": lat, "longitude": lon, "hourly": ",".join(FORECAST_FIELDS),
                               "timezone": "GMT", "forecast_days": 9})
            before = weather.copy()
            update_source(weather, now, timedelta(hours=3), lambda: get_json(f"{FORECAST_URL}?{query}"),
                          weather_hours, recovery="weather")
            if weather != before:
                write(weather_path, weather)
        if weather.get("data"):
            try:
                hours = weather_hours(weather["data"])
            except (ValueError, TypeError, KeyError):
                weather["error"] = "Cached forecast invalid"

    epochs = {}
    status = "Set a manual observing location"
    if place:
        status = "Enable orbital downloads or load a fixture" if not settings["online"] else "Waiting for orbital elements"
        if orbit.get("error"):
            status = f"Orbital refresh paused · {orbit['error']}" if orbit.get("blocked") else f"Orbital refresh · {orbit['error']}"
        if orbit.get("data"):
            try:
                epochs = {str(key):iso(utc(row["EPOCH"])) for key,row in station_rows(orbit["data"],ts).items()}
                with closing(load_file(str(ROOT / "assets/de440s.bsp"))) as eph:
                    events = predict(orbit["data"], ts, eph, place, now)
                if not orbit.get("error"):
                    status = "Predictions ready" if events else "No passes with usable elements in the next three days"
            except (OSError, ValueError, TypeError, KeyError, OverflowError):
                status = "Check the ephemeris and orbital cache"
    pause = {} if fixture else orbital_pause(state)
    if pause.get("paused") and settings["online"]:
        status = f"Orbital refresh paused · {pause['error']}"
    for event in events:
        for window in event["windows"]:
            window["conditions"] = classify(window, hours, weather.get("fetched"), now, settings["weather"])
    snapshot = {"schema_version": 1, "generated": iso(now), "demo": fixture, "status": status,
                "runtime": runtime_identity(),
                "place": place, "settings": settings, "orbit_fetched": orbit.get("fetched"), "stationEpochs": epochs,
                "orbitalPause": pause if pause.get("paused") else None,
                "orbit_error": orbit.get("error", "") if settings["online"] else "",
                "orbit_next": orbit.get("next") if not pause.get("paused") else None,
                "weather_next": weather.get("next") if settings["weather"] else None,
                "weather_fetched": weather.get("fetched") if hours else None,
                "weather_error": weather.get("error", "") if settings["weather"] else "",
                "events": events, "candidates": opportunities(events, now)}
    write(state / "snapshot.json", snapshot)
    return snapshot


def schedule_planner(state, fixture):
    global planner_process, planner_started
    if planner_process is not None and planner_process.poll() is None:
        if time.monotonic() - planner_started > 180:
            planner_process.terminate()
        return
    command = [sys.executable, str(ROOT / "planner.py"), "--state", str(state)]
    if fixture: command.append("--fixture")
    planner_started = time.monotonic()
    planner_process = subprocess.Popen(command, stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL, env={**os.environ, "OPENBLAS_NUM_THREADS": "1"})


planner_process = None
planner_started = 0


def dark_at(place, start, look):
    try:
        with closing(load_file(str(ROOT / "assets/de440s.bsp"))) as eph:
            observer = eph["earth"] + wgs84.latlon(place["lat"], place["lon"], elevation_m=place["elevation"])
            times = load.timescale(builtin=True).from_datetimes([start, look])
            altitude = observer.at(times).observe(eph["sun"]).apparent().altaz()[0].degrees
            return bool((altitude <= -18).all())
    except (OSError, KeyError, ValueError, TypeError):
        return False


def check_observing_alerts(state, snapshot, now):
    if snapshot["demo"] or snapshot["settings"].get("alerts") is not True:
        return
    plan = read(state / "planner.json", {})
    if (not plan.get("generated") or not snapshot.get("place")
            or plan.get("location_id") != snapshot["place"]["id"]
            or not timedelta(0) <= now - utc(plan["generated"]) < timedelta(minutes=3)):
        return
    from planner import assess
    from observatory.notifications.planner_alerts import eligible, record, deliver as deliver_planned
    rows, _ = assess(plan.get("events", []), snapshot, read(state / "weather.json", {}), now,
                     plan.get("geometry_generated", plan["generated"]))
    ledger = state / "observing-alerts.json"
    history = read(ledger, [])
    if not isinstance(history, list): return
    # Respect alerts already sent by an older station-only worker.
    legacy = read(state / "station-alerts.json", [])
    if isinstance(legacy, list):
        for sent in legacy:
            if isinstance(sent, dict) and all(key in sent for key in ("station", "location", "rise", "set")):
                history.append({"kind":"station", "object_id":str(sent["station"]),
                    "location":sent["location"], "start":sent["rise"], "end":sent["set"]})
    location_id = snapshot["place"]["id"]
    clear_sky = preferences(snapshot["settings"])["clear_sky_only"]
    for row in rows:
        if eligible(row, snapshot["settings"], now, history, location_id,
                    dark=lambda start, look: dark_at(snapshot["place"], start, look)):
            minutes = ceil((utc(row["start"]) - now).total_seconds() / 60)
            if deliver_planned(row, minutes, clear_sky=clear_sky):
                history.append(record(row, location_id))
                history = [r for r in history if isinstance(r, dict) and r.get("end") and utc(r["end"]) > now - timedelta(days=7)][-1000:]
                write(ledger, history)


def check_station_alerts(state, snapshot, now, notify=deliver):
    if snapshot["demo"] or snapshot["settings"].get("alerts") is not True:
        return
    ledger = state / "station-alerts.json"
    history = read(ledger, [])
    if not isinstance(history, list):
        return
    for event in snapshot["events"]:
        for window in event["windows"]:
            if decision(event, window, now, True, history):
                continue
            minutes = ceil((utc(window["start"]["time"]) - now).total_seconds() / 60)
            if notify(event, window, minutes):
                history = [record for record in history if utc(record["set"]) > now - timedelta(days=2)]
                history.append(sent_record(event))
                write(ledger, history)


def week_receipts(folder, now, keys):
    """Claim opt-in briefing/alert keys once per local day, including after wake."""
    with lock(folder):
        path = folder / 'week-receipts.json'
        today = now.date().isoformat()
        data = read(path, {})
        previous = data.get('keys', []) if data.get('day') == today else []
        pending = [item for item in dict.fromkeys(keys) if item not in previous]
        if pending:
            write(path, {'day': today, 'keys': (previous + pending)[-100:]})
        return pending


def watch(state, fixture):
    retry_delay = 15
    previous_feeds = None
    while True:
        try:
            with lock(state):
                snapshot = build_snapshot(state, fixture)
                if not fixture:
                    check_observing_alerts(state, snapshot, datetime.now(UTC))
            feeds = (snapshot.get("orbit_error"), snapshot.get("weather_error"))
            if feeds != previous_feeds:
                for index, name in enumerate(("orbit", "weather")):
                    if feeds[index] and (not previous_feeds or feeds[index] != previous_feeds[index]):
                        print(f"{name}: {feeds[index]} · next: {snapshot.get(name + '_next') or 'manual'}", flush=True)
                    elif previous_feeds and previous_feeds[index] and not feeds[index]:
                        print(f"{name}: error cleared", flush=True)
                previous_feeds = feeds
            schedule_planner(state, fixture)
            print(snapshot["status"], flush=True)
        except (OSError, ValueError) as exc:
            print(f"Refresh failed: {exc}. Retrying in {retry_delay} seconds.",
                  file=sys.stderr, flush=True)
            time.sleep(retry_delay)
            retry_delay = min(retry_delay * 2, 300)
        else:
            retry_delay = 15
            time.sleep(60)


def read_location(stream):
    line = stream.readline(2049)
    if len(line) > 2048 or not line.endswith(b"\n"):
        raise ValueError("Expected one location record on standard input")
    try:
        values = json.loads(line)
    except (ValueError, UnicodeError):
        raise ValueError("Invalid location record") from None
    if not isinstance(values, list) or len(values) != 4 or not all(isinstance(value, str) for value in values):
        raise ValueError("Expected a location name, latitude, longitude and elevation")
    return values


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--state", type=Path, default=DEFAULT_STATE)
    parser.add_argument("--fixture", action="store_true", help="Use frozen elements and never fetch")
    commands = parser.add_subparsers(dest="command", required=True)
    for command in ("refresh", "watch", "demo", "resume-orbits", "runtime-info"):
        commands.add_parser(command)
    for command in LOCATION_COMMANDS:
        commands.add_parser(command, help="Read location fields as one JSON line on standard input")
    commands.add_parser("use").add_argument("id")
    for command in OPT_INS:
        commands.add_parser(command).add_argument("value", choices=("on", "off"))
    commands.add_parser("preferences-stdin", help="Read observing preferences as JSON on standard input")
    commands.add_parser("distance-unit").add_argument("value", choices=("km", "mi"))
    args = parser.parse_args()
    if args.command == "runtime-info":
        print(json.dumps(runtime_identity()))
        return 0
    if args.command == "demo" and not args.fixture:
        parser.error("demo requires --fixture and a separate preview state directory")
    if args.fixture and args.state.resolve() == DEFAULT_STATE.resolve():
        parser.error("--fixture requires a separate --state directory")
    os.umask(0o077)
    try:
        if args.command == "watch":
            args.state.mkdir(mode=0o700, parents=True, exist_ok=True)
            with (args.state / "watch.lock").open("a") as running:
                try:
                    fcntl.flock(running, fcntl.LOCK_EX | fcntl.LOCK_NB)
                except BlockingIOError:
                    print("A worker is already watching this state directory.", file=sys.stderr)
                    return 75
                watch(args.state, args.fixture)
            return 0
        if args.command == "preferences-stdin":
            raw = sys.stdin.buffer.readline(8193)
            if len(raw)>8192 or not raw.endswith(b"\n"):
                raise ValueError("Expected one bounded preferences record")
            try:
                changes = validate_preferences(json.loads(raw))
            except (TypeError, UnicodeError, json.JSONDecodeError):
                raise ValueError("Invalid observing preferences") from None
        if args.command in LOCATION_COMMANDS:
            location_fields = read_location(sys.stdin.buffer)
        with lock(args.state):
            settings = settings_at(args.state)
            if args.command == "preferences-stdin":
                settings["observing"] = {**preferences(settings), **changes}
                write(args.state / "settings.json", settings)
                snapshot = read(args.state / "snapshot.json", {})
                if isinstance(snapshot, dict) and isinstance(snapshot.get("settings"), dict):
                    snapshot["settings"]["observing"] = settings["observing"]
                    write(args.state / "snapshot.json", snapshot)
                return 0
            if args.command == "demo" and not location(settings):
                apply_settings(settings, "save", ("Nashville demo", "36.1627", "-86.7816", "0"))
                apply_settings(settings, "save", ("Sydney demo", "-33.87", "151.21", "0"))
                apply_settings(settings, "use", (settings["profiles"][0]["id"],))
                write(args.state / "settings.json", settings)
            elif args.command == "resume-orbits":
                if args.fixture or not settings["online"]:
                    raise ValueError("Enable orbital downloads before resuming CelesTrak.")
                resume_orbit_downloads(args.state, datetime.now(UTC))
            elif args.command not in ("refresh", "demo"):
                if args.command in LOCATION_COMMANDS:
                    apply_settings(settings, LOCATION_COMMANDS[args.command], location_fields)
                else:
                    values = (args.id if args.command == "use" else args.value,)
                    apply_settings(settings, args.command, values)
                write(args.state / "settings.json", settings)
                if args.command == "distance-unit":
                    path = args.state / "snapshot.json"
                    snapshot = read(path, {})
                    if isinstance(snapshot, dict) and isinstance(snapshot.get("settings"), dict):
                        snapshot["settings"]["distance_unit"] = settings["distance_unit"]
                        write(path, snapshot)
                    return 0
            snapshot = build_snapshot(args.state, args.fixture)
            print(snapshot["status"], flush=True)
        return 0
    except (OSError, ValueError) as exc:
        print(str(exc), file=sys.stderr)
        return 1
    except KeyboardInterrupt:
        return 0


if __name__ == "__main__":
    sys.exit(main())
