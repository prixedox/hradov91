class_name CarRadio
extends RefCounted
## The radio in whichever car the player drives: one dial for every car, so a stolen car
## plays the station the last one was tuned to.

const STATIONS: Array[StringName] = [&"radio_pop", &"radio_brass", &""]
const NAMES := {&"radio_pop": "Rádio Kupón 101,1", &"radio_brass": "Dechovka Hradov", &"": "Rádio vypnuto"}

var _index := 0


## The cue the dial is on; &"" when switched off.
func station() -> StringName:
	return STATIONS[_index]


## Turns to the next station (off comes after the last) and returns its name for the screen.
func next() -> String:
	_index = (_index + 1) % STATIONS.size()
	return NAMES[station()]
