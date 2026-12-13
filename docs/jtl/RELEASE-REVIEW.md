# JTL release review · December 13, 2026

**Status — private testing, pending owner approval for live work.**

[RELEASE-FILES.tsv](RELEASE-FILES.tsv) lists 66 candidate source files from 26 JTL implementation commits through `45e4e4b248`. Each row records the path, Git blob and result of the read-only comparison. The original 59 existing server files and the subsequently reviewed SpaceCollisionManager.cpp matched `5d18cf840e` after line ending normalization. Six new C++ headers were absent. Other changes in the shared checkout are outside this list.

## Private flight evidence

The Black Epsilon pilot accepted, started and ended the same duty twice. The Kessel sweep recorded 30 distinct fighter destructions, 10,000 credits and the Corvette assignment with staged contacts and invulnerability. Two clients completed a seated jump, a standing return jump, shared combat XP and recovered the same ship after full logout. Graphical controls, individual disconnects and ordinary progression without staging still need coverage.

Before the collision fix the Corvette reactor stayed at full health and the disabled ship self-destructed five minutes later. Afterward two assisted flights destroyed the assigned ship through reactor and bridge damage. The first staged close-range projectiles. The second fired from the pilot's ship. Both staged the prior sweep, used invulnerability and confirmed the journal win about 400 ms after destruction. Declann paid 25,000 credits once per flight, and the pilot gained Imperial mastery, the necklace and the sampled certifications. Surrender cleared those certifications and retained the existing badge. Check manual aiming and other capital ships during graphical acceptance because all radius-only component hardpoints share the corrected collision path.

Vortex and both CorSec paths completed the Corvette assignment with projectiles fired from the pilot's ship. The test pilot changed approach angles during prolonged engagements and used assisted aim, invulnerability and a staged sweep. Burke granted Rebel mastery to the Vortex pilot. CorSec earned Privateer mastery from either Burke or Declann. Each flight verified destruction of the assigned Corvette, a single 25,000-credit payment, the trainer's faction necklace and removal of sampled certifications after surrender. The pilot already held the badges. First-time badge awards and manual aiming still need verification.

Fa'Zoll paid 5,000 credits for the second Inquisition Tier 2 mission after a five-minute Dantooine defense. Vortex advanced through five Endor waves, destroyed the assigned Inquisitor and received 10,000 credits and a shield generator. Both tests staged prerequisites and used invulnerability.

Black Epsilon's Tier 3 pilot flew all three Yavin patrol points, inspected the assigned fighter, recovered cargo and received the delivery assignment. The test staged Tier 2 progress and used invulnerability.

Starting from a staged Endor payment and XP, the Vortex pilot learned Starships IV from Extok, destroyed Uvqolo and six mission-owned escorts, then received the space battle without the failure ambush. This invulnerable flight ended at the battle handoff. DevKit 4ee7347 contains both Yavin scenarios and the Corvette approach changes.

The isolated Ninja x64 keyboard replay passed in Kessel with the group HUD, lead indicator, map toggle and arrival in Naboo. It omitted loose texture overrides. The built-in loopback test passed through character selection and loading. Verify manual mouse aim, ship controls and multiplayer in a client connected to the game sandbox.

## Before deployment

1. Check DevKit History for other active work and coordinate a maintenance window. Get the owner's approval in chat before syncing, building or restarting live.
2. Recheck the manifest against the checkout, Git and server source. Review any drift with DevKit server diff. Include only the reviewed changes. Exclude configuration, runtime data, client files, TREs, test binaries, probe commands, DevKit fixtures and sandbox overlays.
3. Verify a fresh backup. Keep a copy of the old binary and reviewed source available for rollback. Record the backup ID, revision and server status.
4. Follow the shared DevKit deployment workflow for the selected files, including a C++ rebuild. Check the build result before restarting. Check server status and problem logs after startup. Never install the experimental sandbox executable.
5. Use a private restore for destructive checks that clear journals or change skills, faction, inventory or credits. Keep test accounts and existing characters separate.

## Graphical acceptance on Ninja 64-bit Stable

| Check | Expected result |
| --- | --- |
| Launch a YT-1300 using MMORPG Modeless. Leave the seat, walk and turn. | Free mouse stays available. Movement follows the selected camera mode. |
| Board the upper turret with a second player. Jump to Kessel, leave the station, use the other turret and return standing. | Both players see the same sector. The gunner returns to the ladder and remains in the room on the return jump. |
| Store and relaunch the same ship, then use the same turret. | No range error. No duplicate character, stuck camera or missing interior. |
| Reconnect the passenger in space, then the pilot in a separate run. | Verify the actual destination, available controls and ability to land. Record any login timeout. |
| Accept a master assignment and enter `/hyperspace kessel` in a hyperdrive-equipped ship. | Trainer gives directions. The sector loads and qualifying kills update the journal. No map entry is added by these changes. |
| Disable the assigned Black Epsilon gunship and stop firing. | Cease-fire message precedes boarding, escort, escape and a single 5,000-credit payment from Prisk. |
| Accept a destroy duty, try a second duty, complete a round, then leave the sector. | The second assignment is refused. Only current targets count, each round pays once, and leaving clears duty state. |

## Rollback

If logins, ship storage or journal state regress, pause testing. Record the affected account, scenario and server log time. Coordinate rollback with the owner. Revert the reviewed release as a unit using the saved server source and matching binary. Preserve subsequent player data. Restoring over live requires separate owner approval.
