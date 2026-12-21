extends RefCounted

const HEROES = [
	"Человек   /   100 HP • без штрафов",
	"Риф   /   85 HP • скорость +25%",
	"Базальт   /   165 HP • скорость −20%",
	"Пилот   /   90 HP • урон турели +50%",
	"Ревенант   /   80 HP • за убийство +4 HP"
]
const HP = [100,85,165,90,80]
const SPEED = [7.0,8.75,5.6,7.0,7.0]
const PATHS = [
	"Механик   /   Q • установить турель",
	"Стрелок   /   огнестрельное оружие +30%",
	"Маг   /   чары +12 урона при попадании",
	"Воин   /   ближний бой +40% и блок 20%",
	"Призыватель   /   дух за каждое убийство"
]
const WEAPONS = ["Карабин","Двустволка","Рельсотрон","Клинок","Молот","Посох разряда","Кровавая печать","Автомат"]
const POWER = [22,74,138,63,102,47,51,13]
const DELAY = [0.16,0.65,1.05,0.36,0.73,0.47,0.54,0.09]
const REACH = [60,13,85,4,4.7,32,24,40]
const SPREAD = [0.014,0.19,0.008,0.83,1.0,0.055,0.075,0.028]
const LIMIT = [1,3,4,5,8,1,1,1]
const ENEMIES = ["Ищейка","Рой","Панцирник","Пиявка","Расщепитель","Страж","Матка улья","Палач"]
const HEALTH = [52,24,155,60,90,110,650,1200]
const PACE = [3.2,5.0,1.8,3.8,2.4,2.8,2.2,2.7]
const HIT = [9,5,17,7,10,12,16,24]
const WAVES = [[0,0,1],[1,1,3,4],[0,2,3],[2,4,5,1],[1,2,3,4,5]]
const COLORS = ["f14e43","ffb027","985ab5","dc2373","64d47c","8abbee","ef3979","ff5026"]

static func title(skills):
	var names = PackedStringArray()
	if 2 in skills and 3 in skills:
		names.append("Магический меченосец")
	if 2 in skills and 4 in skills:
		names.append("Кровавый чернокнижник")
	if 0 in skills and 4 in skills:
		names.append("Некромант-инженер")
	return " • ".join(names)

static func damage(h):
	var value = POWER[h.gun]
	if h.gun in [3,4]:
		if 3 in h.skills:
			value *= 1.4
	elif h.gun not in [5,6] and 1 in h.skills:
		value *= 1.3
	if 2 in h.skills:
		value += 12
		if 4 in h.skills and h.hp>4:
			value += 18
	return value*(1+0.12*h.loot.count(1))
