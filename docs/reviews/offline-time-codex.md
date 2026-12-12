# Offline time review, 2026-12-12

Reviewed commit `80d8c0f3f6` against goal 11, rules 1, 5 and 11. I recommend holding deployment for two clock cases. These findings come from source inspection and arithmetic. I did not change the live clock or run a clock-change experiment.

## High priority — rolling the clock back can increase balances

`StructureObjectImplementation.cpp:561–596` uses a signed elapsed time. A negative maintenance charge skips the timestamp update but still gets subtracted from the balance. A house charging 100 credits per hour with no tax and a timestamp one hour ahead gains 100 credits per check if the clock stays fixed. Repeated checks compound the gain.

`InstallationObjectImplementation.cpp:282–328` also computes negative elapsed seconds. Both `addMaintenance(-payAmount)` and, for an active installation, `addPower(-energyAmount)` increase balances. This path then moves the timestamp backwards, allowing a second charge for time already covered when the clock catches up. The setters in `StructureObject.idl:398,428` directly add the signed amounts.

The heartbeat handles a backwards clock for its own counter. That leaves the existing charge calculations exposed. Clamp billable elapsed time to zero in both paths and preserve the last billed timestamp while it is in the future. Test two updates at minus one hour, a return to the original time, then one hour forward. Only the final update should consume an hour of maintenance and power.

## High priority — a forward jump can be billed before the next heartbeat

`DowntimeClock.cpp:87–110` detects a running clock jump only in the 60-second heartbeat. Once started, `getTotalDowntime()` returns the cached total. If a structure updates after an eight-day jump but before the next beat, it can pay 192 hours of maintenance immediately. The subsequent shift is capped at the time since that charge and cannot reverse it. Objects updating after the beat get different results.

Check the jump under the clock mutex before returning a chargeable time snapshot. Use the same sampled time for the charge and the jump decision. Consume a detected jump once so the next heartbeat cannot add it again. Test with an injected clock, one structure updating before the beat and another after it. Verify equal charges and a single increase in cumulative downtime across the next restart.

## Scope

The normal stop test in the handoff covers a different case. The clock lock serializes heartbeat and reader access, and the heartbeat has no direct call back into a structure. I found no direct reverse lock acquisition in these paths. Database failure handling, powered harvesting and hopper catch-up still need separate runtime coverage.
