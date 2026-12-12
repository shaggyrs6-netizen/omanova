from datetime import timedelta
import hashlib
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT))
from conditions import FORECAST_FIELDS
from worker import DEMO_NOW, forecast_key, read, write

state = ROOT/'.preview/field-trial'
if read(state/'snapshot.json',{}).get('demo') is not True:
    raise SystemExit('Samples only')
active = read(state / 'settings.json', {})
if not active:
    raise SystemExit('Generate the Nashville preview profiles first.')
active['weather'] = True
write(state / 'settings.json', active)
start = DEMO_NOW.replace(hour=0, minute=0)
keys = [forecast_key({'lat': 36.1627, 'lon': -86.7816}),
        forecast_key({'lat': 51.5074, 'lon': -.1278})]
for index, key in enumerate(keys):
    values = {'cloud_cover': 20 if not index else 85, 'cloud_cover_low': 12 if not index else 72,
              'cloud_cover_mid': 8, 'cloud_cover_high': 15, 'temperature_2m': 10,
              'dew_point_2m': 7 if not index else 9, 'relative_humidity_2m': 68 if not index else 95,
              'visibility': 20000 if not index else 4500, 'precipitation': 0, 'weather_code': 2,
              'wind_speed_10m': 8 if not index else 18, 'wind_speed_850hPa': 25 if not index else 65,
              'wind_speed_200hPa': 55 if not index else 132}
    hourly = {k: [values[k]] * 72 for k in FORECAST_FIELDS}
    hourly['time'] = [(start + timedelta(hours=i)).isoformat() for i in range(72)]
    # Give the two fixtures different skies and a visible change during the night.
    hourly['cloud_cover'][24:29] = ([26, 34, 48, 44, 28] if not index else [91, 92, 87, 81, 76])
    cache = {'key': key, 'fetched': (DEMO_NOW - timedelta(minutes=20)).isoformat(), 'data': {'hourly': hourly}}
    name = 'weather.json' if not index else 'trips/weather-' + hashlib.sha256(key.encode()).hexdigest()[:16] + '.json'
    (state / name).parent.mkdir(parents=True, exist_ok=True)
    write(state / name, cache)
