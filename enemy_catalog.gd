extends RefCounted

# IDs 0–7 belong to the legacy arenas. Keep those stable for saves and tests.
const FIRST = 8
const DATA = [
	["Ползун",0,1,35,8,5.5,1.2,50,"stairs"],
	["Боевой дрон",0,1,45,7,5.0,1.8,25,"fly"],
	["Терминатор",0,2,100,15,4.0,1.8,15,"stairs"],
	["Охотник",1,3,75,12,7.0,1.3,50,"pad"],
	["Стрелок",0,3,65,10,3.5,2.0,10,"stairs"],
	["Штурмовик",2,4,250,25,2.5,2.5,60,"pad"],
	["Штурмовой дрон",2,5,120,12,4.5,3.0,40,"phase"],
	["Подрывник",1,6,50,40,6.0,1.5,30,"pad"],
	["Защитник",1,7,100,0,4.0,1.0,20,"fly"],
	["Артиллерия",3,8,900,45,2.0,5.0,100,"stairs"]
]
const LIMITS = [[80,0,0,0],[80,0,0,0],[108,12,0,0],[100,16,4,0],[140,28,12,0],[128,36,16,0],[170,55,25,0],[164,55,30,1],[225,80,43,2],[210,90,47,3]]
const COUNT = [.75,1.,1.5,2.,2.5,3.]
const HP = [.8,1.,1.25,1.5,1.75,2.]
const DAMAGE = [.75,1.,1.2,1.4,1.6,1.8]
const DURATIONS = [90,120,150,180,300,210,240,270,300,300]
const TECH_CAP = 700

static func entry(kind):
	return DATA[kind-FIRST]

static func party(players):
	return 1.+.5*(clampi(players,1,6)-1)

static func limits(wave,difficulty,players):
	var result = []
	var scale = COUNT[difficulty]*party(players)
	var row = LIMITS[clampi(wave,1,10)-1]
	scale = minf(scale,float(TECH_CAP)/float(row.reduce(func(a,b):return a+b,0)))
	for value in row:
		result.append(floori(value*scale))
	return result

static func pick(category,wave):
	var pool = []
	for i in DATA.size():
		var d = DATA[i]
		if d[1]==category and d[2]<=wave:
			for j in d[7]:
				pool.append(i+FIRST)
	return pool.pick_random() if pool else -1

static func health(kind,wave,difficulty):
	return ceili(entry(kind)[3]*HP[difficulty]*(1+.15*(wave-1)))

static func damage(kind,wave,difficulty):
	return entry(kind)[4]*DAMAGE[difficulty]*(1+.1*(wave-1))

static func interval(kind,wave):
	return entry(kind)[6]/(1+.03*(wave-1))
