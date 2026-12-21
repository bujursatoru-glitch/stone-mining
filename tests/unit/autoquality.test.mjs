// First-run graphics choice for low-end devices (data/settings.js firstRunGraphics).
import test from 'node:test';
import assert from 'node:assert/strict';
import { firstRunGraphics, DEFAULT_SETTINGS } from '../../src/data/settings.js';

test('little memory starts on low graphics', () => {
  assert.equal(firstRunGraphics({ deviceMemory: 2, hardwareConcurrency: 8 }, true), 'low');
  assert.equal(firstRunGraphics({ deviceMemory: 1, hardwareConcurrency: 8 }, false), 'low');
});
test('touch devices with 4 cores or fewer start on low', () => {
  assert.equal(firstRunGraphics({ deviceMemory: 4, hardwareConcurrency: 4 }, true), 'low');
  assert.equal(firstRunGraphics({ deviceMemory: 4, hardwareConcurrency: 8 }, true), 'medium');
});
test('desktops and unknown devices keep medium', () => {
  assert.equal(firstRunGraphics({ deviceMemory: 8, hardwareConcurrency: 4 }, false), 'medium');
  assert.equal(firstRunGraphics({}, false), 'medium');
  assert.equal(firstRunGraphics({ deviceMemory: 'x', hardwareConcurrency: -1 }, true), 'medium');
});
test('auto quality is on by default', () => {
  assert.equal(DEFAULT_SETTINGS.gfxAuto, true);
});
