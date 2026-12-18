"""G16 business v4 economy model (docs/economy/BUSINESS-V4-ECONOMY.md). Usage: python business_v4_model.py <business_types.lua> [--year]. Reads business_types.lua (regex, not a Lua parser) and prints Markdown tables.
Formulas follow BusinessManager.cpp at Solo HEAD fae4c2efb1 (= live core3 269107dd for these files)."""
import re, sys, math

LUA = sys.argv[1]
YEAR = "--year" in sys.argv
src = open(LUA, encoding='utf-8').read()

types = []
for m in re.finditer(r'\n\t\{\n\t\tkey = "(\w+)",\n\t\tname = "([^"]+)"(.*?)\n\t\},', src, re.S):
    key, name, body = m.group(1), m.group(2), m.group(3)
    inc = re.search(r'income = \{ spendPerPatron = ([\d.]+), gambleShare = ([\d.]+), betPerGambler = ([\d.]+), houseEdge = ([\d.]+)', body)
    tiers = []
    for t in re.finditer(r'\{ cost = (\d+), upkeep = (\d+)(.*?)milestones = \{(.*?)\}\}?', body, re.S):
        rest, ms = t.group(3), t.group(4)
        g = lambda k: float(re.search(k + r' = ([\d.]+)', rest).group(1)) if re.search(k + r' = ([\d.]+)', rest) else 0.0
        miles = [(c, int(n)) for c, n in re.findall(r'counter = "(\w+)", target = (\d+)', ms)]
        tiers.append(dict(cost=int(t.group(1)), upkeep=int(t.group(2)), pph=g('patronsPerHour'), cap=g('dailyIncomeCap'),
                          uph=g('unitsPerHour'), miles=miles))
    types.append(dict(key=key, name=name, depot='needsDepot = true' in body, produce='produce =' in body,
                      spend=float(inc.group(1)) if inc else 0, gshare=float(inc.group(2)) if inc else 0,
                      bet=float(inc.group(3)) if inc else 0, edge=float(inc.group(4)) if inc else 0, tiers=tiers[:5]))

LICENCE, DEPOT = 25000, 50000          # structure_deed_vendor.lua:256 ; :284 (depot 50,000)
DOWN = 0.31                            # observed live downtime share 12-13..12-18 (SWG-003 note: 41 h 55 min in ~137 h)

def per_customer(t):
    return t['spend'] + t['gshare'] * t['bet'] * t['edge']

def fmt(x):
    x = 0.0 if abs(x) < 0.5 else x
    return f"{x:,.0f}"

def day(t, tier, factor=1.0):
    rate = tier['pph'] * factor * per_customer(t) * 24
    cap = tier['cap'] * factor
    gross = min(rate, cap) if cap else rate
    return rate, cap, gross

print("## Per type and tier (running server, no bonuses)\n")
print("| Type | Tier | Customers/day | Cr per customer | Rate-limited cr/day | Cap/day | **Created/day** | Binds | Upkeep/day | **Net/day** | Net/week | Upkeep/income | Net/day, live rule at 31 % downtime | Units/day (from nothing) |")
print("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
rows = {}
for t in types:
    for i, tier in enumerate(t['tiers'], 1):
        rate, cap, gross = day(t, tier)
        up = tier['upkeep'] / 7
        net = gross - up
        live = gross - up * (1 - DOWN)
        binds = '-' if not cap else ('cap' if rate >= cap else 'rate')
        rows[(t['key'], i)] = dict(gross=gross, up=up, net=net, live=live)
        print(f"| {t['name']} | {i} | {tier['pph']*24:g} | {per_customer(t):g} | {fmt(rate)} | {fmt(cap) if cap else '-'} | **{fmt(gross)}** | {binds} | {fmt(up)} | **{fmt(net)}** | {fmt(net*7)} | {up/gross*100:.0f} % | {fmt(live)} | {fmt(tier['uph']*24) if tier['uph'] else '-'} |" if gross else
              f"| {t['name']} | {i} | - | - | - | - | **0** | - | {fmt(up)} | **{fmt(-up)}** | {fmt(-up*7)} | - | {fmt(-up*(1-DOWN))} | - |")

print("\n## Progression: milestones, tier costs, payback (no bonuses, no Prestige)\n")
print("Each step: cost / days to fill its milestones / days for the treasury to save the cost / days until the higher net repays it.\n")
print("| Type | Buy-in | Days to repay buy-in at tier I | I->II | II->III | III->IV | IV->V | Days founding -> tier V | Tier costs total | Net/day IV vs V |")
print("|---|---|---|---|---|---|---|---|---|---|")
for t in types:
    if t['key'] in ('mining', 'manufacturing'):
        continue
    buyin = LICENCE + (DEPOT if t['depot'] else 0)
    cells, total_days = [], 0.0
    for i in range(1, 5):
        tier = t['tiers'][i - 1]
        r = rows[(t['key'], i)]
        need = []
        for c, n in tier['miles']:
            if c == 'patrons_served':
                need.append(n / (tier['pph'] * 24))
            elif c == 'credits_earned':
                need.append(n / r['gross'])
            elif c in ('units_produced',):
                need.append(n / (tier['uph'] * 24))
            elif c == 'credits_wagered':
                need.append(n / (tier['pph'] * 24 * t['gshare'] * t['bet']))
        mdays = max(need)
        cash = tier['cost'] / r['net'] if r['net'] > 0 else float('inf')
        stay = max(mdays, cash)
        total_days += stay
        gain = rows[(t['key'], i + 1)]['net'] - r['net']
        pay = tier['cost'] / gain if gain > 0 else float('inf')
        cells.append(f"{fmt(tier['cost'])} / {mdays:.0f} d / {cash:.0f} d / {'never' if pay == float('inf') else f'{pay:.0f} d'}")
    costs = sum(t['tiers'][i]['cost'] for i in range(4))
    print(f"| {t['name']} | {fmt(buyin)} | {buyin / rows[(t['key'], 1)]['net']:.0f} | " + " | ".join(cells) +
          f" | {total_days:.0f} | {fmt(costs)} | {fmt(rows[(t['key'],4)]['net'])} / {fmt(rows[(t['key'],5)]['net'])} |")

print("\n## Best stacking at tier V (Capacity 5, Efficiency 5, links +25 %, staff +25 %, landmark where the type has one)\n")
LANDMARK = {'cantina_casino': (0.5, 30000), 'casino': (0.5, 30000), 'space_trading_company': (0.5, 30000), 'trading_house': (0.5, 30000),
            'smugglers_guild': (0.5, 30000), 'entertainment_troupe': (0.4, 20000)}
WAGE = {'cantina_casino': 1700, 'casino': 1800, 'trading_house': 1500, 'entertainment_troupe': 1600, 'medical_clinic': 1700, 'farm': 1200,
        'creature_ranch': 1300, 'hunters_guild': 1800, 'bounty_hunters_guild': 1800, 'mercenary_company': 1800, 'smugglers_guild': 1800,
        'space_trading_company': 1400, 'property_company': 1400}
STAFF_N = {k: 5 for k in WAGE}
STAFF_N['space_trading_company'] = 6; STAFF_N['property_company'] = 6  # clerk only (+4 % each): 6 slots = +24 %
print("| Type | Bonus factor | Created/day | Upkeep/day (base x0.6 + wages + landmark) | **Net/day** | One-time sinks to get there | Days to repay them |")
print("|---|---|---|---|---|---|---|")
best = []
for t in types:
    if t['key'] in ('mining', 'manufacturing'):
        continue
    v = t['tiers'][4]
    lm = LANDMARK.get(t['key'], (0, 0))
    staff = min(0.25, (0.04 if t['key'] in ('space_trading_company', 'property_company') else 0.05) * STAFF_N[t['key']])
    factor = 1.5 * (1 + 0.25 + staff + lm[0])
    _, _, gross = day(t, v, factor)
    up = (v['upkeep'] * 0.6 + WAGE[t['key']] * STAFF_N[t['key']] + lm[1]) / 7
    net = gross - up
    sinks = LICENCE + (DEPOT if t['depot'] else 0) + sum(t['tiers'][i]['cost'] for i in range(4)) + 1380000 + 1940000 + (1500000 if lm[1] == 30000 else 1000000 if lm[1] else 0)
    best.append((net, t['name']))
    print(f"| {t['name']} | x{factor:.2f} | {fmt(gross)} | {fmt(up)} | **{fmt(net)}** | {fmt(sinks)} | {sinks/net:.0f} |")
best.sort(reverse=True)
print("\nTop three nets/day:", ", ".join(f"{n} {fmt(x)}" for x, n in best[:3]))

if YEAR:
    print("\n## Year one\n")
    print("| Type | Rule | Created yr 1 | Removed yr 1 (licence + upkeep + tier costs) | Removed / created | Net yr 1 | Tier on day 365 |")
    print("|---|---|---|---|---|---|---|")
    for t in types:
        if t['key'] in ('mining','manufacturing'): continue
        for rule, upf in (('running / pending', 1.0), ('live, 31 % down', 0.69)):
            tier, created, removed, treasury = 1, 0.0, 25000 + (50000 if t['depot'] else 0), 0.0
            cnt = {}
            for d in range(365):
                tt = t['tiers'][tier-1]
                _, _, gross = day(t, tt)
                up = tt['upkeep']/7*upf
                created += gross; removed += up; treasury += gross - up
                cnt['patrons_served'] = cnt.get('patrons_served',0) + tt['pph']*24
                cnt['credits_earned'] = cnt.get('credits_earned',0) + gross
                cnt['units_produced'] = cnt.get('units_produced',0) + tt['uph']*24
                cnt['credits_wagered'] = cnt.get('credits_wagered',0) + tt['pph']*24*t['gshare']*t['bet']
                if tier < 5 and all(cnt.get(c,0) >= n for c,n in tt['miles']) and treasury >= tt['cost']:
                    treasury -= tt['cost']; removed += tt['cost']; tier += 1; cnt = {}
            print(f"| {t['name']} | {rule} | {created:,.0f} | {removed:,.0f} | {removed/created*100:.0f} % | {created-removed:,.0f} | {tier} |")
