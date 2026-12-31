class_name SimParams
extends RefCounted
## Every number the physics needs for one tick. The run fills this from its stats.
## Units: 1 unit = 120 px, seconds, radians. x right, y DOWN, pivot at the origin.

var gravity := 9.8
var half_width := 3.0     ## plate half-width
var crown := 0.20         ## how much higher the centre is than the rim
var thick := 0.35         ## collision slab thickness
var inertia := 6.0
var ang_damp := 1.5
var theta_max := 0.62
var servo := 300.0        ## how strongly the plate follows the mouse
var wall := 0.0           ## rim guard height, 0 = open rim
var mass := 1.0
var radius := 0.70        ## radius of the goo's rest circle
var fill := 0.65          ## area target; below 1 gives a puddle
var firmness := 0.0       ## shape stiffness, 0 = pure puddle
var grip := 2.0           ## viscous drag rate on the plate, 1/s
var wobble := 1.0         ## amplitude of the goo's own restlessness, units/s^2
var wind := 0.0
var lose_margin := 0.9
