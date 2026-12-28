extends Node3D
## One reusable model in metres. +X points down the barrel or blade, +Y is up.
## Geometry is authored in centimetres and batched by material.
const NAMES := ["Kestrel", "Flicker", "Stratus", "Parallax", "Caldera", "Riptide", "Bastion", "Solstice"]
const TYPES := ["Pistol", "Compact SMG", "Assault rifle", "Sniper rifle", "RPG", "Shotgun", "Large machine gun", "Sword"]
const COLORS := ["52efda","ffae54","75bdff","d099ff","b9f262","ff7260","ffca50","60eaff"]
enum { BLACK, FRAME, STEEL, SHELL, PAINT, LIGHT, WHITE }
const UNIT := 0.01
var surfaces: Array[SurfaceTool] = []
var profile: Array[PackedVector2Array] = []
var bounds: AABB
var tint: Color

func build(index: int):
	name = NAMES[index]
	tint = Color(COLORS[index])
	for color in [Color("0e1423"),Color("263248"),Color("576980"),Color("c1d1dd"),tint.darkened(.18),tint,Color("effaff")]:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.metallic = .36 if surfaces.size() < SHELL else .12
		mat.roughness = .42
		if surfaces.size() >= LIGHT:
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = 1.35
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(mat)
		surfaces.append(st)
	match index:
		0: _pistol()
		1: _smg()
		2: _rifle()
		3: _sniper()
		4: _launcher()
		5: _shotgun()
		6: _heavy()
		7: _sword()
	var mesh := ArrayMesh.new()
	for st in surfaces:
		st.index()
		st.commit(mesh)
	surfaces.clear()
	var body := MeshInstance3D.new()
	body.mesh = mesh
	add_child(body)
	bounds = mesh.get_aabb()
	return self

func _anchor(label: String, x: float, y: float, angle := 0.0):
	var marker := Marker3D.new()
	marker.name = label
	marker.position = Vector3(x,y,0)*UNIT
	marker.rotation_degrees.z = angle
	add_child(marker)

# Connect convex cross sections. Flat normals keep the faceted highlights crisp.
func _face(m: int, points: Array, inside: Vector3):
	var normal: Vector3 = (points[2]-points[0]).cross(points[1]-points[0]).normalized()
	if normal.dot(points[0]-inside)<0:
		points.reverse()
		normal = -normal
	var st := surfaces[m]
	st.set_normal(normal)
	for i in range(1,points.size()-1):
		for j in [0,i,i+1]:
			st.add_vertex(points[j]*UNIT)

func _loft(m: int, rings: Array):
	var center := Vector3.ZERO
	for ring in [rings.front(),rings.back()]:
		for v in ring: center += v
	center /= 2.*rings[0].size()
	_face(m,rings.front().duplicate(),center)
	_face(m,rings.back().duplicate(),center)
	for k in range(1,rings.size()):
		var a: Array = rings[k-1]
		var b: Array = rings[k]
		for i in a.size():
			_face(m,[a[i-1],a[i],b[i],b[i-1]],center)

func _plate(m: int, xy: Array, depth: float, z := 0., bevel := .32):
	var outline := PackedVector2Array()
	var mid := Vector2.ZERO
	for i in range(0,xy.size(),2):
		var p := Vector2(xy[i],xy[i+1])
		mid += p
		outline.append(p)
	mid /= outline.size()
	if z == 0: profile.append(outline)
	var b := minf(depth*.24,bevel)
	var rings := []
	for d in [-depth*.5,-depth*.5+b,depth*.5-b,depth*.5]:
		var ring := []
		for p in outline:
			var v := p.lerp(mid,minf(.18,b/maxf(.1,p.distance_to(mid)))) if absf(d)==depth*.5 else p
			ring.append(Vector3(v.x,v.y,z+d))
		rings.append(ring)
	_loft(m,rings)

# Clipped corners, with an optional swept profile.
func _block(m: int,x: float,y: float,w: float,h: float,depth: float,cut := .55,sweep := 0.,z := 0.):
	var c := minf(cut,minf(w,h)*.42)
	var xy := [x+c,y,x+w-c,y,x+w,y+c,x+w,y+h-c,x+w-c,y+h,x+c,y+h,x,y+h-c,x,y+c]
	for i in range(0,16,2): xy[i] += sweep*(xy[i+1]-y)/h
	_plate(m,xy,depth,z,minf(.38,c*.75))

func _tube(m: int,x: float,y: float,length: float,r: float,end := -1.,z := 0.,side := false):
	if end < 0: end = r
	var rings := []
	for k in 2:
		var ring := []
		for j in 16:
			var a := (j+.5)*TAU/16.
			var radius := r if k==0 else end
			var v := Vector3(k*length,sin(a)*radius,cos(a)*radius)
			ring.append(Vector3(x,y,z)+(Vector3(v.z,v.y,v.x) if side else v))
		rings.append(ring)
	if not side and z==0:
		profile.append(PackedVector2Array([Vector2(x,y-r),Vector2(x+length,y-end),Vector2(x+length,y+end),Vector2(x,y+r)]))
	elif side and z<0:
		profile.append(PackedVector2Array(rings[0].map(func(v):return Vector2(v.x,v.y))))
	_loft(m,rings)

func _badge(x: float,y: float,depth: float,r := 1.5):
	for sign_z in [-1,1]:
		for i in 3:
			_tube([BLACK, LIGHT, FRAME][i],x,y,.24,r*[1.,.72,.38][i],-1,sign_z*(depth*.5+.15+i*.18)-.12,true)

# Recessed panel fasteners on both sides.
func _pins(xs: Array,y: float,depth: float,r := .42):
	for x in xs:
		for side in [-1,1]:
			_tube(BLACK,x,y,.16,r,-1,side*(depth*.5+.045)-.08,true)
			_tube(STEEL,x,y,.12,r*.59,-1,side*(depth*.5+.125)-.06,true)

func _vents(x: float,y: float,n: int,depth: float,h := 2.):
	for i in n:
		_block(BLACK,x+i*1.9,y,.95,h,depth,.18,.65)
		_block(LIGHT,x+i*1.9+.06,y+.15,.56,h*.36,depth+.08,.1,.22)

func _grip(x: float,y: float,support := false):
	_block(FRAME,x-4,y-11,5,12,3.7,.8,2.8)
	_block(BLACK,x-3.8,y-10,4.45,9,4,.6,2.1)
	for i in 5: _block(FRAME,x-3.5+i*.32,y-9+i*1.4,4.45,.5,4.25,.14,-.45)
	_block(STEEL,x-4.6,y-12,5.9,1.9,4.5,.4,.4)
	_block(PAINT,x-4,y-11.55,3.7,.6,4.6,.16)
	_anchor("SupportGrip" if support else "PrimaryGrip",x,y-5.8,-13.)
	if not support:
		_block(FRAME,x+2,y-4.6,7,.85,2,.3)
		_block(FRAME,x+8,y-4.6,1,5,2,.3,1.7)
		_plate(PAINT,[x+4,y,x+5,y,x+4.3,y-2.6,x+3.6,y-3],1.15)

func _stock(x: float,length: float):
	_block(STEEL,x,-1,length,3,3.6)
	_block(FRAME,x,-6,length,1.7,3,.5,4)
	_block(BLACK,x-1,-8,4,12,5,1,1)
	_plate(SHELL,[x+1,-6,x+3,4,x+length-3,4,x+length,1,x+7,0],5.4)
	_block(PAINT,x+2,-2,2,6,5.6,.35,1)
	_block(FRAME,x+5,3,length*.6,2,5.1)

func _brake(x: float,y: float,r: float,marker := "Muzzle"):
	_tube(STEEL,x,y,2,r*.83,r)
	_tube(LIGHT,x+2,y,.75,r*.94)
	_tube(FRAME,x+2.75,y,4,r,r*.9)
	_tube(BLACK,x+6.75,y,.15,r*.74)
	_tube(LIGHT,x+6.91,y,.1,r*.45)
	_tube(BLACK,x+7.02,y,.1,r*.32)
	_anchor(marker,x+7.13,y)

func _pistol():
	_grip(0,-3)
	_block(FRAME,-5,-3.7,23,5,4.7,1.1,2)
	_block(BLACK,-5,0,25,3.7,4.2,.7)
	_plate(SHELL,[-5,-.8,-3,4.4,9,4.4,6,-.8],5)
	_block(PAINT,7,-.8,2,5.2,5,.3,3)
	_block(SHELL,10,-.8,8,5.2,5,.6,2)
	_vents(11,.2,3,5.1,3)
	_pins([-2.4,5.9],2.9,5,.32)
	_block(STEEL,1,-2.6,6,.7,4.85,.15,1)
	_block(BLACK,-4,-2.8,3,1.5,5,.25,.6)
	_badge(.2,1.7,5)
	_block(STEEL,-4,4,3,1.4,2)
	_block(LIGHT,16,4,1,1,1.3)
	_block(FRAME,11,-4.6,7,2,3.6)
	_block(LIGHT,12,-3.9,4,.5,3.8)
	_brake(18,1.5,2.1)
	_anchor("SupportGrip",0,-11,-13.)

func _smg():
	_grip(0,-4)
	_block(STEEL,-17,0,19,1.5,2)
	_block(STEEL,-17,-4,18,1.5,2)
	_block(FRAME,-19,-7,3,10,4,.7,1)
	_block(PAINT,-18,-3,2.5,5,4.3)
	_block(FRAME,-6,-4.6,33,8,6,1.6,2)
	_block(SHELL,-5,-1,24,5.5,7,1,3)
	_block(BLACK,-1,.3,13,2.4,7.2,.5,1)
	_block(LIGHT,.2,1,8,.65,7.3)
	_badge(15,1.8,7)
	_block(PAINT,19,-3,8,7.6,7.3,1,2)
	_vents(21,-1,3,7.5,4)
	_block(STEEL,0,4,3,4,3,.6,2)
	_block(FRAME,2,7,13,1.6,4)
	_block(FRAME,14,4,3,4,4,.6,-2)
	_block(LIGHT,12,5,1,2,1)
	_block(BLACK,14,-18,6,15,4,.8,-3)
	for i in 3: _block(STEEL,14+i*1.6,-14,1,6,4.14,.2,-1.2)
	_pins([-2,18],.25,7)
	_block(STEEL,22,-8.3,2,4,4.2,.3,1)
	_block(BLACK,-14,-4.7,9,1,2.15)
	_block(PAINT,13.6,-18,7,3,4.5,.4,-.6)
	_block(STEEL,12,-7,6,4,5,.5,-1)
	_block(FRAME,21,-9,4,7,4,.65,2)
	_anchor("SupportGrip",24,-6,-15.)
	_brake(27,.4,2.65)

func _rifle():
	_stock(-29,25)
	_grip(0,-5)
	_block(FRAME,-7,-5,58,9,6,1.5)
	_block(SHELL,-6,-2,25,7,7,1.3,4)
	_pins([-4,17],-.6,7)
	_pins([29,47],-.5,7.2)
	for i in 4: _block(STEEL,22+i*4,5,3,1,3.8,.2)
	_badge(1,1.6,7,2.2)
	_block(STEEL,6,1,11,1.6,7.2)
	_block(LIGHT,7,1.4,6,.7,7.35)
	_block(PAINT,20,-2,4,7,7,.45,4)
	_block(SHELL,26,-2,23,7,7.2,1,4)
	_vents(32,.2,8,7.3,3)
	_block(BLACK,17,-20,8,16,5,1,-5)
	_block(STEEL,16,-18,5.8,12,5.2,.5,-3.5)
	_block(PAINT,16.7,-20,9,2.7,5.6,.5,-.9)
	_block(FRAME,11,-8,10,5,6,.7,-1)
	_block(BLACK,27,-7,19,4,5.8,1,2)
	for i in 7: _block(STEEL,28+i*2.5,-6.6,1,3,6,.25,1)
	_anchor("SupportGrip",36,-5,-90.)
	_block(BLACK,-1,5,21,1.5,4)
	_block(FRAME,5,6,3,5,4,.5,1)
	_block(LIGHT,8,7,1,3,3)
	_tube(STEEL,50,1,12,1.55)
	_tube(BLACK,53,1,4,2.1)
	_brake(61,1,2.35)

func _sniper():
	_stock(-34,30)
	_grip(0,-4)
	_block(FRAME,-7,-4,56,8,5.5,1)
	_block(SHELL,-6,-2,32,6.5,6.2,1.2,5)
	_pins([-4,23],-.8,6.2)
	_pins([36,42,48,54],3,6)
	_block(PAINT,12,4,3,3,4.25,.2)
	_badge(2,1.2,6.2,2)
	_block(BLACK,9,0,14,2.4,6.5,.6,2)
	_block(LIGHT,12,.7,10,.65,6.7)
	_block(FRAME,12,-11,12,8,4.5,.6,-2)
	_block(PAINT,12,-11,12,2,4.8,.4,-.5)
	_block(STEEL,2,4,21,3,4)
	_tube(BLACK,-9,10,41,2.6)
	_tube(FRAME,-11,10,7,4.3,3.7)
	_tube(PAINT,-5,10,2,4)
	_tube(SHELL,20,10,10,3,5)
	_tube(FRAME,30,10,4,5.2)
	_tube(LIGHT,34,10,.25,4.2)
	_badge(10,10,5,3.4)
	_block(FRAME,8,12,4,2.5,4)
	_tube(STEEL,46,0,54,1.45)
	_tube(LIGHT,50,0,39,1.6)
	for s in [-1,1]:
		_block(FRAME,44,3*s-1,43,2,3.4,.55,2)
		_block(SHELL,28,3*s-2,35,4,6,.65,5*s)
	for x in [48,65,83]: _tube(PAINT,x,0,2,4.6)
	_block(BLACK,30,-6,17,2,5)
	_anchor("SupportGrip",39,-5,-90.)
	_brake(99,0,3.2)
	_block(FRAME,98,-4,11,2,4,.5,2)
	_block(FRAME,98,2,11,2,4,.5,-2)

func _launcher():
	_grip(0,-9)
	_grip(29,-9,true)
	_tube(FRAME,-43,0,94,8.7)
	_tube(STEEL,-53,0,15,12,8)
	_tube(BLACK,-55,0,4,12.5)
	_tube(LIGHT,-50,0,2,11.6)
	_tube(SHELL,-36,0,29,9.6)
	_tube(PAINT,-12,0,5,10)
	_block(BLACK,-33,-13,26,5,9,1)
	for x in [-4,2,8,14]: _tube(STEEL,x,0,3,9.4)
	_block(FRAME,-5,-8,27,7,17,1.4)
	_block(LIGHT,-2,-5.5,17,1,17.1)
	_tube(SHELL,19,0,20,10,11)
	_tube(FRAME,39,0,12,11.5,14)
	_tube(LIGHT,51,0,2,13.7)
	_tube(BLACK,53,0,4,14)
	_tube(STEEL,57,0,1,11.5)
	_tube(BLACK,58,0,1,10)
	_tube(PAINT,59,0,10,8,6)
	_tube(LIGHT,69,0,1,6)
	_tube(SHELL,70,0,12,6,.35)
	_block(FRAME,-32,-3,18,6,19.5,1.5,1)
	_vents(-29,-1.6,7,19.7,3.2)
	_pins([22,35],0,21,.75)
	_badge(28,0,21,4.7)
	_block(FRAME,1,7,6,9,6,.8,3)
	_tube(BLACK,-4,15,18,3)
	_tube(LIGHT,14,15,.5,2)
	_anchor("Muzzle",59,0)

func _shotgun():
	_stock(-27,23)
	_grip(0,-4)
	_block(FRAME,-7,-5,40,10,7,1.3)
	_block(SHELL,-6,-2,23,7,8,1.4,3)
	_pins([-4,4],-.7,8)
	_block(BLACK,25,2,14,2.5,6.7,.45,1)
	_block(LIGHT,26,2.6,8,1.1,6.9,.25,.4)
	_badge(1,1.3,8,2)
	for i in 3: _block(PAINT,6+i*3,-2,2,7,8.1,.3,3)
	for y in [-2.8,2.8]:
		_tube(BLACK,19,y,41,2.85)
		_tube(STEEL,46,y,10,3)
		_tube(PAINT,53,y,3,3.1)
		_brake(58,y,2.8, "UpperPort" if y>0 else "LowerPort")
	_anchor("Muzzle",65,0)
	_block(SHELL,22,1,23,5,6.4,.85,2)
	_block(PAINT,24,-8,19,7,7.8,1,2)
	for i in 6: _block(FRAME,25+i*3,-7.8,1.65,6,8,.4,1.4)
	_anchor("SupportGrip",34,-6,-90.)
	_block(BLACK,-3,5,22,1.2,3)
	_block(LIGHT,39,6,3,1,1)

func _heavy():
	_stock(-31,28)
	_grip(0,-7)
	_block(FRAME,-8,-8,61,14,10,2,3)
	_block(SHELL,-7,-2,38,9,11,1.6,5)
	_pins([-4,6,29],-.3,11,.65)
	_block(STEEL,32,-6,15,3,11,.4,2)
	_block(BLACK,35,-5,10,1.5,11.2,.3,.7)
	_badge(1,2,11,3)
	_vents(10,0,9,11.3,5)
	_block(PAINT,31,-2,6,9,11,.6,5)
	_block(BLACK,6,6,5,10,5,.6,5)
	_block(BLACK,32,6,5,10,5,.6,-5)
	_block(STEEL,10,14,23,3,5)
	_block(FRAME,14,13.5,15,4,5.5)
	_tube(FRAME,20,-13,17,12,-1,-8.5,true)
	_badge(20,-13,17,10)
	_badge(20,-13,18,5)
	for i in 10:
		var a := TAU*i/10.
		_tube(PAINT,20+cos(a)*8.2,-13+sin(a)*8.2,18,1.4,-1,-9,true)
	_grip(44,-8,true)
	_tube(STEEL,49,0,13,9)
	_tube(PAINT,56,0,4,9.4)
	for i in 6:
		var a := TAU*i/6.
		var y := cos(a)*5.2
		var z := sin(a)*5.2
		_tube(FRAME,61,y,31,2.25,-1,z)
		_tube(STEEL,89,y,4,2.45,-1,z)
		_tube(BLACK,93,y,.2,1.9,-1,z)
		_tube(LIGHT,93.2,y,.1,1.25,-1,z)
	for x in [65,81]:
		_tube(BLACK,x,0,6,8.5)
		_tube(PAINT,x+1,0,2,8.7)
		_tube(LIGHT,x+4,0,.6,8.6)
	_anchor("Muzzle",93,0)

func _sword():
	_tube(BLACK,-31,0,31,2)
	for i in 12: _tube(FRAME,-29+i*2.3,0,1.65,2.25)
	_tube(PAINT,-33,0,4,2.9,2.3)
	_tube(LIGHT,-34,0,1,2)
	_tube(STEEL,-4,0,6,3)
	_anchor("PrimaryGrip",-10,0,-90.)
	_anchor("SupportGrip",-23,0,-90.)
	_plate(FRAME,[0,-4,72,-4,94,4,0,4],2.6)
	_plate(LIGHT,[4,-1.8,74,-1.8,94,4,3,2],3.0)
	_plate(SHELL,[4,1,72,1,94,4,10,5],3.4)
	_plate(STEEL,[4,-4,72,-4,82,-.6,4,-1],3.3)
	_plate(WHITE,[4,-5,68,-5,94,4,71,-3.5,4,-3.5],1.2)
	_block(WHITE,23,-.29,48,.58,3.14,.15,2)
	_plate(PAINT,[2,-5,21,-5,14,0,2,1],4)
	_block(FRAME,-1,-13,5,25,4,.9,-6)
	_block(SHELL,1,-13,4,10,4.4,.7,-2.4)
	_block(PAINT,-5,5,4,8,4.5,.8,-2)
	_badge(1,0,5,4.7)
	_vents(18,1.7,5,3.55,2)
	_anchor("Tip",94,4)
