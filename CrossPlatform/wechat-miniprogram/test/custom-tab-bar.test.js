// The example's custom tab bar calls methods of CYLTabBarController's cyl-tab-bar component: every name it calls must
// exist there (the component is installed by node scripts/fetch-cyltabbar.js; skipped when it is not).
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('fs');
const path = require('path');

const MINIPROGRAM = path.join(__dirname, '..', 'miniprogram');
const UPSTREAM = path.join(MINIPROGRAM, 'cyl_components', 'cyl-tab-bar-controller-miniprogram', 'cyl-tab-bar', 'index.js');

test('the custom tab bar calls only methods that cyl-tab-bar defines', { skip: !fs.existsSync(UPSTREAM) }, () => {
  const upstream = fs.readFileSync(UPSTREAM, 'utf8');
  const example = fs.readFileSync(path.join(MINIPROGRAM, 'custom-tab-bar', 'index.js'), 'utf8');
  const called = [...new Set([...example.matchAll(/\btabBar\.(cyl\w+)\(/g)].map((match) => match[1]))];
  assert.ok(called.length >= 2, `calls found: ${called}`);
  called.forEach((name) => assert.match(upstream, new RegExp(`^\\s+(async )?${name}\\(`, 'm'), `cyl-tab-bar has no ${name}()`));
});
