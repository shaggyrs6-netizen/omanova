const {test} = require('node:test');
const assert = require('node:assert/strict');
const vm = require('node:vm');
const source = require('node:fs').readFileSync('qml/Omanova/Tonight.js','utf8');
const status = vm.runInNewContext(source.replace(/^\.pragma library/,'')+'\ndownloadStatus');
const data = {settings:{online:true,weather:true},place:{id:'demo'},
    weather_fetched:'2026-12-19T00:00Z',weather_next:'2026-12-19T06:15Z',
    weather_error:'Download interrupted',orbitalPause:{paused:true}};
const show = (weather,overrides={},stale=false) => status({...data,...overrides},
    Date.parse('2026-12-19T06:00Z'),stale,weather,t=>new Date(t).toISOString().slice(11,16));
test('Forecast expires at six hours and displays the retry deadline',()=>{
    assert.match(show(true).text,/expired.*Download interrupted.*retry after 06:15/);
    assert.equal(show(true).warning,true);
    assert.doesNotMatch(show(true,{},true).text,/retry/);
});
test('No automatic retry promise for pauses, fixtures or disabled feeds',()=>{
    assert.match(show(false).text,/manual resume/);
    assert.match(show(false,{settings:{online:false}}).text,/off/);
    assert.match(show(true,{demo:true}).text,/Sample/);
    assert.match(show(true,{settings:{weather:false}}).text,/Weather off/);
});
