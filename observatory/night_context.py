"""Bounded, network-free night strip from the current snapshot and cached kernel."""
import argparse
import hashlib
import json
from contextlib import closing
from datetime import date, datetime, timedelta, UTC
from pathlib import Path
import sys
from zoneinfo import ZoneInfo

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from astronomy import iso, utc
from conditions import dew_risk, optical_context, weather_hours
from worker import read, write, forecast_key, DEMO_NOW
from observatory.trips.trips import night_bounds, system_zone
from observatory.trips.horizon import place_key


def cached_clouds(state, snapshot, now, trip_directory=None):
    if snapshot.get('settings', {}).get('weather') is not True:
        return {}, None, 'Weather downloads are off; cloud cover unknown.'
    key = forecast_key(snapshot['place'])
    if trip_directory is None:
        cache = read(state / 'weather.json', {})
    else:
        # Trip Planner binds this cache to the rounded forecast location in the filename.
        key_hash = hashlib.sha256(key.encode()).hexdigest()[:16]
        cache = read(trip_directory / f'weather-{key_hash}.json', {})
    try:
        fetched = utc(cache['fetched'])
        if (trip_directory is None and cache.get('key') != key) or not timedelta(0) <= now-fetched < timedelta(hours=6):
            raise ValueError('Expired or mismatched forecast')
        return weather_hours(cache['data']), iso(fetched), 'Cached hourly cloud cover; gaps stay unknown.'
    except (KeyError, ValueError, TypeError, OverflowError):
        return {}, None, 'Forecast missing, expired or for another location; cloud cover unknown.'


def build(state, snapshot, now=None, *, selection=None):
    from skyfield.api import load, load_file, wgs84
    from skyfield import almanac
    now = now or (DEMO_NOW if snapshot.get('demo') is True else datetime.now(UTC))
    active_place = snapshot.get('place')
    place = active_place
    source = 'active'
    requested_night = ''
    forecast_directory = None
    if selection is not None:
        from observatory.field.field import point
        from observing_context import trip_state
        source = selection['source']
        requested_night = selection['night']
        if source not in ('active', 'trip-home', 'trip-destination'):
            raise ValueError('Choose an observing location.')
        place, _ = point(source, snapshot.get('demo') is True, load_terrain=False)
        if source != 'active' and (not active_place or place_key(place) != place_key(active_place)):
            forecast_directory = trip_state()
    if not place:
        raise ValueError('Set an observing location to see the night strip.')
    zone = place.get('timezone') if selection is not None else system_zone()
    timezone = ZoneInfo(zone)
    local = now.astimezone(timezone)
    ts = load.timescale(builtin=True)
    with closing(load_file(str(ROOT / 'assets/de440s.bsp'))) as eph:
        observer = eph['earth'] + wgs84.latlon(place['lat'], place['lon'], elevation_m=place['elevation'])
        current_time = ts.from_datetime(now)
        sun_now = observer.at(current_time).observe(eph['sun']).apparent().altaz()[0].degrees
        day = date.fromisoformat(requested_night) if requested_night else local.date() - timedelta(days=int(local.hour < 12 and sun_now < -6))
        if requested_night and (day.isoformat() != requested_night or not 2000 <= day.year <= 2050):
            raise ValueError('Use YYYY-MM-DD, from 2000 to 2050.')
        start, end = night_bounds(day, zone)
        moon_time = current_time if selection is None else ts.from_datetime(start + (end - start) / 2)
        moon_fraction = float(almanac.fraction_illuminated(eph, 'moon', moon_time))
        moon_waxing = bool(almanac.moon_phase(eph, moon_time).degrees < 180)
        stamps = []
        at = start
        while at < end:
            stamps.append(at)
            at += timedelta(hours=1)
        times = ts.from_datetimes(stamps)
        sun = observer.at(times).observe(eph['sun']).apparent().altaz()[0].degrees
        moon = observer.at(times).observe(eph['moon']).apparent().altaz()[0].degrees
        forecast, fetched, note = cached_clouds(state, {**snapshot, 'place': place}, now, forecast_directory)
        rows = []
        for stamp, alt, lunar in zip(stamps, sun, moon):
            hour = stamp.replace(minute=0, second=0, microsecond=0)
            weather = forecast.get(hour, {})
            local_hour = stamp.astimezone(timezone)
            optical = optical_context(weather)
            rows.append({'time':iso(stamp), 'label':local_hour.strftime('%H:%M'),
                         'zoneAbbr':local_hour.tzname(),
                         'utcOffsetMinutes': int(local_hour.utcoffset().total_seconds() / 60),
                         'light':'daylight' if alt >= 0 else 'twilight' if alt > -18 else 'dark',
                         'moonUp': bool(lunar > 0),
                         'cloudLow': weather.get('cloud_cover_low'), 'cloudMid': weather.get('cloud_cover_mid'),
                         'cloudHigh': weather.get('cloud_cover_high'), **optical, 'dewRisk': dew_risk(weather)})
        t, up = almanac.find_discrete(ts.from_datetime(start), ts.from_datetime(end),
                                     almanac.sunrise_sunset(eph, wgs84.latlon(place['lat'], place['lon'], elevation_m=place['elevation'])))
        rises = [iso(v.utc_datetime()) for v, state in zip(t, up) if state]
        sets = [iso(v.utc_datetime()) for v, state in zip(t, up) if not state]
    hour = now.replace(minute=0, second=0, microsecond=0)
    quality = [{'time': iso(stamp), 'label': stamp.astimezone(ZoneInfo(zone)).strftime('%a %H:%M %Z'),
                **optical_context(forecast.get(stamp, {}))}
               for stamp in (hour + timedelta(hours=i) for i in range(24))] if fetched else []
    if fetched and not any(any(row[key] is not None for key in ('cloud', 'cloudLow', 'cloudMid', 'cloudHigh', 'seeing', 'transparency', 'dewRisk')) for row in rows):
        fetched = None
        note = 'No cached weather covers the selected night.'
    return {'location_id':active_place['id'] if active_place and source == 'active' else None,
            'nowOffset':int(local.utcoffset().total_seconds()/60), 'nowZone':local.tzname(),
            'source':source, 'placeName':place.get('name') if selection is not None else None,
            'sunsetLabel': utc(sets[0]).astimezone(timezone).strftime('%H:%M') if sets else None,
            'sunriseLabel': utc(rises[0]).astimezone(timezone).strftime('%H:%M') if rises else None, 'generated':iso(now), 'night':str(day), 'zone':zone,
            'start':iso(start), 'end':iso(end), 'sunset':sets[0] if sets else None,
            'sunrise':rises[0] if rises else None, 'hours':rows,
            'weatherFetched':fetched, 'weatherNote':note, 'opticalHours':quality,
            'moonFraction':moon_fraction, 'moonWaxing':moon_waxing,
            'basis':'Hourly Sun/Moon geometry and cached weather, not a visibility score. Active-location horizons are not applied to this strip.'}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--state', type=Path, required=True)
    parser.add_argument('--output', type=Path)
    parser.add_argument('--selection', action='store_true')
    args = parser.parse_args()
    try:
        snapshot = read(args.state/'snapshot.json', {})
        selection = None
        if args.selection:
            raw = sys.stdin.buffer.readline(1025)
            if not raw.endswith(b'\n') or len(raw) > 1024:
                raise ValueError('Expected a bounded night selection.')
            selection = json.loads(raw)
        result = build(args.state, snapshot, selection=selection)
        if args.output:
            write(args.output, result)
        else:
            print(json.dumps(result, allow_nan=False))
    except (OSError, ValueError, TypeError, KeyError, OverflowError):
        print('Night strip unavailable. Check location, cached forecast and local ephemeris.', file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
