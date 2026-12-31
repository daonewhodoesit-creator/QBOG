-- ReplicatedStorage.Quaternity.CombatConfig (ModuleScript)
-- Combat rules shared by every character. What each character does is in Styles.

return {
	BufferTime = 0.25, -- an attack pressed this early still comes out as soon as it can
	ComboReset = 0.6, -- seconds after an attack ends before the chain starts over

	PerfectBlockWindow = 0.25, -- blocking this soon before a hit is a perfect block
	PerfectBlockRest = 0.6, -- gap needed between blocks, so tapping block doesn't work
	PerfectBlockStun = 1.1, -- how long the attacker is left open
	BlockChip = 0.1, -- share of damage that gets through a block
	GuardRegenDelay = 1.5,
	GuardRegen = 20, -- per second
	GuardBreakStun = 1.6,
	BlockSpeed = 0.35, -- share of normal movement speed

	DodgeTime = 0.22, -- attacks pass through you this long after a dash starts
	MaxComboHits = 16, -- unless a style has its own ComboLimit; the hit that reaches this frees the victim, so no combo is endless
	ComboGap = 0.5, -- seconds of freedom that end a combo
	WakeUpProtection = 1.1, -- after being knocked away or slammed

	SuspendTime = 0.55, -- how long an air hit holds both fighters up
	LaunchSpeed = 50,
	LaunchTime = 0.3,

	BlinkTime = 0.05, -- teleport and streak attacks arrive this long after pressing
	SoulHeight = 9, -- how far above its body a pulled-out soul hangs
	TargetSlack = 6, -- extra studs the server allows on a claimed target, for network delay

	ChargeTime = 3, -- kinetic charge fades this long after the last hit

	MaxRewind = 0.25, -- how far back (seconds) hits look, to allow for network delay
	EffectRange = 250,
}
