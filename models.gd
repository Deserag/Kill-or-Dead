extends RefCounted

const Kit = preload("res://arsenal.gd")
const Forge = preload("res://forge.gd")
const DARK = Color("201c31")
const IRON = Color("544e68")
const PLATE = Color("e6d6b7")
const FIRE = Color("ff7532")
const TINT = ["c38a69","1ab7a8","8145ad","b5de37","be40d1"]

static func populate(a,b,category,k,marker=true):
	var key = Vector3i(category,k,int(marker))
	if not a.meshes.has(key):
		var core = Forge.new()
		var joints = []
		match category:
			0:
				if k>=8:
					robot(core,joints,k)
				else:
					beast(core,joints,k)
			1: hero(core,joints,k,marker)
			2: device(core,k)
			3:
				core.rod(Vector3(0,-.27,0),Vector3.ZERO,.008,.15,Color("108ea1"),4)
				core.rod(Vector3.ZERO,Vector3(0,.27,0),.15,0,Color("67fff0"),4)
		joints.push_front([core.bake(category==3),Vector3.ZERO])
		a.meshes[key] = joints
	if category==0 and k in [6,7,17]:
		b.scale = Vector3.ONE*2.15
	for group in a.meshes[key]:
		var part = MeshInstance3D.new()
		part.mesh = group[0]
		part.position = group[1]
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(part)

static func animate(body,category,k,time,moving):
	var flying = category==0 and k in [1,3,6,9,14,16]
	var cycle = time*(17 if flying else (6 if k in [2,7] else 11))
	if category==0:
		var core = body.get_child(0)
		var pulse = sin(cycle)
		core.position.y = .13*sin(time*4) if flying else absf(pulse)*(.087 if moving else .016)
		core.rotation.z = pulse*(.09 if moving else .027)
		core.rotation.x = .085*cos(cycle*2) if moving else .04*sin(time*3)
		for j in range(1,body.get_child_count()):
			var limb = body.get_child(j)
			var side = 1 if j==1 else -1
			limb.rotation.z = side*pulse*(.72 if k==1 else .45) if flying else side*.09*cos(cycle)
			limb.rotation.x = side*pulse*(.55 if moving else .12)
			limb.position.y = .092+core.position.y+.085*maxf(0,side*cos(cycle)) if moving else .092+core.position.y
		return
	body.get_child(0).position.y = sin(time*3)*(.065 if flying else .018)
	for i in range(1,body.get_child_count()):
		var part = body.get_child(i)
		var swing = sin(cycle)*(1 if i==1 else -1)
		if flying:
			part.rotation.z = swing*(.6 if k==1 else .27)
		else:
			part.rotation.x = swing*(.42 if moving else .035)

static func hero(g,joints,k,marker):
	var skin = Color(TINT[k])
	var w = [.33,.32,.49,.39,.31][k]
	var helm = Vector3(0,1.61,-.04)
	g.rod(Vector3(0,.67,0),Vector3(0,1.36,0),w*.66,w,DARK,8,.75)
	g.shell(Vector3(0,1.21,0),w,.2,.26,IRON)
	g.shell(Vector3(0,.78,0),w*.8,.09,.23,PLATE)
	g.shell(Vector3(0,.78,-.22),.09,.075,.04,DARK)
	if marker:
		g.rod(Vector3(0,2.4,0),Vector3(0,2.23,0),.12,0,Color("36ffed"),4)
	if k==3:
		g.shell(helm,.29,.27,.25,Color("154252"))
		g.shell(helm+Vector3(0,0,-.095),.22,.21,.21,skin)
		g.shell(Vector3(0,1.64,-.33),.13,.13,.06,PLATE)
		g.shell(Vector3(0,1.64,-.39),.057,.07,.02,DARK)
		g.rod(Vector3(0,.76,0),Vector3(0,.09,.45),.12,.08,IRON)
		g.rod(Vector3(0,1.84,0),Vector3(.12,2.07,0),.022,.013,PLATE)
		g.shell(Vector3(.12,2.07,0),.045,.045,.045,FIRE)
	else:
		g.shell(helm,.26 if k==2 else .215,.255,.218,DARK if k==4 else skin)
		if k==0:
			g.shell(Vector3(0,1.8,0),.234,.115,.25,Color("372633"))
			g.rod(Vector3(0,1.61,-.24),Vector3(0,1.54,-.307),.033,.04,skin)
			g.shell(Vector3(0,1.43,-.058),.178,.083,.194,Color("563438"))
		if k in [1,2]:
			g.shell(Vector3(0,1.51,-.22),.23,.113,.154,skin.darkened(.24))
			g.shell(Vector3(0,1.487,-.367),.135,.018,.012,DARK)
		if k==4:
			g.rod(Vector3(0,1.67,0),Vector3(0,1.96,.14),.28,.05,IRON,8)
			g.rod(Vector3(.54,.06,-.21),Vector3(.54,1.72,-.21),.029,.042,PLATE)
			g.rod(Vector3(.54,1.68,-.21),Vector3(.54,2.07,-.21),.134,0,skin,5)
	for s in [-1,1]:
		for face in [-1,1]:
			g.rod(Vector3(0,1.07,face*.265),Vector3(s*.17,1.26,face*.265),.038,.052,FIRE,4)
		if k!=3:
			g.shell(Vector3(s*.095,1.635,-.25),.066,.036,.027,DARK)
			g.rod(Vector3(s*.05,1.625,-.276),Vector3(s*.14,1.655,-.273),.014,.023,Color("ce79ff") if k==4 else eye_color(k),5)
		if k==1:
			for j in 3:
				g.rod(Vector3(s*.18,1.64,0),Vector3(s*(.48-j*.06),1.53+j*.21,.13),.089,0,Color("ffb735"))
		if k==4:
			g.rod(Vector3(s*.18,1.64,0),Vector3(s*.37,1.87,0),.095,.06,PLATE)
			g.rod(Vector3(s*.37,1.87,0),Vector3(s*.29,2.16,-.05),.06,0,PLATE)
			g.rod(Vector3(s*.34,.09,.25),Vector3(s*.12,1.32,.19),.25,.17,Color("52275c"),5,.48)
		var leg = Forge.new()
		var foot = Vector3(s*(.4 if k==3 else .07),-.56,-.04)
		var knee = Vector3(foot.x*.62,-.25,-.08)
		leg.rod(Vector3.ZERO,knee,.127,.106,IRON)
		leg.rod(knee,foot,.133,.085,PLATE if k!=4 else DARK)
		leg.shell(foot,.145,.105,.209,DARK)
		joints.append([leg.bake(),Vector3(s*w*.44,.68,0)])
		for j in (2 if k==2 else 1):
			var shoulder = Vector3(s*(w+.07+j*.23),1.29+j*.18,0)
			var elbow = shoulder+Vector3(s*.11,-.32+j*.54,-.06)
			var fist = elbow+Vector3(-s*.048,-.2+j*.37,-.18)
			g.shell(shoulder,.19,.151,.22,PLATE)
			g.rod(shoulder,elbow,.128,.096,IRON if k==3 else skin)
			g.rod(elbow,fist,.144,.103,DARK,6,1.0,false)
			g.shell(fist,.16 if k==2 else .113,.119,.13,skin if k==2 else IRON)
			g.rod(elbow.lerp(fist,-.015),elbow.lerp(fist,.22),.152,.148,FIRE)
		if k==3:
			g.rod(Vector3(s*.53,1.3,0),Vector3(s*.53,1.3,-.48),.145,.116,IRON)
		if k==0 and s==1:
			g.rod(Vector3(.48,.84,-.18),Vector3(.48,.57,-.72),.102,.062,IRON)
			g.rod(Vector3(.48,.57,-.72),Vector3(.48,.48,-.9),.056,.043,DARK)

static func eye_color(k):
	return Color("97ffff") if k==1 else FIRE if k==2 else PLATE

static func beast(g,joints,k):
	var c = Color(Kit.COLORS[k])
	var winged = k in [1,3,6,9,14,16]
	var heavy = k in [2,6,7]
	g.shell(Vector3.ZERO,.53 if heavy else .375,.405 if heavy else .29,.49,c.darkened(.34))
	g.shell(Vector3(0,0,.32),.34,.235,.23,DARK)
	g.shell(Vector3(0,.04,.55),.116,.103,.057,Color("fff496"))
	if k==3:
		g.rod(Vector3(0,0,.47),Vector3(0,-.3,.96),.092,0,c)
	if k==4:
		for i in 3:
			g.shell(Vector3(0,.28,-.35+i*.21),.19,.224,.15,c)
	if k==5:
		g.rod(Vector3(0,.23,0),Vector3(0,.26,.7),.153,.103,IRON)
		g.shell(Vector3(0,.26,.69),.078,.08,.063,c)
	for s in [-1,1]:
		g.rod(Vector3(s*.06,.12,.537),Vector3(s*.31,.22,.46),.04,.086,c)
		g.rod(Vector3(s*.235,-.07,.42),Vector3(s*.124,-.295,.63),.081,0,PLATE)
		if heavy:
			for j in (3 if k==6 else 1):
				g.rod(Vector3(s*.27,.21,.24-j*.2),Vector3(s*(.49+j*.08),.67+j*.09,-j*.21),.126,0,PLATE)
		if k==2:
			g.shell(Vector3(s*.457,0,.13),.18,.412,.426,c)
		var limb = Forge.new()
		if winged:
			for j in (3 if k==6 else 2):
				limb.rod(Vector3(0,0,-j*.12),Vector3(s*(.85-j*.17),.41-j*.21,-.37-j*.13),.138,0,c,4,.32)
		elif k==7:
			limb.rod(Vector3.ZERO,Vector3(s*.36,-.22,.15),.17,.142,IRON)
			limb.rod(Vector3(s*.36,-.22,.15),Vector3(s*.28,-.6,.81),.16,0,c,4)
		else:
			for j in 2:
				var p = Vector3(0,-.12,.22-j*.51)
				var joint = p+Vector3(s*.29,.062,.1-j*.2)
				limb.rod(p,joint,.09,.071,c)
				limb.rod(joint,joint+Vector3(s*.105,-.438,.19),.071,0,PLATE)
		joints.append([limb.bake(),Vector3(s*.27,.092,0)])

static func device(g,k):
	var c = [FIRE,Color("b38aff"),Color("55e4d8")][k]
	g.shell(Vector3.ZERO,.25,.19,.23,IRON if k!=1 else c)
	if k!=1:
		g.rod(Vector3(0,-.76,0),Vector3.ZERO,.225,.107,DARK)
		g.rod(Vector3(0,-.7,0),Vector3(0,-.62,0),.25,.25,c)
	for s in [-1,1]:
		if k==0:
			g.rod(Vector3(s*.135,0,0),Vector3(s*.135,0,-.61),.086,.058,PLATE)
		else:
			g.rod(Vector3(s*.17,0,0),Vector3(s*.32,.4,0),.091,0,c)
	g.shell(Vector3(0,.032,-.22),.1,.052,.04,c)


# Original low-poly mechanical silhouettes. Reuses the mesh cache.
static func robot(g,joints,k):
	var c = Color(["a8b8ba","57dcf2","826e63","fab64e","93a6c5","e36b39","b066ff","fb4055","55efb1","cfa34b"][k-8])
	var flying = k in [9,14,16]
	var heavy = k in [13,17]
	var w = .65 if heavy else .38
	g.shell(Vector3.ZERO,w,.36 if not flying else .21,.48,c.darkened(.38))
	g.shell(Vector3(0,.15,-.32),w*.65,.18,.18,IRON)
	g.rod(Vector3(-w*.5,.12,-.49),Vector3(w*.5,.12,-.49),.035,.035,c,4)
	if k in [12,14,17]:
		for side in [-1,1]:
			g.rod(Vector3(side*w,.16,-.1),Vector3(side*w,.16,-.85),.13,.09,IRON,6)
	if k==15:
		g.shell(Vector3(0,.26,0),.26,.22,.26,c)
	if k==16:
		g.rod(Vector3(0,.25,0),Vector3(0,.55,0),.1,.04,c,6)
	for side in [-1,1]:
		var limb = Forge.new()
		if flying:
			limb.rod(Vector3.ZERO,Vector3(side*.55,0,0),.11,.16,IRON,6)
			limb.shell(Vector3(side*.55,0,0),.25,.1,.25,c)
		else:
			limb.rod(Vector3.ZERO,Vector3(side*.27,-.32,0),.12,.09,IRON,5)
			limb.rod(Vector3(side*.27,-.32,0),Vector3(side*.35,-.73,.12),.10,.055,c,5)
		joints.append([limb.bake(),Vector3(side*w*.7,0,0)])
