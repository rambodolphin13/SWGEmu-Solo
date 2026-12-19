# Owner play checklist, 2026-12-18

Written by Claude for project health plan step 2 (GOALS goal 8, ISSUES SWG-147). On 2026-12-18, 33 high-priority
fixes were live with sandbox proof only. This list is what a script can't settle: one look in the real client per
area. Tick a box when it works; write a word or two when it doesn't and move on. I record the results on the rows.

Sections are in order of risk. Section 1 matters most. The steps come from the issue rows and the design
documents; menu wording in the client may differ slightly from what is written here.

**Before you start:** start the server from the Dev Hub or the kit, not the Solo Manager buttons. Supply contracts
are live, and only the kit start runs the check that guards their ledger (SWG-044).

## 1. Supply contracts: one real delivery (about 15 min)

Live since 2026-12-17 19:42. No real delivery has been made on live yet. Covers SWG-014, 015, 016, 017, 024, 025,
026, 045, 046, 047, 052.

The first order: the Mos Eisley Cantina kitchen wants 10 Maroj melons and pays 2,000 credits.

- [ ] Note your bank balance. In the Mos Eisley Cantina main room, talk to the **Cantina kitchen steward**. The
      board lists one open order: Maroj melon, 10 units, 2,000 credits.
- [ ] Get 10 Maroj melons (foraging gives them). They must sit loose in your inventory, not in a bag, and
      undamaged.
- [ ] Deliver from the board. The melons leave your inventory and you are told the order is settled.
- [ ] Your bank balance is up by exactly 2,000. Not 4,000, not 0.
- [ ] Open the board again: that order is gone or marked settled, and your receipt shows in the history.
- [ ] Try to deliver again with nothing in your inventory: refused, no payment.
- [ ] A new order of the same kind appears (the kitchen keeps one open).
- [ ] Log out, log in, open the board: the receipt is still there and the bank balance is unchanged.

Tell me when this is done. I then run `swg supply report --live` and compare the ledger with what you saw.

## 2. Businesses v4 and the Guide (about 20 min)

Live since 2026-12-18 17:04. Covers SWG-128, SWG-132 and the settle fix SWG-149 (live 22:02).

- [ ] Use a Business License in a house you own: the list offers the new types (Farm, Creature Ranch and others).
- [ ] Found a Farm, put the Business Terminal down in the house, deposit credits.
- [ ] Place a Resource Depot and link it from the terminal's menu.
- [ ] Wait two minutes, then deposit any amount. Open the depot's log: a line "+N ... from <your farm>" appears
      within a few seconds (SWG-149: a deposit now delivers what was produced since the last hourly pass).
- [ ] The terminal's overview reads sensibly: upkeep, customers an hour, units produced.
- [ ] Open the Galactic Guide: the Businesses page lists the new types, and each of the 7 new business pages opens
      and reads well.
- [ ] Optional: link two businesses, hire staff, or buy a landmark, and say whether the windows make sense.

## 3. Planets (2 min)

- [ ] SWG-112: `/teleport 2000 -2000 mustafar 300 0`. There is ground under you. This is the last open point on
      the row; Hoth and Mustafar ground and sky passed on 12-16.

## 4. Jump to Lightspeed (about 40 min, Codex's lane)

Release c560aa2e66, live since 2026-12-15. Each line is the "next action" Codex wrote on the row.

- [ ] SWG-092: get your ship disabled, land, and use the repair menu. You can repair and fly again; you are not
      stuck out of repair range.
- [ ] SWG-080: jump to hyperspace while a fight is still going on (the Star Ravager fight is the case from the row).
      The jump scene plays and you arrive; a ship with a destroyed engine does not escape.
- [ ] SWG-069: from the Dantooine station, land at the Mining Outpost. You arrive there, not at Moenia. If you can,
      repeat with a second character aboard.
- [ ] SWG-060: as an RSF pilot, surrender and re-enlist. Tier 4 progress is reset and no old Kessel progress shows.
- [ ] SWG-059: CorSec Tier 4. The training targets have their screens, and you cannot advance before the last
      mission report.
- [ ] SWG-004: attack a Corvette's components with manual aim. Hits on turrets and subsystems register.
- [ ] SWG-058, 064, 065: fly a few ordinary missions in different ship classes. Say whether enemy damage and your
      armour feel right, or too hard or too easy.

Not for you: SWG-082, 086, 067 and 068 need more scripted coverage (Codex).

## 5. Companion party fixes (10 min, Codex's lane)

Covers SWG-018, 019, 027, 028, 029, 034, 035. These are timing faults that mostly need a code review, not play.
One thing only a real client can show:

- [ ] SWG-028, SWG-035: with a **throwaway** character on your account (one you don't mind losing), delete it at the
      character select screen and create a new one with the same name. In game, `/companion` shows the new one once,
      with no leftover entry for the deleted one. Do not use a character you care about.

## Nothing to do yet

- SWG-008 (bots and events paying out together): wait until player bots and scheduled events are both on.
- SWG-030, SWG-031 (TRE layer tooling): the switch has been live since 12-14; the rollback was proven on copies.
