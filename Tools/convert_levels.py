import ast, json, re, sys, os
src_dir, out_dir = sys.argv[1], sys.argv[2]
os.makedirs(out_dir, exist_ok=True)
# ORDER OF PACKS = ORDER IN niveles.gd
reg = open(os.path.join(src_dir, '..', 'niveles.gd')).read()
order = re.findall(r'"(\w+)": preload\("res://scripts/niveles/(\w+)\.gd"\)', reg)
def to_json(v):
    if isinstance(v, tuple): return list(v)
    if isinstance(v, dict): return {(f"{k[0]},{k[1]}" if isinstance(k, tuple) else k): to_json(x) for k, x in v.items()}
    if isinstance(v, list): return [to_json(x) for x in v]
    return v
index, total, problems = [], 0, []
for key, fname in order:
    txt = open(os.path.join(src_dir, fname + '.gd')).read()
    m = re.search(r'const LISTA\s*(?::=|=)\s*', txt)
    body = txt[m.end():]
    body = re.sub(r'Vector2i\(\s*(-?\d+)\s*,\s*(-?\d+)\s*\)', r'(\1, \2)', body)
    body = re.sub(r'\btrue\b', 'True', body); body = re.sub(r'\bfalse\b', 'False', body)
    # CUT AT THE END OF THE TOP-LEVEL LIST
    depth, end, instr = 0, None, None
    i = 0
    while i < len(body):
        c = body[i]
        if instr:
            if c == '\\': i += 1
            elif c == instr: instr = None
        elif c == '#':
            while i < len(body) and body[i] != '\n': i += 1
        elif c in '"\'': instr = c
        elif c in '[{(': depth += 1
        elif c in ']})':
            depth -= 1
            if depth == 0: end = i + 1; break
        i += 1
    try:
        data = ast.literal_eval(body[:end])
    except Exception as e:
        problems.append((key, str(e)[:200])); continue
    rest = body[end:]
    if 'func ' in rest or 'const ' in rest: problems.append((key, 'extra code after LISTA'))
    json.dump(to_json(data), open(os.path.join(out_dir, key + '.json'), 'w'), ensure_ascii=False, separators=(',', ':'))
    index.append({'id': key, 'count': len(data)}); total += len(data)
json.dump({'packs': index}, open(os.path.join(out_dir, '_index.json'), 'w'), indent=1)
print('packs', len(index), 'levels', total); print('problems', problems)
