// Error logging: console + ring buffer readable from the debug overlay and tests.
const ring = [];
const seen = new Set();
function push(level, msg, err) {
  const line = `[${level}] ${msg}${err ? ': ' + (err.stack || err.message || err) : ''}`;
  ring.push(line); if (ring.length > 200) ring.shift();
  return line;
}
export const log = {
  info(msg) { push('info', msg); },
  warn(msg, err) { console.warn(push('warn', msg, err)); },
  error(msg, err) { console.error(push('error', msg, err)); },
  once(key, msg) { if (seen.has(key)) return; seen.add(key); console.warn(push('warn', msg)); },
  lines() { return ring.slice(); },
};
