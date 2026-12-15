"""Cross-check ordering, object IDs, charge use and costs in companion sandbox runs.

Pass one or more DevKit/state/tests/<run> directories. The scenario's own
required expectations must already have passed. Reads only the event reports.
"""

import argparse
import json
from pathlib import Path
import re


def require(condition, message):
    if not condition:
        raise ValueError(message)


def alt(owner, suffix):
    # DevKit's character_name() caps generated tester and alt names at 15 letters.
    return (owner + suffix)[:15]


def multi_attacker(events, owner, *, control=False):
    def marker(text):
        matches = [e['i'] for e in events if e['kind'] == 'system' and e['text'] == text]
        require(matches, f'missing order: {text}')
        return matches[0]

    regroup = marker('Companions regrouping: 2.')
    focus = marker('Companions focusing: 2.')
    holds = [e['i'] for e in events if e['kind'] == 'system' and e['text'] == 'Companions holding position: 2.']
    require(len(holds) == 2 and holds[0] < marker('Companions focusing: 1.') < holds[1] < regroup < focus,
            'expected Hold, single focus, Hold, regroup and party focus in order')
    # Posture and status announcements also use combat events, without a defender.
    fighting = [e for e in events if e['kind'] == 'combat' and e.get('defender') and e.get('defenderName')]

    def incoming(enemy, target):
        hits = [e for e in fighting if e['attackerName'].endswith(':' + enemy)
                and e['defenderName'].partition(' ')[0] == target and holds[1] < e['i'] < regroup]
        require(hits, f'no attack on {target} by {enemy} during the second Hold')
        return hits[-1]

    first = incoming('bantha', alt(owner, 'marks'))
    other = incoming('dewback', owner)
    require(first['attacker'] != other['attacker'], 'two attacker IDs required')
    require(not any(e['kind'] == 'combatAction' and e['attacker'] == first['defender']
                    and first['i'] < e['i'] < regroup for e in events), 'ally was fighting back before regroup')
    # A successful taunt may have no combat spam. A later hit or /roles can
    # already be on the next target. The action carries the actual target ID.
    actions = [e for e in events if e['kind'] == 'combatAction']
    ids = {e['attacker'] for e in actions if e['attackerName'] == alt(owner, 'brawl')}
    require(len(ids) == 1, 'expected one brawler identity during combat')
    tank = [e for e in actions if e['attacker'] in ids]
    require(regroup < tank[0]['i'] < focus, 'tank did not wait for regroup')
    require(tank[0]['defender'] == first['attacker'], 'first action did not protect the hurt ally')
    require(any(e['attacker'] == other['attacker'] and e['defender'] == other['defender']
                and regroup < e['i'] < focus for e in fighting), 'owner threat no longer active')
    directed = [e for e in tank if e['i'] > focus]
    require(directed and directed[0]['defender'] == other['attacker'],
            'first action after focus did not engage the other attacker')
    if control:
        moves = [e for e in fighting if e['attacker'] in ids and e['defender'] == first['attacker']
                 and regroup < e['i'] < focus]
        require(moves and re.match(r'^@cbt_spam:(intim|warcry)_', moves[0]['sid']),
                'the first move against the second attacker must be a control ability')
        require(all(e['damage'] == 0 for e in moves), 'controller damaged the secondary target')
        return f"{moves[0]['sid']} on {first['attacker']}, then {other['attacker']} under focus"
    return f"first tank target {first['attacker']}, then {other['attacker']} under focus"


def competing_medics(events, owner):
    treatments = []
    supplies = {alt(owner, suffix): [] for suffix in ('care', 'aid')}
    brawler = alt(owner, 'brawl')
    for event in events:
        if event['kind'] == 'sui':
            text = event['text']
            for medic, inventory in supplies.items():
                if f"{medic}'s gear and inventory" in text:
                    packs = [line.strip() for line in text.split('|') if 'Carrying: Small Stimpack' in line]
                    inventory.append(packs)
        if event['kind'] != 'system':
            continue
        m = re.fullmatch(r'(\w+) (heals|tends) (\w+) for (\d+)\.', event['text'])
        if m:
            require(m[2] == 'heals' and int(m[4]) > 0, 'unexpected fallback or empty treatment')
            treatments.append((m[1], m[3], event['ms']))
    require(len(treatments) == 4, f'expected four treatments, got {treatments}')
    for pair in (treatments[:2], treatments[2:]):
        require({t[0] for t in pair} == set(supplies), 'expected both medics in each round')
        require({t[1] for t in pair} == {brawler, 'you'}, 'same patient twice')
        require(pair[1][2] - pair[0][2] < 5000, 'treatments crossed a full healer cooldown')
    require(treatments[2][1] == brawler, 'wrong patient for the first final dose')
    pack = 'Carrying: Small Stimpack (System Generated)'
    for medic, inventory in supplies.items():
        require(inventory == [[], [pack + ' (2 charges)'], [pack + ' (1 charge)'], []],
                f'wrong supply history for {medic}: {inventory}')
    return ', '.join(f'{medic} to {patient} at {ms} ms' for medic, patient, ms in treatments)


def check_packs(events, doctor, pack, expected):
    history = []
    for event in events:
        if event['kind'] != 'sui' or event['title'] != f"{doctor}'s gear and inventory":
            continue
        require(not event.get('partial') and event['rows'], 'incomplete inventory window')
        history.append([row for row in event['rows'] if row.startswith('Carrying: ' + pack)])
    # Verify each whole window, including duplicate packs and spent items with zero charges.
    counts = {2: '2 charges', 1: '1 charge'}
    rows = [[f'Carrying: {pack} (System Generated) ({counts[n]})'] if n else [] for n in expected]
    require(history == rows, f'unexpected {pack} inventory history: {history}')


def doctor_care(events, owner):
    doctor = alt(owner, 'ward')
    check_packs(events, doctor, 'Health Wound Medpack', [2, 1])
    check_packs(events, doctor, 'Enhance Health Medpack', [2, 1])
    check_packs(events, doctor, 'Enhance Action Medpack', [2, 2])
    messages = [e for e in events if e['kind'] == 'system' and e['text'].startswith(doctor)]
    on = [e for e in messages if e['text'] == f"{doctor}'s healing is now On."]
    treatments = [e for e in messages if e['text'].startswith((doctor + ' heals ', doctor + ' enhances '))]
    require(len(on) == 1 and len(treatments) == 2, 'expected exactly one wound treatment and one enhancement')
    wound, buff = treatments
    require(on[0]['i'] < wound['i'] < buff['i'] and 'Health wound damage' in wound['text']
            and 'enhances your Health' in buff['text'], 'unexpected treatment order or attribute')
    return f"{wound['text']} {buff['text']} Action doses intact."


def check_warnings(events, medic, expected):
    # Archived SWG-085 scenarios predate supply reports. New scenarios request roles.
    if not any(e.get('command') == 'companion' and e.get('args') == 'roles' for e in events):
        return
    prefix = f'{medic} is out of '
    warnings = [e for e in events if e['kind'] == 'system' and e['text'].startswith(prefix)]
    require(len(warnings) == len(expected), 'missing or repeated depletion warning')
    for warning, (kind, treatment) in zip(warnings, expected):
        require(warning['text'].startswith(prefix + kind + '.') and abs(warning['ms'] - treatment['ms']) < 1000,
                f'expected one {kind} warning with the last treatment')


def medical_supplies(events, owner):
    medic = alt(owner, 'supply')
    system = [e for e in events if e['kind'] == 'system']
    roles = [e for e in system if e['text'].startswith(medic + ' - ')]
    heals = [e for e in system if e['text'].startswith(medic + ' heals you for ')]
    require(len(roles) == 5 and len(heals) == 4, 'expected five reports and four treatments')
    for i, role in enumerate(roles):
        require(re.search(rf'\bStims {4 - i}\b', role['text']) and 'Revives' not in role['text'],
                'count included unusable supplies')
        if i:
            require(roles[i - 1]['i'] < heals[i - 1]['i'] < role['i'], 'missing treatment between reports')
    gear = [e for e in events if e['kind'] == 'sui' and e['title'] == f"{medic}'s gear and inventory"]
    require(len(gear) == 2, 'expected inventories before and after restocking')
    for window in gear:
        require('Carrying: Small Stimpack - E (System Generated) (7 charges)' in window['rows']
                and 'Carrying: Resuscitation Kit (System Generated) (3 charges)' in window['rows'],
                'medic used a pack above its skill or an unlearned ability')
    require('Carrying: Small Stimpack (System Generated) (5 charges)' in gear[-1]['rows'], 'restock missing')
    check_warnings(events, medic, [('stimpacks', heals[-1])])
    fallback = [e for e in system if e['text'].startswith(medic + ' tends you for ')]
    require(len(fallback) == 1 and roles[-1]['i'] < fallback[0]['i'] < gear[0]['i'],
            'expected Tend Damage while out of usable stims')
    require(any(e['text'] == medic + ' is out of stimpacks. Tend Damage is still available.' for e in system),
            'missing Tend Damage reminder')
    return 'four usable doses across two packs, one depletion warning, Tend Damage and restock'


def cures(events, owner):
    doctor = alt(owner, 'cure')
    check_packs(events, doctor, 'Cure Poison Medicine', [2, 2, 1, 1, 0, 0, 0])
    check_packs(events, doctor, 'Cure Disease Medpack', [2, 2, 2, 1, 1, 0, 0])
    system = [e for e in events if e['kind'] == 'system']
    starts = [e for e in system if e['text'].startswith('@dot_message:start_')]
    stops = [e for e in system if e['text'].startswith('@dot_message:stop_')]
    care = [e for e in system if re.match(r'\w+ (treats|reduces|cures) your ', e['text'])]
    effects = ['bleeding', 'poisoned', 'diseased', 'poisoned', 'diseased']
    require(len(starts) == len(stops) == len(care) == len(effects), 'missing or duplicate effects or cures')
    treatments = {'bleeding': 'treats your bleeding', 'poisoned': 'cures your poison',
                  'diseased': 'cures your disease'}
    for i, effect in enumerate(effects):
        start, stop, treatment = starts[i], stops[i], care[i]
        require(start['text'] == '@dot_message:start_' + effect and stop['text'] == '@dot_message:stop_' + effect,
                f'wrong effect at treatment {i + 1}')
        require(treatment['text'] == f'{doctor} {treatments[effect]}.', 'wrong treatment')
        # The state change and the doctor's message can arrive in either order on the same tick.
        require(start['i'] < min(stop['i'], treatment['i']) and abs(stop['ms'] - treatment['ms']) < 1000
                and max(stop['ms'], treatment['ms']) - start['ms'] < 12000,
                f'{effect} did not clear promptly')
        if i:
            require(max(care[i - 1]['i'], stops[i - 1]['i']) < start['i'], 'overlapping effects')
    check_warnings(events, doctor, [('poison cures', care[-2]), ('disease cures', care[-1])])
    return 'first aid, two poison cures and two disease cures, both packs consumed'


def revive(events, owner):
    doctor = alt(owner, 'rev')
    check_packs(events, doctor, 'Resuscitation Kit', [2, 1, 0, 0])
    opened = [e for e in events if e['kind'] == 'sui' and e['title'] == '@base_player:revive_title']
    closed = [e for e in events if e['kind'] == 'suiClose' and e['page'] & 0xffff == 2]
    pages = [e['page'] for e in opened]
    require(len(pages) == len(set(pages)) == 3 and pages == [e['page'] for e in closed],
            f'expected exactly one close per cloning dialog: {pages}')
    revived = [e for e in events if e['kind'] == 'system' and e['text'] == f'{doctor} revives you.']
    walks = [e for e in events if e['kind'] == 'step' and e['do'] == 'move' and e['ok']]
    require(len(revived) == len(walks) == 2, 'expected two revivals followed by successful walks')
    check_warnings(events, doctor, [('resuscitation kits', revived[-1])])
    for i in range(2):
        require(opened[i]['i'] < closed[i]['i'] < walks[i]['i'] < opened[i + 1]['i']
                and opened[i]['i'] < revived[i]['i'] < walks[i]['i'],
                'clone prompt did not close with the correct revival')
    delay = revived[1]['ms'] - revived[0]['ms']
    # Allow for packet delivery jitter around the server's ten-second cooldown.
    require(opened[1]['ms'] - revived[0]['ms'] < 5000 and delay >= 9750, 'revive cooldown not exercised')
    require(opened[2]['ms'] - revived[1]['ms'] >= 10000, 'empty kit checked during cooldown')
    recovery = [e for e in events if e['kind'] == 'step' and e.get('command') == 'gmrevive'
                and opened[2]['i'] < e['i'] < closed[2]['i']]
    require(len(recovery) == 1 and recovery[0]['ms'] - opened[2]['ms'] >= 4400, 'missing no-kit control')
    return f'closed clone pages {pages}, revives {delay} ms apart, GM recovery after kit depletion'


def training_stale(events, owner):
    student = alt(owner, 'study')
    pages = []
    answers = []
    balances = []
    points = []
    unarmed = []
    purchases = []
    for event in events:
        text = event.get('text', '')
        if event['kind'] == 'step':
            m = re.match(r'SUI (\d+) picked 0 Learn Unarmed I:', text)
            if m:
                answers.append(int(m[1]))
        elif event['kind'] == 'system' and text.startswith(f'{student} learned Unarmed I:'):
            purchases.append(text)
        elif event['kind'] == 'sui':
            if f'Train {student}?' in text:
                pages.append(event['page'])
            m = re.search(r'Cash Credits:\s*(\d+)\s+Bank Credits:\s*(\d+)', text)
            if m:
                balances.append(tuple(map(int, m.groups())))
            m = re.search(r'Progress and training .*?has (\d+) skill points', text)
            if m:
                points.append(int(m[1]))
                xp = re.search(r'Unarmed Combat XP: (\d+)\.', text)
                require(xp, 'missing Unarmed XP in progress window')
                unarmed.append(int(xp[1]))
    require(len(pages) == len(set(pages)) == 4, f'expected four distinct confirmations, got {pages}')
    require(answers == [pages[0], pages[1], pages[3], pages[2]], f'wrong dialogs answered: {answers}')
    require(len(purchases) == 1, 'expected exactly one learned skill')
    require(unarmed == [2000] * 4 + [1000] * 2, f'unexpected Unarmed XP balances: {unarmed}')
    require(len(points) == 6 and points == [points[0]] * 4 + [points[0] - 2] * 2,
            f'unexpected skill point deltas: {points}')
    require(len(balances) == 8 and sum(balances[0]) >= 1000 and balances == [balances[0]] * 2 + [(600, 399)] * 2 +
            [(600, 400), (0, 0)] + [balances[0]] * 2, f'unexpected balances: {balances}')
    return f'answered pages {answers}, one lesson, 1000 XP, two skill points, 600 cash and 400 bank'


CHECKS = {'multi-attacker': multi_attacker, 'competing-medics': competing_medics,
          'control-add': lambda events, owner: multi_attacker(events, owner, control=True),
          'doctor-care': doctor_care,
          'training-stale': training_stale, 'cures': cures, 'revive': revive, 'medical-supplies': medical_supplies}


def check(folder):
    report = json.loads((folder / 'report.json').read_text(encoding='utf-8'))
    require(report['target'].startswith('sandbox:') and report['ok'] and report['matched'] > 0,
            'expected a passing sandbox report with matched expectations')
    scenario = report['scenario'].split('/')[-1]
    require(scenario in CHECKS, f'unsupported scenario {scenario}')
    with (folder / 'events.jsonl').open(encoding='utf-8') as handle:
        events = [json.loads(line) for line in handle if line.strip()]
    return CHECKS[scenario](events, report['character'])


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('runs', nargs='+', type=Path)
    for run in parser.parse_args().runs:
        try:
            print(run.name, check(run))
        except (KeyError, ValueError, OSError) as error:
            parser.error(f'{run.name}: {error}')
