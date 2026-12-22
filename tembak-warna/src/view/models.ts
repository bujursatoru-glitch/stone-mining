import * as THREE from 'three';
import type { BossKind, EnemyKind } from '../sim/level.ts';
import { Kit, rig, type Piece, type Rig, type Vec } from './kit.ts';

const kit = (): Kit => new Kit();

/** Four enemies with four silhouettes: a cube with a drooping antenna, long ears on a spring, wide shield, and long body with a curled tail. */
export function enemyRig(kind: EnemyKind, m: THREE.Material): Rig { return rig(kind, () => ENEMY[kind](), m, 2.2); }

const ENEMY: Record<EnemyKind, () => Record<string, Piece>> = {
  kelabu: () => {
    const lid = (x: number): Piece => [kit().block('#7f828a', [x, 0.765, -0.462], [0.24, 0.36, 0.03], 0), [x, 0.945, -0.46], 'body'];
    const arm = (x: number): Piece => [kit().block('#74777e', [x, 0.62, -0.06], [0.2, 0.46, 0.28]), [x * 0.95, 0.82, -0.06], 'body'];
    const foot = (x: number): Piece => [kit().block('#5c5f66', [x, 0.17, 0], [0.3, 0.34, 0.38]), [x, 0, 0]];
    return {
      body: [kit().block('#8c8f95', [0, 0.74, 0], [1.04, 0.86, 0.88], 0.045)
        .pixels(['.DD..DD.', '.WW..WW.', '.WK..KW.', '.WK..KW.'], [0, 0.918, -0.445], 0.105), [0, 0.3, 0]],
      antena: [kit().block('#7a7d84', [0, 1.2, 0.12], [0.3, 0.08, 0.3]).block('#5c5f66', [0, 1.38, 0.12], [0.1, 0.36, 0.1], 0.015).block('#5c5f66', [0, 1.54, -0.06], [0.1, 0.1, 0.46], 0.015).block('#b4b7bc', [0, 1.44, -0.3], [0.24, 0.26, 0.24]), [0, 1.18, 0.12], 'body'],
      mouth: [kit().pixels(['..KKKK..', '.K....K.'], [0, 0.498, -0.445], 0.105), [0, 0.5, -0.44], 'body'],
      lidL: lid(-0.262), lidR: lid(0.262), armL: arm(-0.61), armR: arm(0.61), legL: foot(-0.25), legR: foot(0.25),
    };
  },
  pelompat: () => {
    const ear = (x: number): Piece => [kit().block('#84878e', [x * 1.15, 2, 0.06], [0.2, 0.74, 0.16], 0.03, [0, 0, x * -0.55]).block('#c0c3c8', [x * 1.15, 1.99, -0.025], [0.1, 0.52, 0.02], 0, [0, 0, x * -0.55]), [x, 1.64, 0.06], 'body'];
    const lid = (x: number): Piece => [kit().block('#868990', [x, 1.375, -0.35], [0.2, 0.3, 0.03], 0), [x, 1.52, -0.35], 'body'];
    const coil = kit().block('#5c5f66', [0, 0.05, 0], [0.66, 0.1, 0.6]).block('#4d5057', [0, 0.5, 0], [0.18, 0.9, 0.18], 0);
    for (let i = 0; i < 4; i++) coil.block(i % 2 ? '#7b7e85' : '#a9acb2', [i % 2 ? 0.05 : -0.05, 0.22 + i * 0.2, 0], [0.5, 0.1, 0.46]);
    return {
      body: [kit().block('#94979d', [0, 1.31, 0], [0.74, 0.7, 0.66], 0.04).block('#c0c3c8', [0, 1.15, 0.38], [0.22, 0.22, 0.16])
        .pixels(['WW...WW', 'WK...KW', 'WK...KW', '..TTT..', '..KKK..', '..W.W..'], [0, 1.33, -0.335], 0.092), [0, 0.95, 0]],
      earL: ear(-0.2), earR: ear(0.2), lidL: lid(-0.23), lidR: lid(0.23), spring: [coil, [0, 0, 0]],
    };
  },
  tameng: () => {
    const foot = (x: number): Piece => [kit().block('#4d5057', [x, 0.19, 0.1], [0.4, 0.38, 0.44]).block('#6d7077', [x, 0.08, 0.05], [0.44, 0.16, 0.54]), [x, 0, 0.1]];
    const arm = (x: number): Piece => [kit().block('#6d7077', [x, 0.84, 0.02], [0.3, 0.74, 0.36]).block('#94979d', [x, 1.2, 0.04], [0.4, 0.2, 0.46]), [x, 1.12, 0.03], 'body'];
    const s = kit().block('#b4b7bc', [0, 0.68, -0.62], [1.56, 1.14, 0.12], 0.04).block('#6a6d74', [0, 0.68, -0.67], [1.32, 0.9, 0.1], 0.02)
      .pixels(['L......L', '.L....L.', '..L..L..', '...LL...', '...LL...', '..L..L..', '.L....L.', 'L......L'], [0, 0.68, -0.725], 0.106);
    for (const x of [-0.7, 0.7]) for (const y of [0.19, 1.17]) s.block('#d5d7db', [x, y, -0.69], [0.09, 0.09, 0.05], 0);
    return {
      body: [kit().block('#808389', [0, 0.78, 0.12], [1, 0.82, 0.58], 0.04), [0, 0.42, 0.1]],
      head: [kit().block('#94979d', [0, 1.43, 0.08], [0.56, 0.48, 0.52], 0.035).block('#5c5f66', [0, 1.65, 0.09], [0.64, 0.16, 0.6]).block('#5c5f66', [0, 1.79, 0.14], [0.14, 0.16, 0.44])
        .pixels(['KKKKKK', 'KWKKWK', 'KKKKKK'], [0, 1.45, -0.18], 0.086), [0, 1.2, 0.1], 'body'],
      lid: [kit().block('#050506', [0, 1.45, -0.197], [0.44, 0.1, 0.02], 0), [0, 1.5, -0.197], 'head'],
      armL: arm(-0.65), armR: arm(0.65), shield: [s, [0, 0.8, -0.62]], legL: foot(-0.27), legR: foot(0.27),
    };
  },
  bunglon: () => {
    const body = kit().block('#90939a', [0, 0.58, 0.1], [0.54, 0.42, 1.16], 0.04).block('#a9acb2', [0, 0.39, 0.1], [0.44, 0.08, 1.0]);
    for (let i = 0; i < 4; i++) body.block('#6d7077', [0, 0.86 - i * 0.01, -0.18 + i * 0.22], [0.13, 0.17 - i * 0.02, 0.13]);
    body.pixels(['M.M.M.M', '.M.M.M.', 'M.M.M.M'], [-0.275, 0.6, 0.12], 0.12, 'kiri').pixels(['M.M.M.M', '.M.M.M.', 'M.M.M.M'], [0.275, 0.6, 0.12], 0.12, 'kanan');
    // a square spiral, drawn cell by cell from the root to the tip
    const path: [number, number][] = [[0, 1], [1, 1], [2, 1], [3, 1], [4, 1], [4, 2], [4, 3], [4, 4], [4, 5], [3, 5], [2, 5], [1, 5], [1, 4], [1, 3], [2, 3]], root = kit(), tip = kit();
    path.forEach(([z, y], i) => { const s = 0.19 - i * 0.004; (i < 4 ? root : tip).block(i % 2 ? '#7b7e85' : '#a9acb2', [0, 0.35 + y * 0.155 - 0.05, 0.64 + z * 0.155], [s, s, s], 0.018); });
    const eye = (x: number): Piece => [kit().block('#b4b7bc', [x * 0.33, 0.9, -0.74], [0.2, 0.28, 0.28]).block('#ffffff', [x * 0.35, 0.92, -0.76], [0.2, 0.19, 0.26], 0).block('#050506', [x * 0.38, 0.92, -0.81], [0.17, 0.1, 0.18], 0), [x * 0.33, 0.9, -0.74], 'head'];
    const lid = (x: number): Piece => [kit().block('#8b8e95', [x * 0.37, 0.92, -0.76], [0.2, 0.22, 0.3], 0), [x * 0.37, 1.03, -0.76], x < 0 ? 'eyeL' : 'eyeR'];
    const leg = (x: number, z: number): Piece => [kit().block('#6d7077', [x * 0.3, 0.2, z], [0.17, 0.4, 0.19]).block('#5c5f66', [x * 0.33, 0.05, z - 0.05], [0.24, 0.1, 0.28]), [x * 0.3, 0, z]];
    return {
      body: [body, [0, 0.4, 0.1]],
      head: [kit().block('#9b9ea4', [0, 0.8, -0.68], [0.54, 0.46, 0.56], 0.035)
        .block('#74777e', [0, 1.1, -0.56], [0.22, 0.18, 0.44]).block('#74777e', [0, 1.24, -0.46], [0.18, 0.14, 0.26]).block('#74777e', [0, 1.36, -0.38], [0.14, 0.12, 0.14])
        .pixels(['KKKKK'], [0, 0.67, -0.965], 0.08), [0, 0.7, -0.42], 'body'],
      tongue: [kit().block('#c8cbd0', [0, 0.67, -1.4], [0.09, 0.05, 0.9], 0).block('#c8cbd0', [0, 0.67, -1.88], [0.16, 0.12, 0.12], 0), [0, 0.67, -0.95], 'head'],
      eyeL: eye(-1), eyeR: eye(1), lidL: lid(-1), lidR: lid(1),
      tail: [root, [0, 0.45, 0.6], 'body'], curl: [tip, [0, 0.455, 1.18], 'tail'],
      legFL: leg(-1, -0.32), legFR: leg(1, -0.32), legBL: leg(-1, 0.5), legBR: leg(1, 0.5),
    };
  },
  papan: () => ({
    base: [kit().block('#5f5347', [0, 0.06, 0], [0.95, 0.12, 0.55]).block('#5f5347', [0, 0.17, 0], [0.4, 0.1, 0.4]), [0, 0, 0]],
    body: [kit().block('#7a6a5a', [0, 0.4, 0.06], [0.15, 0.8, 0.15])
      .pixels(['...TTTT...', '.TTTTTTTT.', '.TTGGGGTT.', 'TTGGGGGGTT', 'TTGGTTGGTT', 'TTGGTTGGTT', 'TTGGGGGGTT', '.TTGGGGTT.', '.TTTTTTTT.', '...TTTT...'], [0, 1.35, 0], 0.156, 'depan', 0.16), [0, 0.2, 0]],
  }),
};

export function bossRig(kind: BossKind, m: THREE.Material): Rig { return rig(kind, () => BOSS[kind](), m, 5); }

const BOSS: Record<BossKind, () => Record<string, Piece>> = {
  merpati: () => { // a stone pigeon still attached to its plinth
    const wing = (s: number): Piece => {
      const lean: Vec = [0, 0, s * 0.16], o: Vec = [s * 1.15, 2.2, 0], k = kit().block('#7b7e85', [o[0] + s * 0.16, 1.95, -0.05], [0.3, 1.35, 1.5], 0.05, lean);
      for (let i = 0; i < 3; i++) k.block(i % 2 ? '#74777e' : '#5c5f66', [o[0] + s * (0.27 + i * 0.03), 1.48 - i * 0.14, 0.55 + i * 0.42], [0.24, 0.62 - i * 0.08, 0.6], 0.04, lean);
      return [k.pixels(['LL.LL.', 'LL.LL.', '......', '.LL.LL', '.LL.LL'], [o[0] + s * 0.34, 2.08, -0.05], 0.17, s < 0 ? 'kiri' : 'kanan', 0.1), [s * 1.02, 2.62, 0], 'body'];
    };
    const head = kit().block('#7b7e85', [0, 2.95, -0.65], [0.86, 0.75, 0.82], 0.05).block('#969aa0', [0, 3.55, -0.82], [0.96, 0.8, 1], 0.06).pixels(['T.T.T.', '.T.T.T', 'T.T.T.'], [0, 2.86, -1.065], 0.135);
    for (const x of [-1, 1]) head.pixels(x < 0 ? ['..DD', 'DDWW', '.WKK', '.WKK'] : ['DD..', 'WWDD', 'KKW.', 'KKW.'], [x * -0.31, 3.68, -1.325], 0.085)
      .pixels(['WWW', 'WKW', 'WWW'], [x * 0.485, 3.62, -0.95], 0.11, x < 0 ? 'kiri' : 'kanan');
    const lid = (x: number): Piece => [kit().block('#878a91', [x * 0.31, 3.64, -1.34], [0.36, 0.28, 0.03], 0), [x * 0.31, 3.78, -1.34], 'head'];
    const body = kit().block('#8f9298', [0, 1.62, 0.2], [2, 1.6, 2.3], 0.09).block('#8f9298', [0, 2.5, -0.3], [1.6, 0.45, 1.4], 0.07)
      .block('#a3a6ac', [0, 1.75, -1.08], [1.6, 1.4, 0.4], 0.07).block('#b4b7bc', [0, 1.72, -1.34], [1.1, 0.95, 0.3], 0.06).pixels(['D...', 'DD..', '.D..', '.DD.', '..D.'], [0.62, 1.95, -1.29], 0.11);
    for (const x of [-1, 1]) body.block('#4d5057', [x * 0.5, 0.82, -0.75], [0.34, 0.12, 0.6]);
    return {
      base: [kit().block('#a9a49a', [0, 0.26, 0], [2.4, 0.52, 2.4], 0.06).block('#8f8a80', [0, 0.64, 0], [1.9, 0.26, 1.9], 0.05), [0, 0, 0]],
      body: [body, [0, 0.8, 0]], head: [head, [0, 2.7, -0.45], 'body'], lidL: lid(-1), lidR: lid(1),
      beak: [kit().block('#4d5057', [0, 3.34, -1.75], [0.24, 0.16, 0.42]), [0, 3.38, -1.4], 'head'],
      nib: [kit().block('#4d5057', [0, 3.47, -1.58], [0.34, 0.18, 0.72]).block('#d5d7db', [0, 3.6, -1.42], [0.44, 0.18, 0.28]), [0, 3.5, -1.3], 'head'],
      tail: [kit().block('#7b7e85', [0, 1.95, 1.75], [1.2, 0.24, 1.2], 0.04, [0.35, 0, 0]).block('#676a71', [0, 1.62, 2.45], [1.5, 0.2, 0.8], 0.04, [0.35, 0, 0]), [0, 2.1, 1.25], 'body'],
      wingL: wing(-1), wingR: wing(1),
    };
  },
  lampion: () => {
    const lid = (x: number): Piece => [kit().block('#95989f', [x * 0.5, 2.55, -1.31], [0.54, 0.54, 0.04], 0), [x * 0.5, 2.82, -1.31], 'body'];
    const body = kit().block('#a0a3a9', [0, 2.52, 0], [2.55, 1.56, 2.55], 0.09).block('#7b7e85', [0, 1.98, 0], [2.66, 0.12, 2.66]).block('#7b7e85', [0, 3.12, 0], [2.66, 0.12, 2.66])
      .block('#8b8e94', [0, 1.64, 0], [1.9, 0.24, 1.9], 0.05).block('#5c5f66', [0, 1.45, 0], [1.25, 0.18, 1.25])
      .pixels(['K..K......K..K', '.KKK......KKK.', '.WWWW....WWWW.', '.WWKK....KKWW.', '.WWKK....KKWW.', '.WWWW....WWWW.', 'TT..........TT'], [0, 2.5925, -1.285], 0.125);
    const roof = kit().block('#5c5f66', [0, 3.42, 0], [3.1, 0.2, 3.1], 0.05).block('#74777e', [0, 3.64, 0], [2.3, 0.26, 2.3], 0.05).block('#74777e', [0, 3.9, 0], [1.5, 0.28, 1.5], 0.05).block('#74777e', [0, 4.16, 0], [0.8, 0.26, 0.8]).block('#c2c5ca', [0, 4.42, 0], [0.32, 0.32, 0.32]);
    const out: Record<string, Piece> = {
      body: [body, [0, 1.4, 0]], roof: [roof, [0, 3.2, 0], 'body'], lidL: lid(-1), lidR: lid(1),
      mouth: [kit().pixels(['KKKK', '.KK.'], [0, 2.09, -1.285], 0.125), [0, 2.15, -1.28], 'body'],
    };
    for (const x of [-1, 1]) for (const z of [-1, 1]) out[`hook${x}${z}`] = [kit().block('#c2c5ca', [x * 1.45, 3.24, z * 1.45], [0.16, 0.26, 0.16]), [x * 1.45, 3.36, z * 1.45], 'roof'];
    for (let i = 0; i < 4; i++) {
      const k = kit(), at: Vec = [i === 2 ? 0.52 : i === 3 ? -0.52 : 0, 1.32, i === 0 ? -0.52 : i === 1 ? 0.52 : 0];
      for (const u of [-0.42, 0, 0.42]) k.block(u ? '#94979d' : '#74777e', [at[0] || u, 0.9, at[2] || u], [0.17, u ? 0.8 : 1.05, 0.17]);
      out[`tassel${i}`] = [k, at, 'body'];
    }
    return out;
  },
  mandor: () => {
    const arm = (x: number): Piece => [kit().block('#6d7077', [x, 2.22, 0], [0.46, 0.86, 0.5], 0.04).block('#94979d', [x, 2.62, 0], [0.6, 0.34, 0.66], 0.04), [x, 2.5, 0], 'body'];
    const fist = (x: number): Piece => [kit().block('#6d7077', [x, 1.66, 0], [0.44, 0.5, 0.48], 0.04).block('#94979d', [x, 1.22, -0.05], [0.76, 0.62, 0.8], 0.06).pixels(['K.K.K'], [x, 1.08, -0.455], 0.12), [x, 1.85, 0], x < 0 ? 'armL' : 'armR'];
    const leg = (x: number): Piece => [kit().block('#4d5057', [x, 0.45, 0], [0.8, 0.9, 1.1], 0.05).block('#6d7077', [x, 0.14, -0.12], [0.95, 0.28, 1.45], 0.05), [x, 0, 0]];
    const lid = (x: number): Piece => [kit().block('#777a82', [x * 0.465, 2.45, -1.045], [0.48, 0.49, 0.05], 0), [x * 0.465, 2.695, -1.045], 'body'];
    const body = kit().block('#7f8289', [0, 1.95, 0], [2.7, 2.1, 2], 0.08).block('#5c5f66', [0, 0.95, 0], [2.9, 0.25, 2.2], 0.05).block('#94979d', [0, 3.05, 0], [2.9, 0.25, 2.2], 0.05)
      .pixels(['LLLLLLLLLLLL', 'LKKTKKTKKTKL', 'LKKTKKTKKTKL', 'LKKTKKTKKTKL', 'LLLLLLLLLLLL'], [0, 1.45, -1.02], 0.135, 'depan', 0.08)
      .pixels(['DD........DD', '.DDD....DDD.', '..WWW..WWW..', '..WWK..KWW..', '..WWK..KWW..'], [0, 2.45, -1.01], 0.15, 'depan', 0.05);
    for (const x of [-1.18, 1.18]) for (const y of [1.2, 2.75]) body.block('#c2c5ca', [x, y, -1.02], [0.15, 0.15, 0.08], 0);
    return {
      body: [body, [0, 0.9, 0]],
      hat: [kit().block('#c2c5ca', [0, 3.23, -0.6], [1.9, 0.12, 1.7]).block('#c2c5ca', [0, 3.48, -0.55], [1.4, 0.42, 1.2], 0.06).block('#94979d', [0, 3.72, -0.55], [0.3, 0.12, 1.24]), [0, 3.17, -0.4], 'body'],
      lidL: lid(-1), lidR: lid(1), armL: arm(-1.68), armR: arm(1.68), fistL: fist(-1.68), fistR: fist(1.68), legL: leg(-0.8), legR: leg(0.8),
    };
  },
};

/** A boss's detachable weak point: a small lantern or a chimney. */
export function partRig(kind: BossKind, m: THREE.Material): Rig {
  return kind === 'lampion'
    ? rig('p-lampion', () => ({
      body: [kit().block('#a0a3a9', [0, 0, 0], [0.95, 0.8, 0.95], 0.05).block('#7b7e85', [0, 0, 0], [1.01, 0.09, 1.01]).block('#5c5f66', [0, 0.47, 0], [1.1, 0.14, 1.1]).block('#74777e', [0, 0.61, 0], [0.6, 0.16, 0.6]).block('#5c5f66', [0, -0.47, 0], [0.6, 0.14, 0.6]), [0, 0.6, 0]],
      tassel: [kit().block('#94979d', [0, -0.8, 0], [0.14, 0.55, 0.14]), [0, -0.53, 0], 'body'],
    }), m, 1.4)
    : rig('p-mandor', () => ({
      body: [kit().block('#8b8e94', [0, -0.35, 0], [0.74, 1.6, 0.74], 0.04).block('#6d7077', [0, -0.25, 0], [0.82, 0.16, 0.82]), [0, -1.1, 0]],
      tassel: [kit().block('#c2c5ca', [0, 0.36, 0], [0.98, 0.3, 0.98], 0.04).block('#050506', [0, 0.5, 0], [0.62, 0.05, 0.62], 0), [0, 0.25, 0], 'body'],
    }), m, 1.6);
}
