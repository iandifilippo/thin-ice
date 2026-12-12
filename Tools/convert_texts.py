# Converts the Godot idioma.gd text tables to Assets/Resources/Texts.json
import ast, json, re, sys
src, out = sys.argv[1], sys.argv[2]
txt = open(src, encoding='utf-8').read()
def grab(name):
    m = re.search(r'const ' + name + r'\s*:?=\s*', txt)
    body = txt[m.end():]
    depth = 0; instr = None; i = 0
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
            if depth == 0: return ast.literal_eval(body[:i + 1])
        i += 1
texts = grab('TEXTOS'); names = grab('NIVELES_EN')
# NEW TEXTS FOR THE UNITY VERSION
texts.update({
    'u_moves': ['Moves', 'Movimientos'], 'u_par': ['Par', 'Par'], 'u_level': ['Level', 'Nivel'],
    'u_soon': ['Coming soon', 'Próximamente'], 'u_best': ['Best', 'Mejor'],
    'u_keys': ['R restart  ·  Esc menu', 'R reiniciar  ·  Esc menú'],
    'u_won_keys': ['Enter next  ·  R retry  ·  Esc menu', 'Enter siguiente  ·  R otra vez  ·  Esc menú'],
    'u_page': ['Page %d / %d', 'Página %d / %d'],
})
json.dump({'texts': texts, 'levelNamesEn': names}, open(out, 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
print(len(texts), 'texts', len(names), 'level names')
