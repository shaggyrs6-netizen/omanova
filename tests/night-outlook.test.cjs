const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');

const { nightOutlook } = vm.runInNewContext(
    fs.readFileSync('qml/Omanova/Tonight.js', 'utf8').replace(/^\.pragma library\n/, '') + '\n({ nightOutlook })');
const now = Date.parse('2026-12-04T23:00:00Z');
const stamp = minutes => new Date(now + minutes * 60000).toISOString();
const snapshot = { place: { id: 'home' }, settings: { weather: true } };
const hour = (offset, cloud, moonUp = false, light = 'dark') =>
    ({ time: stamp(offset), label: offset === 60 ? '18:00' : '19:00', cloud, moonUp, light });
const strip = { generated: stamp(-1), end: stamp(660), location_id: 'home',
    weatherFetched: stamp(-60), hours: [hour(60, 25), hour(120, 60)] };
const outlook = (night = strip, settings = snapshot, stale = false) => nightOutlook(settings, night, now, stale);

test('Dark, low-cloud hour needs darkness, Moon down and known fresh cloud cover', () => {
    assert.equal(outlook().label, 'Dark & low cloud · 18:00');
    assert.equal(outlook({ ...strip, hours: [hour(60, 25, true), hour(120, 20)] }).label,
        'Dark & low cloud · 19:00');
});
test('Cloudy needs high cloud across all pending dark samples', () => {
    assert.equal(outlook({ ...strip, hours: [hour(60, 75), hour(120, 90)] }).label, 'Cloudy dark hours');
    assert.match(outlook({ ...strip, hours: [hour(60, 90), hour(120, null)] }).label, /Clouds unknown/);
});
test('Weather disabled, expired or future-dated keeps only the geometric outlook', () => {
    assert.match(outlook(strip, { ...snapshot, settings: { weather: false } }).label, /Weather off/);
    for (const weatherFetched of [stamp(-360), stamp(1), null])
        assert.match(outlook({ ...strip, weatherFetched }).label, /Clouds unknown/);
});
test('Stale snapshot, expired or mismatched outlook, and missing setup cannot show a forecast', () => {
    assert.equal(outlook(strip, snapshot, true).label, 'Data stale');
    for (const night of [null, { ...strip, location_id: 'away' }, { ...strip, generated: stamp(-3) },
        { ...strip, generated: stamp(1) }, { ...strip, end: stamp(0) }])
        assert.equal(outlook(night).label, 'Sky outlook pending');
    assert.equal(outlook(strip, null).label, 'Waiting for data');
    assert.equal(outlook(strip, { ...snapshot, place: null }).label, 'Set location');
});
test('Moon and daylight labels reflect the remaining samples', () => {
    assert.equal(outlook({ ...strip, hours: [hour(60, 20, true), hour(120, 30, true)] }).label,
        'Low cloud · Moon up');
    for (const cloud of [31, null])
        assert.equal(outlook({ ...strip, hours: [hour(60, 20, true), hour(120, cloud, true)] }).label,
            'Moon up in dark hours');
    for (const weatherFetched of [stamp(-360), stamp(1)])
        assert.equal(outlook({ ...strip, hours: [hour(60, 20, true)], weatherFetched }).label,
            'Moon up in dark hours');
    assert.equal(outlook({ ...strip, hours: [hour(60, 20, true)] }, { ...snapshot, settings: { weather: false } }).label,
        'Moon up in dark hours');
    assert.equal(outlook({ ...strip, hours: [hour(60, 20, false, 'twilight')] }).label, 'No dark hours left');
    assert.equal(outlook({ ...strip, hours: [hour(-60, 20)] }).label, 'Next night pending');
});

test('The current hourly sample remains useful between hour boundaries', () => {
    const current = nightOutlook(snapshot, { ...strip, generated: stamp(29), hours: [hour(0, 20)] }, now + 30 * 60000, false);
    assert.equal(current.label, 'Dark & low cloud');
});
