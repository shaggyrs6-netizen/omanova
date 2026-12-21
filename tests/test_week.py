import unittest
from tempfile import TemporaryDirectory
from pathlib import Path
from observatory.week.actions import calendar, guide, run

ROW=dict(title='Orion',id='M42',mode='Astrophotography',direction='SE',date='2026-12-24',start=14,end=78,known=True,site='Lakeside',status='Excellent')


class WeekExports(unittest.TestCase):
    def test_cross_midnight_export(self):
        text=calendar([ROW])
        self.assertIn('DTSTART:20261225T011000Z\r\n',text)
        self.assertIn('DTEND:20261225T063000Z\r\n',text)
        self.assertNotIn('VALARM',text)
        self.assertIn('STATUS:TENTATIVE',text)
        with self.assertRaises(ValueError):
            calendar([dict(ROW,known=False)])

    def test_offline_and_fixture_scope(self):
        with TemporaryDirectory() as d:
            root=Path(d)
            (root/'week/exports').mkdir(parents=True)
            name=run(root,dict(action='html',rows=[dict(ROW,title='<test>')]))
            self.assertIn('&lt;test&gt;',(root/'week/exports'/name).read_text())
            self.assertIn('No confirmed window',guide([dict(ROW,known=False)]))
            run(root,dict(action='trips',rows=[ROW]))
            self.assertIn('Lakeside',(root/'settings/trips/trip.json').read_text())
            run(root,dict(action='save',rows=[ROW]))
            run(root,dict(action='save',rows=[ROW]))
            self.assertEqual((root/'week/plans.json').read_text().count('M42'),1)
