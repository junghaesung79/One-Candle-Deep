#!/usr/bin/env python3
"""core/parts/*.gd 를 이름 순서대로 이어 core/core_rules.gd 를 만들어요.
--check PART 를 주면 그 조각 하나만 머리와 함께 잇고, 다른 조각에 있는 함수는 빈 함수로 채워
Godot 파서로 문법만 검사해요(조각을 나눠 옮기는 동안 쓰는 검사)."""
import os, re, subprocess, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PARTS = os.path.join(ROOT, 'core', 'parts')
CORE_JS = os.path.join(ROOT, '..', 'prototype', 'src', 'core.js')

def parts():
    return sorted(f for f in os.listdir(PARTS) if f.endswith('.gd'))

def read(f):
    with open(os.path.join(PARTS, f), encoding='utf-8') as h:
        return h.read()

def defined(text):
    return set(re.findall(r'^func\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(', text, re.M)) | set(re.findall(r'^(?:var|const)\s+([A-Za-z_][A-Za-z0-9_]*)', text, re.M))

def js_names():
    src = open(CORE_JS, encoding='utf-8').read()
    fns = set(re.findall(r'function\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(', src))
    vs = set(re.findall(r'^\s{0,2}var\s+([A-Za-z_][A-Za-z0-9_]*)\s*=', src, re.M))
    return fns, vs

def build(out_name='core_rules.gd', only=None):
    names = parts()
    text = read('00_header.gd')
    if only:
        body = read(only)
        have = defined(text) | defined(body)
        fns, vs = js_names()
        stubs = ['\n# ---- 검사용 빈 자리(다른 조각에 있는 것) ----']
        for n in sorted(fns - have - {'free'}):   # free: genFloor 안쪽 함수(GDScript에선 freeC). Object.free 와 겹쳐요
            stubs.append('func %s(_a = null, _b = null, _c = null, _d = null, _e = null, _f = null, _g = null, _h = null) -> Variant: return null' % n)
        for n in sorted(vs - have - fns):
            stubs.append('var %s' % n)
        for n in ['_toolFnsA', '_toolFnsB']:
            if n not in have: stubs.append('func %s() -> Dictionary: return {}' % n)
        for n in ['_initC1', '_initC2', '_initC3', '_initC4']:
            if n not in have: stubs.append('func %s() -> void: pass' % n)
        text += '\n' + body + '\n' + '\n'.join(stubs) + '\n'
    else:
        for f in names:
            if f == '00_header.gd': continue
            text += '\n# ======== %s ========\n' % f + read(f)
    out = os.path.join(ROOT, 'core', out_name)
    with open(out, 'w', encoding='utf-8') as h:
        h.write(text)
    return out

if __name__ == '__main__':
    if len(sys.argv) > 2 and sys.argv[1] == '--check':
        part = sys.argv[2]
        tag = re.sub(r'[^a-z0-9]', '_', part.lower())
        out = build('_check_%s.gd' % tag, part)
        # class_name 이 겹치지 않게 검사 파일은 이름을 지워요
        s = open(out, encoding='utf-8').read().replace('class_name CoreRules\n', '', 1)
        open(out, 'w', encoding='utf-8').write(s)
        rel = 'res://core/' + os.path.basename(out)
        probe = os.path.join(ROOT, 'tools', '_check_%s_run.gd' % tag)
        open(probe, 'w').write('extends SceneTree\nfunc _init():\n\tvar s = load("%s")\n\tprint("CHECK_OK" if s != null and s.can_instantiate() else "CHECK_FAIL")\n\tquit()\n' % rel)
        r = subprocess.run(['godot', '--headless', '--path', ROOT, '--script', 'res://tools/' + os.path.basename(probe)], capture_output=True, text=True, timeout=300)
        lines = [l for l in (r.stdout + r.stderr).splitlines() if 'ERROR' in l or 'CHECK_' in l or 'at: ' in l]
        print('\n'.join(lines[:80]))
        os.remove(out); os.remove(probe)
        for ext in ('.uid',):
            for p in (out + ext, probe + ext):
                if os.path.exists(p): os.remove(p)
    else:
        print(build())
