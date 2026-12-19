# Station dispatch · SWG-101 and SWG-102

Hail a civilian station from the pilot seat and choose **Station job board** below the landing and repair options. Select **Freight, smuggling, salvage and mining** for trade work. For a warrant or distress call, pick the job on the main board and fly within 850 m of the marker to make contact. Reopen the board to refresh your marker or cancel with confirmation.

The ten participating stations are Corellia, Talus, Naboo, Rori, Tatooine, Lok, Dantooine, Dathomir, Endor and Yavin IV. Talus shares Corellian space and Rori shares Naboo space. Each station has its own route and schedule. No faction enlistment or change to the squadron journal is required.

## Jobs

| Posting | Objective | Payment after station commission |
| --- | --- | ---: |
| Local bounty | Destroy the named Tier 1 pirate. | 1,350 credits |
| Veteran bounty | After two paid jobs, hunt a Tier 3 leader with a Tier 2 wingman. Only the leader counts. | 3,150 credits |
| Convoy distress call | Escort two Wayfarer freighters. Pirates hit at rendezvous and again inside the last 1,800 m. | 1,080 credits per survivor |
| Freight | Jump directly to the listed system. Hail the named station and select **Unload sealed freight** on the board. | 1,800 credits |
| Smuggling | Avoid customs and transfer the shipment at the covert marker. Hold within 200 m for 12 seconds while a pirate closes in. | 3,240 credits |
| Space salvage | Find the flight recorder, then recover the component on the far side of the wreck. Hold within 150 m for 9 seconds at each marker. | Listed ship component or 1,260 credits |
| Asteroid mining | Work two seams on opposite sides of an iron asteroid. Hold within 150 m for 12 seconds at each marker. | 200 units of crafting iron or 1,440 credits |

**Cargo runs.** Bring a ship with a hyperdrive. The trainer-issued prototype Z-95 can jump. The basic Z-95, basic TIE fighter and basic Hutt light fighter cannot accept either cargo job. The dispatch manifest stays with the original ship and uses no hold space. The destination is fixed when you accept. Check the system as well as the station name, especially for Talus and Rori. On a smuggling run, entering the destination station's 1.5 km customs perimeter starts a scan. Get clear within 15 seconds or lose the shipment and payment. A successful transfer completes the job without a station hail.

**Recovery work.** The station supplies the equipment. Moving out of range interrupts the current hold. Follow the new marker after the first stage. Salvage offers durasteel plating, a light booster or a CAP1 capacitor, depending on the posting. If you take iron, dispatch selects an active iron resource in the collection system. A full inventory or unavailable resource leaves the claim open. Try again at another station or take the credits instead.

**Bounty credit.** The server must credit the pilot or their group with the specific assigned ship. Stay within 2.5 km at the kill. Beyond 3.5 km the fugitive can break contact.

**Distress calls.** Station schedules are staggered by one minute. Calls are open for eight minutes out of ten. Each rotation changes the advertised cargo and reverses the route. Pilots who respond keep the accepted route across a change of shift. Each responding pilot gets a separate encounter when they reach the rendezvous. There is no idle spawn loop. Stay within 2 km of a surviving freighter or return within 30 seconds. Disabled transports count as lost. Bring the survivors within 350 m of the exit and finish within 1.5 km of the beacon yourself.

**Settlement.** Hail any participating station and collect the payment. The board shows net amounts after a 10% commission. Collect before accepting another job. Completed jobs count toward veteran access on collection. Leave room for the award in cash or bank. The pilot's outstanding payment and completed count use ordinary character saves.

**Flight rules.** Take one job at a time. Finish within 15 minutes in the original ship. Only freight and smuggling allow a sector change, directly to the destination. Changing ships, leaving the permitted sector, losing propulsion, logging out, abandoning the job or running out of time ends the active contract. Allow one minute between jobs. The in-flight encounter is temporary and does not resume after a server restart. The board is separate from Ace progression.

## Deployment and verification

- `MMOCoreORB/bin/scripts/screenplays/space/spacestations/StationJobs.lua` contains the route data, schedule, encounter handlers, voucher and station options. It loads from `screenplays/space/screenplays.lua`.
- `mobile/conversations/space/space_conversations.lua` defines the shared screens. Each civilian template registers them before submission. Each matching station handler appends choices to its per-hail clone. The same release corrects starter repair pricing. Faction stations, ship templates, NGE and the client asset chain are unchanged.
- `StationTrades.lua` handles cargo routes, customs, temporary wrecks and asteroids, and the choice of rewards. The board measures X, Z and Y directly for compatibility with older servers. Solo db07573945 corrects the native Lua distance function. Solo 5373bd153a names temporary sites before the server sends their first update to the pilot. Older binaries can still spawn both sites but may show the generic object name.
- **Live December 15, 2026 at 20:43 ET.** Solo `c560aa2e66` includes the matching Core3 rebuild for `LuaShipObject::deliverStationIron`, which creates a 200-unit resource stack from the local mineral pool. All 51 server files matched the commit. Core3 reached READY in 22 seconds. Keep the scripts and binary together on future installations.
- From the Solo root, `lua5.3 docs/jtl/tests/station-jobs.lua` loads the real templates, handlers, board and patrol data with simulated engine objects, movement, timing and rewards. All seven groups passed on December 15, 2026, including interruption by altitude alone.
- **Sandbox December 18, 2026.** [Flight checks and results](CAREERS-CHECKS-2026-12-18.md) cover all seven jobs. The connected headless client checked navigation across sectors, site identity and removal, convoy movement, kill credit, actual inventory and wallet changes, and claim persistence. A separate player earned access to veteran work in a trainer-issued ship. All 18 station groups and all 25 offline Lua files for space passed. See `DevKit/scenarios/jtl/STATION-FLIGHT.md` for replay instructions.
- The December 18 fixes are local. The running server still needs the two dispatch scripts and a matching Core3 build to receive all fixes. Graphical comm menus, appearance of scenery and manual combat difficulty remain unverified. The restart checks covered controlled stops. Pilot timers and normal character saves have no separate crash recovery layer.
