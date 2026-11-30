const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const html = fs.readFileSync(path.join(__dirname, '../src/mobile/index.html'), 'utf8');
const code = html.slice(html.indexOf('let polling=false'), html.indexOf("$('full').addEventListener"));
const elements = Object.fromEntries(['grid', 'status', 'connectionStatus', 'readingAge'].map(id => {
    const classes = new Set();
    return [id, {hidden: false, textContent: '', classes, classList: {
        toggle(name, enabled) { if (enabled) classes.add(name); else classes.delete(name); }
    }}];
}));
let now = 100000;
let nextResponse;
const rendered = [];
const context = vm.createContext({
    $: id => elements[id],
    text: (id, message) => { elements[id].textContent = message; },
    render: sample => rendered.push(sample),
    Date: class extends Date { static now() { return now; } },
    AbortController, setTimeout, clearTimeout,
    location: {pathname: '/m/fixture/'},
    fetch: async () => nextResponse
});
vm.runInContext(code, context);
const poll = () => vm.runInContext('poll()', context);
const sample = (source, cpuTemperature) => ({timestamp: new Date(now).toISOString(), source, cpuTemperature});
const stale = () => elements.grid.classes.has('telemetry-stale');

async function main() {
    nextResponse = {ok: false};
    await poll();
    assert.match(elements.connectionStatus.textContent, /Sin conexión/);
    assert.equal(elements.readingAge.hidden, true);
    assert.equal(stale(), false);

    const first = sample('HWiNFO Shared Memory', 67);
    nextResponse = {ok: true, json: async () => first};
    await poll();
    assert.equal(elements.connectionStatus.textContent, 'En vivo');
    assert.equal(rendered.at(-1), first);

    now += 12000;
    nextResponse = {ok: false};
    await poll();
    assert.equal(stale(), true);
    assert.equal(elements.readingAge.hidden, false);
    assert.match(elements.readingAge.textContent, /hace 12 s/);
    assert.equal(rendered.length, 1, 'A failed request keeps the previously rendered values');

    now += 1000;
    await poll();
    assert.match(elements.readingAge.textContent, /hace 13 s/);
    assert.equal(stale(), true);

    const recovered = sample('HWiNFO Shared Memory', 55);
    nextResponse = {ok: true, json: async () => recovered};
    await poll();
    assert.equal(elements.connectionStatus.textContent, 'En vivo');
    assert.equal(stale(), false);
    assert.doesNotMatch(elements.readingAge.textContent, /Última lectura/);
    assert.equal(rendered.at(-1), recovered);

    nextResponse = {ok: true, json: async () => sample('Unavailable', -1)};
    await poll();
    assert.match(elements.connectionStatus.textContent, /revisa HWiNFO/);
    nextResponse = {ok: false};
    await poll();
    assert.equal(stale(), false, 'Unavailability must never be presented as an old valid reading');
    assert.equal(elements.readingAge.hidden, true);
    console.log('PASS: offline age, retained values, recovery and unavailable sensors.');
}
main().catch(error => { console.error(error); process.exitCode = 1; });
