class_name Perks
extends RefCounted
## Effective stats for one shift after the host's upgrades are applied. Built from
## {upgrade_id: tier} so every peer derives identical numbers from the same dictionary.

var damping := Balance.DAMPING
var spill_bonus_deg := 0.0
var capacity := Balance.BASKET_CAPACITY
var speed_mult := 1.0
var patience_mult := 1.0
var suspicion_time := Balance.PATROL_SUSPICION_TIME
## Baskets have lids (nap_thung): seconds lost per load or delivery.
var lid_delay := 0.0


static func from_tiers(tiers: Dictionary) -> Perks:
	var p := Perks.new()
	for id in tiers:
		if not Balance.UPGRADES.has(id):
			continue
		var up: Dictionary = Balance.UPGRADES[id]
		var n := clampi(int(tiers[id]), 0, up["costs"].size())
		var v: float = float(up["per_tier"]) * n
		match up["stat"]:
			"damping": p.damping += v
			"spill_bonus_deg":
				p.spill_bonus_deg += v
				if n > 0:
					p.lid_delay = Balance.LID_DELAY
			"capacity": p.capacity += int(v)
			"speed_mult": p.speed_mult += v
			"patience_mult": p.patience_mult += v
			"suspicion_time": p.suspicion_time += v
	return p
