import json, sys, os; os.makedirs('meta', exist_ok=True); import props; from kit import OUT
from multiprocessing import Pool
def go(n): return n, props.ALL[n]().export(n)
if __name__ == '__main__':
    with Pool(2) as p: [json.dump(m, open(f'meta/{n}.json', 'w')) for n, m in p.map(go, sys.argv[1:] or list(props.ALL))]
