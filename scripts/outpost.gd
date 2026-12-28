extends Node3D
## Each camera view is a pivot, azimuth, elevation and radius in metres.
const Roster := preload("res://scripts/roster.gd")
const Weapon := preload("res://scripts/weapon.gd")
const Hud := preload("res://scripts/hud.gd")
const Stage := preload("res://scripts/stage.gd")
const VIEWS := [
	["Deployment", Vector3(0,.94,7), -.225, .055, 4.2],
	["Overview", Vector3(0,0,0), -.28, 1.04, 59.],
	["Ramp", Vector3(-6,.82,-.7), -.18, .57, 9.8],
	["Stairs", Vector3(6,.82,-.7), .24, .51, 9.8],
	["Ladders", Vector3(.65,1.3,-4), -.16, .12, 7.2],
	["Rubble", Vector3(-13.5,.3,6), -.23, 1.07, 10.6],
	["Cover", Vector3(12,1,4), .14, .78, 13.],
]
signal leave
var hud: Hud
var imported_mesh: ArrayMesh
var camera := Camera3D.new()
var panel := Control.new()
var actor: Node3D
var weapon: Weapon
var character_index := 0
var weapon_index := 0
var view := 0
var focus := Vector3.ZERO
var azimuth := 0.
var elevation := 0.
var radius := 0.
var touches: Dictionary[int,Vector2] = {}
var names := PackedStringArray()

func _ready():
	# Running this scene directly from the editor uses the built-in roster.
	if not hud:
		hud = Hud.new()
		hud.hide()
		add_child(hud)
		leave.connect(func(): get_tree().change_scene_to_file("res://main.tscn"))
	_daylight()
	_colliders()
	names = hud.names.slice(0,Roster.COUNT)
	character_index = hud.selected
	if character_index >= Roster.COUNT and not imported_mesh: character_index = 0
	if imported_mesh:
		names.append(hud.names[character_index])
		character_index = Roster.COUNT
	_character()
	_weapon()
	_controls()
	_jump(0)

func _daylight():
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = preload("res://art/outpost/sky.gdshader")
	env.sky.sky_material = sky_mat
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("bddaff")
	env.ambient_light_energy = .58
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_light_color = Color("bccfe5")
	env.fog_density = .0045
	env.fog_sky_affect = 0
	camera.environment = env
	camera.fov = 48
	camera.far = 175
	add_child(camera)
	camera.make_current()
	var sun := DirectionalLight3D.new()
	sun.basis = Basis.looking_at(Vector3(.55,-1.15,-.62))
	sun.light_energy = 1.0
	sun.light_color = Color("ffe5c5")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_normal_bias = 1.6
	sun.shadow_bias = .065
	add_child(sun)

# One level floor keeps feet clear of decorative pavement seams. All other
# traversable pieces share collision data across copies of the same mesh.
func _colliders():
	for part in $Terrain.find_children("*","MeshInstance3D",true,false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(48,.3,40)
	_solid($Terrain,floor_shape).position.y = -.15
	# A continuous deck spans the expansion joints between the four modules.
	var deck := BoxShape3D.new()
	deck.size = Vector3(16,.36,4)
	_solid($Crossing,deck).position = Vector3(0,2.22,-6)
	var shapes := {}
	for group in [$Crossing,$CoverLane,$DebrisField,$Garrison,$Supplies,$Display]:
		for item in group.get_children():
			if not item is Node3D: continue
			if item.name.begins_with("WarningStrip"): continue
			for part in item.find_children("*","MeshInstance3D",true,false):
				var mesh: Mesh = part.mesh
				if not shapes.has(mesh): shapes[mesh] = mesh.create_trimesh_shape()
				_solid(part,shapes[mesh])

func _solid(parent: Node3D,shape: Shape3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	parent.add_child(body)
	return body

func _character():
	if actor: actor.free()
	var mesh := Roster.model(character_index) if character_index < Roster.COUNT else imported_mesh
	actor = Stage.make_model(mesh)
	add_child(actor)
	actor.position += Vector3(-.72,.0,7.)
	actor.rotation.y = .17
	actor.process_mode = Node.PROCESS_MODE_DISABLED
	panel.queue_redraw()

func _weapon():
	if weapon: weapon.free()
	weapon = Weapon.new()
	weapon.build(weapon_index)
	add_child(weapon)
	weapon.position = Vector3(.95,1.005-weapon.bounds.position.y,7.) - Vector3.RIGHT*weapon.bounds.get_center().x
	panel.queue_redraw()

func _jump(index: int):
	view = posmod(index,VIEWS.size())
	var entry: Array = VIEWS[view]
	focus = entry[1]
	azimuth = entry[2]
	elevation = entry[3]
	radius = entry[4]
	_frame()
	panel.queue_redraw()

func _frame():
	var basis_y := Basis(Vector3.UP,azimuth)
	camera.basis = basis_y * Basis(Vector3.RIGHT,-elevation)
	focus = focus.clamp(Vector3(-23,.15,-19),Vector3(23,19,19))
	camera.position = focus + camera.basis.z*radius
	camera.position.y = maxf(.18,camera.position.y)

func _process(dt):
	var v := Vector3(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_physical_key_pressed(KEY_E))-int(Input.is_physical_key_pressed(KEY_Q)),
		int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
	if v != Vector3.ZERO:
		focus += Basis(Vector3.UP,azimuth)*v.normalized()*dt*(12 if Input.is_key_pressed(KEY_SHIFT) else 4.5)
		_frame()

func _pan(delta: Vector2):
	focus += (camera.basis.y*delta.y-camera.basis.x*delta.x)*radius*.001

func _orbit(delta: Vector2):
	azimuth -= delta.x*.005
	elevation = clampf(elevation+delta.y*.005,-1.1,1.52)

func _gesture(event: InputEvent):
	if event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION: return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			touches[event.index] = event.position
		else: touches.erase(event.index)
	elif event is InputEventScreenDrag and touches.has(event.index):
		if touches.size()==1:
			_orbit(event.relative)
		elif touches.size()==2:
			var ids := touches.keys()
			var other := touches[ids[1] if ids[0]==event.index else ids[0]]
			var span := other.distance_to(event.position)
			if span>5:
				radius *= other.distance_to(touches[event.index])/span
			_pan(event.relative*.5)
		touches[event.index] = event.position
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: radius /= 1.14
			MOUSE_BUTTON_WHEEL_DOWN: radius *= 1.14
	elif event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT: _orbit(event.relative)
		elif event.button_mask & (MOUSE_BUTTON_MASK_RIGHT|MOUSE_BUTTON_MASK_MIDDLE): _pan(event.relative)
	radius = clampf(radius,.55,60.)
	_frame()

func _cycle(slot: int,step: int):
	match slot:
		0:
			character_index = posmod(character_index+step,names.size())
			_character()
		1:
			weapon_index = posmod(weapon_index+step,Weapon.NAMES.size())
			_weapon()
		2: _jump(view+step)

func _controls():
	var ui := CanvasLayer.new()
	ui.layer = 4
	add_child(ui)
	panel.size = Vector2(1600,900)
	ui.add_child(panel)
	panel.draw.connect(_paint)
	panel.gui_input.connect(_gesture)
	hud._button(panel,Rect2(40,34,158,66),"Main menu",leave.emit,_button.bind("‹   Menu"))
	hud._button(panel,Rect2(1172,34,184,66),"Overview",_jump.bind(1),_button.bind("Overview"))
	hud._button(panel,Rect2(1368,34,192,66),"Return to operator",_jump.bind(0),_button.bind("Deployment"))
	for i in 3:
		for side in [-1,1]:
			var label: String = ("Next " if side>0 else "Previous ")+["character","weapon","view"][i]
			hud._button(panel,Rect2(40+i*514+(425 if side>0 else 0),776,67,91),label,_cycle.bind(i,side),_arrow.bind(side))

func _button(b: Button,hot: bool,label: String):
	hud._box(b,Rect2(Vector2.ZERO,b.size),hud.ACCENT if hot else hud.DARK,12,hud.RULE)
	hud._text(b,label,22,42,24,Color("142333") if hot else hud.WHITE,hud.title,b.size.x-38)

func _arrow(b: Button,hot: bool,side: int):
	var x := 34.
	for y in [-1,1]:
		hud._line(b,x-6*side,46+12*y,x+6*side,46,hud.WHITE if hot else hud.ACCENT,4)

func _paint():
	hud._box(panel,Rect2(211,34,260,66),hud.DARK,12)
	hud._text(panel,"OUTPOST   /   07",233,76,24,hud.ACCENT,hud.mono)
	var values := [names[character_index],Weapon.NAMES[weapon_index]+"   /   "+Weapon.TYPES[weapon_index],VIEWS[view][0]]
	for i in 3:
		var x := 40+514*i
		hud._box(panel,Rect2(x,776,492,91),hud.DARK,14,hud.RULE)
		hud._text(panel,["OPERATOR","WEAPON","CAMERA"][i],x+75,809,17,hud.ACCENT,hud.mono)
		hud._text(panel,values[i],x+74,847,29,hud.WHITE,hud.title,346)
	var mobile := OS.has_feature("mobile")
	var hint := "Drag to orbit    /    Two fingers to pan and pinch" if mobile else "Drag to orbit    /    Right-drag to pan    /    Scroll to zoom    /    WASD + Q/E to move"
	var w := 510 if mobile else 865
	hud._box(panel,Rect2(800-w*.5,716,w,43),hud.DARK,10)
	hud._text(panel,hint,820-w*.5,744,20,hud.WHITE,hud.regular,w-40)
