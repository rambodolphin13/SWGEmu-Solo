-- Solo: account companion wingmen. Out of a fight they follow their owner's ship (the companion task
-- keeps the owner as the ship to follow and moves its home along), instead of patrolling.
idleWingman = {
	{id="3110470001",	name="SequenceSpace",	pid="none"},
	{id="3110470002",	name="NotSpace",	pid="3110470001"},
	{id="3110470003",	name="IfSpace",	pid="3110470002"},
	{id="3110470004",	name="CheckMovementState",	pid="3110470003",	args={condition=EVADING}},
	{id="3110470005",	name="NotSpace",	pid="3110470001"},
	{id="3110470006",	name="IfSpace",	pid="3110470005"},
	{id="3110470007",	name="CheckMovementState",	pid="3110470006",	args={condition=ATTACKING}},
	{id="3110470008",	name="SetMovementState",	pid="3110470001",	args={state=FOLLOWING}}}
addAiTemplate("idleWingman", idleWingman)
