# SWG Trading Card Game: research and project options

Checked **2026-12-06**. Research only: no launcher downloaded or executed, client/server started, hosts file changed, or reward deployed. Read alongside [goal 17](../../../GOALS.md). Owner's recorded direction remains an **original card game**, with cards earned through SWG activities, playable against bots/companions/players and tradeable through the world economy.

## Findings that change the planning assumptions

The historical game supported an interface inside NGE SWG as well as a standalone application. That does **not** mean our Pre-CU client contains its integration. The [preserved version-8 rulebook](https://github-wiki-see.page/m/SWG-Source/swg-main/wiki/TCG-The-Trading-Card-Game-Rulebook) documents collection and deck tools, trading, tutorials, AI scenarios/skirmishes, casual matches and tournaments. Its core card types were avatar, quest, unit, ability, item and tactic. Quests provided a second victory route alongside defeating the opposing avatar. These are historical references, not our proposed rules specification.

The game belongs to the 2008–2011 NGE period. [This retrospective](https://massivelyop.com/2021/09/04/the-game-archaeologist-soes-many-mmo-spin-off-digital-card-games/) describes eight sets including expansions. The [Legends wiki](https://swglegends.com/wiki/index.php?title=Trading_Card_Game) lists Champions of the Force, Squadrons Over Corellia, Galactic Hunters, Agents of Deception, The Shadow Syndicate, The Nightsister's Revenge, Threat of the Conqueror and The Price of Victory. Its older page describes reward reuse without restoring the playable game; do not treat that page as a current survey of preservation projects.

**Original-client offline revival is now a credible lead, not something we should dismiss as unavailable.** The current [TCG Reborn site](https://tcg.galaxiesreborn.com/) advertises offline tutorials, scenarios and AI skirmishes without Discord or internet, using client files the player supplies. Its live service advertises human opponents and web collection/deck tools. These are project claims, not a successful test on our machine. Its [November 25, 2026 patch notes](https://tcg.galaxiesreborn.com/patch-notes) describe new scenarios/cards and fixes to progression, collection synchronization and server-decided rewards. They also describe a bridge to a sister game, a useful integration lead rather than evidence of an SWGEmu bridge.

## Surviving code and what it proves

The public [SWGTCG-Standalone repository](https://github.com/swgsais/SWGTCG-Standalone) is **unmaintained** and directs users to Reborn. Research pin: `80643f83a5085fc45a6fbf1aeabe13627098aacc` (July 15, 2026). Its [README at that revision](https://github.com/swgsais/SWGTCG-Standalone/blob/80643f83a5085fc45a6fbf1aeabe13627098aacc/README.md) describes an owner-supplied retail client, a Python login/lobby service, SQLite collections/decks, and a collection editor. It says the existing client handles local AI play after login is satisfied. This suggests preserving the original game may require less work than reimplementing its rules, but does not establish full feature coverage or reliable installation.

Static sampling of [the Python server](https://github.com/swgsais/SWGTCG-Standalone/blob/80643f83a5085fc45a6fbf1aeabe13627098aacc/_ext/server/swgtcg_server.py) found gateway redirection, session processing, campaign progress and scenario reward handling. This is concrete supporting code, not just a launcher screenshot. It does not prove that every card, AI match or multiplayer mode works. The README's editable local collection and the server's client-reported campaign completion are **not sufficient authority for granting SWG inventory items**. Keep preservation collections separate from our economy until reward authority is explicitly designed.

No repository license was returned by GitHub metadata. Check permission for any proposed source reuse; the retail client's files have separate provenance. Reborn calls itself open source, but we have not identified and reviewed the current complete server repository or its license. Do not assume the old repository is the current service's source.

[SWG-Source/client-tools](https://github.com/SWG-Source/client-tools) explicitly documents removing/disabling TradingCardGame and its activation paths. Possessing NGE MMO source/assets therefore does not establish possession of the original TCG backend or an immediately working integrated client. The older `swgtcg.com` lead was inaccessible in this pass; its current status remains unresolved.

## What we have locally

Read-only DevKit queries found **1,636 paths containing `tcg` in the library view**, including **449 shared object templates**. The active client view has **49 matching paths**, all also in the library result, and **zero matching object-template paths**. This is a filename search, not proof that the active client contains no historical TCG rewards under other names. It also does not mean we have 449 loot cards or 449 working rewards.

Exact paths, archive winners, input hashes, counts and candidate server-script filename checks are in the machine-readable inventory (`research/tcg-assets.json` in the local research folder, not in this repo) and readable inventory (`research/TCG-ASSET-CATALOG.md`, same folder). Examples include the fish tank, Jedi library bookshelf, Dooku bust, drink dispenser, video-game table, vehicle deeds and player houses. Labels are filename-derived until matched to historical loot-card records.

MTG remains a resource library. A shared template and some textures do not establish dependency closure, Pre-CU template compatibility, server registration or gameplay. Decorations are sensible first port candidates. Houses need placement/interiors/storage decisions; vehicles and pets need their own control/animation/behavior work; buffs, capacity increases and instant travel need deliberate Pre-CU economy rules. TCG-themed MMO textures/UI do not establish that we possess the standalone card game's client assets or executable. We have not located or verified a complete retail TCG client locally.

## Suggested implementation routes

These are **suggested**, not promoted owner goals.

| Route | Benefit | Main work / limits |
|---|---|---|
| Original client, offline preservation | Potentially restores the actual old game, art and AI | Locate owner-supplied client; review current launcher/source; isolated validation. No automatic SWG rewards. Separate window first. |
| Original game, integrated rewards | Preserves old gameplay and gives SWG progression | Everything above plus authoritative collection/reward bridge, claim ledger and explicit card-trading rules. Current evidence does not establish Pre-CU in-client embedding. |
| Original rules/design in Dev Hub or companion window | Fits the recorded owner direction; art and a usable board; independent of old runtime | Design and implement rules, bots, collection/decks, persistence and SWG bridge. Local hosting can support offline use. |
| Original rules/design through SUI | Starts from an in-game table with familiar client | Simplify board/actions. Core3 exposes `addChildWidget` and `setProperty`, so “SUI can never show art” is too strong; art/widget/input support needs a client experiment. Rich drag/drop is unproven. |

**Recommendation:** keep the original-rules game as the planned product. Investigate original-client preservation separately as a reference/play option. A local Dev Hub card table is the most flexible first UI proposal; a thin in-game table interaction can open the session or display its status. An original-client revival cannot simply accept our new rules and original cards without additional investigation.

## Proposed first playable slice and ownership contract

Start with a short written original rules spec, a small fixed card pool, two fixed decks and one deterministic bot. Deliver a complete match before building packs, bazaar trading or a large art set. Keep the reward-asset catalog progressing alongside it; reward imports need not block proving that the game is fun. This ordering is a suggestion for owner review, not a change to goal 17's recorded sequence.

Use one authoritative game service (inside Core3 or a local companion service with an explicit bridge). The UI sends legal action requests, never final balances or self-awarded victories. Specify account/character ownership of collections, unique card instances versus stackable copies, deck validation, turn state, seeded randomness, rules version, disconnect/resume and an append-only match result. A bot or companion must play through the same action rules. Companion skill can influence decisions without inventing extra cards.

Opening a pack must consume it and grant its contents once. A trade must lock the offered cards and transfer both sides atomically; cards used by an active match need an explicit trade rule. Reward claims need a unique claim ID, eligibility check, consume/grant ledger and reconciliation after a crash. Do not directly write the SWG database from the web UI or infer rewards by watching editable TCG files. Build on the existing research's reward/persistence work rather than creating a second uncontrolled reward writer.

Acceptance criteria for a later implementation: a complete legal match; reproducible bot turns; collection survives restart; illegal/repeated actions rejected; interrupted/retried pack and reward operations grant once; trade cannot duplicate cards; UI reconnects; no external login or network required for the offline route. These are future checks, not tests performed here.

## Research work still needed

1. Locate and fingerprint an owner-provided retail TCG client, without running it. Record version and required data/DLLs separately from MMO TREs.
2. Identify current Reborn source, license, release provenance, actual offline dependencies and differences from the July repository. Review its launcher and hosts/network behavior before any trial. No execution or system configuration changes are authorized by this research task.
3. Complete the historical **collector-code → loot card → reward ID/template → dependency closure** crosswalk, including names without `tcg`. The attached filename inventory is the first bounded discovery pass, not completion of goal 17's full loot mapping.
4. Draft one decoration port packet and choose a reward policy; draft the original card-game rules and UI comparison for owner decision. Keep card mechanics separate from MMO loot redemption.
5. If the owner later chooses preservation testing, use a disposable environment and record tutorials, one scenario, skirmish, saving/reloading and network behavior. Tested results should replace project claims in this document.

Local source inspection used Desktop checkout `00db87072b4168f3355461f4637f2c804dc1f68e`; specifically `MMOCoreORB/src/server/zone/objects/player/sui/LuaSuiPageData.cpp` and `SuiPageData.cpp`. No runtime compatibility conclusion follows from those APIs alone.
