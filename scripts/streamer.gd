class_name Streamer
extends Node2D
## Nap/go manh quanh nguoi choi va doi goc toa do de vi tri luon nho.
## Vector2 cua Godot la so thuc 32 bit: neu khong doi goc, di xa la rung lech.

signal rebased(shift: float)

const LOAD := 1  # nap manh hien tai va LOAD manh moi ben
const KEEP := 2  # chi go khi cach xa hon KEEP manh

var world: World
var origin := 0  # chi so manh nam tai x = 0 cua canh
var chunks := {}  # chi so -> Chunk


func chunk_of(scene_x: float) -> int:
	return origin + floori(scene_x / World.CHUNK_W)


func _process(_delta: float) -> void:
	Terrain.origin_px = float(origin) * World.CHUNK_W


func scene_x(index: int, local_x: float) -> float:
	return (index - origin) * World.CHUNK_W + local_x


func logical_x(x: float) -> float:
	## Toa do that tren ban do, tinh bang pixel (so thuc 64 bit).
	return float(origin) * World.CHUNK_W + x


func update(player_x: float, all_now := false) -> void:
	var here := chunk_of(player_x)
	if absi(here - origin) >= 2:
		_rebase(here)
	for i in chunks.keys():
		if absi(i - here) > KEEP:
			unload(i)
	var order := [here]
	for d in range(1, LOAD + 1):
		order.append_array([here + d, here - d])
	for i in order:
		if not chunks.has(i) and absi(i) <= World.MAX_CHUNK:
			_load(i)
			if not all_now and i != here:
				break  # moi khung hinh chi dung mot manh


func _load(i: int) -> void:
	var c := Chunk.new()
	c.position.x = (i - origin) * World.CHUNK_W
	add_child(c)
	c.build(world, i)
	chunks[i] = c


func unload(i: int) -> void:
	chunks[i].snapshot(world)
	chunks[i].queue_free()
	chunks.erase(i)


func clear() -> void:
	for i in chunks.keys():
		unload(i)


func _rebase(new_origin: int) -> void:
	var shift := (origin - new_origin) * World.CHUNK_W
	origin = new_origin
	for i in chunks:
		chunks[i].position.x = (i - origin) * World.CHUNK_W
	rebased.emit(shift)


func migrate() -> void:
	## Zombie buoc qua mep manh thi chuyen sang manh moi, khong bi nhan doi.
	for i in chunks.keys():
		var c: Chunk = chunks[i]
		for id in c.things.keys():
			var t: Dictionary = c.things[id]
			if t.data.type != "zombie":
				continue
			var x: float = t.node.position.x
			var target: int = i + floori(x / World.CHUNK_W)
			if target == i or not chunks.has(target):
				continue
			c.things.erase(id)
			world.remove(i, id)
			t.node.reparent(chunks[target], false)
			t.node.position.x = x - (target - i) * World.CHUNK_W
			t.data.x = t.node.position.x
			chunks[target].things[id] = t
			world.record(target, id, t.data.duplicate())
