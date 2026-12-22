import * as THREE from 'three';

export type Vec = [number, number, number];
const A = new THREE.Vector3(), N = new THREE.Vector3(), M = new THREE.Matrix4(), Q = new THREE.Quaternion(), E = new THREE.Euler(), ONE = new THREE.Vector3(1, 1, 1);

/** Everyone is built from blocks with a small chamfer that catches the light, and pixel art for faces and clothes. */
export class Kit {
  private pos: number[] = [];
  private nor: number[] = [];
  private col: number[] = [];
  private kind: number[] = [];
  private k = 0;

  /** What the following blocks are made of: 0 = own colour, 1 = the loaded paint, 2 = own colour with a glow. */
  as(kind: 0 | 1 | 2): this { this.k = kind; return this; }

  /** Convex polygon; it turns itself to face away from `mid`. */
  private poly(pts: THREE.Vector3[], mid: THREE.Vector3, c: THREE.Color): void {
    N.subVectors(pts[1]!, pts[0]!).cross(A.subVectors(pts[2]!, pts[0]!)).normalize();
    const flip = N.dot(A.subVectors(pts[0]!, mid)) < 0;
    if (flip) N.negate();
    for (let i = 1; i < pts.length - 1; i++) for (const q of flip ? [pts[0]!, pts[i + 1]!, pts[i]!] : [pts[0]!, pts[i]!, pts[i + 1]!]) {
      this.pos.push(q.x, q.y, q.z); this.nor.push(N.x, N.y, N.z); this.col.push(c.r, c.g, c.b); this.kind.push(this.k);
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

  /** Append to a merged geometry as the piece that follows bone `bone`, whose rest position is (ox, oy, oz). */
  into(o: Merged, bone: number, ox: number, oy: number, oz: number): void {
    for (let i = 0; i < this.kind.length; i++) {
      o.pos.push(this.pos[i * 3]! - ox, this.pos[i * 3 + 1]! - oy, this.pos[i * 3 + 2]! - oz);
      o.bone.push(bone, 0, 0, 0);
    }
    for (const n of this.nor) o.nor.push(n);
    for (const c of this.col) o.col.push(c);
    for (const k of this.kind) o.kind.push(k);
  }

  build(): THREE.BufferGeometry {
    const o = merged(); this.into(o, 0, 0, 0, 0);
    return finish(o);
  }
}

interface Merged { pos: number[]; nor: number[]; col: number[]; kind: number[]; bone: number[] }
const merged = (): Merged => ({ pos: [], nor: [], col: [], kind: [], bone: [] });
function finish(o: Merged): THREE.BufferGeometry {
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(o.pos, 3));
  g.setAttribute('normal', new THREE.Float32BufferAttribute(o.nor, 3));
  g.setAttribute('color', new THREE.Float32BufferAttribute(o.col, 3));
  g.setAttribute('aKind', new THREE.Float32BufferAttribute(o.kind, 1));
  return g;
}

/** Pixel colours. White and ink stay as they are when paint fills a creature, so its face is always readable. */
const TONE: Record<string, string> = {
  W: '#ffffff', K: '#050506', D: '#4d5057', G: '#6d7077', M: '#8a8d93', L: '#a9acb2', T: '#c8cbd0',
  n: '#26324a', s: '#d9cfb8', m: '#6e2f20', y: '#e8b23c',
};

/** One piece of a character: its blocks in the space of the whole figure, the joint it turns around, and what it hangs from. */
export type Piece = [kit: Kit | null, joint: Vec, parent?: string];
export interface Rig { root: THREE.Group; mesh: THREE.SkinnedMesh; parts: Record<string, THREE.Bone>; rest: Record<string, THREE.Vector3> }

const shapes = new Map<string, { geo: THREE.BufferGeometry; joints: Record<string, [Vec, string | undefined]> }>();
/**
 * A character is one skinned mesh, so it costs one draw call however many joints it has.
 * Every vertex follows exactly one bone and is stored in that bone's own space: blocks stay rigid, pixels stay put.
 */
export function rig(key: string, make: () => Record<string, Piece>, m: THREE.Material, height: number): Rig {
  let s = shapes.get(key);
  if (!s) {
    const o = merged(), joints: Record<string, [Vec, string | undefined]> = {};
    Object.entries(make()).forEach(([name, [kit, joint, parent]], i) => { kit?.into(o, i, ...joint); joints[name] = [joint, parent]; });
    const geo = finish(o);
    geo.setAttribute('skinIndex', new THREE.Uint8BufferAttribute(o.bone, 4));
    const w = new Uint8Array(o.bone.length);
    for (let i = 0; i < w.length; i += 4) w[i] = 255;
    geo.setAttribute('skinWeight', new THREE.BufferAttribute(w, 4, true));
    shapes.set(key, s = { geo, joints });
  }
  const root = new THREE.Group(), parts: Record<string, THREE.Bone> = {}, rest: Record<string, THREE.Vector3> = {}, bones: THREE.Bone[] = [];
  for (const [name, [joint, parent]] of Object.entries(s.joints)) {
    const b = new THREE.Bone(), p = parent ? s.joints[parent]![0] : [0, 0, 0];
    b.name = name;
    b.position.set(joint[0] - p[0]!, joint[1] - p[1]!, joint[2] - p[2]!);
    rest[name] = b.position.clone();
    parts[name] = b; bones.push(b);
    (parent ? parts[parent]! : root).add(b);
  }
  const mesh = new THREE.SkinnedMesh(s.geo, m);
  mesh.castShadow = true;
  mesh.bind(new THREE.Skeleton(bones, bones.map(() => new THREE.Matrix4())), new THREE.Matrix4());
  // generous and fixed: three.js would otherwise measure every vertex, and only in the rest pose
  mesh.boundingSphere = new THREE.Sphere(new THREE.Vector3(0, height / 2, 0), height * 1.1 + 0.6);
  root.add(mesh);
  return { root, mesh, parts, rest };
}
/** Frees what belongs to one character; the shared geometry stays for the next one. */
export function dropRig(r: Rig): void { r.mesh.skeleton.dispose(); r.root.removeFromParent(); }
