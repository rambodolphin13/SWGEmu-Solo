# Banking and Investing

Status: **draft for owner review** (2026-12-06). Goal 22 in `GOALS.md`.
Related: goal 5 (businesses, `docs/businesses/`), goal 16 (economy accounting), goal 18 (gambling), goal 21 (reputation).

Owner, 2026-12-06: the in-game **bank terminals** become a full bank: invest in businesses like a stock market,
buy higher-tier accounts with interest and perks, and take out loans. Numbers are placeholders to be tuned.

---

## 1. The bank terminal

Today's bank terminal (deposit, withdraw, item storage) gets four new menus:

| Menu | What's in it |
|---|---|
| **Accounts** | your account tier, interest, fixed-term deposits, safe deposit boxes |
| **Exchange** | buy and sell shares in NPC companies and in businesses (player, guild and bot) |
| **Loans** | personal and business loans, your credit rating, repayments |
| **Services** | insurance, bank auctions, transfers, the galactic lottery |

The lore fit: the **InterGalactic Banking Clan** runs the core-world banks; the **Hutts** run their own lending
outside the law (Hutt loans, Tatooine and other Hutt space).

## 2. Account tiers

Higher accounts cost a monthly fee (a sink) and give interest plus perks. You can only move up if you meet the
minimum balance and, for the top tiers, some standing (reputation or business tier).

| Tier | Monthly fee | Interest | Perks (examples) |
|---|---|---|---|
| **Standard** | free | none | what the bank does today |
| **Silver** | small | low, on balance up to a cap | bigger item storage, cheaper transfers |
| **Gold** | medium | medium, higher cap | your item storage reachable from any bank on any planet, travel-ticket discount, fixed-term deposits |
| **Platinum** | large | high, highest cap | a private banker NPC (manage accounts, shares and loans anywhere), priority loans, invitations to bank auctions, a title |
| **Hutt account** *(underworld)* | Hutt standing | none | no questions asked: stash contraband, launder smuggling income, Hutt loans at better rates |

- **Interest is capped** (only paid on a balance up to the tier's cap) and paid weekly. At low balances the fee is more
  than the interest, so it's a sink for small savers and a reward for big ones.
- **Fixed-term deposits**: lock credits away for 1, 2 or 4 weeks for better interest; early withdrawal loses it.
- **Safe deposit boxes**: rent extra storage slots in a bank (a sink), separate from normal bank storage.

## 3. The Exchange (investing)

A stock market at the bank terminal. Prices move with what happens in the world simulation.

### What you can buy shares in
- **NPC companies**: the big names of the setting, e.g. shipbuilders, weapon makers, droid makers, mining and
  trading concerns (exact names chosen during research; Codex can list the canon ones). Each has a share price that
  rises and falls with world events.
- **Businesses** (player, guild and bot-owned): a business at **tier III+** can "go public" and sell some of its
  shares. The owners always keep control (they must hold over half). Investors get dividends and perks, but no say
  in running it (that's what co-owning is for).
- **Funds** *(later)*: a basket of companies by sector (shipping, mining, entertainment), lower risk.

### What moves prices
- **World events**: a pirate wave hurts shipping companies; a GCW offensive lifts weapon makers; an outbreak lifts
  medical suppliers; a rare resource spawn lifts mining.
- **Business results**: a public business's price follows its profit, reputation and tier.
- **Your actions**: escorting convoys, filling big contracts and winning GCW battles in an area can lift the companies
  tied to them. Playing affects the market.
- **Random swings** (small) and rare **booms and crashes**, reported on the HoloNet.

### What shareholders get
- **Dividends**: a share of profit, paid weekly.
- **Shareholder perks**: discounts and access tied to the company. Examples: shares in a shipbuilder give a discount
  on ship components; in a weapon maker, a discount at its vendors; in a player's cantina, free drinks and VIP-room
  access; in a guild's Hunters' Lodge, first pick from its hall vendor.
- **Major shareholder** (a large stake): a title, invitations to shareholder events, early access to new products,
  and for NPC companies, special contracts for your businesses.

### Rules
- Trading fees on every buy and sell (a sink).
- Limits on how fast prices can move and how much one player can buy at once, so the market can't be cornered.
- Bots buy and sell too, so there's always someone on the other side, but bot trading never creates credits out of
  nothing (goal 16).

## 4. Loans

| Kind | From | Good for | Catch |
|---|---|---|---|
| **Personal loan** | the bank | a house, a ship, gear | needs a decent credit rating; interest |
| **Business loan** | the bank | founding a business, upgrades, a landmark buy-in | the business is the collateral |
| **Hutt loan** | a Hutt lender | anything, fast, no questions | high interest; fall behind and **enforcers** come (an event, they want payment or a favour) |

- **Credit rating**: rises with loans paid back on time, account tier and business success; falls with late payments.
  Better rating = bigger loans at lower interest.
- **Falling behind with the bank**: payments come out of your business treasury and account first; after that, the
  collateral business pays the bank from its income until the debt is cleared. Nothing is taken away outright (open
  question: or can the bank seize and auction it?).
- **Falling behind with the Hutts**: no seizures, but enforcer events escalate (warnings, thugs, a bounty on you)
  until you pay or do a job for them, which can become a mission.
- Interest is a credit sink.

## 5. Services

- **Insurance**: cargo insurance (Space Trading), business insurance (raids, theft, sabotage), and extra item
  insurance on top of the stock cloning insurance. Premiums are a sink.
- **Bank auctions**: the bank auctions things it has "recovered" (rare items, decor, sometimes a deed). Gold and
  Platinum members get invited. A source of rare items and a big credit sink.
- **Galactic lottery** (owner likes, 2026-12-06): weekly tickets, a jackpot winner announced on the HoloNet. Ties into
  goal 18. Its payout is an **economy lever**: the share of ticket money that's paid back sets whether it's a sink or
  a faucet.
  - **Normal draws**: pay back less than comes in (e.g. 60%); the rest is removed, so it's a credit sink.
  - **Rollovers**: no winner, the jackpot grows, and the excitement grows with it.
  - **Bonus draws**: when the economy is short of credits (goal 16 numbers), the bank adds to the pot, so the lottery
    becomes a faucet. Announced as a special event ("the IGBC sponsors this week's draw").
  - **Prizes** can include items, not just credits: rare decor, a deed, casino tokens, card packs (goal 17).
  - Bots buy tickets too (and sometimes win, which the HoloNet reports).
- **Transfers**: send credits to other players and businesses from any terminal (fee on lower tiers).
- ~~**Local currencies**~~: dropped (owner, 2026-12-06).

## 6. How it ties in

- **Businesses**: going public raises capital for upgrades; business loans fund landmark buy-ins; shareholders become
  customers through their perks.
- **Guilds**: guild-owned businesses can go public; guild members can invest together.
- **Reputation (goal 21)**: Platinum and Hutt accounts need standing; faction contracts lift related companies.
- **HoloNet**: a market report (top movers, booms, crashes, big dividends).
- **Living World**: bots have accounts, invest and borrow too, so the market has life of its own.

## 7. Accounting (goal 16)

- **Sources** (new credits): interest and dividends from NPC companies. Both capped and tuned so they're a reward,
  not a money printer.
- **Transfers**: share trades between players, dividends from player businesses (paid out of real profit), loan
  money from player-funded pools if we ever add them.
- **Sinks**: account fees, trading fees, loan interest, insurance premiums, safe deposit rent, auctions, the lottery
  (normal draws).
- **Lottery as a lever**: normal draws remove credits; bonus draws add them. The payout share is a setting the economy
  numbers (goal 16) can steer, by hand or automatically within limits.
- Bank loans are credits lent by the bank: created when lent and removed when repaid, with interest removed on top.
- Every interest, dividend and loan payment is logged, paid exactly once (no double payment after a restart,
  goal 10), and follows the offline-time policy (goal 11).

## 8. Open questions for the owner

- Can the bank seize and auction a business or structure for unpaid loans, or only take its income?
- Should players be able to lend to each other through the bank (player-funded loans)?
- Can bots buy shares in *your* business, or only players?
