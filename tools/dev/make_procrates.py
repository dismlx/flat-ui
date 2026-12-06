import os
import re
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import addon_files
import strip_lua

ROOT = os.path.dirname(os.path.dirname(HERE))
SOURCE = os.path.join(HERE, 'procrates.tsv')
OUT = addon_files.find('ProcRates.lua')
USAGE = 'Usage: python3 tools/dev/make_procrates.py [--check]'
COLUMNS = ('kind', 'id', 'name', 'ppm', 'chance', 'icd', 'trigger', 'estimated', 'effect', 'pieces', 'alt_id', 'note', 'sim', 'source')
KINDS = ('item', 'enchant', 'set')
SIMS = ('classic', 'sod')
NONE = 'not modelled'
TABLES = (('item', 'ITEMS'), ('enchant', 'ENCHANTS'), ('set', 'SETS'))
MAX_BYTES = 60000
NUMBER = re.compile(r'^(?:0|[1-9]\d*)(?:\.\d+)?$')
WHOLE = re.compile(r'^[1-9]\d*$')
SET_IDS = re.compile(r'^[1-9]\d*(?: [1-9]\d*)*$')
SOURCE_LINE = re.compile(r'^sim/[\w/]+\.go:\d+(?:,\d+)*$')
CHANGED = re.compile(r'\bin SoD\b')
PLAIN = re.compile(r'^[^\t\n"\\|]+$')
ON = (
    ('hit with this weapon', 'a hit', True),
    ('hit with the enchanted weapon', 'a hit', True),
    ('melee hit with this weapon', 'a hit', True),
    ('hit with this weapon or damage spell hit', 'a hit or damage spell hit', True),
    ('hit with the enchanted weapon or damage spell hit', 'a hit or damage spell hit', True),
    ('melee hit', 'a melee hit', False),
    ('main-hand melee hit', 'a main-hand hit', False),
    ('melee or ranged hit', 'a melee or ranged hit', False),
    ('ranged hit', 'a ranged hit', False),
    ('melee auto attack', 'a melee auto attack', False),
    ('main-hand auto attack', 'a main-hand auto attack', False),
    ('melee or ranged auto attack', 'an auto attack', False),
    ('melee or ranged attack', 'a melee or ranged attack', False),
    ('melee attack or direct spell cast, not ranged', 'a melee attack or spell cast', False),
    ('melee or ranged auto attack, or damage or healing spell cast', 'an auto attack or spell cast', False),
    ('melee or ranged attack, or a spell or special attack that lands', 'an attack or spell', False),
    ('offensive ability that costs rage', 'an offensive ability that costs rage', False),
    ('combo point spent on Eviscerate', 'a combo point spent on Eviscerate', False),
    ('damage spell hit', 'a damage spell hit', False),
    ('damage spell cast', 'a damage spell cast', False),
    ('damage or healing spell cast', 'a spell cast', False),
    ('damage or healing spell hit', 'a spell hit', False),
    ('healing spell', 'a healing spell', False),
    ('spell critical hit', 'a spell critical strike', False),
    ('Nature spell critical hit', 'a Nature spell critical strike', False),
    ('periodic spell damage', 'a periodic damage tick', False),
    ('Shadow periodic damage', 'a Shadow periodic damage tick', False),
    ('Fire spell hit that is not periodic', 'a direct Fire spell hit', False),
    ('Arcane Missiles, Fireball or Frostbolt hit', 'an Arcane Missiles, Fireball or Frostbolt hit', False),
    ('Lightning Bolt, Chain Lightning or shock hit', 'a Lightning Bolt, Chain Lightning or shock hit', False),
    ('Judgement cast', 'a Judgement cast', False),
    ('struck by a melee attack', 'a melee hit taken', False),
    ('struck by a spell', 'a spell hit taken', False),
    ('block', 'a block', False),
    ("the condemned enemy's auto attacks", 'an auto attack of the condemned enemy', False),
)
PER_MINUTE = {'hit with this weapon', 'hit with the enchanted weapon', 'melee hit with this weapon', 'melee hit', 'main-hand melee hit',
              'melee or ranged hit', 'ranged hit', 'melee auto attack', 'main-hand auto attack', 'melee or ranged auto attack'}
READ_BACK = r'''
local text = io.read("a")
local chunk = assert(load(text, "=ProcRates.lua", "t", {}))
local ns = {}
chunk("FlatUI", ns)
local R = assert(ns.ProcRates, "no ns.ProcRates")
local function V(value)
	if value == nil or value == false then
		return ""
	elseif type(value) == "number" then
		return string.format("%.17g", value)
	end
	return tostring(value)
end
for _, pair in ipairs({ { "item", R.ITEMS }, { "enchant", R.ENCHANTS }, { "set", R.SETS } }) do
	for key, rows in pairs(pair[2]) do
		for _, row in ipairs(rows) do
			assert(#row <= 7, "a row has more than 7 fields")
			local on = assert(R.ON[row[4]], "a row has no ON entry")
			io.write(table.concat({ pair[1], V(key), V(row[1]), V(row[2]), V(row[3]), on, R.OWN[row[4]] and "own" or "",
				row[5] == true and "about" or "", V(row[6]), V(row[7]) }, "\t"), "\n")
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


def number(text, what, where, low=0.0, high=None):
    if text == '':
        return None
    if not NUMBER.match(text):
        raise Fail('%s: %s is not a plain number: %r' % (where, what, text))
    value = float(text)
    if value <= low or (high is not None and value > high):
        raise Fail('%s: %s %s is out of range' % (where, what, text))
    return value


def read_rows(path):
    if not os.path.isfile(path):
        raise Fail('no table at %s' % path)
    with open(path, encoding='utf-8', newline='') as handle:
        text = handle.read()
    if '\r' in text:
        raise Fail('%s has carriage returns' % os.path.relpath(path, ROOT))
    lines = text.split('\n')
    if lines and lines[-1] == '':
        lines.pop()
    if not lines or tuple(lines[0].split('\t')) != COLUMNS:
        raise Fail('the first line of %s is not the header %s' % (os.path.relpath(path, ROOT), ' '.join(COLUMNS)))
    triggers = {trigger: (phrase, own) for trigger, phrase, own in ON}
    rows = []
    for number_of, line in enumerate(lines[1:], 2):
        where = 'line %d' % number_of
        fields = line.split('\t')
        if len(fields) != len(COLUMNS):
            raise Fail('%s has %d fields, not %d' % (where, len(fields), len(COLUMNS)))
        row = dict(zip(COLUMNS, fields))
        for column, value in row.items():
            if value != value.strip() or (value and not PLAIN.match(value)):
                raise Fail('%s: %s %r has blanks at an end, a quote, a backslash or a bar' % (where, column, value))
        kind = row['kind']
        if kind not in KINDS:
            raise Fail('%s: kind %r is not one of %s' % (where, kind, ', '.join(KINDS)))
        if kind == 'set':
            key = row['id']
            if not key:
                raise Fail('%s: a set with no name' % where)
        else:
            if not WHOLE.match(row['id']):
                raise Fail('%s: id %r is not a whole number' % (where, row['id']))
            key = int(row['id'])
        if not row['name']:
            raise Fail('%s: no name' % where)
        where = '%s (%s)' % (where, row['name'])
        ppm = number(row['ppm'], 'ppm', where)
        chance = number(row['chance'], 'chance', where, high=1.0)
        icd = number(row['icd'], 'icd', where)
        if ppm is not None and chance is not None:
            raise Fail('%s: both a rate a minute and a chance' % where)
        trigger = row['trigger']
        if trigger == NONE:
            if row['sim'] != 'classic' or ppm is not None or chance is not None or icd is not None or row['effect']:
                raise Fail('%s: %r is only for a classic row with no rate a minute, chance, cooldown or effect' % (where, NONE))
        elif ppm is None and chance is None and icd is None:
            raise Fail('%s: no rate a minute, chance or cooldown' % where)
        elif trigger not in triggers:
            raise Fail('%s: trigger %r is not one of ON; add its words there' % (where, trigger))
        if ppm is not None and trigger not in PER_MINUTE:
            raise Fail('%s: a rate a minute on %r, which is not a hit' % (where, trigger))
        if row['estimated'] not in ('yes', 'no'):
            raise Fail('%s: estimated is %r, not yes or no' % (where, row['estimated']))
        if row['sim'] not in SIMS:
            raise Fail('%s: sim is %r, not one of %s' % (where, row['sim'], ', '.join(SIMS)))
        if row['sim'] == 'classic' and row['alt_id']:
            raise Fail('%s: a classic row with an alt_id; its id is the classic ID' % where)
        pieces = None
        if kind == 'set':
            if not WHOLE.match(row['pieces']):
                raise Fail('%s: a set row with pieces %r' % (where, row['pieces']))
            pieces = int(row['pieces'])
            if row['alt_id'] and not SET_IDS.match(row['alt_id']):
                raise Fail('%s: alt_id %r is not set IDs' % (where, row['alt_id']))
        else:
            if row['pieces']:
                raise Fail('%s: pieces on a row that is not a set' % where)
            if row['alt_id'] and not WHOLE.match(row['alt_id']):
                raise Fail('%s: alt_id %r is not a whole number' % (where, row['alt_id']))
        if not SOURCE_LINE.match(row['source']):
            raise Fail('%s: source %r is not a path and line of the simulator' % (where, row['source']))
        effect = row['effect']
        if kind == 'enchant':
            name = row['name']
        else:
            name = effect if effect[:1].isupper() else None
        rows.append({
            'kind': kind, 'key': key, 'ppm': ppm, 'chance': chance, 'icd': icd, 'trigger': trigger, 'about': row['estimated'] == 'yes',
            'name': name, 'pieces': pieces, 'effect': effect, 'alt': row['alt_id'] if kind == 'item' else '', 'note': row['note'], 'sim': row['sim'],
            'ppm_text': row['ppm'], 'chance_text': row['chance'], 'icd_text': row['icd'], 'none': trigger == NONE,
        })
    if not rows:
        raise Fail('%s has no rows' % os.path.relpath(path, ROOT))
    seen = set()
    for row in rows:
        mark = (row['kind'], row['key'], row['effect'], row['pieces'], row['sim'])
        if mark in seen:
            raise Fail('%s %s is in the table twice with the same effect, pieces and sim' % (row['kind'], row['key']))
        seen.add(mark)
    return rows


def classic(rows, ours):
    items = {}
    for row in rows:
        if row['kind'] == 'item':
            items.setdefault(row['key'], []).append(row)
    taken, left = {}, []
    for key in sorted(items):
        alts = {row['alt'] for row in items[key]}
        if len(alts) != 1:
            raise Fail('item %d: its rows name different classic IDs: %s' % (key, ', '.join(sorted(a or 'none' for a in alts))))
        alt = alts.pop()
        if not alt:
            continue
        alt = int(alt)
        if ('item', alt) in ours:
            left.append((alt, key, None))
            continue
        if alt in items:
            raise Fail('item %d: its classic ID %d has rows of its own' % (key, alt))
        if alt in taken:
            raise Fail('items %d and %d name the same classic ID %d' % (taken[alt], key, alt))
        why = None
        if any(row['effect'] for row in items[key]):
            why = 'effects of its own'
        elif any(CHANGED.search(row['note']) for row in items[key]):
            why = 'a rate changed in Season of Discovery'
        if why:
            left.append((alt, key, why))
            continue
        taken[alt] = key
    return {alt: items[key] for alt, key in taken.items()}, left


def lua_string(text):
    return '"%s"' % text


def lua_number(value, text):
    if value is None:
        return 'false'
    if value == int(value):
        return str(int(value))
    return text


def build(rows):
    phrases, own = [], {}
    for trigger, phrase, mine in ON:
        if phrase in own and own[phrase] != mine:
            raise Fail('ON: %r is a hit with this weapon for one trigger and not for another' % phrase)
        own[phrase] = mine
    ours = {(row['kind'], row['key']) for row in rows if row['sim'] == 'classic'}
    kept = [row for row in rows if row['sim'] == 'classic' or (row['kind'], row['key']) not in ours]
    alts, left = classic([row for row in kept if row['sim'] == 'sod'], ours)
    kept_out = [row for row in kept if not row['none']]
    used = {row['trigger'] for row in kept_out}
    for trigger, phrase, _ in ON:
        if trigger in used and phrase not in phrases:
            phrases.append(phrase)
    index = {phrase: number_of for number_of, phrase in enumerate(phrases, 1)}
    words = {trigger: phrase for trigger, phrase, _ in ON}
    tables = {'item': {}, 'enchant': {}, 'set': {}}
    for row in kept_out:
        tables[row['kind']].setdefault(row['key'], []).append(dict(row))
    for alt, from_rows in alts.items():
        tables['item'][alt] = [dict(row, key=alt, about=True) for row in from_rows]
    for kind_rows in tables.values():
        for key_rows in kind_rows.values():
            for row in key_rows:
                row['on'] = index[words[row['trigger']]]
                row['phrase'] = words[row['trigger']]
                row['own'] = own[row['phrase']]
    return phrases, own, tables, alts, left, len(rows) - len(kept)


def lua_row(row):
    fields = [lua_number(row['ppm'], row['ppm_text']), lua_number(row['chance'], row['chance_text']), lua_number(row['icd'], row['icd_text']),
              str(row['on']), 'true' if row['about'] else 'false', lua_string(row['name']) if row['name'] else 'false',
              str(row['pieces']) if row['pieces'] else 'false']
    while len(fields) > 4 and fields[-1] == 'false':
        fields.pop()
    return '{ %s }' % ', '.join(fields)


def lua_key(kind, key):
    if kind == 'set':
        return '[%s]' % lua_string(key)
    return '[%d]' % key


def lua_text(phrases, own, tables):
    out = ['local _, ns = ...\n', '\n', 'ns.ProcRates = {\n']
    out.append('\tON = { %s },\n' % ', '.join(lua_string(phrase) for phrase in phrases))
    out.append('\tOWN = { %s },\n' % ', '.join('[%d] = true' % number_of for number_of, phrase in enumerate(phrases, 1) if own[phrase]))
    for kind, name in TABLES:
        out.append('\t%s = {\n' % name)
        for key in sorted(tables[kind]):
            out.append('\t\t%s = { %s },\n' % (lua_key(kind, key), ', '.join(lua_row(row) for row in tables[kind][key])))
        out.append('\t},\n')
    out.append('}\n')
    return strip_lua.strip(''.join(out))


def expected_lines(tables):
    lines = []
    for kind, _ in TABLES:
        for key in tables[kind]:
            for row in tables[kind][key]:
                values = [kind, key if kind == 'set' else '%.17g' % key]
                for field in ('ppm', 'chance', 'icd'):
                    values.append('' if row[field] is None else '%.17g' % row[field])
                values += [row['phrase'], 'own' if row['own'] else '', 'about' if row['about'] else '', row['name'] or '',
                           '%.17g' % row['pieces'] if row['pieces'] else '']
                lines.append('\t'.join(values))
    return sorted(lines)


def read_back(text, tables):
    done = subprocess.run([lua(), '-e', READ_BACK], input=text, capture_output=True, text=True)
    if done.returncode != 0:
        raise Fail('ProcRates.lua did not load: %s' % done.stderr.strip())
    got = sorted(line for line in done.stdout.split('\n') if line)
    wanted = expected_lines(tables)
    if got != wanted:
        missing = [line for line in wanted if line not in got][:3]
        extra = [line for line in got if line not in wanted][:3]
        raise Fail('ProcRates.lua does not read back as the table: missing %s; extra %s' % (missing, extra))


def run_checks(path):
    status = 0
    if shutil.which('luac5.4'):
        done = subprocess.run(['luac5.4', '-p', path], capture_output=True, text=True)
        print('luac5.4 -p: %s' % ('clean' if done.returncode == 0 else done.stderr.strip()))
        status |= done.returncode
    check = os.path.join(HERE, 'lua51_check.py')
    if os.path.exists(check):
        done = subprocess.run([sys.executable, check, path], capture_output=True, text=True)
        print('lua51_check.py: %s' % ('clean' if done.returncode == 0 else done.stdout.strip()))
        status |= done.returncode
    return status


def main():
    args = sys.argv[1:]
    check_only = '--check' in args
    if any(arg != '--check' for arg in args):
        print(USAGE)
        return 2
    try:
        rows = read_rows(SOURCE)
        phrases, own, tables, alts, left, replaced = build(rows)
        text = lua_text(phrases, own, tables)
        read_back(text, tables)
        size = len(text.encode('utf-8'))
        if size >= MAX_BYTES:
            raise Fail('the file would be %d bytes, %d or more' % (size, MAX_BYTES))
    except Fail as err:
        print('FAILED: %s; nothing written.' % err)
        return 1
    counts = {kind: sum(len(v) for v in tables[kind].values()) for kind in KINDS}
    print('ProcRates.lua: %d rows; %d items (%d of them by the classic ID the simulator names), %d enchants, %d sets; %d kinds of trigger; '
          '%d bytes' % (len(rows), len(tables['item']), len(alts), len(tables['enchant']), len(tables['set']), len(phrases), size))
    print('rows: %s' % ', '.join('%s %d' % (kind, counts[kind]) for kind in KINDS))
    by_sim = {sim: sum(1 for kind_rows in tables.values() for key_rows in kind_rows.values() for row in key_rows if row['sim'] == sim)
              for sim in SIMS}
    print('from the classic simulator %d rows, from the Season of Discovery simulator %d rows; %d Season of Discovery rows and %d classic IDs '
          'they name give way to classic rows; %d classic rows the simulator has no rate for give no line' % (by_sim['classic'], by_sim['sod'], replaced,
          len({one[0] for one in left if one[2] is None}), sum(1 for row in rows if row['none'])))
    for alt, key, why in left:
        if why:
            print('classic ID %d of item %d left out: %s' % (alt, key, why))
    name = os.path.relpath(OUT, ROOT)
    current = None
    if os.path.exists(OUT):
        with open(OUT, encoding='utf-8', newline='') as handle:
            current = handle.read()
    if check_only:
        if current != text:
            print('FAILED: %s is not what tools/dev/procrates.tsv makes; run without --check to write it.' % name)
            return 1
        print('--check: %s is what tools/dev/procrates.tsv makes; nothing written.' % name)
        return 0
    if current == text:
        print('%s is current; nothing to write.' % name)
        return 0
    with open(OUT, 'w', encoding='utf-8', newline='\n') as handle:
        handle.write(text)
    print('wrote %s' % name)
    return 1 if run_checks(OUT) else 0


if __name__ == '__main__':
    sys.exit(main())
