extends RefCounted

const PATH = "user://solo-03.dat"
const VERSION = 3

static func save_run(data,path=PATH):
	var bytes = var_to_bytes(data)
	var f = FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not f:
		return false
	f.store_32(VERSION)
	f.store_32(hash(bytes))
	f.store_buffer(bytes)
	f.flush()
	var ok = f.get_error()==OK
	f.close()
	if not ok:
		return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))==OK

static func read_run(path=PATH):
	if not FileAccess.file_exists(path):
		return {}
	var f = FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<9 or f.get_length()>1048576 or f.get_32()!=VERSION:
		return {}
	var expected = f.get_32()
	var bytes = f.get_buffer(f.get_length()-8)
	if hash(bytes)!=expected:
		return {}
	var data = bytes_to_var(bytes)
	if not data is Dictionary or not data.has_all(["map","wave","hero","devices","counter"]):
		return {}
	if data.map not in range(3) or data.wave not in range(1,11 if data.map==1 else 6) or not data.hero is Dictionary:
		return {}
	if not data.hero.has_all(["kind","gun","pos","bag","triggers","main","hp","flags","timers"]):
		return {}
	if data.hero.kind not in range(5) or data.hero.gun not in range(9) or not data.hero.pos is Vector3:
		return {}
	return data
