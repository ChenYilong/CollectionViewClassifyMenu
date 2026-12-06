#!/usr/bin/env python3
"""Manual row 9: the HarmonyOS animation tab keeps its selection across the Liquid Glass switch.
Usage: harmony/scripts/check-animation-selection.py [label]; needs the example installed on the connected emulator
(HDC_BIN: another hdc). Screenshots and the layout dump go to $TMPDIR."""
import json, os, subprocess, sys, tempfile, time
HDC = os.environ.get('HDC_BIN', '/Applications/DevEco-Studio.app/Contents/sdk/default/openharmony/toolchains/hdc')
OUT = tempfile.gettempdir()
LABEL = sys.argv[1] if len(sys.argv) > 1 else 'run'
APP = 'com.cyl.classifymenu.example'
def sh(*args):
    return subprocess.run([HDC, 'shell', *args], capture_output=True, text=True, timeout=60).stdout
def layout():
    sh('uitest', 'dumpLayout', '-p', '/data/local/tmp/l.json')
    path = os.path.join(OUT, 'l.json')
    subprocess.run([HDC, 'file', 'recv', '/data/local/tmp/l.json', path], capture_output=True, timeout=60)
    nodes = []
    def walk(n, ids):
        a = n.get('attributes', {})
        k = a.get('key') or a.get('id') or ''
        nodes.append((a, k, ids))
        for c in n.get('children', []):
            walk(c, ids + [k])
    walk(json.load(open(path)), [])
    return nodes
def centre(bounds):
    x1, y1, x2, y2 = map(int, bounds.replace('][', ',').strip('[]').split(','))
    return (x1 + x2) // 2, (y1 + y2) // 2
def tap(key):
    for a, k, _ in layout():
        if k == key:
            x, y = centre(a['bounds'])
            sh('uitest', 'uiInput', 'click', str(x), str(y))
            time.sleep(3)
            return
    sys.exit('not found: ' + key)
def selected():
    """{section: [indexes of selected tags]} for the first two sections."""
    result = {'0': [], '1': []}
    for a, k, ids in layout():
        if a.get('selected') == 'true' and k == 'CYLTagListItem':
            owner = next((i for i in reversed(ids) if i.startswith('CYLTagListItem-')), '')
            parts = owner.split('-')
            if len(parts) == 3 and parts[1] in result:
                result[parts[1]].append(int(parts[2]))
    return result
def glass():
    return next((a.get('checked') for a, k, _ in layout() if k == 'glassSwitch'), None)
def shot(name):
    sh('snapshot_display', '-f', '/data/local/tmp/a.jpeg')
    subprocess.run([HDC, 'file', 'recv', '/data/local/tmp/a.jpeg', os.path.join(OUT, 'row9-%s-%s.jpeg' % (LABEL, name))], capture_output=True, timeout=60)

sh('power-shell', 'wakeup')
sh('aa', 'force-stop', APP)
sh('aa', 'start', '-a', 'EntryAbility', '-b', APP)
time.sleep(6)
tap('cyl-tab-动效')
time.sleep(3)
glass_start = glass()
print('start                 glass=%s selected=%s' % (glass_start, selected()))
tap('CYLTagListItem-0-1')
tap('CYLTagListItem-1-1')
before = selected()
print('after two taps        glass=%s selected=%s' % (glass(), before))
shot('1-tapped')
results = []
for step in ('flip-1', 'flip-2'):
    tap('glassSwitch')
    time.sleep(3)
    now = selected()
    results.append(now == before)
    print('%-21s glass=%s selected=%s' % (step, glass(), now))
    shot(step)
alive = bool(sh('pidof', APP).strip())
ok = before == {'0': [1], '1': [1]} and all(results) and alive
print('app alive=%s  RESULT=%s' % (alive, 'PASS' if ok else 'FAIL'))
sys.exit(0 if ok else 1)
