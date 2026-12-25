"""Memotong bagian yang dipakai dari CMU Graphics Lab Motion Capture Database (mocap.cs.cmu.edu)
dalam bentuk HDF5 yang disediakan dm_control, lalu menyimpannya ringkas ke blender/data/gerak.npz.
Hanya perlu dijalankan ulang bila potongan berubah:
  python3 blender/ambil_gerak.py <cmu_2020_dfe3e9e0.h5> <humanoid_CMU_V2020.xml>"""
import sys
import xml.etree.ElementTree as ET
import h5py
import numpy as np

PAKAI = ['root', 'lfemur', 'ltibia', 'lfoot', 'ltoes', 'rfemur', 'rtibia', 'rfoot', 'rtoes', 'upperback', 'thorax', 'upperneck', 'head',
         'lclavicle', 'lhumerus', 'lradius', 'lwrist', 'lhand', 'rclavicle', 'rhumerus', 'rradius', 'rwrist', 'rhand']
# urutan badan di berkas HDF5 (berbeda dari urutan XML; sudah dicocokkan lewat jarak antarsendi yang harus tetap)
URUT = ['root', 'lfemur', 'ltibia', 'lfoot', 'ltoes', 'rhipjoint', 'rfemur', 'rtibia', 'rfoot', 'rtoes', 'lowerback', 'upperback', 'thorax', 'lowerneck', 'upperneck', 'head', '-',
        'lclavicle', 'lhumerus', 'lradius', 'lwrist', 'lhand', 'lfingers', 'lthumb', 'rclavicle', 'rhumerus', 'rradius', 'rwrist', 'rhand', 'rfingers', 'rthumb']
# nama potongan: (rekaman, detik awal, detik akhir)
POTONG = {   # hanya segmen yang dipakai permainan
    'jalan_b': ('035_02', 0, 99), 'jalan_f': ('006_01', 0, 99), 'pelan_a': ('007_04', 0, 99), 'lari_c': ('035_17', 0, 99), 'diam_a': ('077_02', 0, 99), 'diam_d': ('082_08', 0, 99)}

def qR(q):
    q = np.asarray(q, float); q = q / np.linalg.norm(q, axis=-1, keepdims=True); w, x, y, z = np.moveaxis(q, -1, 0)
    return np.stack([np.stack([1 - 2 * (y * y + z * z), 2 * (x * y - w * z), 2 * (x * z + w * y)], -1), np.stack([2 * (x * y + w * z), 1 - 2 * (x * x + z * z), 2 * (y * z - w * x)], -1),
                     np.stack([2 * (x * z - w * y), 2 * (y * z + w * x), 1 - 2 * (x * x + y * y)], -1)], -2)

def kerangka(xml):
    N, P, X, R = [], [], [], []
    def jalan(e, p):
        for b in e.findall('body'):
            i = len(N); N.append(b.get('name')); P.append(p); X.append(np.array(b.get('pos', '0 0 0').split(), float)); q = b.get('quat')
            R.append(qR(np.array(q.split(), float)) if q else np.eye(3)); jalan(b, i)
    jalan(ET.parse(xml).getroot().find('worldbody'), -1)
    G, T = [], []
    for i, p in enumerate(P):
        G.append(np.eye(3) if p < 0 else G[p] @ R[i]); T.append(np.zeros(3) if p < 0 else T[p] + G[p] @ X[i])
    return N, np.array(G), np.array(T)

if __name__ == '__main__':
    N, G, T = kerangka(sys.argv[2]); ix = [N.index(n) for n in PAKAI]; iu = [URUT.index(n) for n in PAKAI]; o = dict(nama=np.array(PAKAI), rest_r=G[ix], rest_p=T[ix])
    with h5py.File(sys.argv[1], 'r') as f:
        for k, (r, a, b) in POTONG.items():
            g = f[f'CMU_{r}']; dt = float(g.attrs['dt']); w = g['walkers/walker_0']; p = np.array(w['body_positions']).T.reshape(-1, 31, 3); q = np.array(w['body_quaternions']).T.reshape(-1, 31, 4)
            i, j = int(a / dt), min(len(p), int(b / dt) + 1); o[k + '.p'] = p[i:j, iu].astype(np.float32); o[k + '.q'] = q[i:j, iu].astype(np.float32); o[k + '.dt'] = dt
    np.savez_compressed('blender/data/gerak.npz', **o); print({k: v.shape for k, v in o.items() if k.endswith('.p')})
