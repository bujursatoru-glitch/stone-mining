import * as THREE from 'three';
import type { BossKind, EnemyKind } from '../sim/level.ts';
import { pixelSkin } from './materials.ts';

type Vec = [number, number, number];
const A = new THREE.Vector3(), N = new THREE.Vector3(), M = new THREE.Matrix4(), Q = new THREE.Quaternion(), E = new THREE.Euler(), ONE = new THREE.Vector3(1, 1, 1);

/** Everyone is built from blocks with a small chamfer that catches the light, and pixel art for faces and clothes. */
export class Kit {
  private pos: number[] = [];
  private nor: number[] = [];
  private col: number[] = [];

  /** Convex polygon; it turns itself to face away from `mid`. */
  private poly(pts: THREE.Vector3[], mid: THREE.Vector3, c: THREE.Color): void {
    N.subVectors(pts[1]!, pts[0]!).cross(A.subVectors(pts[2]!, pts[0]!)).normalize();
    const flip = N.dot(A.subVectors(pts[0]!, mid)) < 0;
    if (flip) N.negate();
    for (let i = 1; i < pts.length - 1; i++) for (const q of flip ? [pts[0]!, pts[i + 1]!, pts[i]!] : [pts[0]!, pts[i]!, pts[i + 1]!]) {
      this.pos.push(q.x, q.y, q.z); this.nor.push(N.x, N.y, N.z); this.col.push(c.r, c.g, c.b);
    }
  }

  /** Block with centre `p` and full size `s`; `cut` is the chamfer width, 0 for a plain box. */
  block(color: string, p: Vec, s: Vec, cut = 0.03, r: Vec = [0, 0, 0]): this {
    const c = new THREE.Color(color), mid = new THREE.Vector3(...p), h = [s[0] / 2, s[1] / 2, s[2] / 2] as const;
    M.compose(mid, Q.setFromEuler(E.set(...r)), ONE);
    const k = Math.min(cut, h[0] * 0.5, h[1] * 0.5, h[2] * 0.5);
    /** Corner of the block, on the face of `axis`. */
    const at = (axis: number, sg: readonly number[]): THREE.Vector3 => new THREE.Vector3(...([0, 1, 2].map(i => sg[i]! * (h[i]! - (i === axis ? 0 : k))) as Vec)).applyMatrix4(M);
    const S = [-1, 1];
    for (let a = 0; a < 3; a++) {
      const u = (a + 1) % 3, v = (a + 2) % 3;
      const sg = (x: number, y: number, z: number): number[] => { const o = [0, 0, 0]; o[a] = x; o[u] = y; o[v] = z; return o; };
      for (const x of S) this.poly([at(a, sg(x, -1, -1)), at(a, sg(x, 1, -1)), at(a, sg(x, 1, 1)), at(a, sg(x, -1, 1))], mid, c);
      if (k > 0) for (const x of S) for (const y of S) this.poly([at(a, sg(x, y, -1)), at(a, sg(x, y, 1)), at(u, sg(x, y, 1)), at(u, sg(x, y, -1))], mid, c);
    }
    if (k > 0) for (const x of S) for (const y of S) for (const z of S) this.poly([at(0, [x, y, z]), at(1, [x, y, z]), at(2, [x, y, z])], mid, c);
    return this;
  }

  /**
   * Pixel art on a block face. Rows are read as someone looking at that face sees them; '.' stays empty.
   * `p` is the centre of the picture on the face, `px` one pixel in metres, `side` where the face looks.
   */
  pixels(rows: string[], p: Vec, px: number, side: 'depan' | 'belakang' | 'kiri' | 'kanan' = 'depan', deep = 0.024): this {
    const w = Math.max(...rows.map(r => r.length));
    rows.forEach((row, j) => {
      for (let i = 0; i < row.length;) {
        const ch = row[i]!; let n = 1;
        while (row[i + n] === ch) n++;
        if (ch !== '.') {
          const u = (i + n / 2 - w / 2) * px, y = p[1] + (rows.length / 2 - j - 0.5) * px, len = n * px;
          if (side === 'depan' || side === 'belakang') this.block(TONE[ch]!, [p[0] + (side === 'depan' ? -u : u), y, p[2]], [len, px, deep], 0);
          else this.block(TONE[ch]!, [p[0], y, p[2] + (side === 'kiri' ? u : -u)], [deep, px, len], 0);
        }
        i += n;
      }
    });
    return this;
  }

  build(): THREE.BufferGeometry {
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(this.pos, 3));
    g.setAttribute('normal', new THREE.Float32BufferAttribute(this.nor, 3));
    g.setAttribute('color', new THREE.Float32BufferAttribute(this.col, 3));
    return g;
  }
}

/** Pixel colours. White and ink stay as they are when paint fills a creature, so its face is always readable. */
const TONE: Record<string, string> = {
  W: '#ffffff', K: '#050506', D: '#4d5057', G: '#6d7077', M: '#8a8d93', L: '#a9acb2', T: '#c8cbd0',
  n: '#26324a', s: '#d9cfb8', m: '#6e2f20', y: '#e8b23c',
};

export interface Rig { root: THREE.Group; parts: Record<string, THREE.Object3D> }
type Mat = THREE.Material;
function rig(m: Mat, pieces: Record<string, [THREE.BufferGeometry, Vec]>): Rig {
  const root = new THREE.Group(), parts: Record<string, THREE.Object3D> = {};
  for (const [name, [g, p]] of Object.entries(pieces)) {
    const mesh = new THREE.Mesh(g, m);
    mesh.position.set(...p); mesh.castShadow = true;
    parts[name] = mesh; root.add(mesh);
  }
  return { root, parts };
}

const cache = new Map<string, THREE.BufferGeometry>();
const geo = (key: string, make: () => Kit): THREE.BufferGeometry => { let g = cache.get(key); if (!g) { g = make().build(); cache.set(key, g); } return g; };

/** Four enemies with four silhouettes: a cube with a drooping antenna, long ears on a spring, wide shield, and long body with a curled tail. */
export function enemyRig(kind: EnemyKind, m: Mat): Rig {
  switch (kind) {
    case 'kelabu': {
      const leg = geo('kelL', () => new Kit().block('#5c5f66', [0, 0.17, 0], [0.3, 0.34, 0.38]));
      return rig(m, {
        body: [geo('kel', () => new Kit()
          .block('#8c8f95', [0, 0.62, 0], [1.04, 0.86, 0.88], 0.045)
          .block('#7a7d84', [0, 1.08, 0.12], [0.3, 0.08, 0.3]).block('#5c5f66', [0, 1.26, 0.12], [0.1, 0.36, 0.1], 0.015).block('#5c5f66', [0, 1.42, -0.06], [0.1, 0.1, 0.46], 0.015).block('#b4b7bc', [0, 1.32, -0.3], [0.24, 0.26, 0.24])
          .block('#74777e', [-0.61, 0.5, -0.06], [0.2, 0.46, 0.28]).block('#74777e', [0.61, 0.5, -0.06], [0.2, 0.46, 0.28])
          .pixels(['.DD..DD.', '.WW..WW.', '.WK..KW.', '.WK..KW.', '........', '..KKKK..', '.K....K.'], [0, 0.64, -0.445], 0.105)), [0, 0.12, 0]],
        legL: [leg, [-0.25, 0, 0]], legR: [leg, [0.25, 0, 0]],
      });
    }
    case 'pelompat': return rig(m, {
      body: [geo('pel', () => {
        const k = new Kit().block('#94979d', [0, 0.36, 0], [0.74, 0.7, 0.66], 0.04).block('#c0c3c8', [0, 0.2, 0.38], [0.22, 0.22, 0.16]);
        for (const x of [-0.2, 0.2]) k.block('#84878e', [x * 1.15, 1.05, 0.06], [0.2, 0.74, 0.16], 0.03, [0, 0, x * -0.55]).block('#c0c3c8', [x * 1.15, 1.04, -0.025], [0.1, 0.52, 0.02], 0, [0, 0, x * -0.55]);
        return k.pixels(['WW...WW', 'WK...KW', 'WK...KW', '..TTT..', '..KKK..', '..W.W..'], [0, 0.38, -0.335], 0.092);
      }), [0, 0.95, 0]],
      spring: [geo('spr', () => {
        const k = new Kit().block('#5c5f66', [0, 0.05, 0], [0.66, 0.1, 0.6]).block('#4d5057', [0, 0.5, 0], [0.18, 0.9, 0.18], 0);
        for (let i = 0; i < 4; i++) k.block(i % 2 ? '#7b7e85' : '#a9acb2', [i % 2 ? 0.05 : -0.05, 0.22 + i * 0.2, 0], [0.5, 0.1, 0.46]);
        return k;
      }), [0, 0, 0]],
    });
    case 'tameng': {
      const leg = geo('tamL', () => new Kit().block('#4d5057', [0, 0.19, 0], [0.4, 0.38, 0.44]).block('#6d7077', [0, 0.08, -0.05], [0.44, 0.16, 0.54]));
      return rig(m, {
        body: [geo('tam', () => new Kit()
          .block('#808389', [0, 0.78, 0.12], [1, 0.82, 0.58], 0.04)
          .block('#6d7077', [-0.65, 0.84, 0.02], [0.3, 0.74, 0.36]).block('#6d7077', [0.65, 0.84, 0.02], [0.3, 0.74, 0.36])
          .block('#94979d', [-0.65, 1.2, 0.04], [0.4, 0.2, 0.46]).block('#94979d', [0.65, 1.2, 0.04], [0.4, 0.2, 0.46])
          .block('#94979d', [0, 1.43, 0.08], [0.56, 0.48, 0.52], 0.035).block('#5c5f66', [0, 1.65, 0.09], [0.64, 0.16, 0.6]).block('#5c5f66', [0, 1.79, 0.14], [0.14, 0.16, 0.44])
          .pixels(['KKKKKK', 'KWKKWK', 'KKKKKK'], [0, 1.45, -0.18], 0.086)), [0, 0, 0]],
        shield: [geo('shd', () => {
          const k = new Kit().block('#b4b7bc', [0, -0.12, 0], [1.56, 1.14, 0.12], 0.04).block('#6a6d74', [0, -0.12, -0.05], [1.32, 0.9, 0.1], 0.02)
            .pixels(['L......L', '.L....L.', '..L..L..', '...LL...', '...LL...', '..L..L..', '.L....L.', 'L......L'], [0, -0.12, -0.105], 0.106);
          for (const x of [-0.7, 0.7]) for (const y of [-0.61, 0.37]) k.block('#d5d7db', [x, y, -0.07], [0.09, 0.09, 0.05], 0);
          return k;
        }), [0, 0.8, -0.62]],
        legL: [leg, [-0.27, 0, 0.1]], legR: [leg, [0.27, 0, 0.1]],
      });
    }
    case 'bunglon': return rig(m, {
      body: [geo('bun', () => {
        const k = new Kit().block('#90939a', [0, 0.58, 0.1], [0.54, 0.42, 1.16], 0.04).block('#a9acb2', [0, 0.39, 0.1], [0.44, 0.08, 1.0])
          .block('#9b9ea4', [0, 0.8, -0.68], [0.54, 0.46, 0.56], 0.035)
          .block('#74777e', [0, 1.1, -0.56], [0.22, 0.18, 0.44]).block('#74777e', [0, 1.24, -0.46], [0.18, 0.14, 0.26]).block('#74777e', [0, 1.36, -0.38], [0.14, 0.12, 0.14]);
        for (let i = 0; i < 4; i++) k.block('#6d7077', [0, 0.86 - i * 0.01, -0.18 + i * 0.22], [0.13, 0.17 - i * 0.02, 0.13]);
        k.pixels(['M.M.M.M', '.M.M.M.', 'M.M.M.M'], [-0.275, 0.6, 0.12], 0.12, 'kiri').pixels(['M.M.M.M', '.M.M.M.', 'M.M.M.M'], [0.275, 0.6, 0.12], 0.12, 'kanan');
        for (const x of [-1, 1]) {
          k.block('#b4b7bc', [x * 0.33, 0.9, -0.74], [0.2, 0.28, 0.28]).block('#ffffff', [x * 0.35, 0.92, -0.76], [0.2, 0.19, 0.26], 0).block('#050506', [x * 0.38, 0.92, -0.81], [0.17, 0.1, 0.18], 0);
          for (const z of [-0.32, 0.5]) k.block('#6d7077', [x * 0.3, 0.2, z], [0.17, 0.4, 0.19]).block('#5c5f66', [x * 0.33, 0.05, z - 0.05], [0.24, 0.1, 0.28]);
        }
        return k.pixels(['KKKKK'], [0, 0.67, -0.965], 0.08);
      }), [0, 0, 0]],
      tail: [geo('tail', () => {
        // a square spiral, drawn cell by cell from the root to the tip
        const k = new Kit(), path: [number, number][] = [[0, 1], [1, 1], [2, 1], [3, 1], [4, 1], [4, 2], [4, 3], [4, 4], [4, 5], [3, 5], [2, 5], [1, 5], [1, 4], [1, 3], [2, 3]];
        path.forEach(([z, y], i) => { const s = 0.19 - i * 0.004; k.block(i % 2 ? '#7b7e85' : '#a9acb2', [0, y * 0.155 - 0.05, 0.14 + z * 0.155], [s, s, s], 0.018); });
        return k;
      }), [0, 0.35, 0.5]],
    });
    case 'papan': return rig(m, {
      body: [geo('pap', () => new Kit()
        .block('#7a6a5a', [0, 0.4, 0.06], [0.15, 0.8, 0.15]).block('#5f5347', [0, 0.06, 0], [0.95, 0.12, 0.55]).block('#5f5347', [0, 0.17, 0], [0.4, 0.1, 0.4])
        .pixels(['...TTTT...', '.TTTTTTTT.', '.TTGGGGTT.', 'TTGGGGGGTT', 'TTGGTTGGTT', 'TTGGTTGGTT', 'TTGGGGGGTT', '.TTGGGGTT.', '.TTTTTTTT.', '...TTTT...'], [0, 1.35, 0], 0.156, 'depan', 0.16)), [0, 0, 0]],
    });
  }
}

export function bossRig(kind: BossKind, m: Mat): Rig {
  switch (kind) {
    case 'merpati': { // a stone pigeon still attached to its plinth
      const wing = (s: number): THREE.BufferGeometry => geo(`wg${s}`, () => {
        const lean: Vec = [0, 0, s * 0.16], k = new Kit().block('#7b7e85', [s * 0.16, -0.25, -0.05], [0.3, 1.35, 1.5], 0.05, lean);
        for (let i = 0; i < 3; i++) k.block(i % 2 ? '#74777e' : '#5c5f66', [s * (0.27 + i * 0.03), -0.72 - i * 0.14, 0.55 + i * 0.42], [0.24, 0.62 - i * 0.08, 0.6], 0.04, lean);
        return k.pixels(['LL.LL.', 'LL.LL.', '......', '.LL.LL', '.LL.LL'], [s * 0.34, -0.12, -0.05], 0.17, s < 0 ? 'kiri' : 'kanan', 0.1);
      });
      return rig(m, {
        body: [geo('mer', () => {
          const k = new Kit().block('#8f9298', [0, 1.62, 0.2], [2, 1.6, 2.3], 0.09).block('#8f9298', [0, 2.5, -0.3], [1.6, 0.45, 1.4], 0.07)
            .block('#a3a6ac', [0, 1.75, -1.08], [1.6, 1.4, 0.4], 0.07).block('#b4b7bc', [0, 1.72, -1.34], [1.1, 0.95, 0.3], 0.06)
            .block('#7b7e85', [0, 2.95, -0.65], [0.86, 0.75, 0.82], 0.05).block('#969aa0', [0, 3.55, -0.82], [0.96, 0.8, 1], 0.06)
            .block('#4d5057', [0, 3.47, -1.58], [0.34, 0.18, 0.72]).block('#4d5057', [0, 3.34, -1.75], [0.24, 0.16, 0.42]).block('#d5d7db', [0, 3.6, -1.42], [0.44, 0.18, 0.28])
            .block('#7b7e85', [0, 1.95, 1.75], [1.2, 0.24, 1.2], 0.04, [0.35, 0, 0]).block('#676a71', [0, 1.62, 2.45], [1.5, 0.2, 0.8], 0.04, [0.35, 0, 0])
            .pixels(['T.T.T.', '.T.T.T', 'T.T.T.'], [0, 2.86, -1.065], 0.135).pixels(['D...', 'DD..', '.D..', '.DD.', '..D.'], [0.62, 1.95, -1.29], 0.11);
          for (const x of [-1, 1]) k.pixels(x < 0 ? ['..DD', 'DDWW', '.WKK', '.WKK'] : ['DD..', 'WWDD', 'KKW.', 'KKW.'], [x * -0.31, 3.68, -1.325], 0.085)
            .pixels(['WWW', 'WKW', 'WWW'], [x * 0.485, 3.62, -0.95], 0.11, x < 0 ? 'kiri' : 'kanan').block('#4d5057', [x * 0.5, 0.82, -0.75], [0.34, 0.12, 0.6]);
          return k;
        }), [0, 0, 0]],
        wingL: [wing(-1), [-1.15, 2.2, 0]], wingR: [wing(1), [1.15, 2.2, 0]],
        base: [geo('plt', () => new Kit().block('#a9a49a', [0, 0.26, 0], [2.4, 0.52, 2.4], 0.06).block('#8f8a80', [0, 0.64, 0], [1.9, 0.26, 1.9], 0.05)), [0, 0, 0]],
      });
    }
    case 'lampion': return rig(m, {
      body: [geo('lam', () => {
        const k = new Kit().block('#a0a3a9', [0, 2.52, 0], [2.55, 1.56, 2.55], 0.09).block('#7b7e85', [0, 1.98, 0], [2.66, 0.12, 2.66]).block('#7b7e85', [0, 3.12, 0], [2.66, 0.12, 2.66])
          .block('#8b8e94', [0, 1.64, 0], [1.9, 0.24, 1.9], 0.05).block('#5c5f66', [0, 1.45, 0], [1.25, 0.18, 1.25])
          .block('#5c5f66', [0, 3.42, 0], [3.1, 0.2, 3.1], 0.05).block('#74777e', [0, 3.64, 0], [2.3, 0.26, 2.3], 0.05).block('#74777e', [0, 3.9, 0], [1.5, 0.28, 1.5], 0.05).block('#74777e', [0, 4.16, 0], [0.8, 0.26, 0.8]).block('#c2c5ca', [0, 4.42, 0], [0.32, 0.32, 0.32]);
        for (const x of [-1, 1]) for (const z of [-1, 1]) k.block('#c2c5ca', [x * 1.45, 3.24, z * 1.45], [0.16, 0.26, 0.16]);
        return k.pixels(['K..K......K..K', '.KKK......KKK.', '.WWWW....WWWW.', '.WWKK....KKWW.', '.WWKK....KKWW.', '.WWWW....WWWW.', 'TT...KKKK...TT', '......KK......'], [0, 2.53, -1.285], 0.125);
      }), [0, 0, 0]],
      skirt: [geo('skr', () => { const k = new Kit(); for (let i = 0; i < 4; i++) for (const u of [-0.42, 0, 0.42]) { const p: Vec = i < 2 ? [u, -0.42, i ? 0.52 : -0.52] : [i === 2 ? 0.52 : -0.52, -0.42, u]; k.block(u ? '#94979d' : '#74777e', p, [0.17, u ? 0.8 : 1.05, 0.17]); } return k; }), [0, 1.3, 0]],
    });
    case 'mandor': {
      const arm = geo('arL', () => new Kit().block('#6d7077', [0, -0.5, 0], [0.46, 1.3, 0.5], 0.04).block('#94979d', [0, 0.12, 0], [0.6, 0.34, 0.66], 0.04).block('#94979d', [0, -1.28, -0.05], [0.76, 0.62, 0.8], 0.06).pixels(['K.K.K'], [0, -1.42, -0.455], 0.12));
      const leg = geo('lgM', () => new Kit().block('#4d5057', [0, 0.45, 0], [0.8, 0.9, 1.1], 0.05).block('#6d7077', [0, 0.14, -0.12], [0.95, 0.28, 1.45], 0.05));
      return rig(m, {
        body: [geo('man', () => {
          const k = new Kit().block('#7f8289', [0, 1.95, 0], [2.7, 2.1, 2], 0.08).block('#5c5f66', [0, 0.95, 0], [2.9, 0.25, 2.2], 0.05).block('#94979d', [0, 3.05, 0], [2.9, 0.25, 2.2], 0.05)
            .pixels(['LLLLLLLLLLLL', 'LKKTKKTKKTKL', 'LKKTKKTKKTKL', 'LKKTKKTKKTKL', 'LLLLLLLLLLLL'], [0, 1.45, -1.02], 0.135, 'depan', 0.08)
            .pixels(['DD........DD', '.DDD....DDD.', '..WWW..WWW..', '..WWK..KWW..', '..WWK..KWW..'], [0, 2.45, -1.01], 0.15, 'depan', 0.05)
            .block('#c2c5ca', [0, 3.23, -0.6], [1.9, 0.12, 1.7]).block('#c2c5ca', [0, 3.48, -0.55], [1.4, 0.42, 1.2], 0.06).block('#94979d', [0, 3.72, -0.55], [0.3, 0.12, 1.24]);
          for (const x of [-1.18, 1.18]) for (const y of [1.2, 2.75]) k.block('#c2c5ca', [x, y, -1.02], [0.15, 0.15, 0.08], 0);
          return k;
        }), [0, 0, 0]],
        armL: [arm, [-1.68, 2.5, 0]], armR: [arm, [1.68, 2.5, 0]], legL: [leg, [-0.8, 0, 0]], legR: [leg, [0.8, 0, 0]],
      });
    }
  }
}

/** A boss's detachable weak point: a small lantern or a chimney. */
export function partGeometry(kind: BossKind): THREE.BufferGeometry {
  if (kind === 'lampion') return geo('p-lam', () => new Kit().block('#a0a3a9', [0, 0, 0], [0.95, 0.8, 0.95], 0.05).block('#7b7e85', [0, 0, 0], [1.01, 0.09, 1.01]).block('#5c5f66', [0, 0.47, 0], [1.1, 0.14, 1.1]).block('#74777e', [0, 0.61, 0], [0.6, 0.16, 0.6]).block('#5c5f66', [0, -0.47, 0], [0.6, 0.14, 0.6]).block('#94979d', [0, -0.8, 0], [0.14, 0.55, 0.14]));
  return geo('p-man', () => new Kit().block('#8b8e94', [0, -0.35, 0], [0.74, 1.6, 0.74], 0.04).block('#6d7077', [0, -0.25, 0], [0.82, 0.16, 0.82]).block('#c2c5ca', [0, 0.36, 0], [0.98, 0.3, 0.98], 0.04).block('#050506', [0, 0.5, 0], [0.62, 0.05, 0.62], 0));
}

export interface Look { coat: string; trim: string; skin: string; hair: string; pants: string }
export const DEFAULT_LOOK: Look = { coat: '#f7f1e3', trim: '#26324a', skin: '#b97a4b', hair: '#4b2d1b', pants: '#3a4a6b' };

/** Rona: a block figure in a raincoat, bucket hat in the loaded colour, three paint vials on the back. */
export class PlayerModel {
  readonly root = new THREE.Group();
  readonly tint: THREE.MeshStandardMaterial | THREE.MeshLambertMaterial;
  private readonly body = new THREE.Group();
  private readonly legs: THREE.Object3D[] = [];
  private readonly gunArm = new THREE.Group();
  private readonly freeArm = new THREE.Group();
  private readonly vials: THREE.Mesh[] = [];
  private readonly mats: THREE.Material[] = [];
  private kick = 0;
  private phase = 0;

  constructor(low: boolean, paints: [string, string, string], look: Look = DEFAULT_LOOK) {
    const mk = (o: THREE.MeshLambertMaterialParameters): THREE.MeshStandardMaterial | THREE.MeshLambertMaterial => { const m = low ? new THREE.MeshLambertMaterial(o) : new THREE.MeshStandardMaterial({ ...o, roughness: 0.7 }); this.mats.push(m); return m; };
    const base = pixelSkin(mk({ vertexColors: true }));
    this.tint = pixelSkin(mk({ color: '#ffffff' }));
    const add = (k: Kit, m: THREE.Material, parent: THREE.Object3D, p: Vec = [0, 0, 0]): THREE.Mesh => { const q = new THREE.Mesh(k.build(), m); q.position.set(...p); q.castShadow = true; parent.add(q); return q; };
    const { coat, trim, skin, hair, pants } = look, W = '#ffffff';
    this.root.add(this.body);
    this.body.scale.setScalar(0.92);

    add(new Kit()
      .block(coat, [0, 0.86, 0], [0.58, 0.6, 0.32]).block(coat, [0, 0.61, 0], [0.63, 0.16, 0.37]).block(trim, [0, 1.14, 0], [0.4, 0.08, 0.34], 0.015)
      .pixels(['.nn.', '.ny.', '.nn.', '.ny.', '.nn.', '.ny.', '.nn.'], [0, 0.84, -0.165], 0.075).pixels(['sss', 's.s', 'sss'], [-0.19, 0.76, -0.165], 0.05).pixels(['sss', 's.s', 'sss'], [0.19, 0.76, -0.165], 0.05)
      // head
      .block(skin, [0, 1.42, -0.01], [0.5, 0.46, 0.46])
      .block(hair, [0, 1.46, 0.09], [0.55, 0.44, 0.34]).block(hair, [0, 1.3, 0.2], [0.5, 0.26, 0.14]).block(hair, [0, 1.6, -0.03], [0.55, 0.14, 0.5])
      .pixels(['WK..KW', 'WK..KW', '......', '..mm..', '......'], [0, 1.38, -0.245], 0.068)
      // backpack frame
      .block(trim, [0, 0.89, 0.24], [0.52, 0.54, 0.17]).block('#111a2c', [0, 0.9, 0.33], [0.46, 0.42, 0.03], 0).block(trim, [0, 0.65, 0.4], [0.54, 0.07, 0.2]).block(trim, [0, 1.15, 0.4], [0.54, 0.07, 0.2])
      .block(trim, [-0.2, 0.9, -0.01], [0.07, 0.56, 0.35], 0.01).block(trim, [0.2, 0.9, -0.01], [0.07, 0.56, 0.35], 0.01), base, this.body);
    add(new Kit().block(W, [0, 1.69, 0], [0.76, 0.07, 0.74], 0.02).block(W, [0, 1.81, 0], [0.52, 0.2, 0.5], 0.035), this.tint, this.body);
    add(new Kit().block(trim, [0, 1.75, 0], [0.54, 0.05, 0.52], 0), base, this.body);

    paints.forEach((c, i) => this.vials.push(add(new Kit().block(W, [0, 0.215, 0], [0.12, 0.43, 0.12], 0.015), mk({ color: c, emissive: c, emissiveIntensity: 0.25 }), this.body, [-0.16 + i * 0.16, 0.685, 0.41])));

    for (const x of [-0.148, 0.148]) {
      const leg = add(new Kit().block(pants, [0, -0.2, 0], [0.26, 0.42, 0.28]), base, this.body, [x, 0.56, 0]);
      add(new Kit().block(W, [0, -0.46, -0.03], [0.28, 0.2, 0.36]), this.tint, leg);
      this.legs.push(leg);
    }

    // the right arm points the blaster straight ahead, the left one swings along with the steps
    this.body.add(this.gunArm, this.freeArm);
    this.gunArm.position.set(0.405, 1.04, 0); this.freeArm.position.set(-0.405, 1.12, 0);
    add(new Kit().block(coat, [0, 0, -0.15], [0.22, 0.22, 0.54]).block(trim, [0, 0, -0.42], [0.235, 0.235, 0.06], 0.01).block(skin, [0, 0, -0.52], [0.2, 0.2, 0.16])
      .block(trim, [0, 0.13, -0.66], [0.17, 0.17, 0.5]).block(trim, [0, 0, -0.62], [0.1, 0.18, 0.12], 0.01).block('#e9eef5', [0, 0.13, -0.95], [0.12, 0.12, 0.16], 0.01).block(trim, [0, 0.13, -1.04], [0.19, 0.19, 0.08], 0.02), base, this.gunArm);
    add(new Kit().block(W, [0, 0.32, -0.62], [0.2, 0.22, 0.28]), this.tint, this.gunArm);
    add(new Kit().block(coat, [0, -0.19, 0], [0.22, 0.46, 0.24]).block(trim, [0, -0.41, 0], [0.235, 0.06, 0.255], 0.01).block(skin, [0, -0.5, 0], [0.2, 0.15, 0.22]), base, this.freeArm);
  }

  recoil(k: number): void { this.kick = Math.min(1, this.kick + k); }

  update(dt: number, s: { yaw: number; pitch: number; speed: number; tanks: readonly number[]; blink: boolean }): void {
    this.root.rotation.y = s.yaw;
    this.phase += dt * s.speed * 2.1;
    const run = Math.min(1, s.speed / 4), sw = Math.sin(this.phase) * 0.8 * run, idle = Math.sin(performance.now() * 0.002);
    this.legs[0]!.rotation.x = sw; this.legs[1]!.rotation.x = -sw;
    this.freeArm.rotation.x = -sw * 1.05; this.freeArm.rotation.z = -0.07 - idle * 0.025;
    this.body.position.y = Math.abs(Math.cos(this.phase)) * 0.06 * run + idle * 0.006;
    this.body.rotation.z = Math.sin(this.phase) * 0.03 * run;
    this.kick *= Math.exp(-14 * dt);
    this.gunArm.rotation.x = s.pitch * 0.9 + this.kick * 0.16;
    this.gunArm.position.z = this.kick * 0.1;
    this.vials.forEach((v, i) => { v.scale.y = Math.max(0.03, s.tanks[i]! / 100); });
    this.root.visible = !s.blink;
  }
  dispose(): void { this.mats.forEach(m => m.dispose()); this.root.traverse(o => { if (o instanceof THREE.Mesh) o.geometry.dispose(); }); }
}
