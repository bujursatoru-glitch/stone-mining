// Deterministic seeded RNG (mulberry32) + spatial hashes for art and mapgen.
export function mulberry32(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6D2B79F5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
export function rng(seed = 1) {
  const n = mulberry32(seed);
  const r = {
    next: n,
    float: (a = 0, b = 1) => a + (b - a) * n(),
    int: (a, b) => a + Math.floor(n() * (b - a + 1)),   // inclusive
    chance: p => n() < p,
    pick: arr => arr[Math.floor(n() * arr.length)],
    shuffle(arr) { for (let i = arr.length - 1; i > 0; i--) { const j = Math.floor(n() * (i + 1)); [arr[i], arr[j]] = [arr[j], arr[i]]; } return arr; },
    // list: [{w: weight, ...}] or [[item, weight]]
    weighted(list, key = 'w') {
      let total = 0; for (const e of list) total += Array.isArray(e) ? e[1] : e[key];
      let x = n() * total;
      for (const e of list) { x -= Array.isArray(e) ? e[1] : e[key]; if (x <= 0) return Array.isArray(e) ? e[0] : e; }
      const last = list[list.length - 1]; return Array.isArray(last) ? last[0] : last;
    },
  };
  return r;
}
// Integer hash of 2-3 ints -> [0,1). Stable across sessions (used for tile variants).
export function hash2(x, y, s = 0) {
  let h = (x | 0) * 374761393 + (y | 0) * 668265263 + (s | 0) * 2246822519;
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  h ^= h >>> 16;
  return (h >>> 0) / 4294967296;
}
export function strSeed(str) {
  let h = 2166136261;
  for (let i = 0; i < str.length; i++) { h ^= str.charCodeAt(i); h = Math.imul(h, 16777619); }
  return h >>> 0;
}
