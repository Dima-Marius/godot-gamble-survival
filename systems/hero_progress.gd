class_name HeroProgress
extends RefCounted

signal changed
var level := 1
var xp := 0
var strength := 5
var agility := 5
var intelligence := 5
var mana := 100.0
var points := 0


func max_mana() -> float:
	return 100.0 + (intelligence - 5) * 6.0


func next_level_xp() -> int:
	return 55 + (level - 1) * 22


func earn(amount: int) -> void:
	xp += maxi(0, amount)
	while xp >= next_level_xp():
		xp -= next_level_xp()
		level += 1
		points += 1
	changed.emit()


func allocate(choice: int) -> bool:
	if points == 0 or choice < 0 or choice > 2:
		return false
	points -= 1
	match choice:
		0: strength += 1
		1: agility += 1
		2:
			intelligence += 1
			mana = minf(max_mana(), mana + 6.0)
	changed.emit()
	return true


func tick(delta: float) -> void:
	mana = minf(max_mana(), mana + delta * (5.0 + intelligence * 0.3))


func spend_mana(cost: float) -> bool:
	if mana < cost:
		return false
	mana -= cost
	return true
