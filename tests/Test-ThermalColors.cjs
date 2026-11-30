const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const read = file => fs.readFileSync(path.resolve(__dirname, '..', file), 'utf8');
const html = read('src/mobile/index.html');
const iniFile = fs.readFileSync(path.resolve(__dirname, '..', process.argv[2] || 'src/skin/AlienGamerMode.Template.ini'));
const ini = iniFile.toString(iniFile[0] === 0xff && iniFile[1] === 0xfe ? 'utf16le' : 'utf8').replace(/^\uFEFF/, '');
const mobile = vm.runInNewContext(
    html.match(/^const numeric=.*$/m)[0] + '\n' +
    html.match(/^const thermalThresholds=.*\r?\nfunction temperatureColor[\s\S]*?^}/m)[0] +
    '\n(value, component) => temperatureColor(value, thermalThresholds[component])'
);
const variables = Object.fromEntries(
    [...ini.matchAll(/^(Thermal\w+)=([\d,]+)\r?$/gm)].map(([, key, value]) => [key, value])
);
const bands = [
    ['CPU_TEMP', 'cpu', 56, 83, 93],
    ['CORE_MAX', 'cpu', 56, 83, 93],
    ['GPU_TEMP', 'gpu', 51, 76, 84],
    ['SSD_TEMP', 'storage', 41, 56, 70]
];
const palette = {Unknown:'#aab4be', Blue:'#37aaff', Green:'#28df80', Orange:'#ffaa23', Red:'#ff424f'};

for (const [measure, component, green, orange, red] of bands) {
    const section = ini.split(`[${measure}]`)[1].split(/^\[/m)[0];
    const rules = [...section.matchAll(/^IfCondition(\d*)=(.+)$/gm)].map(([, index, expression]) => {
        const color = section.match(new RegExp(`^IfTrueAction${index}=.*"#Thermal(\\w+)#"`, 'm'))[1];
        const condition = expression.replace(/#(\w+)#/g, (_, key) => variables[key]);
        return {color, matches: new Function(measure, `return (${condition})`)};
    });
    const cases = [
        [-1, 'Unknown'], [0, 'Blue'], [green - 0.1, 'Blue'], [green, 'Green'],
        [orange - 0.1, 'Green'], [orange, 'Orange'], [red - 0.1, 'Orange'],
        [red, 'Red'], [120, 'Red']
    ];
    for (const [value, band] of cases) {
        assert.equal(mobile(value, component), palette[band], `${measure} at ${value} °C on mobile`);
        const matches = rules.filter(rule => rule.matches(value));
        assert.deepEqual(matches.map(rule => rule.color), [band], `${measure} at ${value} °C on desktop`);
        const hex = '#' + variables['Thermal' + band].split(',').map(value => Number(value).toString(16).padStart(2,'0')).join('');
        assert.equal(hex, palette[band], `${band} matches the mobile palette`);
    }
    for (const value of [null, undefined, NaN, Infinity, '70']) {
        assert.equal(mobile(value, component), palette.Unknown);
    }
}

console.log('PASS: thermal thresholds, decimal boundaries, palette parity and unavailable readings.');
