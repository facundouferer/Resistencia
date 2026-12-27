class_name GateData
extends Resource
## What keeps a way closed. The place of the gate is in the scene; its rules are here.

@export_enum("vines", "shutter", "barricade", "boom") var look := "vines"
## Tool that opens it, or -1 when none is needed.
@export var tool := -1
## Mission that must be done first.
@export var mission := ""
## Shortcut: it can only be opened from behind (local -Z).
@export var only_from_behind := false
## Never opens for now. `sealed_text` says why once the rest is done.
@export var sealed := false
@export_multiline var sealed_text := ""
@export var prompt := "Abrir"
@export_multiline var closed_text := ""
