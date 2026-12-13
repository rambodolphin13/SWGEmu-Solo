# JTL release review · December 13, 2026

**Status — private testing, pending owner approval for live work.**

[RELEASE-FILES.tsv](RELEASE-FILES.tsv) lists 65 candidate source files from 25 JTL implementation commits through `512b263baa`. Each row records the path, Git blob and result of the read-only DevKit comparison. At initial review, all 59 existing server files matched `5d18cf840e` after line ending normalization. Six new C++ headers were absent. The updated `space_helpers.lua` blob includes both the duty binding fix and recovery of an inactive matching assignment. Other changes in the shared checkout are outside this list.

## Private flight evidence

The Black Epsilon pilot accepted, started and ended the same duty twice. The Kessel sweep recorded 30 distinct fighter destructions, 10,000 credits and the Corvette assignment with staged contacts and invulnerability. Corvette destruction and the resulting mastery claim remain unverified. Two clients completed a seated jump, a standing return jump, shared combat XP and recovered the same ship after full logout. Graphical controls, individual disconnects and ordinary progression without staging still need coverage.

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
