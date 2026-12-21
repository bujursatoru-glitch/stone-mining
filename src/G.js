// Global game context. Populated at boot (main.js). Modules read members at
// call time, never at import time, so import order never matters.
export const G = {
  mode: 'boot',          // 'boot' | 'menu' | 'play' | 'cinematic'
  paused: false,         // gameplay paused (menus open etc.)
  hitstop: 0,            // remaining frames of impact freeze
  debug: false,
  settings: null,        // src/data/settings.js live object
  state: null,           // current save state (see src/save/schema.js)
  zone: null,            // active Zone instance (src/world/zone.js)
  player: null,          // Player entity
  camera: null, renderer: null, input: null, display: null,
  audio: null, ui: null, events: null, atlas: null,
  particles: null, lighting: null, weather: null, fx: null,
  systems: {},           // registered gameplay systems by name
  frame: 0, time: 0,     // fixed-step counters (frames, seconds of sim time)
};
