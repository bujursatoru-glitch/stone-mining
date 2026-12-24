"""Daftar pemeran: tubuh, wajah, seragam. Semua tokoh fiktif."""
NUS = dict(asian=.62, african=.16, caucasian=.22)
KEKI, PUTIH, BIRU, HITAM = (166, 146, 104), (238, 238, 234), (34, 46, 88), (32, 32, 38)
SMP = dict(shoe=(26, 26, 28), sole=(60, 60, 62), belt=(24, 24, 26), buckle=(170, 172, 176), tie=(34, 46, 92), collar=(236, 236, 232), veil=(226, 229, 234), peci=(20, 20, 24), frame=(30, 30, 34))
def g(**k): d = dict(SMP); d.update(k); return d
GURU = g(shoe=(40, 28, 22), sole=(26, 22, 20), collar=KEKI, veil=(120, 92, 60), tie=KEKI)
OUT = {
  'smp_l': dict(shirt=PUTIH, bottom=BIRU, sw=SMP, kind='placket pocket osis name'),
  'smp_p': dict(shirt=PUTIH, bottom=BIRU, sw=SMP, kind='placket pocket osis name'),
  'keki_l': dict(shirt=KEKI, bottom=(150, 131, 92), sw=GURU, kind='placket pocket flap name dark'),
  'keki_p': dict(shirt=KEKI, bottom=(150, 131, 92), sw=GURU, kind='placket pocket flap name dark'),
  'batik_l': dict(shirt=(96, 40, 36), bottom=HITAM, sw=g(shoe=(30, 24, 22), collar=(96, 40, 36)), kind='', pattern=((92, 36, 34), (214, 160, 92), (240, 222, 188))),
  'batik_p': dict(shirt=(30, 62, 66), bottom=HITAM, sw=g(shoe=(34, 28, 30), veil=(196, 170, 132), collar=(30, 62, 66)), kind='', pattern=((28, 62, 68), (206, 158, 92), (236, 224, 200))),
  'hitamputih_l': dict(shirt=(236, 234, 228), bottom=HITAM, sw=g(shoe=(38, 32, 30), collar=(236, 234, 228)), kind='placket pocket'),
  'hitamputih_p': dict(shirt=(236, 234, 228), bottom=HITAM, sw=g(shoe=(38, 32, 30), veil=(44, 42, 48), collar=(236, 234, 228)), kind='placket'),
  'batik_kepsek': dict(shirt=(70, 44, 30), bottom=(38, 34, 36), sw=g(collar=(70, 44, 30)), kind='', pattern=((62, 38, 28), (196, 140, 74), (228, 206, 160))),
  'olahraga': dict(shirt=(30, 62, 110), bottom=(28, 34, 52), sw=g(shoe=(225, 225, 225), sole=(200, 70, 50), collar=(206, 60, 44)), kind='sport'),
  'tu': dict(shirt=(118, 134, 128), bottom=(44, 48, 56), sw=g(veil=(210, 190, 176), collar=(118, 134, 128)), kind='placket'),
  'warung': dict(shirt=(142, 78, 86), bottom=(142, 78, 86), sw=g(shoe=(60, 90, 120), sole=(230, 230, 230), veil=(94, 60, 82)), kind='flower'),
  'penjaga': dict(shirt=(78, 92, 74), bottom=(66, 60, 54), sw=g(shoe=(70, 54, 40), collar=(78, 92, 74), peci=(60, 66, 58)), kind='placket pocket'),
  'nelayan': dict(shirt=(118, 112, 96), bottom=(52, 58, 66), sw=g(shoe=(40, 60, 90), sole=(220, 220, 220), collar=(118, 112, 96)), kind='stripe'),
}
B = lambda *a: list(a)
CAST = {
 # ---- pemain
 'guru_l': dict(gender='male', young=1, old=.05, weight=.50, muscle=.52, height=.55, tone=(170, 118, 86), age=.15, beard=.12, brow=1.1, hair=['rapi', 'cepak', 'ikal'], top=dict(sleeve=1.88, tuck=True, long_loose=1.16), bottom='pants', extra=B('collar', 'belt', 'peci', 'glasses'), player=True, detail=.85, tex=1024, outfit='hitamputih_l',
    face=[('chin/chin-width-incr', .2), ('mouth/mouth-lowerlip-height-incr', .2), ('*eyes/@-eye-scale-incr', .25), ('nose/nose-scale-horiz-incr', .15)]),
 'guru_p': dict(gender='female', young=1, old=.04, weight=.48, muscle=.45, height=.55, tone=(182, 130, 98), age=.1, brow=.75, lip=(168, 84, 80), hair=['kuncir', 'bob', 'panjang'], hijab=dict(length=.21), top=dict(sleeve=1.9, tuck=False, length=.26, long_loose=1.2), bottom='skirt', extra=B('collar', 'glasses'), player=True, detail=.85, tex=1024, outfit='hitamputih_p',
    face=[('*eyes/@-eye-scale-incr', .4), ('nose/nose-scale-horiz-decr', .1), ('mouth/mouth-upperlip-height-incr', .2), ('chin/chin-width-decr', .15)]),
 # ---- guru dan staf
 'syahrani': dict(gender='male', young=1, old=.52, weight=.68, muscle=.45, height=.5, tone=(160, 110, 80), age=.8, beard=.35, brow=1.2, haircol=(70, 66, 64), hair='tipis', top=dict(sleeve=1.88, tuck=False, length=.17, long_loose=1.15), bottom='pants', extra=B('collar', 'peci'), outfit='batik_kepsek', face=[('head/head-fat-incr', .3), ('nose/nose-scale-horiz-incr', .4), ('head/head-square', .3), ('*eyes/@-eye-bag-incr', .5)]),
 'ratna': dict(gender='female', young=1, old=.42, weight=.60, height=.48, tone=(178, 128, 98), age=.65, brow=.7, lip=(160, 78, 74), hijab=dict(length=.23), top=dict(sleeve=1.9, tuck=False, length=.28, long_loose=1.2), bottom='skirt', extra=B('glasses'), outfit='keki_p', face=[('head/head-oval', .4), ('nose/nose-scale-vert-incr', .3), ('cheek/@-cheek-volume-decr', .3), ('mouth/mouth-scale-vert-decr', .3)]),
 'bayu': dict(gender='male', young=1, old=.0, weight=.45, muscle=.72, height=.58, tone=(142, 94, 66), age=.1, beard=.25, brow=1.3, hair='cepak', top=dict(sleeve=.72, tuck=False, length=.15, loose=1.15), bottom='pants', extra=B('collar'), outfit='olahraga', face=[('head/head-rectangular', .3), ('chin/chin-prominent-incr', .3), ('nose/nose-width2-incr', .3), ('mouth/mouth-scale-horiz-incr', .4)]),
 'lestari': dict(gender='female', young=1, old=.16, weight=.52, height=.42, tone=(188, 138, 106), age=.3, brow=.7, lip=(176, 80, 80), hijab=dict(length=.17), top=dict(sleeve=1.9, tuck=False, length=.24, long_loose=1.18), bottom='skirt', extra=B(), outfit='tu', face=[('head/head-round', .5), ('*eyes/@-eye-scale-incr', .3), ('nose/nose-scale-vert-decr', .3)]),
 'imah': dict(gender='female', young=1, old=.5, weight=.78, height=.35, tone=(152, 102, 74), age=.75, brow=.6, hijab=dict(length=.15), top=dict(sleeve=1.45, tuck=False, length=.30, long_loose=1.3), bottom='skirt', extra=B(), outfit='warung', face=[('head/head-round', .6), ('head/head-fat-incr', .5), ('mouth/mouth-scale-horiz-incr', .5), ('nose/nose-scale-horiz-incr', .5)]),
 'dullah': dict(gender='male', young=1, old=.62, weight=.38, muscle=.5, height=.4, tone=(134, 88, 62), age=.95, beard=.5, brow=1.1, haircol=(150, 146, 142), hair='tipis', top=dict(sleeve=.75, tuck=False, length=.15, loose=1.15), bottom='pants', extra=B('collar', 'peci'), outfit='penjaga', face=[('*cheek/@-cheek-bones-incr', .6), ('*cheek/@-cheek-inner-decr', .5), ('nose/nose-hump-incr', .4)]),
 'karim': dict(gender='male', young=1, old=.32, weight=.46, muscle=.62, height=.45, tone=(126, 82, 58), age=.6, beard=.45, brow=1.2, hair='cepak', top=dict(sleeve=.72, tuck=False, length=.15, loose=1.1), bottom='pants', extra=B(), outfit='nelayan', face=[('head/head-square', .4), ('nose/nose-width2-incr', .5)]),
 # ---- murid kelas VIII-B
 'nabila': dict(kid=1, gender='female', young=.42, weight=.42, height=.5, tone=(186, 136, 104), hijab=dict(length=.17, spread=.172), long=True, face=[('head/head-oval', .4), ('*eyes/@-eye-scale-incr', .3)], extra=B('glasses')),
 'rangga': dict(kid=1, gender='male', young=.44, weight=.36, height=.5, tone=(140, 92, 66), hair='cepak', face=[('*cheek/@-cheek-bones-incr', .4), ('nose/nose-scale-horiz-incr', .3)]),
 'sari': dict(kid=1, gender='female', young=.38, weight=.38, height=.4, tone=(176, 126, 96), hijab=dict(length=.19, spread=.172), long=True, face=[('head/head-round', .4), ('mouth/mouth-scale-horiz-decr', .4)]),
 'dimas': dict(kid=1, gender='male', young=.40, weight=.55, height=.5, tone=(160, 110, 80), hair='poni', face=[('head/head-round', .4), ('nose/nose-point-up', .4), ('mouth/mouth-scale-horiz-incr', .3)]),
 'yohanes': dict(kid=1, gender='male', young=.50, weight=.48, height=.65, tone=(116, 74, 54), hair='ikal', race=dict(asian=.4, african=.42, caucasian=.18), face=[('head/head-square', .3), ('mouth/mouth-lowerlip-height-incr', .4)]),
 'putri': dict(kid=1, gender='female', young=.46, weight=.45, height=.6, tone=(190, 140, 106), hair='kuncir', face=[('head/head-oval', .5), ('*eyes/@-eye-scale-incr', .4), ('mouth/mouth-scale-horiz-incr', .3)]),
 'fajar': dict(kid=1, gender='male', young=.40, weight=.45, height=.35, tone=(168, 116, 84), hair='rapi', face=[('head/head-triangular', .4), ('*ears/@-ear-wing-incr', .6)], extra=B('glasses')),
 'melati': dict(kid=1, gender='female', young=.40, weight=.5, height=.45, tone=(172, 122, 92), hair='bob', face=[('head/head-round', .5), ('nose/nose-scale-vert-decr', .3)]),
 'aisyah': dict(kid=1, gender='female', young=.44, weight=.62, height=.45, tone=(162, 112, 84), hijab=dict(length=.18, spread=.18), long=True, face=[('head/head-fat-incr', .4), ('mouth/mouth-angles-up', .3)]),
 'bagas': dict(kid=1, gender='male', young=.42, weight=.86, height=.5, tone=(150, 102, 74), hair='cepak', face=[('head/head-fat-incr', .6), ('head/head-round', .4)]),
}
for k, c in CAST.items():
    if c.get('kid'):
        boy = c['gender'] == 'male'; long = c.get('long')
        c.setdefault('extra', []); c['extra'] = c['extra'] + ([] if long else ['collar', 'tie']) + (['belt'] if boy or not long else [])
        c['top'] = dict(sleeve=1.88 if long else .78, tuck=not long, length=.16, long_loose=1.2); c['bottom'] = 'pants' if boy else 'skirt'; c['outfit'] = 'smp_l' if boy else 'smp_p'; c.update(detail=.34, tex=512, age=0, brow=.9 if boy else .65, lip=(164, 92, 84))
