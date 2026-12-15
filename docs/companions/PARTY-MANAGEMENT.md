# Managing a ground party

See [Your ground crew](CREW.md) for readiness, guard and patient assignments, saved gear, automatic resupply, personalities, trust and the mission board.

Open **Party dashboard** from `/companion`, or enter `/companion dashboard <name>` to start on a particular member. Select a name to inspect it. **Refresh** updates the snapshot, **Manage** opens that companion's panel, and **All companions** returns to the roster.

The list shows who is out, stored or away on assignment. Select an active companion for Health, Action and Mind percentages. The detail view also shows the current role, priority, usable medicine, equipped gear, available skill points, Medical XP and the largest other tracked ground XP pool. For all eligible lessons, use [Progress and training](GROUND-ROLES.md#train-a-companion).

## Choose a specialization

To change one member's order while keeping the rest of the party in place, see [Give one companion an order](GROUND-ORDERS.md#give-one-companion-an-order).

In **Behavior**, select **Preferred role** to cycle through these choices. Check `/companion roles` after changing gear or settings. If a requirement is missing, the companion fights with its current equipment and keeps your preference for later.

| Role | How it works |
|---|---|
| Auto | Tank when Tanking is on and a threat ability is learned. Otherwise use the equipped fighting style. |
| Tank | Protect threatened allies. Requires Tanking and a learned threat ability. |
| Ranged or Melee | Use the requested fighting style with matching gear. Changing roles alone leaves gear equipped. |
| Support | With Healing on and a learned heal, limit automatic targets to enemies within 12 metres of you. Other roles can still heal. |
| Control | With Crowd control on and a learned control ability, look for a second attacker while you fight the first. |

**Ability priority** changes which learned move the companion tries first. **Balanced** follows its role. **Damage first** favors damage and skips automatic diversions to control a second enemy. **Control first** can divert to a nearby attacker even outside the Control role. **Threat first** gives tanks a taunt followed by damage when available. **Crowd control** can be switched off separately.

For example, fight one enemy while a brawler with Control and Balanced protects a second companion. The brawler can try a learned control move on the other attacker. Companions avoid automatically hitting enemies with an active attack delay and skip area attacks when they detect one among their candidates. An explicit [Focus order](GROUND-ORDERS.md) overrides that avoidance for its target.

Save the active lineup with `/companion party save Relief`. Recalling Relief restores each member's role, priority and crowd control setting. Older parties keep the member's current preferences for those three choices. The healing threshold, wound care and selected buffs stay personal to the companion.

## Restock and recover

1. Give a trained character suitable wound or enhancement packs in **Gear and inventory**. Keep them directly in the companion's inventory.
2. Leave **Healing** on. Under **Behavior**, enable **Wound care** or individual buffs for Health, Strength, Constitution, Action, Quickness or Stamina. Each starts off and appears only with the corresponding learned treatment.
3. Finish combat and meet at a hospital or another site with a medical rating. Stay in the same room and in sight. Wound treatment needs the companion within six metres of you and the patient. Enhancements need seven metres.
4. Check the dashboard for remaining doses. For example, `Wound care On (Health 1) | Buff Health 1` means one dose of each type. Open **Gear and inventory** for the full pack list.

Urgent care comes first. The companion checks your wounds before the group's and enhances only you, skipping existing medical buffs. Successful treatment uses a charge and Mind, awards Medical XP and starts a cooldown. A city bonus alone cannot enable treatment.

## Review equipment

Use `/companion advice <name>` or open **Gear and inventory**. The suggestion names the item and says who has it. You decide whether to transfer or equip it. The comparison checks usable items directly in either inventory, favors the preferred style, and estimates basic damage per second with trained modifiers. Actual damage depends on the target, specials and hit chance. Armor suggestions preserve the current rating and both kinetic and energy protection. Tank preference puts an armor improvement first.

## Reproduce in a disposable sandbox

Use a fresh tester with space for six alts and a named party. Run the DevKit scenarios with the same tester and the matching headless client. Keep the same database across the restart.

| Scenario | What to check |
|---|---|
| `companion/doctor-care` | Outdoor restriction, wound before enhancement, no duplicate Health buff, both Action charges intact. |
| `companion/gear-advice` | The same upgrade moves from your inventory to the companion's, then disappears from recommendations when equipped. |
| `companion/control-add` | The controller attempts a learned move on the second attacker before following direct Focus. |
| `companion/control-indoor` | Compare both wedge distances in the open and in the hospital. |
| `companion/dashboard` | Switch members, refresh, manage, check fallback and restore the saved preferences. |
| `companion/dashboard-restart` | Restart the private server after doctor-care and dashboard. Inspect the stored characters, preferences, XP and doses. |

For an independent check, run `python -B SWGEmu-Solo/docs/companions/tests/check-party-events.py <doctor-care-run> <control-add-run>` from the workspace root. Pass the two DevKit run directories. This checks whole inventory windows and treatment order, then matches the controller's first move and the party's Focus order to the two attackers by object ID.
