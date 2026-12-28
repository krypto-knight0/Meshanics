extends Control
## Sibling of the character HUD. Switching modes preserves the portrait or library.
const Weapon := preload("res://scripts/weapon.gd")
const Hud := preload("res://scripts/hud.gd")
var hud: Hud
var viewer := Control.new()
var pivot := Node3D.new()
var camera := Camera3D.new()
var models: Array[Weapon] = []
var rows: Array[Button] = []
var tabs: Array[Button] = []
var lighting := Node3D.new()
var show_grips := false
var grip_button: Button
var selected := 0
var yaw := 0.
var pitch := 0.
var zoom := 1.
var dragging := false
var touches: Dictionary[int, Vector2] = {}
signal changed(active: bool)

func _ready():
	size = Vector2(1600,900)
	mouse_filter = MOUSE_FILTER_IGNORE
	viewer.size = size
	viewer.mouse_filter = MOUSE_FILTER_STOP
	viewer.draw.connect(_draw_viewer)
	viewer.gui_input.connect(_orbit)
	add_child(viewer)
	viewer.hide()
	for i in 2:
		var label: String = ["Characters","Weapons"][i]
		tabs.append(hud._button(self,Rect2(1178+180*i,37,174,54),label,open.bind(i==1),_tab.bind(i)))
	for i in Weapon.NAMES.size():
		rows.append(hud._button(viewer,Rect2(68,175+i*83,414,76),Weapon.TYPES[i],select.bind(i),_row.bind(i)))
	hud._button(viewer,Rect2(1374,790,154,52),"Reset view",reset,_reset_button)
	grip_button = hud._button(viewer,Rect2(1198,790,160,52),"Show grips",_toggle_grips,_grip_button)
	add_child(lighting)
	lighting.hide()
	_sun(Vector3(-.6,1,.85),Color("ffefe2"),1.15)
	_sun(Vector3(1,.4,-.4),Color("ffd3a8"),2.2)
	_sun(Vector3(-.4,.5,-1),Color("8bcfff"),1.9)
	add_child(pivot)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position.z = 3.
	add_child(camera)

func _sun(direction: Vector3, color: Color, energy: float):
	var light := DirectionalLight3D.new()
	light.light_energy = energy
	light.light_color = color
	light.basis = Basis.looking_at(-direction)
	lighting.add_child(light)

func open(active: bool):
	if active==viewer.visible or hud.busy: return
	if active and models.is_empty():
		for i in Weapon.NAMES.size():
			var model := Weapon.new()
			model.build(i)
			model.position = -model.bounds.get_center()
			pivot.add_child(model)
			models.append(model)
		select(0)
	dragging = false
	touches.clear()
	viewer.visible = active
	lighting.visible = active
	pivot.visible = active
	hud.visible = not active
	if active:
		camera.make_current()
		viewer.queue_redraw()
	for tab in tabs: tab.queue_redraw()
	changed.emit(active)

func select(i: int):
	selected = posmod(i,Weapon.NAMES.size())
	for j in models.size():
		models[j].visible = j==selected
		rows[j].queue_redraw()
	viewer.queue_redraw()
	reset()

func reset():
	yaw = -.38
	pitch = .33
	zoom = 1.
	_frame()

func _frame():
	pivot.basis = Basis(Vector3.RIGHT,pitch)*Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,.08)
	var span := models[selected].bounds.size
	camera.size = maxf(span.x*.96,span.y*2.18)/zoom
	camera.h_offset = -camera.size*.245
	camera.v_offset = camera.size*.045
	viewer.queue_redraw()

func _rotate_model(delta: Vector2):
	yaw -= delta.x*.009
	pitch = clampf(pitch+delta.y*.009,-1.54,1.54)
	_frame()

func _orbit(event: InputEvent):
	# Let buttons use mouse emulation, but only process each orbit gesture once.
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION: return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			touches[event.index] = event.position
			if event.double_tap: reset()
		else:
			touches.erase(event.index)
	elif event is InputEventScreenDrag and touches.has(event.index):
		if touches.size()==1:
			_rotate_model(event.relative)
		elif touches.size()==2:
			var ids := touches.keys()
			var other := touches[ids[1] if ids[0]==event.index else ids[0]]
			var old_span := other.distance_to(touches[event.index])
			if old_span>1.:
				zoom = clampf(zoom*other.distance_to(event.position)/old_span,.65,2.8)
				_frame()
		touches[event.index] = event.position
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			dragging = event.pressed
			if event.double_click: reset()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			zoom = clampf(zoom*(1.12 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.12),.65,2.8)
			_frame()
	elif event is InputEventMouseMotion and dragging:
		dragging = (event.button_mask & MOUSE_BUTTON_MASK_LEFT)!=0
		if dragging: _rotate_model(event.relative)

func _tab(b: Button,hot: bool,i: int):
	var on := viewer.visible==(i==1)
	hud._box(b,Rect2(Vector2.ZERO,b.size),hud.ACCENT if on else hud.DARK,11,hud.DIM if hot else Color.TRANSPARENT)
	hud._text(b,["Characters","Weapons"][i],22 if i==0 else 31,35,23,Color("102335") if on else hud.WHITE,hud.title,132)

func _row(b: Button,hot: bool,i: int):
	var model := models[i]
	var on := selected==i
	hud._box(b,Rect2(Vector2.ZERO,b.size),Color("23394c") if on else hud.DARK,12,model.tint if on else (hud.DIM if hot else Color.TRANSPARENT))
	var span := model.bounds.size
	var factor := minf(103./span.x,49./span.y)*Weapon.UNIT
	b.draw_set_transform(Vector2(71,38)+Vector2(model.position.x,-model.position.y)*factor/Weapon.UNIT,0,Vector2(factor,-factor))
	for shape in model.profile: b.draw_colored_polygon(shape,model.tint if on else hud.DIM)
	b.draw_set_transform(Vector2.ZERO)
	hud._line(b,141,14,141,62)
	hud._text(b,model.name,164,34,26,hud.WHITE,hud.title)
	hud._text(b,Weapon.TYPES[i],164,59,19,model.tint if on else hud.DIM)
	b.draw_circle(Vector2(387,38),5,model.tint)

func _reset_button(b: Button,hot: bool):
	hud._box(b,Rect2(Vector2.ZERO,b.size),hud.ACCENT if hot else hud.DARK,10,hud.RULE)
	hud._text(b,"Reset view",20,34,22,Color("102335") if hot else hud.WHITE,hud.title)

func _draw_viewer():
	var model := models[selected]
	viewer.draw_texture_rect(hud.LOGO,Rect2(68,43,68,68),false)
	hud._text(viewer,"MESHANICS",150,90,38,hud.WHITE,hud.title)
	hud._text(viewer,"Weapon library",68,151,29,hud.WHITE,hud.title)
	hud._text(viewer,"%02d" % models.size(),439,151,22,hud.ACCENT,hud.mono)
	hud._text(viewer,"MK  /  %02d     %s" % [selected+1,Weapon.TYPES[selected].to_upper()],550,153,21,model.tint,hud.mono)
	hud._text(viewer,model.name,546,220,68,hud.WHITE,hud.title)
	hud._line(viewer,550,766,1528,766)
	var hint := "Drag to rotate     /     Pinch to zoom     /     Double-tap to reset" if OS.has_feature("mobile") else "Drag to rotate     /     Scroll to zoom     /     ←  →  Switch weapon"
	hud._text(viewer,hint,551,825,20,hud.WHITE,hud.regular,625)

	if show_grips:
		var primary := camera.unproject_position(model.get_node("PrimaryGrip").global_position)
		var support := camera.unproject_position(model.get_node("SupportGrip").global_position)
		var side := -1 if primary.x <= support.x else 1
		_grip_marker(primary,"Primary",hud.ACCENT,side)
		_grip_marker(support,"Support",Color("ffcb73"),-side)

func _toggle_grips():
	show_grips = not show_grips
	viewer.queue_redraw()
	grip_button.queue_redraw()

func _grip_button(b: Button,hot: bool):
	var on := hot or show_grips
	hud._box(b,Rect2(Vector2.ZERO,b.size),hud.ACCENT if on else hud.DARK,10,hud.RULE)
	hud._text(b,"Hide grips" if show_grips else "Show grips",17,34,22,Color("102335") if on else hud.WHITE,hud.title,127)

func _grip_marker(p: Vector2,label: String,color: Color,side: int):
	if not Rect2(485,100,1115,666).has_point(p): return
	var end := p+Vector2(side*82,64)
	end.y = minf(end.y,735)
	end.x = clampf(end.x,555 if side<0 else 685,1400 if side<0 else 1530)
	viewer.draw_line(p,end,color,2,true)
	viewer.draw_circle(p,10,Color("101827"))
	viewer.draw_circle(p,7,color,false,3,true)
	hud._box(viewer,Rect2(end-Vector2(57,18),Vector2(114,36)),Color("101827"),8)
	hud._text(viewer,label,end.x-41,end.y+7,19,color,hud.title)
