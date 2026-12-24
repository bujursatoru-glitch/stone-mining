"""Jadwal harian NPC -> data/npc.json. [jam, titik, yaw, animasi, tinggi_kursi]"""
import json, os
D = os.path.dirname(os.path.abspath(__file__)) + '/../data/'; w = json.load(open(D + 'world.json')); seat = w['seats']; at = lambda x, y, z: f'@{x},{y},{z}'; J = {}
K = lambda lx, lz, y=.30: at(round(lz - 26, 2), y, round(-lx - 16, 2))  # koordinat lokal kantor -> dunia
J['syahrani'] = [[0, '-', 0, 'idle'], [6.4, at(-1.8, 0, 9.5), 10, 'idle'], [6.95, K(-3.0, 1.9), 60, 'idle'], [7.65, K(1.62, 1.3), 180, 'sit_write', .45], [9.5, at(6, 0, -21), 180, 'idle'], [10.1, K(1.62, 1.3), 180, 'sit_write', .45], [14.0, 'gate', 0, 'idle'], [14.6, '-', 0, 'idle']]
J['ratna'] = [[0, '-', 0, 'idle'], [6.7, K(-3.9, -2.82), 90, 'sit_write', .45], [9.55, K(-5.0, 1.8), 40, 'read'], [10.0, K(-3.9, -2.82), 90, 'sit_write', .45], [14.0, 'gate', 0, 'idle'], [14.4, '-', 0, 'idle']]
J['bayu'] = [[0, '-', 0, 'idle'], [6.6, at(-19.2, .06, 4.2), 40, 'idle'], [7.6, at(-8, 0, -11), 90, 'point'], [9.4, at(-19.2, .06, 4.2), 60, 'phone'], [15.5, at(-8, 0, -11), 90, 'explain'], [17.2, '-', 0, 'idle']]
J['lestari'] = [[0, '-', 0, 'idle'], [6.8, K(4.6, -1.25), 90, 'sit_write', .45], [14.0, 'gate', 0, 'idle'], [14.4, '-', 0, 'idle']]
J['imah'] = [[0, '-', 0, 'idle'], [5.6, at(-70.6, .18, 10.3), 0, 'idle'], [8, at(-70.6, .18, 10.3), 0, 'serve'], [11, at(-70.6, .18, 10.3), 0, 'idle'], [15, at(-70.6, .18, 10.3), 0, 'serve'], [20.6, '-', 0, 'idle']]
J['dullah'] = [[0, '-', 0, 'idle'], [5.9, at(6.5, 0, 2.5), 200, 'sweep'], [8.5, at(-9.5, 0, -26.5), 60, 'sweep'], [11, at(17.5, 0, -30), 0, 'fix'], [13.0, at(5, 0, 8), 160, 'sweep'], [17.2, '-', 0, 'idle']]
J['karim'] = [[0, '-', 0, 'idle'], [6, at(76.6, .25, -46.2), 90, 'fix'], [11.5, at(71.55, 0, -40.5), 95, 'serve'], [18.2, '-', 0, 'idle']]
S = dict(nabila=2, sari=3, melati=4, aisyah=5, putri=1, dimas=8, fajar=9, yohanes=10, bagas=12, rangga=14)
pagi = dict(nabila=('v1', 0, 'read'), sari=(at(-3.6, .28, -31.5), 0, 'idle'), melati=(at(2.2, .28, -31.4), 330, 'talk1'), aisyah=(at(1.4, .28, -30.7), 150, 'idle'), putri=(at(-9.6, .28, -31.2), 20, 'read'), dimas=(at(3.6, 0, -9.0), 200, 'wave'), fajar=(at(2.9, 0, -10.6), 30, 'talk2'), yohanes=(at(-4.5, 0, -13), 90, 'idle'), bagas=(at(9.2, .28, -31.3), 0, 'idle'), rangga=('-', 0, 'idle'))
rehat = dict(nabila=(at(22.6, .15, 6.1), 250, 'talk1'), aisyah=(at(21.7, .15, 5.6), 60, 'idle'), sari=(at(-3.6, .28, -31.5), 0, 'read'), melati=(at(-2.3, .28, -31.3), 300, 'talk2'), putri=(at(5.5, .28, -31.4), 10, 'write'), dimas=(at(22.6, .15, 1.6), 300, 'talk2'), fajar=(at(21.6, .15, 2.2), 120, 'idle'), yohanes=(at(-3.5, 0, -10), 60, 'wave'), bagas=(at(10.5, 0, -24), 300, 'fix'), rangga=(at(19.6, 0, 8.6), 300, 'think'))
kelas = dict(nabila='sit_write', sari='sit_write', melati='sit_read', aisyah='sit_read', putri='sit_write', dimas='sit_chat', fajar='sit_bored', yohanes='sit_read', bagas='sit_bored', rangga='sit_bored')
for i, n in enumerate(S):
    p = at(*seat[S[n]]['p']); g = 6.5 + (i * 37 % 40) / 100.; J[n] = [[0, '-', 0, 'idle'], [round(g, 2), *pagi[n]], [7.38, p, -90, kelas[n], .45], [9.42 + i * .01, *rehat[n]], [10.0, p, -90, kelas[n], .45], [12.67, 'gate', 0, 'idle'], [12.85, '-', 0, 'idle']]
J['rangga'] = [[0, '-', 0, 'idle'], [7.8, at(*seat[S['rangga']]['p']), -90, 'sit_bored', .45], [9.42, *rehat['rangga']], [10.0, at(*seat[S['rangga']]['p']), -90, 'sit_sad', .45], [12.67, 'gate', 0, 'idle'], [12.9, 'l5', 60, 'idle'], [13.6, at(72.9, 0, -39.0), 200, 'fix'], [18.2, '-', 0, 'idle']]
json.dump(dict(jadwal=J, kursi=S), open(D + 'npc.json', 'w'), separators=(',', ':')); print(len(J), 'npc')
