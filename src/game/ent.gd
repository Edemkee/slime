class_name Ent
extends RefCounted
## Anything in a run that is not the goo: drops, chests, powerups, hazards, buddies.

enum { FALL, REST, FLOAT, PULLED, GONE }

var kind := ""        ## drop, star, power, chest, chili, bomb, fly, meatball, buddy
var sub := ""         ## powerup id
var state := FALL
var pos := Vector2.ZERO   ## world position
var x := 0.0          ## plate-local x once resting
var vx := 0.0
var r := 0.22
var life := 6.0
var age := 0.0
var value := 1.0
var tier := 0         ## chest tier, or 1 = golden drop
var fuse := 0.0
var speed := 0.0
var target: Ent = null
