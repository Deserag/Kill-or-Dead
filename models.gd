extends RefCounted

const Kit = preload("res://arsenal.gd")
const DARK = Color("241e32")
const PLATE = Color("d2c5ad")
const FIRE = Color("ff7633")
const TINT = ["c38a69","1ab7a8","8145ad","b5de37","be40d1"]

static func populate(a,b,category,k,marker=true):
	if category==3:
		a.brick(b,Vector3.ZERO,Vector3(.32,.54,.32),Color("25ffe2")).rotation.z = .6
		return
	if category==2:
		a.brick(b,Vector3.ZERO,Vector3.ONE*0.5,Color("55e4d8") if k==2 else FIRE if k==0 else Color("b28aff")).rotation.z = 0.6
		if k==0 or k==2:
			a.brick(b,Vector3.DOWN*0.46,Vector3(0.35,0.7,0.35),DARK)
			a.brick(b,Vector3.FORWARD*0.36,Vector3(0.16,0.16,0.65),PLATE)
		return
	if category==0:
		var shell = Color(Kit.COLORS[k])
		if k>=6:
			b.scale = Vector3.ONE*2.15
		a.brick(b,Vector3.ZERO,Vector3(0.96,0.75,0.94),shell).rotation.z = 0.25
		a.brick(b,Vector3(0,0,0.48),Vector3(0.74,0.29,0.26),DARK)
		a.brick(b,Vector3(0,0,0.63),Vector3(0.38,0.16,0.1),a.GOLD)
		for side in [-1,1]:
			var wing = k in [1,3,6]
			var size = Vector3(1.0,0.13,0.6) if wing else Vector3(0.21,0.82,0.31)
			a.brick(b,Vector3(side*0.62,0.2 if wing else -0.24,0),size,shell if wing else DARK).rotation.z = side*0.53
			if k in [2,5,6,7]:
				a.brick(b,Vector3(side*0.42,0.46,0.25),Vector3(0.19,0.72,0.25),PLATE).rotation.z = -side*0.42
		return
	var skin = Color(TINT[k])
	var width = [0.7,0.76,1.13,0.85,0.65][k]
	a.brick(b,Vector3.UP*0.96,Vector3(width,0.73,0.51),DARK)
	a.brick(b,Vector3.UP*1.54,Vector3(width*0.81,0.5,0.52),skin if k!=4 else DARK)
	a.brick(b,Vector3(0,1.57,-0.27),Vector3(0.42,0.08,0.06),skin if k==4 else a.GOLD)
	for side in [-1,1]:
		a.brick(b,Vector3(side*0.2,0.33,0),Vector3(0.22,0.67,0.29),DARK).rotation.z = side*(-0.55 if k==3 else -0.1)
		a.brick(b,Vector3(side*width*0.56,1.17,0),Vector3(0.29,0.27,0.58),PLATE)
		a.brick(b,Vector3(side*width*0.6,0.85,0),Vector3(0.26,0.59,0.38),skin)
		if k==2:
			a.brick(b,Vector3(side*0.9,1.45,0),Vector3(0.43,0.92,0.48),skin).rotation.z = -side*0.5
		if k in [1,4]:
			a.brick(b,Vector3(side*0.34,1.79,0),Vector3(0.12,0.53,0.2),a.GOLD if k==1 else PLATE).rotation.z = -side*0.65
		if k==3:
			a.brick(b,Vector3(side*0.78,1.52,0),Vector3(0.32,0.29,0.58),DARK)
	if marker:
		a.brick(b,Vector3.UP*2.22,Vector3(0.22,0.22,0.22),Color("33ffef")).rotation.z = PI/4
	for side in [-1,1]:
		for face in [-1,1]:
			a.brick(b,Vector3(side*0.085,1.04,face*0.27),Vector3(0.07,0.26,0.04),FIRE).rotation.z = -side*0.65
		if k==0:
			a.brick(b,Vector3(side*0.21,0.12,-0.05),Vector3(0.28,0.23,0.42),PLATE)
	if k==0:
		a.brick(b,Vector3(0,1.78,0),Vector3(0.6,0.16,0.55),Color("342339"))
	if k==3:
		a.brick(b,Vector3(0,1.55,-0.29),Vector3(0.19,0.19,0.05),PLATE)
		a.brick(b,Vector3(0,1.55,-0.33),Vector3(0.09,0.09,0.04),DARK)
	if k==4:
		a.brick(b,Vector3(0,0.56,0),Vector3(0.83,0.64,0.54),DARK)
		a.brick(b,Vector3(0.57,1.0,0),Vector3(0.08,1.8,0.08),PLATE)
		a.brick(b,Vector3(0.57,1.96,0),Vector3.ONE*0.27,skin).rotation.z = 0.76
