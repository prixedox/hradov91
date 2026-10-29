class_name MissionContext
extends RefCounted
## What a mission can reach in the game. Only `player` and `world` are always set; a test
## leaves out what it does not exercise, and a step that needs a missing part is refused
## when the mission starts.

var player: Player
var world: Node3D
var seat: CarSeat
var wanted: Wanted
var cutscene: Cutscene
var walk: WalkGraph
var arsenal: Arsenal
var wallet: Wallet
var clock: GameClock
var lanes: LaneGraph


func _init(game_player: Player, game_world: Node3D) -> void:
	player = game_player
	world = game_world


## What step `type` needs that is missing here, or "".
func missing_for(type: StringName) -> String:
	var needs := {
		&"enter_car": seat, &"drive_to": seat, &"board": seat, &"leave": seat, &"exit_car": seat,
		&"lose_wanted": wanted, &"wanted": wanted, &"spawn": walk, &"give": arsenal,
		&"pay": wallet, &"time": clock, &"drive": lanes, &"flee": lanes, &"follow": seat, &"stop_car": seat,
	}
	return "%s needs what the game did not provide" % type if needs.has(type) and needs[type] == null else ""
