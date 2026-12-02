"""check-mdx-traps.py — /validate-mdx 의 5대 함정 + 단일 물결표 + frontmatter 를 코드블록 인식하며 검사

사용: python3 scripts/check-mdx-traps.py content/<cat>/<slug>.mdx [...]   (저장소 루트에서)
- 코드블록 밖: <br>, {중괄호}, <숫자, void element, 단일 물결표(GFM 취소선)
- mermaid 블록 안: subgraph 이름 공백, 따옴표 없는 특수문자 라벨, cylinder 괄호, 유니코드 화살표
- frontmatter: 필수 필드, 한 줄 description, quiz 형식, dangling connections
2026-12-02 도입. 심어 둔 함정 6개를 6개 모두 잡는 것으로 자체 시험함. 종료코드: 문제 있으면 1.
"""
import re, sys, os, json, subprocess

TILDE = chr(126)
single_tilde = re.compile("(?<!%s)%s(?!%s)" % (TILDE, TILDE, TILDE))

failed = False
for f in sys.argv[1:]:
    t = open(f).read()
    _, fm, body = t.split('---', 2)
    d = json.loads(subprocess.check_output(['node','-e',"const m=require('gray-matter');process.stdout.write(JSON.stringify(m(require('fs').readFileSync(process.argv[1],'utf8')).data))",f]))
    off = fm.count('\n') + 2
    issues = []
    for k in ['title', 'category', 'date', 'tags', 'confidence', 'connections', 'description', 'quiz']:
        if k not in d:
            issues.append(f'frontmatter {k} 누락')
    if '\n' in str(d.get('description', '')).strip():
        issues.append('description 여러 줄')
    for i, q in enumerate(d.get('quiz', [])):
        if len(q['choices']) != 4 or not (0 <= q['answer'] <= 3):
            issues.append(f'quiz{i+1} 형식')
    for c in d.get('connections', []):
        if not os.path.exists(f'content/{c}.mdx'):
            issues.append(f'dangling {c}')
    inblock = None
    for n, l in enumerate(body.split('\n'), off):
        s = l.strip()
        m = re.match(r'^(```|' + TILDE * 3 + r')(\w*)', s)
        if m:
            inblock = None if inblock else (m.group(2) or 'code')
            continue
        if inblock == 'mermaid':
            if re.match(r'subgraph\s+\w+\s+\w', s) and not re.match(r'subgraph\s+\w+\s*\[', s):
                issues.append(f'{n}: 함정2 subgraph 공백')
            for lab in re.findall(r'[\[{]([^"\[\]{}][^\]}]*)[\]}]', s):
                if re.search(r'<br|→|<|>|\(|\)|:', lab):
                    issues.append(f'{n}: 함정4 따옴표 없는 특수문자 라벨 [{lab}]')
            if re.search(r'\[\("[^"]*\(', s):
                issues.append(f'{n}: 함정5 cylinder 괄호')
            for el in re.findall(r'\|([^|]*)\|', s):
                if re.search(r'[()]', el):
                    issues.append(f'{n}: mermaid 화살표 라벨 괄호 (validate-content 가 빌드 실패시킴)')
            if '→' in s:
                issues.append(f'{n}: mermaid 유니코드 화살표')
            continue
        if inblock:
            continue
        out = re.sub(r'`[^`]*`', '', l)
        if re.search(r'<br\s*>', out):
            issues.append(f'{n}: 함정1 <br>')
        if re.search(r'[{}]', out):
            issues.append(f'{n}: 함정3 중괄호 → {out.strip()[:60]}')
        if re.search(r'<\d', out):
            issues.append(f'{n}: 함정3 <숫자')
        if re.search(r'<(hr|col|img|input)(?![^>]*/>)', out):
            issues.append(f'{n}: 함정3 void element')
        if single_tilde.search(out):
            issues.append(f'{n}: 단일 물결표(취소선 위험) → {out.strip()[:60]}')
    print(f"{'✅' if not issues else '❌'} {f.split('/')[-1]} — {len(issues)}건")
    for i in issues:
        print('   ', i)
    if issues:
        failed = True

sys.exit(1 if failed else 0)
