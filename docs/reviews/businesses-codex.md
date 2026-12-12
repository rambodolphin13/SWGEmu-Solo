# Businesses V2 and Manufacturing Works review

Reviewed on 2026-12-12 at `7b48a12c4a`, including V2 `2bd9e70718`, upgrades `b37467d47a`, Manufacturing Works `8e16dc1dcd`, and the subsequent fixes and login migration. I recommend holding deployment until the credit and timing issues below are fixed and the link changes are tested across a restart.

This is a source review. GOALS records sandbox tests using GM helpers. I did not rerun them. Paths below start at `MMOCoreORB/src/server/zone/objects`. Manager line numbers refer to `tangible/business/BusinessManager.cpp`.

## High priority

### Returning treasury funds can destroy credits

Withdrawal and closure debit the treasury before calling the player's credit methods (882–893 and 1091–1104). Closure limits the refund itself to two billion. Neither path checks available room across the owner's cash and bank balances. Both methods in `creature/credits/CreditObjectImplementation.cpp:158–209` spill excess into the other balance and discard anything beyond both caps. The ledger records the full transfer. Closing then destroys the terminal.

For example, a bank at two billion and cash at 1,999,999,950 can accept only 50 of a 100-credit withdrawal. Check combined capacity with 64-bit arithmetic under the credit lock and reject the whole transfer if it cannot fit. Keep the treasury, terminal and ledger unchanged on refusal. Test both actions at exactly enough room and one credit short.

### A pass applies the latest business state to the entire preceding interval

The hourly pass computes elapsed time from `lastOperatedAt` and reads the current tier, debt and build state (1427–1554). A deposit can clear debt (873), a tier change immediately raises the tier (939), and an upgrade starts with its full duration (1850). None settles the elapsed interval first.

- Buying a one-hour upgrade at 12:59 after a 12:00 pass lets the 13:00 pass complete it in one minute.
- Repaying overdue upkeep just before a pass can earn income for the hour spent in debt. Raising a tier before the first post-restart pass can price the entire catch-up at the new tier.

Settle the old state through the action time under the terminal lock before applying each change. Recheck debt, cost and eligibility afterward. Use controlled timestamps for those two cases and verify that a second pass at the same timestamp adds nothing.

### Restarting skips real operating time

`BusinessOperationsMath.h::computeTimes` treats every second between the latest pass and the current boot as downtime. The previous process's actual stop time is unavailable here. Startup sets `bootTime` and schedules the first pass two minutes later (1286–1319). With a pass at 12:00, stop at 12:55, reboot at 13:00 and pass at 13:02, the code charges **2 minutes** of upkeep and advances builds by **2 minutes**. Both should count **57 minutes**. The short-stop unit test already acknowledges this approximation.

Persist an accumulated downtime baseline with the terminal or settle every business before a clean shutdown and retain a heartbeat for crash recovery. Test the example across two restarts before the next normal pass. Verify upkeep, upgrade time and the 48-hour income cap separately.

## Ownership and link integrity

### A transferred factory keeps advancing the old owner's milestones

Linking checks the factory owner (1975–1987). `creature/commands/TransferStructureCommand.h:193–216` changes the owner without updating the business link. The production task (1880–1912) checks the stored link and debt only. Startup and hourly map rebuilds republish the stored ID without validating the current factory (1297–1315 and 1362–1368). The former owner retains progress and the new owner cannot link the factory.

Invalidate the link on transfer and reconcile stale links during recovery. Carry the owner ID from the locked factory into the queued production event and verify it before crediting the business. Test production before and after transfer, restart, then link to the new owner's business and produce a real item. The GM helper alone bypasses the actual factory output path at `installation/factory/FactoryObjectImplementation.cpp:753–759`.

### Deferred depot updates can leave conflicting links

`linkDepot` checks the depot's business ID without its lock, writes the business side and queues an unconditional depot-side assignment (994–1017). Two requests can both see a free depot. An unlink queued before a delayed link finishes can also leave a depot pointing to a closed business. `recordHarvest` only checks for a nonzero depot ID (1133–1165), and `structure/depot/ResourceDepot.cpp:1082–1085` passes no source depot ID to compare.

Serialize the reservation under the depot lock, verify the pending request before completion, and reconcile both sides after restart. Include the source depot ID with harvest events. Test two competing links, close during a pending link and an old harvest arriving after relinking. Each harvest should count at most once for the correct link.

### Founding does not recheck the HQ template

The license menu filters eligible buildings (437–460), but the name callback retains only the type and license (477–490). Founding checks the current building's ownership and vacancy without repeating the type's HQ filter (508–525). Revalidate eligibility when accepting the name. Test changing buildings between selection and confirmation. A rejected request should preserve the license.

## Locking and rollout

The radial manager and SUI manager hold the player lock before cross-locking the terminal. The factory hook queues business work after releasing the factory-map mutex. I found no direct reversed acquisition on those paths. Keep the factory and depot fixes from waiting for another structure while holding a terminal lock.

The shared checkout contains untracked `bin/scripts/custom_scripts/object/solo_economy` files, including the business license, terminal and object definitions. A clean checkout lacks those dependencies. Verify the deployment source includes them. The sandbox summary in GOALS supersedes the older test status in BUSINESS-V2.md.
