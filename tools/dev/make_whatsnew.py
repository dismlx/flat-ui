import os
import re
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import strip_lua

ROOT = os.path.dirname(os.path.dirname(HERE))
SOURCE = os.path.join(ROOT, 'CHANGELOG.md')
OUT = os.path.join(ROOT, 'FlatUI', 'WhatsNewData.lua')
ADDON = os.path.join(ROOT, 'FlatUI')
CONFIG = os.path.join(ADDON, 'Config.lua')
TOC = os.path.join(ADDON, 'FlatUI.toc')
SINCE = os.path.join(HERE, 'row_since.tsv')
USAGE = 'Usage: python3 tools/dev/make_whatsnew.py [--check]'
SECTIONS = 6
WHOLE = 3
MAX_BULLETS = 40
TRIMS = (40, 20, 10)
MAX_BYTES = 200000
HEADING = re.compile(r'^##\s+(\d+(?:\.\d+)+)\s*$')
BULLET = re.compile(r'^-\s+(.*)$')
SUB = re.compile(r'^\s+[-*]\s+(.*)$')
FOREVER = re.compile(r'^For WoW: Forever .*interface number stays', re.I)
BOLD_ON, BOLD_OFF = '\x01', '\x02'
SINCE_HEAD = 'path\tversion'
PATHS = r'''
local ns = {}
assert(loadfile(arg[1]))("FlatUI", ns)
for _, page in ipairs(ns.PAGES) do
	for _, item in ipairs(page) do
		if type(item) == "table" and item.key then
			io.write((item.page or page.owner or page.key) .. "." .. item.key .. "\n")
		end
	end
end
'''


class Fail(Exception):
    pass


def lua():
    for name in ('lua5.4', 'lua'):
        found = shutil.which(name)
        if found:
            return found
    raise Fail('needs Lua 5.4 (lua5.4 on the path)')


def load_paths():
    if not os.path.isfile(CONFIG):
        raise Fail('no file at %s' % CONFIG)
    done = subprocess.run([lua(), '-', CONFIG], input=PATHS, capture_output=True, text=True)
    if done.returncode != 0:
        raise Fail('Config.lua did not load: %s' % done.stderr.strip())
    paths = [line for line in done.stdout.split('\n') if line]
    if not paths:
        raise Fail('Config.lua has no setting')
    return paths


def load_version():
    if not os.path.isfile(TOC):
        raise Fail('no file at %s' % TOC)
    with open(TOC, encoding='utf-8') as handle:
        found = re.search(r'^## Version:\s*(\S+)', handle.read(), re.M)
    if not found:
        raise Fail('no version in FlatUI.toc')
    return found.group(1)


def since_rows(paths, version):
    known = {}
    if os.path.exists(SINCE):
        with open(SINCE, encoding='utf-8') as handle:
            lines = handle.read().split('\n')
        for line in lines[1:]:
            if not line.strip():
                continue
            parts = line.split('\t')
            if len(parts) != 2 or not parts[0] or not re.match(r'^\d+(?:\.\d+)+$', parts[1]):
                raise Fail('a line of %s is not "path<TAB>version": %s' % (os.path.relpath(SINCE, ROOT), line))
            known[parts[0]] = parts[1]
    since = {}
    for path in paths:
        since[path] = known.get(path, version)
    text = '\n'.join([SINCE_HEAD] + ['%s\t%s' % (path, since[path]) for path in sorted(since)]) + '\n'
    return since, text


def section_rows(section, since, paths):
    return [path for path in paths if since.get(path) == section['version']]


def game_text(text):
    text = re.sub(r'!\[([^\]]*)\]\([^)]*\)', r'\1', text)
    text = re.sub(r'\[([^\]]+)\]\([^)]*\)', r'\1', text)
    text = re.sub(r'<(https?://[^>]+)>', r'\1', text)
    text = re.sub(r'`+([^`]*)`+', r'\1', text)
    text = text.replace('`', '')
    text = re.sub(r'\*\*(.+?)\*\*', lambda m: BOLD_ON + m.group(1) + BOLD_OFF, text)
    text = re.sub(r'(?<![\w*])\*(?![\s*])([^*]+?)(?<![\s*])\*(?![\w*])', r'\1', text)
    text = text.replace('**', '')
    text = re.sub(r'\\([\\`*_{}\[\]()#+\-.!|<>])', r'\1', text)
    text = text.replace('&nbsp;', ' ').replace('&amp;', '&').replace('&lt;', '<').replace('&gt;', '>')
    text = re.sub(r'\s+', ' ', text).strip()
    return text.replace('|', '||')


def read_sections(path):
    if not os.path.isfile(path):
        raise Fail('no changelog at %s' % path)
    with open(path, encoding='utf-8') as handle:
        source = handle.read()
    sections, current, bullet = [], None, None
    for raw in source.split('\n'):
        line = raw.rstrip()
        heading = HEADING.match(line)
        if heading:
            if len(sections) == SECTIONS:
                break
            current = {'version': heading.group(1), 'bullets': []}
            sections.append(current)
            bullet = None
            continue
        if current is None:
            continue
        if line.startswith('#'):
            bullet = None
            continue
        if not line.strip():
            bullet = None
            continue
        sub = SUB.match(line)
        if sub and bullet is not None:
            bullet['subs'].append(sub.group(1))
            continue
        top = BULLET.match(line)
        if top:
            bullet = {'text': top.group(1), 'subs': []}
            current['bullets'].append(bullet)
            continue
        if bullet is not None:
            if bullet['subs']:
                bullet['subs'][-1] += ' ' + line.strip()
            else:
                bullet['text'] += ' ' + line.strip()
            continue
        bullet = {'text': line.strip(), 'subs': []}
        current['bullets'].append(bullet)
    if not sections:
        raise Fail('the changelog has no version heading such as "## 0.5.43"')
    return sections


def section_lines(section, limit=None):
    lines = []
    for bullet in section['bullets']:
        text = game_text(bullet['text'])
        if FOREVER.match(text):
            continue
        subs = [game_text(sub) for sub in bullet['subs']]
        subs = [sub for sub in subs if sub]
        if subs:
            text = '\n'.join([text] + ['- ' + sub for sub in subs])
        if text:
            lines.append(text)
    if limit is not None and len(lines) > limit:
        left = len(lines) - limit
        lines = lines[:limit]
        lines.append('And %d more %s in the full changelog on CurseForge.' % (left, 'change' if left == 1 else 'changes'))
    return lines


def lua_string(text):
    out = ['"']
    for char in text:
        if char == '\\':
            out.append('\\\\')
        elif char == '"':
            out.append('\\"')
        elif char == '\n':
            out.append('\\n')
        elif char == BOLD_ON:
            out.append('\\001')
        elif char == BOLD_OFF:
            out.append('\\002')
        elif ord(char) < 32 or ord(char) == 127:
            out.append('\\%03d' % ord(char))
        else:
            out.append(char)
    out.append('"')
    return ''.join(out)


def first_limits(sections):
    limits, whole = [], 0
    for section in sections:
        if whole < WHOLE:
            limits.append(None)
            if section_lines(section):
                whole += 1
        else:
            limits.append(MAX_BULLETS)
    return limits


def lua_text(sections, limits, since, paths):
    out = ['local _, ns = ...\n', '\n', 'ns.WhatsNewData = {\n']
    for section, limit in zip(sections, limits):
        out.append('\t{\n')
        out.append('\t\tversion = %s,\n' % lua_string(section['version']))
        lines = section_lines(section, limit)
        if lines:
            out.append('\t\tlines = {\n')
            for line in lines:
                out.append('\t\t\t%s,\n' % lua_string(line))
            out.append('\t\t},\n')
        else:
            out.append('\t\tlines = {},\n')
        rows = section_rows(section, since, paths)
        if rows:
            out.append('\t\trows = {\n')
            for row in rows:
                out.append('\t\t\t%s,\n' % lua_string(row))
            out.append('\t\t},\n')
        else:
            out.append('\t\trows = {},\n')
        out.append('\t},\n')
    out.append('}\n')
    return strip_lua.strip(''.join(out))


def size_of(text):
    return len(text.encode('utf-8'))


def fitted(sections, since, paths):
    limits = first_limits(sections)
    text = lua_text(sections, limits, since, paths)
    for index in range(len(sections) - 1, -1, -1):
        for trim in TRIMS:
            if size_of(text) < MAX_BYTES:
                return text, limits
            if limits[index] is None or limits[index] > trim:
                limits[index] = trim
                text = lua_text(sections, limits, since, paths)
    if size_of(text) >= MAX_BYTES:
        raise Fail('the file would be %d bytes, %d or more, even with every version cut to %d lines' % (size_of(text), MAX_BYTES, TRIMS[-1]))
    return text, limits


def read_back(text, sections, paths):
    versions = re.findall(r'^\t\tversion = "([^"]*)",$', text, re.M)
    if versions != [s['version'] for s in sections]:
        raise Fail('the versions read back are not those of the changelog')
    known = set(paths)
    for block in re.findall(r'^\t\trows = \{\n((?:\t\t\t"[^"]*",\n)*)\t\t\},$', text, re.M):
        for path in re.findall(r'"([^"]*)"', block):
            if path not in known:
                raise Fail('a rows path is not a setting of Config.lua: %s' % path)
    for marker in ('**', '`', ']('):
        if marker in text:
            raise Fail('markdown "%s" is left in the text' % marker)


def main():
    args = sys.argv[1:]
    check_only = '--check' in args
    if any(arg != '--check' for arg in args):
        print(USAGE)
        return 2
    try:
        sections = read_sections(SOURCE)
        paths = load_paths()
        since, since_text = since_rows(paths, load_version())
        text, limits = fitted(sections, since, paths)
        read_back(text, sections, paths)
        size = size_of(text)
    except Fail as err:
        print('FAILED: %s; nothing written.' % err)
        return 1
    summary = ', '.join('%s %d' % (s['version'], len(section_lines(s, limit))) for s, limit in zip(sections, limits))
    counts = ', '.join('%s %d' % (s['version'], len(section_rows(s, since, paths))) for s in sections)
    print('WhatsNewData.lua: %d versions (%s); rows %s; %d bytes' % (len(sections), summary, counts, size))
    made = (
        (SINCE, since_text, 'Config.lua and FlatUI.toc'),
        (OUT, text, 'CHANGELOG.md, Config.lua and tools/dev/row_since.tsv'),
    )
    stale = []
    for path, wanted, sources in made:
        current = None
        if os.path.exists(path):
            with open(path, encoding='utf-8', newline='') as handle:
                current = handle.read()
        stale.append((path, wanted, sources, current != wanted))
    if check_only:
        failed = False
        for path, wanted, sources, differs in stale:
            name = os.path.relpath(path, ROOT)
            if differs:
                print('FAILED: %s is not what %s make; run without --check to write it.' % (name, sources))
                failed = True
            else:
                print('--check: %s is what %s make; nothing written.' % (name, sources))
        return 1 if failed else 0
    for path, wanted, sources, differs in stale:
        name = os.path.relpath(path, ROOT)
        if not differs:
            print('%s is current; nothing to write.' % name)
            continue
        with open(path, 'w', encoding='utf-8', newline='\n') as handle:
            handle.write(wanted)
        print('wrote %s' % name)
    return 0


if __name__ == '__main__':
    sys.exit(main())
