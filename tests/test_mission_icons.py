"""Icon rendering must not depend on the user's font packages (issue #5)."""
import json
from pathlib import Path
import re
import unittest


ROOT = Path(__file__).resolve().parents[1]
COMPONENTS = ROOT / 'qml' / 'Omanova'


class MissionIconTests(unittest.TestCase):
    def test_no_system_symbol_font(self):
        for folder in (ROOT / 'observatory', COMPONENTS, ROOT):
            files = folder.glob('*.qml') if folder == ROOT else folder.rglob('*.qml')
            for path in files:
                self.assertNotIn('Material Symbols', path.read_text(), str(path))

    def test_bundled_paths(self):
        source = (COMPONENTS / 'IconPaths.js').read_text()
        paths = json.loads(source.partition('var paths = ')[2])
        bar = (ROOT / 'observatory/MissionBar.qml').read_text()
        rail = json.loads(re.search(r'model: (\[\[.*\]\])', bar)[1])
        expected = {row[2] for row in rail if row[2]}
        expected.update("""
            apps nightlight settings search cloud wb_twilight light_mode dark_mode
            check arrow_downward navigation star orbit grain blur_on linear_scale
            satellite_alt offline_pin edit_note flare visibility photo_camera
            explore contrast location_on download notifications palette wallpaper
            system_update_alt
        """.split())
        self.assertFalse(expected - paths.keys(), expected - paths.keys())
        for name, path in paths.items():
            self.assertRegex(path, r'^M[-.0-9 MLHVQCSTAZ]+Z$', name)
        self.assertIn('Apache License', (COMPONENTS / 'MATERIAL-SYMBOLS-LICENSE.txt').read_text())
