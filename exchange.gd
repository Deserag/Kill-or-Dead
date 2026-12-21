extends PanelContainer
var game
var eco
var summary
var notice
var content
var page = 0
var signature = ""
var buttons = []
var help

func setup(scene):
	game = scene
	eco = scene.eco
	custom_minimum_size = Vector2(1020,576)
	var skin = StyleBoxFlat.new()
	skin.bg_color = Color("151322")
	skin.border_color = Color("493c54")
	skin.set_corner_radius_all(10)
	skin.set_border_width_all(2)
	skin.set_content_margin_all(15)
	add_theme_stylebox_override("panel",skin)
	var box = VBoxContainer.new()
	add_child(box)
	summary = game.label(box,"",18,Color("ffb864"))
	var tabs = HBoxContainer.new()
	box.add_child(tabs)
	for i in 4:
		var b = game.button(tabs,["Лавка","Рюкзак","Генокод","Постройки"][i],change.bind(i))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.add_theme_color_override("font_disabled_color",Color("ffc65c"))
		buttons.append(b)
	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(974,310)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	content = VBoxContainer.new()
	content.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(content)
	help = game.label(box,"",15,Color("99e4db"))
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.custom_minimum_size = Vector2(955,65)
	notice = game.label(box,"",15)
	var foot = HBoxContainer.new()
	box.add_child(foot)
	for pair in [["Готов  [Enter]","ready"],["Вернуться  [B]","close"]]:
		var b = game.button(foot,pair[0],issue.bind(pair[1],0))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		if pair[1]=="ready":
			game.primary(b)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	hide()

func issue(action,index):
	if action=="close":
		game.open_shop(false)
	else:
		game.request(action,index)

func change(i):
	page = i
	signature = ""
	help.text = ""

func row():
	var line = HBoxContainer.new()
	content.add_child(line)
	return line

func action(line,caption,cmd,index,details=""):
	var btn = game.button(line,caption,issue.bind(cmd,index))
	btn.add_theme_font_size_override("font_size",15)
	btn.focus_mode = Control.FOCUS_NONE
	if details:
		btn.mouse_entered.connect(func():help.text=details)
	return btn

func update(h):
	if not visible or not h or not h.has("bag"):
		return
	summary.text = "%s   /   Волна %d     Осколки %d     Генокод %d     Оружие %d/%d     HP %d/%d" % [game.phase_name(),game.wave,h.fund,h.dna,h.gear.size(),h.slots,h.hp,h.maxhp]
	notice.text = h.message.left(92)
	var sig = str([page,h.stamp,h.ready,game.phase,h.offers,h.locks,h.dna,h.skills,h.points])
	if signature==sig:
		return
	signature = sig
	for b in buttons:
		b.disabled = b==buttons[page]
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	var can = game.phase=="shop" and not h.ready
	var note = "Для покупок дождитесь лавки между волнами."
	if h.ready:
		note = "Вы готовы. Повторное нажатие отменяет готовность до старта."
	match page:
		0:
			help.text = "Наведите на товар для описания. Фиксация сохраняет его при обновлении." if can else note
			for i in h.offers.size():
				var code = h.offers[i]
				if not code:
					continue
				var line = row()
				var buy = action(line,"%s     /     %s"%[eco.title(code),eco.item(code).category],"buy",i,eco.desc(code))
				buy.alignment = HORIZONTAL_ALIGNMENT_LEFT
				buy.size_flags_horizontal = SIZE_EXPAND_FILL
				buy.disabled = not can
				var price = eco.price(h,code)
				var price_text = "%d оск."%price if not h.counts.has("CU-006") else "%d HP"%ceili(price*.25)
				action(line,price_text,"buy",i,eco.desc(code)).disabled = not can
				action(line,"Отпустить" if i in h.locks else "Закрепить","lock",i).disabled = not can
			var line = row()
			action(line,"Обновить за %d"%[0 if h.counts.has("EC-002") else 5+5*h.rolls],"roll",0).disabled = not can
			if h.counts.has("EC-017"):
				action(line,"20 генокода за 8 осколков","convert",0).disabled = not can
			if h.counts.has("EC-020"):
				action(line,"Заменить первый свободный товар","swap",0).disabled = not can
		1:
			help.text = "ЛКМ стреляет из всех активных слотов по прицелу. Две копии одного ранга можно объединить." if can else note
			for i in h.bag.size():
				var code = h.bag[i]
				var line = row()
				var details = eco.desc(code)
				var name_btn = action(line,("★  " if code==h.main else "")+eco.title(code),"inspect",i,details)
				name_btn.size_flags_horizontal = SIZE_EXPAND_FILL
				if eco.item(code).weapon:
					action(line,"В руки","equip",i).disabled = not can
					if h.counts.has("UN-016"):
						action(line,"В броню","scrap",i).disabled = not can
				if h.bag.count(code)>1 and eco.rank(code)<eco.item(code).last:
					var new_code = code.left(6)+str(eco.rank(code)+1)
					action(line,"Улучшить до %d"%eco.rank(new_code),"merge",i,eco.desc(new_code)).disabled = not can
				action(line,"Продать за %d"%eco.resale(h,i),"sell",i).disabled = not can
		2:
			help.text = "Каждая покупка добавляет 1 очко. Стоимость зависит только от вложенного генокода. Направления открываются за очки волн."
			for i in 5:
				var line = row()
				var stat = action(line,"%s   %d    (+1 за %d)"%[eco.STATS[i],h.stats[i],eco.tuition(h.spent[i])],"train",i)
				stat.custom_minimum_size.x = 340
				stat.disabled = not can or h.dna<eco.tuition(h.spent[i])
				action(line,("✓  " if i in h.skills else "")+game.SKILLS[i],"path",i).disabled = not can or i in h.skills or not h.points
			game.label(content,"Очки путей   %d      %s"%[h.points,game.Kit.title(h.skills)])
		3:
			help.text = "Выберите механизм, закройте окно и нажмите F на месте постройки в подготовке. Повторное размещение переносит её."
			game.label(content,"Установки %d / %d    •    F поставить    •    Q турель механика"%[h.build.size(),h.places])
			for i in min(h.build.size(),h.places):
				var code = h.build[i]
				action(row(),("✓ " if i==h.selected else "")+eco.title(code),"select",i,eco.desc(code))
