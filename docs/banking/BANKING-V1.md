# Banking v1: what is built

Status: **live on the server** (Claude, built and deployed 2026-12-08 15:42, owner OK; test
`DevKit/scenarios/banking/basic.json` passes 10/10). Goal 22 in `GOALS.md`. Design: `BANKING-AND-INVESTING.md`.

v1 is the **Accounts** part of the spec (account tiers with fees and perks) plus **transfers**. The Exchange, loans,
the lottery, insurance and bank auctions come later (see the end).

## Rule for v1: no new credits

Like businesses v1, banking makes no credits on its own until the offline-time and accounting rules (goals 11 and 16)
are settled. Tier fees and transfer fees remove credits (sinks); transfers move credits between characters.
Interest is defined per tier in the config but switched off (`interestEnabled = false`).

## How it works in game

Every bank terminal gets a **Banking** submenu (next to the stock Deposit/Withdraw, Safety Deposit, Join and Quit):

- **Account overview**: tier, days paid, bank and cash, item storage used / limit and where it opens, transfer fee,
  and the list of tiers with what each costs and gives.
- **Account tier**: pick a tier, read what it costs and gives, confirm. Opening a paid tier needs its minimum bank
  balance and takes the first fee from the bank. Going back to Standard is free. Time left on a paid tier is not
  refunded when you switch.
- **Transfer credits**: a recipient's first name (online or not), then an amount, then a confirm that shows the fee.
  It uses the stock bank wire, so both characters get the usual mail. Stock `/tip <name> <amount> bank` charges the
  same tier fee.
- **Account log**: the last 30 tier changes, renewals, lapses and transfers (sent and received).

| Tier | Fee / 30 days | Opens with | Item slots | Storage opens | Transfer fee |
|---|---|---|---|---|---|
| Standard | free | - | 100 (stock) | home bank's planet (stock) | 5% (stock) |
| Silver | 25,000 | 250,000 in the bank | 150 | home bank's planet | 3% |
| Gold | 75,000 | 1,000,000 | 200 | **any bank on any planet** | 1% |
| Platinum | 200,000 | 5,000,000 | 300 | any bank on any planet | free |

All numbers are placeholders in `MMOCoreORB/bin/scripts/custom_scripts/banking/banking_config.lua` (a restart picks up a
change; no rebuild). Same-account transfers stay free when `Core3.SameAccountTipsAreFree` is on.

### Renewal, and time away

The fee is checked whenever you use a bank terminal. When the paid time has run out, **one** fee is taken for the next
30 days from that moment; there are no back-charges for days you (or the server) were away. If the bank can't pay,
the account drops to Standard and the log says so. This follows the offline-time idea (goal 11): downtime never
costs more than one period's fee and never pays out anything.

**Server stops pause the paid days** (goal 11 decision 3, owner 2026-12-18; built 12-18, sandbox only until deployed).
At each terminal use, before the fee check, the paid-until time moves on by the server downtime the account hasn't
counted yet (`SoloBank` `downtimeAbsorbed`, set when a period starts), and the account log says
"Server was down H h M min: your paid days were paused". Time the player is offline while the server runs still
counts. **Known gap (SWG-141, not fixed):** if the paid time ran out while the server was running and no terminal was
used before a stop, the whole stop is still added, which can extend an expired account for free.

### Item storage

The bank's slot limit follows the tier. Dropping to a smaller tier keeps every item; you just can't store more until
you are under the new limit. Galaxy-wide storage still needs you to have joined a bank once (Join Bank).

## Code

- `src/server/zone/objects/tangible/banking/`
  - `BankingManager.h/.cpp`: loads the config; the Banking menu, overview, log, tier change, renewal and lapse,
    transfer windows; `hasGlobalStorage` and `getTransferFee` for the stock bank code.
  - `BankingSuiCallback.h`: answers the Banking windows (the terminal is the using object; 16 m range).
- Stock files touched (each marked `Solo:`): `BankTerminalMenuComponent.cpp` (menu, renewal check, global storage),
  `TipCommand.h` and `TipCommandSuiCallback.h` (tier fee, account log), `SuiWindowType.h` (`BANKING_TERMINAL = 1202`).
- The account lives on the character as screenplay data `SoloBank` (`tier`, `paidUntil`, `log`). The bank's slot
  limit is the bank object's own saved `containerVolumeLimit`.
- Every fee writes a `TransactionLog` entry (`BANK`, state `banking` = `tierOpen` / `tierRenewal`), so goal 16 can
  count them; transfers log as stock (`PLAYERTIP` + `TIPSURCHARGE`).
- Radial ids on the bank terminal: 240 Banking, 241 overview, 242 tier, 243 transfer, 244 log.
- No client files: the menu uses plain text.

## Not tested yet

- Renewal and lapse (they need 30 days to pass).
- Galaxy-wide storage on another planet, and whether the client lets you drag in more than 100 items (the server
  allows the tier's limit).

## Not in v1 (next)

- **Interest** and **fixed-term deposits** (credit sources: wait for goals 11 and 16).
- **The Exchange** (needs public businesses at tier III+ and world-event hooks).
- **Loans** and credit rating; **Hutt accounts and loans** (need goal 21 reputation).
- **Galactic lottery**, **insurance**, **bank auctions**, **safe deposit boxes** (beyond the tier slots),
  **private banker** NPC and a Platinum title.

## Open questions for the owner

- Prices: fees 25k / 75k / 200k a month, minimums 250k / 1M / 5M, slots 150 / 200 / 300. Right ballpark?
- Should switching tiers refund the unused part of the old fee?
- Should transfers between your own characters always be free (today: only when `SameAccountTipsAreFree` is on)?
