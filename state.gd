extends RefCounted

# One server frame. Positions use centimetres on all arena sizes.
static func write_body(buf,key,unit):
	buf.put_u32(key)
	buf.put_u8(unit.kind)
	for axis in 3:
		buf.put_16(roundi(unit.pos[axis]*100))

static func encode(team,swarm,devices):
	var buf = StreamPeerBuffer.new()
	buf.put_u8(team.size())
	for id in team:
		var h = team[id]
		write_body(buf,id,h)
		buf.put_u8(h.gun)
		buf.put_u16(h.hp)
		buf.put_u16(h.maxhp)
		buf.put_u8(h.points)
		buf.put_u8(ceili(max(0,h.deploy)))
		buf.put_u16(h.hits%65536)
		for list in [h.skills,h.loot]:
			buf.put_u8(list.size())
			for item in list:
				buf.put_u8(item)
	buf.put_u16(swarm.size())
	for key in swarm:
		write_body(buf,key,swarm[key])
		buf.put_u16(ceili(swarm[key].hp))
	buf.put_u8(devices.size())
	for key in devices:
		write_body(buf,key,devices[key])
	return buf.data_array

static func decode(bytes):
	var buf = StreamPeerBuffer.new()
	buf.data_array = bytes
	var groups = [{},{},{}]
	for category in 3:
		for i in (buf.get_u16() if category==1 else buf.get_u8()):
			var key = buf.get_u32()
			var unit = {"kind":buf.get_u8()}
			unit.pos = Vector3(buf.get_16(),buf.get_16(),buf.get_16())/100
			groups[category][key] = unit
			if category==0:
				unit.gun = buf.get_u8()
				unit.hp = buf.get_u16()
				unit.maxhp = buf.get_u16()
				unit.points = buf.get_u8()
				unit.deploy = buf.get_u8()
				unit.hits = buf.get_u16()
				for field in ["skills","loot"]:
					unit[field] = []
					for j in buf.get_u8():
						unit[field].append(buf.get_u8())
			elif category==1:
				unit.hp = buf.get_u16()
	return groups
