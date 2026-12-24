import json, glob, os
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../assets/env/'); m = {}
for f in sorted(glob.glob(os.path.dirname(os.path.abspath(__file__)) + '/meta/*.json'), key=os.path.getmtime): m[os.path.basename(f)[:-5]] = json.load(open(f))
json.dump(m, open(D + 'meta.json', 'w')); print(len(m), 'aset')
