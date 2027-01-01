extends Node2D

const CLASS_IDS := ["knight", "archer", "mage", "priest", "warrior", "rogue", "summoner"]
const CLASS_LABELS := ["Hiệp sĩ", "Cung thủ", "Pháp sư", "Tu sĩ", "Chiến binh", "Đạo tặc", "Triệu hồi sư"]
const MAP_IDS := ["dawn_village", "dark_forest", "ancient_ruins", "moonlight_city"]
const MAP_LABELS := ["Làng Bình Minh", "Rừng U Ám", "Tàn Tích Cổ", "Thành Ánh Trăng"]
const LEGACY_CLASS_MIGRATION := {"Hiệp sĩ": "knight", "Cung thủ": "archer", "Pháp sư": "mage", "Tu sĩ": "priest", "Chiến binh": "warrior", "Đạo tặc": "rogue", "Triệu hồi sư": "summoner"}
const RARITIES := ["Common", "Rare", "Epic", "Legend"]
const ELEMENTS := ["Darkness", "Holy", "Divine", "Water", "Wind", "Thunder", "Earth", "Nature", "Fate"]

var state := "title"
var hero_class := "knight"
var hero_name := "Eris"
var hero_pos := Vector2(480, 280)
var hero_health := 220
var hero_max_health := 220
var hero_mana := 100
var hero_level := 1
var hero_experience := 0
var hero_gold := 0
var hero_attack := 24
var hero_agility := 18
var hero_luck := 100
var skill_points := 0
var skill_levels := {"Strike": 0, "Dash": 0, "Burst": 0}

var damage: int = hero_attack + int(skill_levels["Strike"]) * 12 + rng.randi_range(0, 8)
var rarity: String = RARITIES[rng.randi_range(0, 2)]
var item_id: String = ["mana_crystal", "rusted_sword", "emerald_gem"][rng.randi_range(0, 2)]

var map_index := 0
var enemies: Array[Dictionary] = []
var loot: Array[Dictionary] = []
var inventory: Array[Dictionary] = []
var party := ["Eris", "Mira", "Kael"]
var filter_common := true
var filter_rare := true
var filter_epic := true
var cheat_open := false
var menu_open := false
var message := "Chào mừng đến với Chronicles of Fate."
var attack_cd := 0.0
var potion_cd := 0.0
var elapsed := 0.0
var touch_move := Vector2.ZERO
var joystick_touch := -1
var last_save := 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	_spawn_enemies()
	set_process(true)

func _process(delta: float) -> void:
	elapsed += delta
	attack_cd = maxf(0.0, attack_cd - delta)
	potion_cd = maxf(0.0, potion_cd - delta)
	if state == "world" and not menu_open and not cheat_open:
		_update_world(delta)
	if elapsed - last_save > 25.0 and state == "world":
		_save_game()
		last_save = elapsed
	queue_redraw()

func _update_world(delta: float) -> void:
	var move := Vector2.ZERO
	if Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A): move.x -= 1
	if Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D): move.x += 1
	if Input.is_action_pressed("ui_up") or Input.is_key_pressed(KEY_W): move.y -= 1
	if Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S): move.y += 1
	move += touch_move
	if move.length() > 1: move = move.normalized()
	hero_pos += move * (190.0 + hero_agility * 1.3) * delta
	hero_pos.x = clampf(hero_pos.x, 48, 912)
	hero_pos.y = clampf(hero_pos.y, 112, 500)
	for e in enemies:
		var diff: Vector2 = hero_pos - e.pos
		if diff.length() < 185 and diff.length() > 20:
			e.pos += diff.normalized() * 45.0 * delta
		if diff.length() < 25:
			hero_health = maxi(0, hero_health - int(7 * delta))
			if hero_health == 0:
				hero_health = hero_max_health
				hero_pos = Vector2(480, 280)
				message = "Eris được hồi sinh tại checkpoint."
	if Input.is_key_pressed(KEY_SPACE): _attack()
	if Input.is_key_pressed(KEY_1): _use_potion()
	if Input.is_key_pressed(KEY_F): _interact_checkpoint()

func _spawn_enemies() -> void:
	enemies.clear()
	for i in range(9):
		enemies.append({"pos": Vector2(rng.randf_range(100, 860), rng.randf_range(140, 470)),
			"hp": 65 + map_index * 30, "max_hp": 65 + map_index * 30, "enemy_id": ["slime", "wolf", "wraith"][i % 3]})

func _attack() -> void:
	if attack_cd > 0: return
	attack_cd = 0.42
	var target := -1
	var best := 88.0
	for i in range(enemies.size()):
		var d: float = hero_pos.distance_to(enemies[i].pos)
		if d < best:
			best = d
			target = i
	if target >= 0:
		var damage: int = hero_attack + int(skill_levels["Strike"]) * 12 + rng.randi_range(0, 8)
		enemies[target].hp -= damage
		message = "Eris gây %d sát thương!" % damage
		if enemies[target].hp <= 0:
			var dead: Dictionary = enemies[target]
			enemies.remove_at(target)
			var gold := rng.randi_range(6, 18)
			hero_gold += gold
			hero_experience += 22 + map_index * 8
			var drop_roll := rng.randi_range(1, 100)
			if drop_roll <= hero_luck / 2:
				var rarity: String = str(RARITIES[rng.randi_range(0, 2)])
				var item_id: String = str(["mana_crystal", "rusted_sword", "emerald_gem"][rng.randi_range(0, 2)])
				loot.append({"item_id": item_id, "rarity_id": rarity.to_lower()})
			message = "Đã hạ %s • +%d vàng • +EXP" % [dead.enemy_id, gold]
			_check_level()
			if enemies.size() < 5:
				_spawn_enemies()

func _check_level() -> void:
	var needed := hero_level * 100
	if hero_experience >= needed:
		hero_experience -= needed
		hero_level += 1
		skill_points += 1
		hero_max_health += 18
		hero_health = hero_max_health
		hero_attack += 4
		message = "LÊN CẤP %d! Nhận 1 điểm kỹ năng." % hero_level

func _use_potion() -> void:
	if potion_cd > 0: return
	potion_cd = 1.0
	hero_health = mini(hero_max_health, hero_health + 80)
	message = "Đã dùng Bình Máu."

func _interact_checkpoint() -> void:
	if hero_pos.distance_to(Vector2(480, 95)) < 100:
		map_index = (map_index + 1) % MAP_IDS.size()
		hero_pos = Vector2(480, 280)
		_spawn_enemies()
		message = "Đã di chuyển đến " + MAP_LABELS[map_index]

func _save_game() -> void:
	var data := {"class_id": hero_class, "level": hero_level, "experience": hero_experience, "gold": hero_gold,
		"health": hero_health, "max_health": hero_max_health, "attack": hero_attack, "agility": hero_agility,
		"luck": hero_luck, "map_index": map_index, "skill_levels": skill_levels, "skill_points": skill_points}
	var f := FileAccess.open("user://eris_save.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		message = "Đã lưu game."

func _load_game() -> void:
	if not FileAccess.file_exists("user://eris_save.json"):
		message = "Chưa có save game."
		return
	var f := FileAccess.open("user://eris_save.json", FileAccess.READ)
	var parsed = JSON.parse_string(f.get_as_text()) if f else null
	if parsed is Dictionary:
		hero_class = str(parsed.get("class_id", parsed.get("class", hero_class)))
		hero_class = LEGACY_CLASS_MIGRATION.get(hero_class, hero_class)
		if not CLASS_IDS.has(hero_class):
			hero_class = "knight"
		hero_level = int(parsed.get("level", 1)); hero_experience = int(parsed.get("experience", parsed.get("exp", 0)))
		hero_gold = int(parsed.get("gold", 0)); hero_health = int(parsed.get("health", parsed.get("hp", 220)))
		hero_max_health = int(parsed.get("max_health", parsed.get("max_hp", 220))); hero_attack = int(parsed.get("attack", parsed.get("atk", 24)))
		hero_agility = int(parsed.get("agility", parsed.get("agi", 18))); hero_luck = int(parsed.get("luck", 100))
		map_index = clampi(int(parsed.get("map_index", parsed.get("map", 0))), 0, MAP_IDS.size() - 1); skill_points = int(parsed.get("skill_points", parsed.get("points", 0)))
		skill_levels = parsed.get("skill_levels", parsed.get("skills", skill_levels))
		message = "Đã tải save game."
	else:
		message = "Save không hợp lệ; dữ liệu hiện tại được giữ nguyên."

func _draw() -> void:
	if state == "title":
		_draw_title()
	elif state == "class_select":
		_draw_class_select()
	else:
		_draw_world()
		if menu_open: _draw_menu()
		if cheat_open: _draw_cheat()

func _draw_title() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(960,540)), Color("#101b2a"))
	for i in range(18):
		var p := Vector2(float((i*137)%960), float((i*83)%540))
		draw_circle(p, 1.5, Color("#9db9d7"))
	draw_string(ThemeDB.fallback_font, Vector2(260,150), "ERIS", HORIZONTAL_ALIGNMENT_LEFT, -1, 58, Color("#e9d6ff"))
	draw_string(ThemeDB.fallback_font, Vector2(260,190), "CHRONICLES OF FATE", HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color("#d8c7a0"))
	draw_string(ThemeDB.fallback_font, Vector2(300,285), "1  Bắt đầu hành trình", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(300,330), "2  Tiếp tục", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(300,400), "Prototype • Godot 4 • 30 FPS", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#91a3b8"))

func _draw_class_select() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(960,540)), Color("#111d2a"))
	draw_string(ThemeDB.fallback_font, Vector2(285,80), "CHỌN NGHỀ NGHIỆP", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("#f2d7a0"))
	for i in range(CLASS_IDS.size()):
		var x := 140 + (i % 3) * 230
		var y := 145 + int(i / 3) * 105
		draw_rect(Rect2(x,y,195,70), Color("#263a50"), false, 2)
		draw_string(ThemeDB.fallback_font, Vector2(x+18,y+42), "%d  %s" % [i+1, CLASS_LABELS[i]], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(140,490), "Nhấn phím 1–7 để chọn. Mọi lớp có nội tại Luck +100.", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#9fd7bd"))

func _draw_world() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(960,540)), Color("#243b35"))
	# stylized forest floor and path
	for x in range(0,960,64):
		for y in range(80,540,64):
			draw_circle(Vector2(x+((y*3)%31),y), 2, Color("#385447"))
	draw_rect(Rect2(390,80,180,460), Color("#5b5140"))
	draw_rect(Rect2(0,80,960,3), Color("#a9a18a"))
	draw_rect(Rect2(0,0,960,80), Color("#182434"))
	draw_string(ThemeDB.fallback_font, Vector2(20,32), MAP_LABELS[map_index], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#f4dfad"))
	draw_string(ThemeDB.fallback_font, Vector2(760,32), "Vàng: %d" % hero_gold, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#f4dfad"))
	# checkpoint
	draw_circle(Vector2(480,95), 22, Color("#79d6e8",0.25))
	draw_arc(Vector2(480,95), 22, 0, TAU, 40, Color("#8ceaff"), 3)
	draw_string(ThemeDB.fallback_font, Vector2(420,62), "CHECKPOINT [F]", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	for e in enemies:
		draw_circle(e.pos, 15, Color("#8b5a62"))
		draw_circle(e.pos+Vector2(-4,-4), 4, Color("#f3c5b0"))
		draw_rect(Rect2(e.pos+Vector2(-18,-25),Vector2(36,4)),Color("#301f25"))
		draw_rect(Rect2(e.pos+Vector2(-18,-25),Vector2(36.0*float(e.hp)/float(e.max_hp),4)),Color("#e46b69"))
	# Eris
	draw_circle(hero_pos+Vector2(0,8), 15, Color("#17202a",0.45))
	draw_circle(hero_pos, 13, Color("#f0d4c6"))
	draw_circle(hero_pos+Vector2(-4,-12), 13, Color("#b83c45"))
	draw_rect(Rect2(hero_pos+Vector2(-8,3),Vector2(16,20)),Color("#e3b5c5"))
	draw_circle(hero_pos+Vector2(-4,0),2,Color("#6aa6d8"))
	draw_circle(hero_pos+Vector2(4,0),2,Color("#6aa6d8"))
	# HUD
	draw_rect(Rect2(15,90,220,74),Color("#101923",0.82))
	draw_string(ThemeDB.fallback_font,Vector2(27,112),"%s • Lv.%d" % [hero_name,hero_level],HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)
	draw_rect(Rect2(27,122,190,10),Color("#482b35"))
	draw_rect(Rect2(27,122,190.0*float(hero_health)/float(hero_max_health),10),Color("#d85e68"))
	draw_string(ThemeDB.fallback_font,Vector2(27,151),"ATK %d  AGI %d  LUCK %d" % [hero_attack,hero_agility,hero_luck],HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("#e4d8c4"))
	draw_rect(Rect2(15,480,530,42),Color("#101923",0.85))
	draw_string(ThemeDB.fallback_font,Vector2(26,506),message,HORIZONTAL_ALIGNMENT_LEFT,500,14,Color("#f3e7cc"))
	draw_string(ThemeDB.fallback_font,Vector2(700,510),"WASD/←↑→↓ di chuyển • SPACE đánh • 1 hồi máu",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
	# mobile touch controls
	draw_circle(Vector2(90,410),48,Color("#dce8ef",0.12))
	draw_circle(Vector2(90,410)+touch_move*25,20,Color("#dce8ef",0.35))
	draw_circle(Vector2(865,420),34,Color("#d95c6b",0.55))
	draw_string(ThemeDB.fallback_font,Vector2(849,426),"ATK",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color.WHITE)
	draw_circle(Vector2(780,465),25,Color("#7ab5d6",0.55))
	draw_string(ThemeDB.fallback_font,Vector2(766,470),"HP",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(820,90),"[M] Menu  [C] Cheat",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("#e7d6a9"))

func _draw_menu() -> void:
	draw_rect(Rect2(235,95,490,360),Color("#111b2a",0.97))
	draw_rect(Rect2(235,95,490,360),Color("#d3b77c"),false,2)
	draw_string(ThemeDB.fallback_font,Vector2(270,135),"MENU / CHARACTER",HORIZONTAL_ALIGNMENT_LEFT,-1,25,Color("#f0d8a6"))
	draw_string(ThemeDB.fallback_font,Vector2(270,180),"Class: %s     Party: Eris / Mira / Kael" % CLASS_LABELS[CLASS_IDS.find(hero_class)],HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(270,220),"Cấp %d   EXP %d   Vàng %d" % [hero_level,hero_experience,hero_gold],HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(270,260),"Skill points: %d" % skill_points,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("#a9e2c6"))
	draw_string(ThemeDB.fallback_font,Vector2(270,300),"[Q] Strike +1   [E] Dash +1   [R] Burst +1",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(270,340),"[S] Save   [L] Load   [F] Filter   [C] Cheat",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(270,400),"Nhấn M để đóng menu.",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("#d7c6a4"))

func _draw_cheat() -> void:
	draw_rect(Rect2(285,145,390,250),Color("#160e20",0.98))
	draw_rect(Rect2(285,145,390,250),Color("#db78d4"),false,2)
	draw_string(ThemeDB.fallback_font,Vector2(320,190),"CHEAT CONSOLE",HORIZONTAL_ALIGNMENT_LEFT,-1,25,Color("#f2b5e9"))
	draw_string(ThemeDB.fallback_font,Vector2(320,235),"[1] +1000 vàng   [2] +5 cấp",HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(320,270),"[3] +500 ATK     [4] hồi đầy HP",HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(320,325),"[5] Luck 999     [6] +10 skill points",HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(320,365),"Nhấn C để đóng.",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("#e5b8db"))

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.keycode
		if state == "title":
			if k == KEY_1: state = "class_select"
			elif k == KEY_2: _load_game(); state = "world"
		elif state == "class_select":
			if k >= KEY_1 and k <= KEY_7:
				hero_class = CLASS_IDS[k-KEY_1]
				state = "world"
				message = "%s bắt đầu hành trình. Luck +100." % CLASS_LABELS[CLASS_IDS.find(hero_class)]
				_spawn_enemies()
		else:
			if k == KEY_M: menu_open = not menu_open; cheat_open = false
			elif k == KEY_C: cheat_open = not cheat_open; menu_open = false
			elif cheat_open:
				match k:
					KEY_1: hero_gold += 1000
					KEY_2: hero_level += 5; hero_max_health += 100; hero_health = hero_max_health
					KEY_3: hero_attack += 500
					KEY_4: hero_health = hero_max_health
					KEY_5: hero_luck = 999
					KEY_6: skill_points += 10
				message = "Cheat đã áp dụng."
			elif menu_open:
				match k:
					KEY_Q: _upgrade_skill("Strike")
					KEY_E: _upgrade_skill("Dash")
					KEY_R: _upgrade_skill("Burst")
					KEY_S: _save_game()
					KEY_L: _load_game()
					KEY_F: filter_common = not filter_common; message = "Đã đổi bộ lọc Common."
			else:
				if k == KEY_F: _interact_checkpoint()
				if k == KEY_1: _use_potion()
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < 180 and event.position.y > 320:
				joystick_touch = event.index
				touch_move = (event.position - Vector2(90,410)).normalized()
			elif event.position.x > 820 and event.position.y > 350:
				_attack()
			elif event.position.x > 735 and event.position.y > 430:
				_use_potion()
		elif event.index == joystick_touch:
			joystick_touch = -1
			touch_move = Vector2.ZERO
	if event is InputEventScreenDrag and event.index == joystick_touch:
		touch_move = ((event.position - Vector2(90,410))/42.0).limit_length(1.0)

func _upgrade_skill(skill: String) -> void:
	if skill_points > 0:
		skill_points -= 1
		skill_levels[skill] += 1
		message = "%s đã tăng lên cấp %d." % [skill, skill_levels[skill]]
	else:
		message = "Không đủ điểm kỹ năng."
