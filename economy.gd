extends RefCounted

const Kit = preload("res://arsenal.gd")
const RANKS = ["Мусор","Самоделка","Добротное","Модифицированное","Военное","Легендарное","Мифическое","Контрабанда"]
const START = ["FI-011","FI-005","FI-010","ME-002","ME-004","MA-009","MA-010","FI-004","ME-003"]
const STATS = ["Сила","Ловкость","Интеллект","Выносливость","Удача"]
const WAVES = [1,1,1,2,3,4,5,5]
var db = {}
var weapons = []
var pools = {}

func _init():
	db = JSON.parse_string(FileAccess.get_file_as_string("res://catalog.json"))
	for id in db:
		var row = db[id]
		for field in ["first","last","cap","mag"]:
			if row.has(field):
				row[field] = int(row[field])
		row.weapon = row.has("interval") and not id.begins_with("ST")
		if row.weapon:
			weapons.append(id)
		for tier in range(row.first,row.last+1):
			if not pools.has(tier):
				pools[tier] = []
			if id!="EC-012":
				pools[tier].append(id+str(tier))

func key(id):
	return id+str(db[id].first)

func item(code):
	return db[code.left(6)]

func rank(code):
	return int(code.right(1))

func cost(code):
	var row = item(code)
	return int(row.cost[rank(code)-row.first])

func title(code):
	return "%s [%d]" % [item(code).title,rank(code)]

func desc(code):
	var row = item(code)
	var lines = [RANKS[rank(code)]+"   /   "+row.category,row.effect]
	if row.penalty!="—":
		lines.append(row.penalty)
	if row.has("interval"):
		lines.append("Мощность %d   Интервал %.2f с   Дальность %d м" % [row.power[rank(code)-row.first],row.interval,row.reach])
	if row.note and row.note[rank(code)-row.first]!="Без изменений":
		lines.append(row.note[rank(code)-row.first])
	return "\n".join(lines)

func init_hero(h):
	var first = key(START[h.gun])
	h.merge({"bag":[first],"paid":[0],"gear":[],"build":[],"fund":95,"dna":0,"spent":[0,0,0,0,0],"stats":[],"score":0.0,"love":0,"idle":0.0,"offers":[],"locks":[],"rolls":0,"ready":false,"message":"","award":0,"shield":0,"timers":{},"regen":0.0,"kills":0,"damage":0,"bonus_hp":0,"main":first,"movement":0,"clock":0.0,"hook":0.0,"steel":0,"aim":Vector3.FORWARD,"fire":false,"selected":0,"bars":[[],[]],"reward":false,"revived":false,"stamp":0,"flags":{},"extra":0})
	rebuild(h)

func count_id(h,id):
	return h.counts.get(id,0)

func rebuild(h):
	var counts = {}
	h.gear = []
	h.build = []
	for code in h.bag:
		var id = code.left(6)
		counts[id] = counts.get(id,0)+1
		if item(code).weapon:
			h.gear.append(code)
		elif id.begins_with("ST"):
			h.build.append(code)
	h.counts = counts
	var n = func(id): return counts.get(id,0)
	var s = h.spent.duplicate()
	for i in 5:
		s[i] += n.call("BO-%03d"%(i+1))*3
	s[0] += 8*n.call("TR-001")-5*n.call("TR-002")+10*n.call("TR-034")
	s[1] += 8*n.call("TR-038")-6*n.call("TR-034")
	s[2] += 10*n.call("TR-002")-4*n.call("TR-001")+15*n.call("TR-045")
	s[3] -= 3*n.call("TR-038")
	s[4] += 20*n.call("TR-019")-10*n.call("TR-009")
	h.stats = s
	var hp = Kit.HP[h.kind]+5*s[3]+15*n.call("BO-006")-20*n.call("TR-004")+40*n.call("TR-015")-30*n.call("TR-045")-15*n.call("TR-050")+h.bonus_hp
	var new_hp = max(1,roundi(hp*(1-0.35*n.call("TR-006"))*(1-0.5*n.call("CU-001"))*(0.7 if h.revived else 1.0)))
	if h.hp>0:
		h.hp = clamp(h.hp+max(0,new_hp-h.maxhp),1,new_hp)
	h.maxhp = new_hp
	h.slots = max(1,4+n.call("UN-001")+n.call("TR-016")-n.call("TR-020")+3*n.call("CU-002"))
	h.places = 2+n.call("UN-020")+2*n.call("TR-020")
	h.armor = h.steel+3*n.call("BO-007")+12*n.call("TR-003")-5*n.call("TR-022")+8*n.call("TR-032")-5*n.call("TR-033")
	h.speed = Kit.SPEED[h.kind]*(1+.05*n.call("BO-008")-.15*n.call("TR-003")+.25*n.call("TR-004")-.08*n.call("TR-023"))
	h.radius = 3*(1+.25*n.call("BO-011"))+2*n.call("EC-013")
	h.regen_rate = .1*s[3]+n.call("BO-010")-2*n.call("TR-005")+4*n.call("TR-017")-3*n.call("CU-003")
	h.maxshield = max(0,roundi((10*n.call("BO-015")+30*n.call("TR-022")-15*n.call("TR-030"))*(1-.2*n.call("TR-048"))))
	h.shield = min(h.shield,h.maxshield)
	h.threat = max(.2,1+.2*n.call("BO-036")+.3*n.call("TR-010")-.6*n.call("TR-041")+.7*n.call("TR-042")+n.call("CU-005"))
	h.dna_rate = 1+.08*n.call("BO-013")-.1*n.call("TR-017")-.1*n.call("TR-021")+.2*n.call("TR-025")+.15*n.call("EC-014")+n.call("CU-010")
	h.cash_rate = 1+.25*n.call("TR-010")+.2*n.call("TR-021")-.2*n.call("TR-025")
	if h.main in h.gear:
		h.gear.erase(h.main)
		h.gear.push_front(h.main)
	elif h.gear:
		h.main = h.gear[0]
	h.selected = 0
	h.triggers = []
	for code in h.gear:
		var row = item(code)
		var energy = code.begins_with("TE")
		var mag = roundi(row.mag*(1+.25*n.call("MO-011")+.6*n.call("TR-036")+(.25*n.call("MO-014")+.08*n.call("BO-038")+.5*n.call("TR-047") if energy else 0)))
		if code.begins_with("FI-007"):
			mag = roundi(mag/max(.2,1-.2*n.call("MO-013")))
		h.triggers.append({"code":code,"ammo":mag,"mag":mag,"wait":0.0,"loading":0.0,"seq":0})
	h.stamp += 1

func scale(h,code):
	var row = item(code)
	var total = 0.0
	for i in 3:
		total += row.weights[i]*h.stats[i]*.01
	return max(1,roundi(row.power[rank(code)-row.first]*(1+.02*total)))

func price(h,code):
	var cut = min(.5,.05*count_id(h,"EC-003")+.2*count_id(h,"TR-009"))
	if count_id(h,"CU-014") and not h.flags.has("first"):
		cut = .5
	return ceili(cost(code)*(1-cut))

func room(h,code,amount=1):
	var row = item(code)
	if h.bag.count(code)+amount>row.cap:
		return false
	if row.weapon and h.gear.size()+amount>h.slots+count_id(h,"UN-005"):
		return false
	return code!="TR-0203" or h.gear.size()<h.slots

func roll(h,wave,free=false):
	var fee = 5+5*h.rolls
	if not free:
		if count_id(h,"EC-002"):
			erase(h,h.bag.find(key("EC-002")))
			rebuild(h)
		elif h.fund>=fee:
			h.fund -= fee
		else:
			return "Не хватает осколков"
		h.rolls += 1
	var old = h.offers
	h.offers = []
	var maxrank = min(7,wave+1+(1 if wave>=5 else 0))
	var amount = (3 if count_id(h,"CU-014") else 6)+count_id(h,"EC-004")
	for i in amount:
		if i in h.locks and i<old.size() and old[i]!="":
			h.offers.append(old[i])
			continue
		var code = ""
		for attempt in 100:
			var tier = min(maxrank,randi_range(0,maxrank)+(1 if randf()<.02*h.stats[4] else 0))
			var candidate = pools[tier].pick_random()
			if i==0:
				candidate = h.gear.pick_random()
			elif i==1 and count_id(h,"CU-004"):
				candidate = pools[5].pick_random()
			elif i==1:
				candidate = key("ST-%03d"%randi_range(1,25))
			elif i==2:
				candidate = key(weapons.pick_random())
			elif i==3:
				candidate = key("BO-%03d"%randi_range(1,40))
			elif wave==5 and randf()<.03*count_id(h,"EC-008"):
				candidate = pools[7].pick_random()
			if (WAVES[rank(candidate)]<=wave or (i==1 and count_id(h,"CU-004"))) and room(h,candidate):
				code = candidate
				break
			if attempt>5:
				var backup = pools[randi_range(0,2)].pick_random()
				if room(h,backup):
					code = backup
					break
		h.offers.append(code)
	h.stamp += 1
	return ""

func erase(h,index):
	h.bag.remove_at(index)
	h.paid.remove_at(index)

func purchase(h,i):
	if i<0 or i>=h.offers.size() or not h.offers[i]:
		return "Нет товара"
	var code = h.offers[i]
	if not room(h,code):
		return "Нет места или достигнут лимит"
	var pay = price(h,code)
	if count_id(h,"CU-006"):
		var blood = ceili(pay*.25)
		if blood>=h.hp:
			return "Недостаточно здоровья"
		h.hp -= blood
		pay = 0
	if h.fund-pay< -40*count_id(h,"EC-009"):
		return "Недостаточно осколков"
	h.fund -= pay
	if randf()<.1*count_id(h,"EC-007"):
		h.fund += pay
		pay = 0
	if count_id(h,"EC-001") and room(h,code,2):
		erase(h,h.bag.find(key("EC-001")))
		h.bag.append(code)
		h.paid.append(0)
	h.bag.append(code)
	h.paid.append(pay)
	h.flags.first = true
	h.offers[i] = ""
	h.locks.erase(i)
	rebuild(h)
	return "Куплено • "+title(code)

func upgrade(h,i):
	if i<0 or i>=h.bag.size():
		return "Нет предмета"
	var code = h.bag[i]
	if rank(code)>=item(code).last or h.bag.count(code)<2:
		return "Нужны две одинаковые копии ниже предела"
	var result = code.left(6)+str(rank(code)+1)
	if h.bag.count(result)>=item(result).cap:
		return "Следующий ранг заполнен"
	var other = h.bag.find(code)
	if other==i:
		other = h.bag.rfind(code)
	h.bag[i] = result
	h.paid[i] += h.paid[other]
	erase(h,other)
	if code==h.main:
		h.main = result
	rebuild(h)
	return "Улучшено • "+title(result)

func resale(h,i):
	var amount = floori(h.paid[i]*min(.5,.25+.05*count_id(h,"EC-006")))
	var code = h.bag[i]
	if count_id(h,"EC-011") and rank(code)>item(code).first and not h.flags.has("warranty"):
		amount = min(floori(h.paid[i]*.5),amount+floori(cost(code)*.1))
	return amount

func sell(h,i):
	if i<0 or i>=h.bag.size():
		return "Нет предмета"
	var code = h.bag[i]
	if code.begins_with("CU") or (item(code).weapon and h.gear.size()==1):
		return "Нельзя продать проклятие или последнее оружие"
	if code.left(6) in ["TR-016","UN-001","UN-005"] and h.gear.size()>=h.slots+count_id(h,"UN-005"):
		return "Сначала освободите слот"
	var value = resale(h,i)
	if code.begins_with("EC-009") and h.fund+value<0:
		return "Сначала погасите долг"
	if count_id(h,"EC-011") and rank(code)>item(code).first:
		h.flags.warranty = true
	h.fund += value
	erase(h,i)
	rebuild(h)
	return "Продано за %d"%value

func train(h,i):
	if i<0 or i>=5:
		return
	var fee = tuition(h.spent[i])
	if h.dna>=fee:
		h.dna -= fee
		h.spent[i] += 1
		rebuild(h)

func tuition(points):
	return 10 if points<5 else 15 if points<10 else 20 if points<15 else 30 if points<20 else 45 if points<30 else 60 if points<40 else 80 if points<50 else 100

func distribute(team,left):
	var pool = floori(left*7.0/10)
	var sum = 0.0
	for h in team.values():
		sum += h.score
	var order = []
	var spare = pool
	for id in team:
		var h = team[id]
		var part = pool*(h.score/sum if sum>0 else 1.0/team.size())
		h.award = floori(part)
		spare -= h.award
		order.append([id,part-h.award])
	order.sort_custom(func(a,b):return a[1]>b[1] if a[1]!=b[1] else a[0]<b[0])
	for i in spare:
		team[order[i][0]].award += 1
	for h in team.values():
		h.fund += h.award
