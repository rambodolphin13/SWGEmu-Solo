# G12 | Mos Eisley player bot load | 2026-12-13

**Start with at most three simultaneous walking bots in Mos Eisley.** At three, Core3 used 4.42 percentage points more CPU and 47 MiB more mean RSS than at zero. The clients added 66 MiB. All 42 measured group legs succeeded and the slowest of 60 command replies took 72 ms, matching baseline. Three was the largest group tested. Before raising the cap, repeat with a nearby player, longer sessions and mixed indoor, social and combat activity.

| Bots | Core3 CPU | Core3 RSS MiB | Full saves ms | Bot CPU | Bot RSS MiB | Failed legs / attempted | Unexpected disconnects | /stat median / p95 ms |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 0 | 2.10% | 5,548 | 549, 547 | 0% | 0 | n/a | 0 | 71 / 72 |
| 1 | 4.58% | 5,563 | 561, 551 | 0.33% | 22 | 0 / 14 | 0 | 71 / 72 |
| 3 | 6.52% | 5,595 | 591, 551 | 1.13% | 66 | 0 / 42 | 0 | 71 / 72 |

All 180 measured replies matched, including one probe during each save. All four clients exited normally. The saves committed 15 and 2 objects at baseline, 28 and 5 with one bot, and 58 and 11 with three. With only two saves per phase and different amounts of dirty data, the 23 ms increase in mean save time at three is descriptive.

**Shared host.** The live process and Claude's slot 4 sweep ran alongside slot 5 in WSL. Claude's Core3 averaged 8.52%, 9.05% and 8.45% CPU respectively. The table isolates processes by sandbox working directory and client login port 45953. Host contention, cache growth and fixed phase order limit attribution of small differences to bots.

## How to read the results

- One fresh slot 5 restore of `20261213-150003-auto` ran all three phases in order. The kit copied the live Core3 executable (SHA-256 prefix `adc700f0ce48032b`). Before measurement, the sandbox Core3 unit restarted with a private console pipe and completed one warm-up save (4,148 ms, 24,821 objects committed). No restart between phases.
- Each bot was a separate non-admin account and WSL `core3client` process (codex-living-client, SHA-256 prefix `b1b5a1e5f8b66031`). New entertainers started in Mos Eisley and walked parallel 16 m legs at 4.5 m/s between y = -4794 and -4810, x = 3481 through 3483. Counts include legs finishing inside the sample window. The client checks for a server correction over 2 m after 750 ms. This tests outdoor movement, without obstacle routing or combat.
- Each 60 s window began after login, positioning and six seconds of walking for active bots. CPU is the change in process user plus system time divided by elapsed time (100% = one logical CPU). RSS is the mean of 61 one-second readings from WSL /proc. Client totals sum bot processes only and can count shared pages more than once. The persistent tester, database and kit helpers are excluded from bot totals.
- At seconds 15 and 43 the sandbox console received `save full`. Durations use Core3 log milliseconds from full-save start through the committed-object summary. Background persistence can overlap gameplay. Save duration is not a player stall measurement.
- One additional Codex tester stayed at its restored Tatooine location throughout. Once per second it sent `/stat zzqqnothing` and required the matching "No stat matches" system event. Timing uses client event timestamps from command dispatch to reply, excluding harness polling. This measures local command response away from the walkers and says nothing about graphical frame rate or remote network delay.
