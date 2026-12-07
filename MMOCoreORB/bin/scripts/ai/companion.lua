-- Solo: account companions.
-- Behavior trees for the stand-in NPC that plays another character on your account. Only the slots
-- listed in templates.lua's customMap "accountCompanion" are replaced; every other slot is the
-- faction pet's (pet.lua).

-- Target: act like a player in the group. Join any fight the owner or the group is in, without
-- a command (GetProspectFromCompanion: attack command, then the owner's target, then what the owner
-- fights, then what fights the group, weakest first, then what attacks the companion). Never strays
-- more than 64 m from the owner.
targetCompanion = {
	{id="comp_tgt_root",	name="Selector",	pid="none"},
	{id="comp_tgt_pick",	name="Sequence",	pid="comp_tgt_root"},
	{id="comp_tgt_find",	name="GetProspectFromCompanion",	pid="comp_tgt_pick",	args={leash=64.0}},
	{id="comp_tgt_keep",	name="Selector",	pid="comp_tgt_pick"},
	{id="comp_tgt_ok",	name="Sequence",	pid="comp_tgt_keep"},
	{id="comp_tgt_if1",	name="If",	pid="comp_tgt_ok"},
	{id="comp_tgt_valid",	name="CheckTargetIsValid",	pid="comp_tgt_if1"},
	{id="comp_tgt_if2",	name="If",	pid="comp_tgt_ok"},
	{id="comp_tgt_near",	name="CheckTargetInOwnerRange",	pid="comp_tgt_if2",	args={condition=64.0}},
	{id="comp_tgt_drop",	name="AlwaysFail",	pid="comp_tgt_keep"},
	{id="comp_tgt_dropseq",	name="Sequence",	pid="comp_tgt_drop"},
	{id="comp_tgt_dropdef",	name="DropProspectFromDefenders",	pid="comp_tgt_dropseq"},
	{id="comp_tgt_erase",	name="EraseBlackboard",	pid="comp_tgt_dropseq",	args={param="targetProspect"}},
	{id="comp_tgt_set",	name="SetDefenderFromProspect",	pid="comp_tgt_pick"},
	{id="comp_tgt_none",	name="AlwaysFail",	pid="comp_tgt_root"},
	{id="comp_tgt_exit",	name="ExitCombat",	pid="comp_tgt_none",	args={clearDefenders=1}}}
addAiTemplate("targetCompanion", targetCompanion)

-- Attack: pick the next move like a player would (SelectCompanionAttack): a tank pulls enemies off
-- the group with taunt and holds them with intimidate or warcry; then a special the companion can
-- afford, keeping a reserve of action and mind; otherwise a plain attack while its pools recover.
attackCompanion = {
	{id="comp_atk_root",	name="Sequence",	pid="none"},
	{id="comp_atk_not1",	name="Not",	pid="comp_atk_root"},
	{id="comp_atk_if1",	name="If",	pid="comp_atk_not1"},
	{id="comp_atk_queue",	name="CheckQueueSize",	pid="comp_atk_if1"},
	{id="comp_atk_not2",	name="Not",	pid="comp_atk_root"},
	{id="comp_atk_if2",	name="If",	pid="comp_atk_not2"},
	{id="comp_atk_swim",	name="CheckIsSwimming",	pid="comp_atk_if2"},
	{id="comp_atk_do",	name="Sequence",	pid="comp_atk_root"},
	{id="comp_atk_select",	name="SelectCompanionAttack",	pid="comp_atk_do"},
	{id="comp_atk_if3",	name="If",	pid="comp_atk_do"},
	{id="comp_atk_range",	name="CheckAttackInRange",	pid="comp_atk_if3"},
	{id="comp_atk_if4",	name="If",	pid="comp_atk_do"},
	{id="comp_atk_valid",	name="CheckAttackIsValid",	pid="comp_atk_if4"},
	{id="comp_atk_enqueue",	name="EnqueueAttack",	pid="comp_atk_do"}}
addAiTemplate("attackCompanion", attackCompanion)
