extends Node2D
# 勇者傳說～羈絆之光～ Godot 完整版：原版17站玩法搬入水彩畫風
# 資料 data.json 由原版 index.html 程式抽出（站點/NPC/題庫/怪物/魔王/裝備不刪減）
var font: Font
var D := {}
var tex := {}  # 紋理 LRU 快取（按需載入，見 get_tex；舊版 _ready 全載 105 張約 83MB VRAM 會被 iOS 殺）
var tex_lru: Array = []
var tex_exists := {}
var tex_placeholder: Texture2D
const TEX_CACHE_MAX := 34
var tex_peak_count := 0
var tex_peak_vram := 0.0
var fx: Array = []
var fx_peak := 0
var parts_pool: Array = []
var parts_peak := 0
const PARTS_MAX := 300
const FX_MAX := 40
var autosave_t := 0.0
var save_peek := {}
var state := "title"  # title/create/map/battle/ending
var overlay := ""     # town/shop/gear/travel/party/help
var t := 0.0
var btns: Array = []
var dialog_pages: Array = []
var dialog_choices: Array = []
var dialog_cb := ""
var dialog_ctx := {}
var floats: Array = []
var shake := 0.0
var busy := false
var log_text := ""
var music_name := ""
var audio_unlocked := false
var music_on := true
var sfx_on := true
# 主角建立
var create_name_idx := 0
var custom_name := ""
var create_gender := "m"
var create_cls := "hero"
var NAME_POOL := ["勇者", "阿光", "小葵", "阿哲", "小晴", "阿翔", "芽芽的主人", "環島勇者"]
# 存檔狀態 G
var G := {}
var hero_pos := Vector2(1080, 3350)
var cam := Vector2.ZERO
var hero_dir := 1.0
var hero_moving := false
var walk_t := 0.0
var trail: Array = []
var trans_t := -1.0
var trans_text := ""
var trans_to := ""
var trans_pages: Array = []
var trans_mid := false
const WORLD := Vector2(2160, 3840)
const SPAWN := Vector2(1080, 3350)
const BOSS_POS := Vector2(1080, 720)
var joy := Vector2.ZERO
var joy_active := false
var joy_home := Vector2(118, 1145)
var joy_base := Vector2(118, 1145)
var hero_vel := Vector2.ZERO
var cam_init := false
var step_side := false
var last_step_phase := 0.0
var follower_pos: Array = []
var follower_dir: Array = []
var yaya_pos := Vector2.ZERO
var yaya_dir := 1.0
var parts: Array = []
var trauma := 0.0
var hitstop_t := 0.0
var btn_press := {}
var dialog_chars := 0.0
var dialog_page_ref := ""
var actor_off := {}
var actor_flash := {}
var member_disp: Array = []
var hurt_vig_t := 0.0
var yaya_off := Vector2.ZERO
var win_started := false
var last_attack_dur := 0.0
var trans_dur := 1.15
var sfx_pool: Array = []
var sfx_idx := 0
var sfx_cache := {}
var sfx_lru: Array = []
const SFX_CACHE_MAX := 20
var obs_cache: Array = []
var obs_stage := -1
const MAX_SPEED := 368.0
var step_acc := 0.0
var enc_cool := 0.0
# 戰鬥
var enemies: Array = []
var battle_boss := false
var battle_stage := 0
var ally_queue: Array = []
var cur_ally := -1
var battle_menu := "main"  # main/skill/item/quiz
var target_idx := 0
var quiz_cur := {}
var quiz_streak := 0
var quiz_used_battle := false
var used_bags := {}
const GOLD := Color(0.85, 0.65, 0.25)
const CREAM := Color(0.99, 0.96, 0.88)
const INK := Color(0.16, 0.13, 0.10)
const NAVY := Color(0.07, 0.11, 0.24, 0.96)
const NPC_NAMES := {
 "influ": ["網紅 陳按讚", "網紅 林打卡", "網紅 黃訂閱", "網紅 吳開箱", "網紅 張業配"],
 "mayor": ["胡承諾", "吳施工", "秦補助", "范剪綵", "陶便當"],
 "pres": ["總統 齊團結"],
 "star": ["天團主唱 歐買尬", "天后 金嗓子", "偶像 帥一波", "台語歌王 江山美", "搖滾歌手 吵翻天"],
 "guru": ["投顧老師 梭哈哥"],
 "joke": ["冷笑話大叔 吳聊", "冷笑話大叔 冰哏哥", "冷笑話大叔 謝爛梗"],
 "gossip": ["八卦阿姨 莊大嘴", "八卦阿姨 傳不停", "八卦阿姨 包打聽"],
 "granny": ["阿嬤 林好呷", "阿嬤 陳飽飽", "阿嬤 黃加菜"],
 "taxi": ["運將 邱政論", "運將 林談政", "運將 王跳錶"],
 "scam": ["檢察官？ 錢騙騙"], "lotto": ["中獎通知 吳中生"], "thief": ["熱心路人 鄭偷偷"],
 "fortune": ["算命仙 吳半仙"], "ring": ["套圈圈老闆 黃包贏"], "invest": ["飆股老師 林保證"],
 "teacher": ["地理老師 林知識"],
}
const NPC_POS := [Vector2(420, 1250), Vector2(1740, 1250), Vector2(420, 2150), Vector2(1740, 2150), Vector2(760, 1700), Vector2(1420, 1700), Vector2(620, 2900), Vector2(1560, 2900), Vector2(1080, 2400)]
const LM_POS := [Vector2(380, 760), Vector2(1780, 760), Vector2(380, 3200), Vector2(1780, 3200)]

func _ready():
    randomize()
    font = load("res://font.ttf")
    var f = FileAccess.open("res://data.json", FileAccess.READ)
    if f:
        var parsed = JSON.parse_string(f.get_as_text())
        if typeof(parsed) == TYPE_DICTIONARY:
            D = parsed
    for k in range(10):
        var p := AudioStreamPlayer.new()
        add_child(p)
        sfx_pool.append(p)
    peek_save()
    get_tex("bg_title")  # 只先載標題圖，其餘全部按需載入
    play_music("bgm_title")
    var args = OS.get_cmdline_user_args()
    if "--qc-fx" in args:
        qc_fx()
    elif "--qc-mem" in args:
        qc_mem()
    elif "--qc" in args:
        qc()

# ---------- 紋理按需載入 + LRU + 場景釋放（防 iOS WebGL 記憶體閃退） ----------
func tex_path(key: String) -> String:
    match key:
        "hero": return "res://assets/hero2.png"
        "yaya": return "res://assets/yaya2.png"
        "monster": return "res://assets/monster2.png"
        "grandma": return "res://assets/npc_grandma.png"
        "elder": return "res://assets/npc_elder.png"
    if key.begins_with("bg_") or key.begins_with("map_") or key.begins_with("battle_"):
        return "res://assets/%s.jpg" % key
    if key.begins_with("hero_") or key.begins_with("char_") or key.begins_with("npc_") or key.begins_with("mon_") or key.begins_with("prop_"):
        return "res://assets/%s.png" % key
    return ""

func has_tex_file(key: String) -> bool:
    if not tex_exists.has(key):
        var path = tex_path(key)
        tex_exists[key] = path != "" and ResourceLoader.exists(path)
    return tex_exists[key]

func is_tex_pinned(key: String) -> bool:
    if key == "yaya" or key == "hero":
        return true
    if state in ["title", "create", "ending"] and key == "bg_title":
        return true
    if state == "create" and key == "hero_%s_%s" % [create_gender, create_cls]:
        return true
    for m in party():
        if key == member_sprite(m):
            return true
    if state == "map" and not D.is_empty():
        if key == "map_" + str(city(stage())["th"]) or key == "bg_map":
            return true
        var c = city(stage())
        var boss_shape = "demon" if stage() == 16 or c["boss"] == null else str(c["boss"][1])
        var boss_nm = "魔王 撒旦諾斯" if stage() == 16 or c["boss"] == null else str(c["boss"][0])
        if key == "mon_" + monster_tex_key(boss_nm, boss_shape):
            return true
    if state == "battle" or trans_to == "battle":
        if key.begins_with("battle_") or key == "bg_battle":
            return true
        for e in enemies:
            var a = enemy_art(e)
            if key == "mon_" + monster_tex_key(str(e.get("name", "")), str(a[0])):
                return true
    return false

func tex_est_vram() -> float:
    var total := 0.0
    for key in tex:
        var tx: Texture2D = tex[key]
        if tx == null:
            continue
        # 背景圖 VRAM 壓縮（ETC2/S3TC 約 0.5 byte/px），精靈未壓縮 RGBA 4 byte/px
        var bpp = 0.5 if (key.begins_with("bg_") or key.begins_with("map_") or key.begins_with("battle_")) else 4.0
        total += float(tx.get_width() * tx.get_height()) * bpp / 1048576.0
    return total

func evict_tex(aggressive := false):
    var i := 0
    while i < tex_lru.size() and (aggressive or tex.size() > TEX_CACHE_MAX):
        var key = tex_lru[i]
        if is_tex_pinned(key):
            i += 1
            continue
        tex_lru.remove_at(i)
        tex.erase(key)  # CACHE_MODE_IGNORE 載入，釋放參照即釋放 VRAM
    tex_peak_count = maxi(tex_peak_count, tex.size())
    tex_peak_vram = maxf(tex_peak_vram, tex_est_vram())

func get_tex(key: String) -> Texture2D:
    if tex.has(key):
        if tex_lru.is_empty() or tex_lru[tex_lru.size() - 1] != key:
            tex_lru.erase(key)
            tex_lru.append(key)
        return tex[key]
    var tx: Texture2D = null
    if has_tex_file(key):
        tx = ResourceLoader.load(tex_path(key), "Texture2D", ResourceLoader.CACHE_MODE_IGNORE)
    if tx == null:
        push_warning("get_tex missing: " + key)
        if tex_placeholder == null:
            var img = Image.create(4, 4, false, Image.FORMAT_RGBA8)
            img.fill(Color(0.55, 0.5, 0.65, 0.6))
            tex_placeholder = ImageTexture.create_from_image(img)
        return tex_placeholder
    tex[key] = tx
    tex_lru.append(key)
    evict_tex(false)
    return tx

func trim_tex_cache():
    evict_tex(true)

func monster_tex_key(name: String, shape: String) -> String:
    var smap = {"fish": "fish", "flyfish": "fish", "shrimp": "shrimp", "onion": "onion", "bowl": "bowl",
        "bun": "bun", "ball": "bun", "cup": "cup", "fruit": "fruit", "sugarapple": "fruit", "bean": "fruit",
        "sheep": "sheep", "monkey": "monkey", "lantern": "lantern", "balloon": "lantern", "zombie": "zombie",
        "tower": "tower", "turtle": "turtle", "REdragon": "dragon", "REtbird": "dragon", "demon": "demon",
        "trotter": "trotter", "wind": "wind", "cloud": "wind", "box": "box", "disc": "disc", "bullet": "disc",
        "sausage": "sausage", "lion": "lion", "tree": "tree", "bigtree": "tree", "train": "train",
        "jar": "jar", "puppet": "puppet", "chip": "chip", "plane": "plane", "gull": "plane",
        "tetra": "tetra", "umbrella": "umbrella", "duck": "duck", "rock": "rock", "REgolem": "rock",
        "egg": "bun", "leek": "onion"}
    if name.contains("火雞肉飯"):
        return "turkeyrice"
    if name.contains("撒旦諾斯"):
        return "demon"
    return smap.get(shape, "")

func play_music(n: String):
    if music_name == n and $Music.playing:
        return
    music_name = n
    # CACHE_MODE_IGNORE：換曲時舊 BGM 真的釋放，不被 ResourceLoader 快取留住；ogg 本身串流解碼
    var s = ResourceLoader.load("res://audio/%s.ogg" % n, "AudioStream", ResourceLoader.CACHE_MODE_IGNORE)
    if s is AudioStreamOggVorbis:
        s.loop = true
    $Music.stream = s
    $Music.volume_db = -6
    if music_on:
        $Music.play()

func sfx(n: String, vol := -2.0, pitch := 1.0):
    if not sfx_on:
        return
    if not sfx_cache.has(n):
        sfx_cache[n] = ResourceLoader.load("res://audio/%s.wav" % n, "AudioStream", ResourceLoader.CACHE_MODE_IGNORE)
        sfx_lru.append(n)
        while sfx_cache.size() > SFX_CACHE_MAX and not sfx_lru.is_empty():
            sfx_cache.erase(sfx_lru.pop_front())
    var p: AudioStreamPlayer = sfx_pool[sfx_idx % sfx_pool.size()] if not sfx_pool.is_empty() else $Sfx
    sfx_idx += 1
    p.stream = sfx_cache[n]
    p.volume_db = vol
    p.pitch_scale = pitch
    p.play()

# Web 音訊需使用者手勢解鎖：首次點擊/觸控就重播音樂+確認音
func unlock_audio():
    if audio_unlocked:
        return
    audio_unlocked = true
    var keep = music_name
    music_name = ""
    play_music(keep if keep != "" else "bgm_title")
    sfx("click")

# ---------- 資料存取 ----------
func city(i: int) -> Dictionary:
    return D["TW"][i]
func stage() -> int:
    return int(G.get("stage", 0))
func party() -> Array:
    return G.get("party", [])
func member_stats(m: Dictionary) -> Dictionary:
    var c = D["CLS"][m["cls"]]
    var lv = int(m["lv"])
    var s := {}
    for k in ["hp", "mp", "atk", "def", "mag", "spd"]:
        s[k] = float(c["base"][k]) + float(c["g"][k]) * (lv - 1)
    var gear = m.get("gear", {})
    for slot in gear:
        var g = D["GEAR"].get(gear[slot], {})
        var st = g.get("st", {})
        for k in st:
            s[k] = s.get(k, 0.0) + float(st[k])
    s["maxhp"] = int(round(s["hp"]))
    s["maxmp"] = int(round(s["mp"]))
    for k in ["atk", "def", "mag", "spd"]:
        s[k] = int(round(s[k]))
    return s
func exp_next(lv: int) -> int:
    return int(20 + lv * lv * 8)
func elem_mult(a: String, d: String) -> float:
    if a == "" or d == "":
        return 1.0
    var beats = D["BEATS"]
    if beats.get(a, "") == d:
        return 1.5
    if beats.get(d, "") == a and a != "light" and a != "dark":
        return 0.7
    if a == d:
        return 0.8
    return 1.0

func new_member(id: String, name: String, cls: String, elem: String, lv: int) -> Dictionary:
    var m = {"id": id, "name": name, "cls": cls, "elem": elem, "lv": lv, "exp": 0, "gear": {}}
    var start_w = {"hero": "w1", "knight": "w1", "mage": "w1m", "priest": "w1m", "thief": "wd1", "hunter": "wb1"}
    m["gear"]["weapon"] = start_w.get(cls, "w1")
    var s = member_stats(m)
    m["hp"] = s["maxhp"]
    m["mp"] = s["maxmp"]
    return m

func current_name() -> String:
    return custom_name if custom_name != "" else NAME_POOL[create_name_idx]

func set_custom_name(n: String):
    var v = n.strip_edges().replace("\n", "").replace("\r", "")
    if v.length() > 8:
        v = v.substr(0, 8)
    if v != "":
        custom_name = v

func prompt_name():
    if OS.has_feature("web"):
        var cur = current_name().replace("\\", "\\\\").replace("'", "\\'")
        var res = JavaScriptBridge.eval("prompt('請輸入勇者名字（最多8個字）', '%s')" % cur)
        if res != null:
            set_custom_name(str(res))
    else:
        custom_name = ""
        create_name_idx = (create_name_idx + 1) % NAME_POOL.size()
    queue_redraw()

func new_game():
    var cls_elem = {"hero": "light", "knight": "earth", "mage": "fire", "priest": "water", "thief": "dark", "hunter": "wind"}
    G = {
        "name": current_name(), "gender": create_gender, "cls": create_cls,
        "stage": 0, "unlocked": 0, "gold": 120, "bond": 10,
        "party": [new_member("hero", current_name(), create_cls, cls_elem[create_cls], 1)],
        "items": {"herb": 3, "ether": 1}, "gear_bag": [], "mats": {},
        "boss_clear": {}, "lm_done": {}, "npc_done": {}, "quiz_done": {},
        "recruited": {}, "cleared": false,
    }
    hero_pos = SPAWN
    hero_vel = Vector2.ZERO
    cam_init = false
    trail = []
    follower_pos = []
    yaya_pos = Vector2.ZERO
    state = "map"
    overlay = ""
    trim_tex_cache()
    play_music("bgm_town")
    save_game(true)
    var c = city(0)
    show_dialog([
        "勇者傳說～羈絆之光～\n魔王撒旦諾斯的黑霧籠罩台灣，芽芽陪你從屏東出發，環島17站打倒各站頭目，收集材料解開魔王城封印！",
        "【%s・%s】\n%s" % [c["n"], c["town"], c["td"]],
        "操作：左下搖桿移動，靠近地標/NPC/頭目按「互動」。走動會遇野怪；收集每站3種材料才能挑戰頭目。右上「城鎮」可休息、買裝備、招募夥伴、存檔、環島移動。",
    ])

func save_game(silent := false):
    if G.is_empty() or not G.has("party"):
        return
    G["_pos"] = [hero_pos.x, hero_pos.y]
    G["_saved_at"] = int(Time.get_unix_time_from_system())
    var f = FileAccess.open("user://yusha_save.json", FileAccess.WRITE)
    if f:
        f.store_string(JSON.stringify(G))
        save_peek = {"stage": stage(), "name": str(G.get("name", ""))}
        if not silent:
            show_dialog(["冒險紀錄已保存。芽芽：主人記得常存檔汪！"])
    elif not silent:
        show_dialog(["這個環境無法存檔。"])

func load_game() -> bool:
    if not FileAccess.file_exists("user://yusha_save.json"):
        return false
    var f = FileAccess.open("user://yusha_save.json", FileAccess.READ)
    var data = JSON.parse_string(f.get_as_text())
    if typeof(data) != TYPE_DICTIONARY or not data.has("party"):
        return false
    G = data
    state = "map"
    overlay = ""
    hero_pos = SPAWN
    var sp = G.get("_pos", [])
    if sp is Array and sp.size() == 2:
        var cand = Vector2(clampf(float(sp[0]), 80, WORLD.x - 80), clampf(float(sp[1]), 340, WORLD.y - 90))
        if not collides(cand):
            hero_pos = cand
    hero_vel = Vector2.ZERO
    cam_init = false
    trail = []
    follower_pos = []
    yaya_pos = Vector2.ZERO
    trim_tex_cache()
    play_music("bgm_town")
    return true

func peek_save():
    save_peek = {}
    if not FileAccess.file_exists("user://yusha_save.json"):
        return
    var f = FileAccess.open("user://yusha_save.json", FileAccess.READ)
    if f:
        var data = JSON.parse_string(f.get_as_text())
        if typeof(data) == TYPE_DICTIONARY and data.has("party"):
            save_peek = {"stage": int(data.get("stage", 0)), "name": str(data.get("name", ""))}

func _notification(what):
    # 切到背景/關閉前自動存檔，閃退重進可從標題「繼續冒險」接續
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
        if not G.is_empty() and G.has("party") and state in ["map", "battle"]:
            save_game(true)

func has_save() -> bool:
    return FileAccess.file_exists("user://yusha_save.json")

# ---------- 對話 ----------
func show_dialog(pages: Array, choices: Array = [], cb := "", ctx := {}):
    dialog_chars = 0.0
    dialog_page_ref = ""
    dialog_pages = pages.duplicate()
    dialog_choices = choices
    dialog_cb = cb
    dialog_ctx = ctx
    queue_redraw()

func dialog_typing() -> bool:
    return not dialog_pages.is_empty() and dialog_chars < float(str(dialog_pages[0]).length())

func dialog_next():
    if dialog_typing():
        dialog_chars = 99999.0
        return
    if dialog_pages.size() > 1:
        dialog_pages.pop_front()
        dialog_chars = 0.0
        dialog_page_ref = ""
        sfx("dialog", -8, randf_range(0.95, 1.05))
    elif dialog_choices.size() > 0:
        pass  # 等選項
    else:
        dialog_pages = []
        dialog_cb = ""

# ---------- 繪圖工具 ----------
func label(txt: String, pos: Vector2, size: int, col := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT, w := 680.0, outline := 0):
    if outline > 0:
        draw_string_outline(font, pos, txt, align, w, size, outline, Color(0.1, 0.08, 0.05, 0.85))
    draw_string(font, pos, txt, align, w, size, col)

func wrap_label(txt: String, pos: Vector2, size: int, col: Color, w: float, max_lines := -1):
    draw_multiline_string(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, w, size, max_lines, col)

func panel(r: Rect2, fill: Color, border := GOLD, radius := 18):
    var sb := StyleBoxFlat.new()
    sb.bg_color = fill
    sb.border_color = border
    sb.set_border_width_all(3)
    sb.set_corner_radius_all(radius)
    sb.shadow_color = Color(0, 0, 0, 0.35)
    sb.shadow_size = 8
    sb.shadow_offset = Vector2(0, 4)
    draw_style_box(sb, r)

func add_btn(r: Rect2, id: String, txt: String, size := 34, fill := CREAM, col := INK):
    var press := 0.0
    if btn_press.get("id", "") == id and float(btn_press.get("t", 1.0)) < 0.22:
        press = sin(clamp(float(btn_press["t"]) / 0.22, 0.0, 1.0) * PI)
    var rr = r.grow(-4.0 * press) if press > 0.01 else r
    var f = fill.darkened(0.13 * press) if press > 0.01 else fill
    panel(rr, f, GOLD, 22)
    label(txt, rr.position + Vector2(6, rr.size.y / 2 + size * 0.36 + 2.0 * press), size, col, HORIZONTAL_ALIGNMENT_CENTER, rr.size.x - 12)
    btns.append({"r": r, "id": id})

func draw_ellipse(c: Vector2, r: Vector2, col: Color):
    var pts := PackedVector2Array()
    for i in range(28):
        var a = TAU * i / 28.0
        pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
    draw_colored_polygon(pts, col)

func sprite(name: String, feet: Vector2, height: float, mod := Color.WHITE, flip := false, rot := 0.0, scl := Vector2.ONE):
    var tx: Texture2D = get_tex(name)
    if tx == null or tx.get_height() <= 0:
        return
    var w = height * tx.get_width() / tx.get_height()
    draw_ellipse(feet + Vector2(0, -4), Vector2(w * 0.36 * scl.x, 10), Color(0, 0, 0, 0.28 * mod.a))
    var sx = (-1.0 if flip else 1.0) * scl.x
    draw_set_transform(feet, rot, Vector2(sx, scl.y))
    draw_texture_rect(tx, Rect2(-w / 2, -height, w, height), false, mod)
    draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func member_sprite(m: Dictionary) -> String:
    var id = str(m.get("id", "hero"))
    if id != "hero" and has_tex_file("char_" + id):
        return "char_" + id
    var g = str(G.get("gender", create_gender))
    var key = "hero_%s_%s" % [g, str(m.get("cls", "hero"))]
    return key if has_tex_file(key) else "hero"

func npc_sprite(kind: String) -> String:
    var map = {"influ": "npc_influ", "mayor": "npc_mayor", "star": "npc_star", "joke": "npc_joke",
        "gossip": "npc_gossip", "granny": "npc_granny", "taxi": "npc_taxi", "teacher": "npc_teacher",
        "scam": "npc_scam", "lotto": "npc_lotto", "fortune": "npc_fortune", "ring": "npc_ring",
        "invest": "npc_guru", "guru": "npc_guru", "pres": "npc_pres", "thief": "hero_m_thief"}
    return map.get(kind, "npc_granny")

func nameplate(c: Vector2, txt: String, size := 26):
    var w = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 36.0
    panel(Rect2(c.x - w / 2, c.y - 23, w, 42), Color(0.07, 0.11, 0.24, 0.8), Color(GOLD, 0.85), 21)
    label(txt, Vector2(c.x - w / 2, c.y + 8), size, CREAM, HORIZONTAL_ALIGNMENT_CENTER, w)

func hpbar(pos: Vector2, hp: int, mx: int, col: Color, w := 220.0, disp := -1.0):
    panel(Rect2(pos - Vector2(4, 4), Vector2(w + 8, 28)), Color(0.05, 0.08, 0.16, 0.85), Color(1, 1, 1, 0.5), 14)
    if disp >= 0.0 and disp > float(hp):
        var gb := StyleBoxFlat.new()
        gb.bg_color = Color(1, 0.92, 0.75, 0.95)
        gb.set_corner_radius_all(10)
        draw_style_box(gb, Rect2(pos, Vector2(w * clamp(disp / max(mx, 1), 0, 1), 20)))
    var sb := StyleBoxFlat.new()
    sb.bg_color = col
    sb.set_corner_radius_all(10)
    draw_style_box(sb, Rect2(pos, Vector2(w * clamp(float(hp) / max(mx, 1), 0, 1), 20)))

func add_float(txt: String, pos: Vector2, col: Color, big := false):
    if floats.size() > 24:
        floats.pop_front()
    floats.append({"text": txt, "pos": pos + Vector2(-230 + randf_range(-14, 14), 0), "color": col, "t": 0.0, "big": big})

func _part() -> Dictionary:
    return parts_pool.pop_back() if not parts_pool.is_empty() else {}

func burst(pos: Vector2, col: Color, n := 14, speed := 260.0, size := 7.0, grav := 520.0, life := 0.55, shape := "circle"):
    n = mini(n, PARTS_MAX - parts.size())  # 全域粒子預算，滿了就截斷不爆記憶體
    for k in range(maxi(n, 0)):
        var a = randf() * TAU
        var sp = speed * randf_range(0.35, 1.15)
        var d = _part()
        d["pos"] = pos
        d["vel"] = Vector2(cos(a), sin(a) - 0.35) * sp
        d["col"] = col
        d["t"] = 0.0
        d["life"] = life * randf_range(0.6, 1.25)
        d["size"] = size * randf_range(0.55, 1.4)
        d["grav"] = grav
        d["shape"] = shape
        d["rot"] = randf() * TAU
        parts.append(d)
    parts_peak = maxi(parts_peak, parts.size())

func dust(pos: Vector2, n := 3):
    n = mini(n, PARTS_MAX - parts.size())
    for k in range(maxi(n, 0)):
        var d = _part()
        d["pos"] = pos + Vector2(randf_range(-16, 16), randf_range(-4, 2))
        d["vel"] = Vector2(randf_range(-46, 46), randf_range(-58, -18))
        d["col"] = Color(0.92, 0.86, 0.72, 0.5)
        d["t"] = 0.0
        d["life"] = randf_range(0.35, 0.6)
        d["size"] = randf_range(6, 13)
        d["grav"] = -60.0
        d["shape"] = "circle"
        d["rot"] = 0.0
        parts.append(d)
    parts_peak = maxi(parts_peak, parts.size())

func add_trauma(v: float):
    trauma = clamp(trauma + v, 0.0, 1.0)

func shake_off() -> Vector2:
    if trauma <= 0.001:
        return Vector2.ZERO
    var m = trauma * trauma * 26.0
    return Vector2(sin(t * 91.0) + sin(t * 57.0) * 0.6, cos(t * 83.0) + sin(t * 67.0) * 0.6) * m * 0.62

# ---------- 華麗特效系統（程式繪製，不加圖檔；粒子守 PARTS_MAX 預算） ----------
func star_pts(c: Vector2, r_out: float, r_in: float, points: int, rot: float) -> PackedVector2Array:
    var pts := PackedVector2Array()
    for i in range(points * 2):
        var r = r_out if i % 2 == 0 else r_in
        var a = rot + TAU * i / float(points * 2)
        pts.append(c + Vector2(cos(a), sin(a)) * r)
    return pts

func leaf_pts(c: Vector2, len_: float, rot: float) -> PackedVector2Array:
    var d = Vector2(cos(rot), sin(rot))
    var n = Vector2(-d.y, d.x)
    return PackedVector2Array([c + d * len_, c + n * len_ * 0.34, c - d * len_, c - n * len_ * 0.34])

func spawn_fx(kind: String, pos: Vector2, col: Color, col2: Color, scale_ := 1.0, dur := 0.5, from := Vector2.ZERO, label_txt := "", shape := "circle", sprite_key := ""):
    if fx.size() >= FX_MAX:
        fx.pop_front()
    fx.append({"kind": kind, "pos": pos, "from": from, "col": col, "col2": col2, "t": 0.0, "dur": dur,
        "scale": scale_, "label": label_txt, "shape": shape, "sprite_key": sprite_key, "seed": randf() * 100.0})
    fx_peak = maxi(fx_peak, fx.size())

func elem_colors(elem: String) -> Array:
    match elem:
        "fire": return [Color(1, 0.45, 0.15), Color(1, 0.8, 0.25)]
        "water": return [Color(0.3, 0.75, 1), Color(0.75, 0.95, 1)]
        "wind": return [Color(0.35, 0.95, 0.55), Color(0.85, 1, 0.7)]
        "earth": return [Color(0.85, 0.55, 0.25), Color(1, 0.8, 0.45)]
        "light": return [Color(1, 0.9, 0.45), Color(1, 1, 0.9)]
        "dark": return [Color(0.55, 0.3, 0.95), Color(0.2, 0.1, 0.4)]
        "thunder": return [Color(1, 0.95, 0.35), Color(1, 1, 1)]
    return [Color(1, 0.9, 0.6), Color.WHITE]

func elem_shape(elem: String) -> String:
    match elem:
        "fire": return "flame"
        "water": return "drop"
        "wind": return "leaf"
        "earth": return "shard"
        "light": return "star"
        "thunder": return "spark"
    return "circle"

# 每位角色專屬普攻風格：夥伴優先於職業（巴恩≠一般騎士、莉娜≠一般法師…）
func member_style(m: Dictionary) -> Dictionary:
    var id = str(m.get("id", "hero"))
    match id:
        "barn": return {"kind": "barn_earth", "col": Color(0.9, 0.55, 0.2), "col2": Color(1, 0.82, 0.4), "ranged": false, "shape": "shard"}
        "yun": return {"kind": "yun_ripple", "col": Color(0.35, 0.8, 1), "col2": Color(0.8, 0.96, 1), "ranged": true, "shape": "drop"}
        "lina": return {"kind": "lina_fire", "col": Color(1, 0.4, 0.12), "col2": Color(1, 0.78, 0.22), "ranged": true, "shape": "flame"}
        "shadow": return {"kind": "shadow_x", "col": Color(0.45, 0.25, 0.85), "col2": Color(0.12, 0.06, 0.28), "ranged": false, "shape": "spark"}
        "fei": return {"kind": "fei_feather", "col": Color(0.25, 0.9, 0.75), "col2": Color(0.85, 1, 0.92), "ranged": true, "shape": "feather"}
    match str(m.get("cls", "hero")):
        "knight": return {"kind": "knight_cross", "col": Color(1, 0.8, 0.25), "col2": Color(1, 0.97, 0.8), "ranged": false, "shape": "star"}
        "mage": return {"kind": "mage_star", "col": Color(0.72, 0.4, 1), "col2": Color(0.95, 0.8, 1), "ranged": true, "shape": "star"}
        "priest": return {"kind": "priest_seal", "col": Color(1, 0.88, 0.45), "col2": Color(1, 1, 0.92), "ranged": true, "shape": "star"}
        "thief": return {"kind": "thief_shadow", "col": Color(0.5, 0.35, 0.9), "col2": Color(0.16, 0.1, 0.35), "ranged": false, "shape": "spark"}
        "hunter": return {"kind": "hunter_arrow", "col": Color(0.4, 0.95, 0.45), "col2": Color(0.9, 1, 0.75), "ranged": true, "shape": "leaf"}
    return {"kind": "hero_arc", "col": Color(1, 0.85, 0.35), "col2": Color.WHITE, "ranged": false, "shape": "star"}

func spawn_style_fx(m: Dictionary, from: Vector2, pos: Vector2, big := false, label_txt := ""):
    var st = member_style(m)
    var sc = 1.45 if big else 1.0
    spawn_fx(st["kind"], pos, st["col"], st["col2"], sc, 0.55 if big else 0.45, from, label_txt, st["shape"], member_sprite(m))
    burst(pos, st["col"], 24 if big else 14, 330 if big else 260, 8, -60 if st["ranged"] else 480, 0.6, st["shape"])
    burst(pos, st["col2"], 10 if big else 6, 200, 6, -160, 0.7, "star")

func spawn_yaya_fx(pos: Vector2, label_txt := ""):
    spawn_fx("yaya_claw", pos, Color(1, 0.62, 0.25), Color(1, 0.9, 0.6), 1.0, 0.45, Vector2.ZERO, label_txt, "spark", "yaya")
    burst(pos, Color(1, 0.75, 0.4), 12, 240, 7, 420, 0.5, "spark")

func skill_elem(sid: String, sk: Dictionary, fallback: String) -> String:
    if str(sk.get("n", "")).contains("雷"):
        return "thunder"
    return str(sk.get("elem", fallback))

func spawn_skill_fx(m: Dictionary, sid: String, sk: Dictionary, from: Vector2, pos: Vector2, big := false, label_txt := ""):
    var elem = skill_elem(sid, sk, str(m.get("elem", "")))
    var kind = ""
    match sid:
        "whirl": kind = "whirl"
        "rain", "barrage": kind = "arrows_rain"
        "double": kind = "double_arc"
        "steal": kind = "steal"
        "aim": kind = "hunter_arrow"
    if kind == "" and elem in ["fire", "water", "wind", "earth", "light", "dark", "thunder"] and sk.has("elem") or kind == "" and elem == "thunder":
        kind = "elem_" + elem
    if kind == "":
        spawn_style_fx(m, from, pos, true, label_txt)
        return
    var cols = elem_colors(elem) if kind.begins_with("elem_") else [member_style(m)["col"], member_style(m)["col2"]]
    spawn_fx(kind, pos, cols[0], cols[1], 1.5 if big else 1.15, 0.7 if big else 0.55, from, label_txt, elem_shape(elem), member_sprite(m))
    burst(pos, cols[0], 26 if big else 18, 360, 9, -80 if elem in ["light", "dark", "wind"] else 380, 0.7, elem_shape(elem))
    burst(pos, cols[1], 12, 220, 7, -200, 0.8, "star")
    if big:
        spawn_fx("screen_flash", Vector2(360, 640), cols[0], cols[1], 1.0, 0.4)

func spawn_elem_fx(elem: String, pos: Vector2, big := false, label_txt := ""):
    var e = elem if elem in ["fire", "water", "wind", "earth", "light", "dark", "thunder"] else "dark"
    var cols = elem_colors(e)
    spawn_fx("elem_" + e, pos, cols[0], cols[1], 1.4 if big else 1.05, 0.65 if big else 0.5, Vector2.ZERO, label_txt, elem_shape(e))
    burst(pos, cols[0], 24 if big else 16, 340, 9, -60 if e in ["light", "dark", "wind"] else 400, 0.65, elem_shape(e))
    if big:
        spawn_fx("screen_flash", Vector2(360, 640), cols[0], cols[1], 1.0, 0.4)

func spawn_heal_fx(pos: Vector2, big := false, revive := false, label_txt := ""):
    spawn_fx("revive" if revive else "heal", pos, Color(0.45, 1, 0.6), Color(1, 0.92, 0.5), 1.35 if big else 1.0, 0.75, Vector2.ZERO, label_txt, "star")
    burst(pos + Vector2(0, 40), Color(0.55, 1, 0.65), 18 if big else 12, 130, 8, -340, 0.9, "star")
    burst(pos + Vector2(0, 40), Color(1, 0.92, 0.5), 8, 90, 6, -280, 1.0, "circle")

func spawn_buff_fx(pos: Vector2, col := Color(0.55, 0.85, 1)):
    spawn_fx("buff", pos, col, Color.WHITE, 1.0, 0.65, Vector2.ZERO, "", "star")
    burst(pos + Vector2(0, 30), col, 12, 120, 7, -260, 0.8, "star")

func spawn_proj(from: Vector2, pos: Vector2, col: Color, col2: Color, shape: String, dur := 0.2):
    spawn_fx("proj", pos, col, col2, 1.0, dur, from, "", shape)

func draw_fx():
    for f in fx:
        var p = clamp(float(f["t"]) / float(f["dur"]), 0.0, 1.0)
        var ease = 1.0 - pow(1.0 - p, 2.0)
        var a = pow(1.0 - p, 0.65)
        var pos: Vector2 = f["pos"]
        var col: Color = f["col"]
        var col2: Color = f["col2"]
        var sc: float = f["scale"]
        var r = 96.0 * sc * (0.35 + 0.65 * ease)
        var seed: float = f["seed"]
        match str(f["kind"]):
            "screen_flash":
                draw_rect(Rect2(0, 0, 720, 1280), Color(col, 0.26 * a))
            "proj":
                var cur: Vector2 = f["from"].lerp(pos, ease) + Vector2(0, -sin(ease * PI) * 46.0)
                var dir = (pos - f["from"]).normalized()
                draw_circle(cur, 26, Color(col, 0.3 * a + 0.2))
                match str(f["shape"]):
                    "leaf", "feather":
                        draw_colored_polygon(leaf_pts(cur, 34, dir.angle()), Color(col, a))
                        draw_line(cur - dir * 40, cur - dir * 8, Color(col2, a), 4)
                    "flame":
                        draw_colored_polygon(PackedVector2Array([cur + Vector2(0, -34), cur + Vector2(20, 16), cur + Vector2(0, 26), cur + Vector2(-20, 16)]), Color(col, a))
                        draw_circle(cur, 11, Color(col2, a))
                    "drop":
                        draw_circle(cur, 17, Color(col, a))
                        draw_circle(cur + Vector2(-5, -6), 6, Color(1, 1, 1, 0.85 * a))
                    "star":
                        draw_colored_polygon(star_pts(cur, 30, 12, 4, t * 9.0), Color(col, a))
                        draw_circle(cur, 8, Color(col2, a))
                    "shard":
                        draw_colored_polygon(PackedVector2Array([cur + Vector2(0, -28), cur + Vector2(18, 18), cur + Vector2(-18, 18)]), Color(col, a))
                    _:
                        draw_circle(cur, 18, Color(col, a))
                        draw_circle(cur, 9, Color(col2, a))
            "hero_arc", "double_arc":
                var sets = 2 if f["kind"] == "double_arc" else 1
                for si in range(sets):
                    var c = pos + Vector2((si * 2 - 1) * 34 * sc, si * -18)
                    for k in range(3):
                        var a0 = lerpf(-2.5, -0.25, clamp(ease * 1.3 - k * 0.1 - si * 0.12, 0.0, 1.0))
                        draw_arc(c, r - k * 24 * sc, a0, a0 + 1.25, 30, Color(col, 0.95 * a), (15 - k * 3) * sc)
                        draw_arc(c, r - k * 24 * sc, a0, a0 + 1.25, 30, Color(1, 1, 1, 0.95 * a), 4.5 * sc)
                var sd2 = Vector2(0.72, 0.72)
                draw_line(pos - sd2 * r * 1.15, pos + sd2 * r * 1.15, Color(col, 0.9 * a), 17 * sc * a + 4)
                draw_line(pos - sd2 * r * 1.15, pos + sd2 * r * 1.15, Color(1, 1, 1, 0.95 * a), 6 * sc)
                draw_colored_polygon(star_pts(pos, 26 * sc * a + 6, 10 * sc, 4, t * 6.0), Color(col2, a))
            "knight_cross":
                var rot = lerpf(-0.5, 0.12, ease)
                for ang in [rot, rot + PI / 2.0]:
                    var d = Vector2(cos(ang), sin(ang))
                    draw_line(pos - d * r * 1.25, pos + d * r * 1.25, Color(col, 0.95 * a), 20 * sc * a + 4)
                    draw_line(pos - d * r * 1.25, pos + d * r * 1.25, Color(1, 1, 1, 0.95 * a), 6 * sc)
                draw_arc(pos, r * 0.92, 0, TAU, 44, Color(col, 0.8 * a), 6 * sc)
                draw_colored_polygon(star_pts(pos, 30 * sc, 12 * sc, 4, 0.4), Color(col2, a))
            "mage_star":
                draw_colored_polygon(star_pts(pos, r * 1.15, r * 0.42, 8, t * 3.2 + seed), Color(col, 0.88 * a))
                draw_colored_polygon(star_pts(pos, r * 0.62, r * 0.26, 8, -t * 4.5), Color(col2, 0.95 * a))
                draw_arc(pos, r * 1.18, t * 2.0, t * 2.0 + PI * 1.5, 40, Color(col, 0.8 * a), 7 * sc)
                draw_circle(pos, 13 * sc, Color.WHITE if a > 0.4 else Color(1, 1, 1, a))
            "priest_seal", "elem_light":
                var pillar_h = (340.0 if f["kind"] == "elem_light" else 230.0) * sc
                for i in range(3):
                    var w = (86.0 - i * 22.0) * sc
                    draw_rect(Rect2(pos.x - w / 2, pos.y - pillar_h, w, pillar_h), Color(col, (0.16 + i * 0.13) * a))
                draw_arc(pos, r, t * 1.8, t * 1.8 + TAU, 48, Color(col, 0.95 * a), 7 * sc)
                draw_arc(pos, r * 0.72, -t * 2.6, -t * 2.6 + TAU, 44, Color(col2, 0.9 * a), 4.5 * sc)
                for i in range(12):
                    var ang = TAU * i / 12.0 + t * 1.8
                    var d = Vector2(cos(ang), sin(ang))
                    draw_line(pos + d * r * 0.82, pos + d * r * 1.02, Color(col, a), 5 * sc)
                draw_polyline(star_pts(pos, r * 0.66, r * 0.66, 5, -PI / 2.0 + t * 0.8) + PackedVector2Array([star_pts(pos, r * 0.66, r * 0.66, 5, -PI / 2.0 + t * 0.8)[0]]), Color(col2, 0.85 * a), 3.5 * sc)
                draw_line(pos + Vector2(0, -34 * sc), pos + Vector2(0, 34 * sc), Color(1, 1, 1, a), 9 * sc)
                draw_line(pos + Vector2(-24 * sc, -8 * sc), pos + Vector2(24 * sc, -8 * sc), Color(1, 1, 1, a), 9 * sc)
            "thief_shadow", "shadow_x":
                if str(f["sprite_key"]) != "" and f["kind"] == "thief_shadow":
                    sprite(str(f["sprite_key"]), pos + Vector2(-56 * sc, 108 * sc), 172 * sc, Color(0.25, 0.15, 0.5, 0.4 * a), true)
                    sprite(str(f["sprite_key"]), pos + Vector2(30 * sc, 108 * sc), 172 * sc, Color(0.25, 0.15, 0.5, 0.25 * a), true)
                if f["kind"] == "shadow_x":
                    for sgn in [1.0, -1.0]:
                        var d = Vector2(0.72, 0.72 * sgn)
                        draw_line(pos - d * r * 1.2, pos + d * r * 1.2, Color(col2, 0.9 * a), 24 * sc * a + 5)
                        draw_line(pos - d * r * 1.2, pos + d * r * 1.2, Color(col, 0.95 * a), 9 * sc)
                else:
                    for k in range(3):
                        var off = Vector2((k - 1) * 42 * sc, (1 - k) * 30 * sc)
                        var d = Vector2(0.66, 0.75)
                        var grow = clamp(ease * 1.4 - k * 0.12, 0.0, 1.0)
                        draw_line(pos + off - d * r * grow, pos + off + d * r * grow, Color(col2, 0.88 * a), 21 * sc * a + 5)
                        draw_line(pos + off - d * r * grow, pos + off + d * r * grow, Color(col, 0.97 * a), 8 * sc)
                draw_arc(pos, r * 0.55, -t * 5.0, -t * 5.0 + PI * 1.4, 32, Color(col, 0.75 * a), 6 * sc)
            "hunter_arrow":
                var tip = pos + Vector2(16, 0)
                var tail = tip + Vector2(-r * 1.7, -r * 0.72) * (0.4 + 0.6 * ease)
                draw_line(tail, tip, Color(0.55, 0.38, 0.2, a), 8 * sc)
                draw_colored_polygon(PackedVector2Array([tip + Vector2(30 * sc, 8 * sc), tip + Vector2(-16 * sc, -16 * sc), tip + Vector2(-8 * sc, 14 * sc)]), Color(col2, a))
                for sgn in [1.0, -1.0]:
                    draw_colored_polygon(leaf_pts(tail + Vector2(8, 6 * sgn), 30 * sc, -0.42 + sgn * 0.65), Color(col, 0.92 * a))
                draw_arc(pos, r * 0.62, 0, TAU, 40, Color(col, 0.85 * a), 6 * sc)
                for i in range(6):
                    var ang = TAU * i / 6.0 + t * 2.4
                    draw_colored_polygon(leaf_pts(pos + Vector2(cos(ang), sin(ang)) * r * 0.85, 20 * sc, ang + 0.7), Color(col, 0.85 * a))
            "barn_earth", "elem_earth":
                var base = pos + Vector2(0, 92 * sc)
                for i in range(7):
                    var x = (i - 3) * 34.0 * sc
                    var h = (120.0 - abs(i - 3) * 18.0) * sc * ease
                    draw_colored_polygon(PackedVector2Array([base + Vector2(x - 24 * sc, 0), base + Vector2(x + sin(seed + i) * 10.0, -h), base + Vector2(x + 24 * sc, 0)]), Color(col.darkened(0.12 * abs(i - 3)), 0.95 * a))
                    draw_line(base + Vector2(x, -h), base + Vector2(x + 8 * sc, -h * 0.4), Color(col2, 0.8 * a), 4 * sc)
                for i in range(5):
                    var ang = PI * (0.12 + i * 0.19)
                    var d = Vector2(cos(ang), sin(ang) * 0.32)
                    var pts := PackedVector2Array()
                    for k2 in range(4):
                        pts.append(base + d * (k2 * 42.0 * sc * ease) + Vector2(sin(seed + i * 7 + k2 * 3) * 9.0, 0))
                    draw_polyline(pts, Color(0.32, 0.2, 0.12, 0.9 * a), 6 * sc)
                draw_set_transform(base, 0, Vector2(1, 0.3))
                draw_arc(Vector2.ZERO, r * 1.25, 0, TAU, 44, Color(col, 0.8 * a), 8 * sc)
                draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
            "yun_ripple", "elem_water":
                if f["kind"] == "elem_water":
                    for i in range(6):
                        var x = (i - 2.5) * 36.0 * sc
                        var h = (170.0 - abs(i - 2.5) * 26.0) * sc * ease
                        var base2 = pos + Vector2(x, 96 * sc)
                        draw_colored_polygon(PackedVector2Array([base2 + Vector2(-20 * sc, 0), base2 + Vector2(sin(seed + i * 2.0) * 8.0, -h), base2 + Vector2(20 * sc, 0)]), Color(col, 0.82 * a))
                        draw_line(base2 + Vector2(0, -h), base2 + Vector2(6 * sc, -h * 0.35), Color(1, 1, 1, 0.9 * a), 4 * sc)
                draw_circle(pos, r * 0.62, Color(col, 0.18 * a))
                for k in range(3):
                    var rr = r * (0.45 + k * 0.34) * (0.5 + 0.5 * ease)
                    draw_set_transform(pos + Vector2(0, 84 * sc), 0, Vector2(1, 0.32))
                    draw_arc(Vector2.ZERO, rr, 0, TAU, 44, Color(col, (0.9 - k * 0.22) * a), 7 * sc)
                    draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
                for i in range(8):
                    var ang = TAU * i / 8.0 + seed
                    var dp = pos + Vector2(cos(ang) * r * 0.9, sin(ang) * r * 0.35 - ease * 66.0 * sc)
                    draw_circle(dp, 9 * sc, Color(col2, 0.9 * a))
                    draw_circle(dp + Vector2(-3, -3), 3.5 * sc, Color(1, 1, 1, a))
            "lina_fire", "elem_fire":
                var tall = (330.0 if f["kind"] == "elem_fire" else 240.0) * sc
                var base3 = pos + Vector2(0, 96 * sc)
                var layers = [[1.0, Color(0.92, 0.25, 0.08)], [0.72, Color(1, 0.5, 0.12)], [0.46, Color(1, 0.82, 0.3)]]
                for li in range(layers.size()):
                    var fc: Color = layers[li][1]
                    for tongue in range(5):
                        var tx = (tongue - 2) * 38.0 * sc * float(layers[li][0])
                        var w = 44.0 * sc * float(layers[li][0]) * (0.55 + 0.45 * ease)
                        var h = tall * (0.6 + 0.4 * ease) * (1.0 - li * 0.16) * (1.0 - abs(tongue - 2) * 0.17)
                        var sway = sin(t * 13.0 + li * 1.7 + tongue * 2.3 + seed) * 18.0 * sc
                        draw_colored_polygon(PackedVector2Array([base3 + Vector2(tx - w, 0), base3 + Vector2(tx - w * 0.5, -h * 0.42), base3 + Vector2(tx + sway, -h), base3 + Vector2(tx + w * 0.5, -h * 0.42), base3 + Vector2(tx + w, 0)]), Color(fc, 0.72 * a))
                draw_arc(pos, r * 1.08, 0, TAU, 44, Color(col, 0.85 * a), 9 * sc)
                draw_circle(pos, 30 * sc * a + 6, Color(1, 0.95, 0.75, 0.9 * a))
            "fei_feather":
                for i in range(3):
                    var ang = -0.85 + i * 0.55 + ease * 0.35
                    var c = pos + Vector2(cos(ang), sin(ang)) * r * 0.55
                    draw_colored_polygon(leaf_pts(c, 62 * sc, ang + PI / 2.0), Color(col, 0.92 * a))
                    draw_line(c - Vector2(cos(ang + PI / 2.0), sin(ang + PI / 2.0)) * 52 * sc, c + Vector2(cos(ang + PI / 2.0), sin(ang + PI / 2.0)) * 52 * sc, Color(col2, a), 4 * sc)
                draw_arc(pos, r * 0.8, t * 3.0, t * 3.0 + PI * 1.45, 40, Color(col, 0.8 * a), 6 * sc)
            "yaya_claw":
                for k in range(3):
                    var off = Vector2((k - 1) * 46 * sc, (1 - k) * 34 * sc)
                    var d = Vector2(0.66, 0.75)
                    var grow = clamp(ease * 1.4 - k * 0.12, 0.0, 1.0)
                    draw_line(pos + off - d * r * 0.92 * grow, pos + off + d * r * 0.92 * grow, Color(col, 0.96 * a), 19 * sc * a + 5)
                    draw_line(pos + off - d * r * 0.92 * grow, pos + off + d * r * 0.92 * grow, Color(1, 1, 1, 0.92 * a), 6 * sc)
                var paw = pos + Vector2(58 * sc, 66 * sc)
                draw_ellipse(paw, Vector2(27, 21) * sc, Color(col, 0.85 * a))
                for i in range(4):
                    draw_circle(paw + Vector2((i - 1.5) * 21.0 * sc, -27 * sc - (6.0 if i in [1, 2] else 0.0)), 10.5 * sc, Color(col, 0.85 * a))
            "elem_wind", "whirl":
                for k in range(4):
                    var rr = r * (0.4 + k * 0.24)
                    var a0 = t * (6.0 - k) + k * 1.4 + seed
                    draw_arc(pos, rr, a0, a0 + PI * 1.25, 40, Color(col, (0.95 - k * 0.16) * a), (13 - k * 2) * sc)
                for i in range(7):
                    var ang = t * 5.0 + TAU * i / 7.0
                    draw_colored_polygon(leaf_pts(pos + Vector2(cos(ang), sin(ang) * 0.8) * r * 1.02, 24 * sc, ang + 1.2), Color(col2, 0.9 * a))
            "elem_dark":
                for k in range(4):
                    var rr = r * (1.12 - k * 0.24) * (1.08 - 0.25 * ease)
                    var a0 = -t * (4.5 + k * 1.3) + k * 1.1
                    draw_arc(pos, rr, a0, a0 + PI * 1.35, 42, Color(col2, 0.88 * a), (16 - k * 2) * sc)
                    draw_arc(pos, rr, a0, a0 + PI * 1.35, 42, Color(col, 0.9 * a), 6 * sc)
                draw_circle(pos, 34 * sc * (0.6 + 0.4 * ease), Color(0.08, 0.04, 0.18, 0.92 * a))
                draw_arc(pos, 40 * sc, t * 7.0, t * 7.0 + PI * 1.6, 36, Color(col, a), 6 * sc)
            "elem_thunder":
                var top = pos + Vector2(sin(seed) * 60.0, -540 * sc)
                var pts := PackedVector2Array()
                for i in range(8):
                    var pp = float(i) / 7.0
                    pts.append(top.lerp(pos, pp) + Vector2(sin(seed * 3.0 + i * 2.7) * 44.0 * sc * (1.0 - pp), 0))
                draw_polyline(pts, Color(col, 0.55 * a), 17 * sc)
                draw_polyline(pts, Color(1, 1, 1, 0.98 * a), 6 * sc)
                for b in range(3):
                    var bp = pts[2 + b * 2]
                    var sgn = 1.0 if b % 2 == 0 else -1.0
                    draw_polyline(PackedVector2Array([bp, bp + Vector2(sgn * 62 * sc, 52 * sc), bp + Vector2(sgn * 34 * sc, 104 * sc)]), Color(col, 0.9 * a), 5 * sc)
                draw_circle(pos, 52 * sc * a + 8, Color(1, 0.97, 0.7, 0.75 * a))
                draw_arc(pos, r, 0, TAU, 44, Color(col, 0.85 * a), 7 * sc)
            "heal", "revive":
                if f["kind"] == "revive":
                    for i in range(3):
                        var w = (92.0 - i * 24.0) * sc
                        draw_rect(Rect2(pos.x - w / 2, pos.y - 330 * sc, w, 330 * sc), Color(col2, (0.15 + i * 0.13) * a))
                    for i in range(5):
                        var fp = pos + Vector2(sin(seed + i * 2.4) * 74.0 * sc, -240.0 * sc + ease * 230.0 * sc + i * 16.0)
                        draw_colored_polygon(leaf_pts(fp, 26 * sc, 0.9 + sin(t * 4.0 + i) * 0.5), Color(1, 1, 1, 0.92 * a))
                draw_set_transform(pos + Vector2(0, 88 * sc), 0, Vector2(1, 0.3))
                draw_arc(Vector2.ZERO, r * 0.85, 0, TAU, 44, Color(col, 0.9 * a), 7 * sc)
                draw_arc(Vector2.ZERO, r * 0.58, t * 2.2, t * 2.2 + PI * 1.6, 40, Color(col2, 0.9 * a), 5 * sc)
                draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
                draw_line(pos + Vector2(0, -52 * sc), pos + Vector2(0, 20 * sc), Color(col, 0.95 * a), 13 * sc)
                draw_line(pos + Vector2(-28 * sc, -30 * sc), pos + Vector2(28 * sc, -30 * sc), Color(col, 0.95 * a), 13 * sc)
                for i in range(9):
                    var mp = pos + Vector2(sin(seed + i * 2.9) * 72.0 * sc, 70.0 * sc - ease * (150.0 + (i % 3) * 46.0) * sc)
                    draw_colored_polygon(star_pts(mp, 13 * sc, 5 * sc, 4, t * 5.0 + i), Color(col2, 0.92 * a))
            "buff":
                var shield = PackedVector2Array([pos + Vector2(0, -96 * sc), pos + Vector2(66 * sc, -66 * sc), pos + Vector2(66 * sc, 18 * sc), pos + Vector2(0, 92 * sc), pos + Vector2(-66 * sc, 18 * sc), pos + Vector2(-66 * sc, -66 * sc)])
                draw_colored_polygon(shield, Color(col, 0.28 * a))
                draw_polyline(shield + PackedVector2Array([shield[0]]), Color(col, 0.95 * a), 7 * sc)
                for i in range(2):
                    var cy = 26.0 * sc - i * 44.0 * sc - ease * 22.0 * sc
                    draw_polyline(PackedVector2Array([pos + Vector2(-32 * sc, cy), pos + Vector2(0, cy - 30 * sc), pos + Vector2(32 * sc, cy)]), Color(1, 1, 1, 0.95 * a), 9 * sc)
            "arrows_rain":
                for i in range(20):
                    var x = 46.0 + fmod(seed * 37.0 + i * 173.0, 628.0)
                    var y = -60.0 + fmod(i * 211.0 + ease * 980.0, 900.0)
                    var tip = Vector2(x, y)
                    var tail = tip + Vector2(-34, -86)
                    draw_line(tail, tip, Color(0.55, 0.38, 0.2, 0.92 * a), 6)
                    draw_colored_polygon(PackedVector2Array([tip + Vector2(8, 22), tip + Vector2(-13, -8), tip + Vector2(13, -4)]), Color(col2, a))
                    draw_colored_polygon(leaf_pts(tail + Vector2(-4, -4), 19, -1.9), Color(col, 0.9 * a))
            "steal":
                for i in range(7):
                    var pp = clamp(ease * 1.25 - i * 0.05, 0.0, 1.0)
                    var cp = pos.lerp(f["from"], pp) + Vector2(0, -sin(pp * PI) * 130.0 - i * 7.0)
                    draw_circle(cp, 17 * sc, Color(1, 0.85, 0.3, a))
                    draw_arc(cp, 10.5 * sc, 0, TAU, 18, Color(0.85, 0.6, 0.15, a), 3)
                    label("G", cp + Vector2(-10, 8), 22, Color(0.6, 0.42, 0.1, a), HORIZONTAL_ALIGNMENT_CENTER, 20)
        if str(f["label"]) != "":
            nameplate(pos + Vector2(0, 132 * sc), str(f["label"]), 27)

# ---------- 主迴圈 ----------
func obstacles() -> Array:
    if obs_stage == stage() and not obs_cache.is_empty():
        return obs_cache
    var rng := RandomNumberGenerator.new()
    rng.seed = 12345 + stage() * 997
    var out := []
    var kinds := ["house", "tree", "tree", "rock", "pond", "stall", "house", "tree"]
    var guard := 0
    while out.size() < 52 and guard < 600:
        guard += 1
        var pos := Vector2(rng.randf_range(180, WORLD.x - 180), rng.randf_range(420, WORLD.y - 220))
        if abs(pos.x - 1080) < 230: continue  # 中央大道留空
        if abs(pos.y - 1700) < 150 or abs(pos.y - 2600) < 150: continue  # 橫向道路
        var bad := false
        for q in [SPAWN, BOSS_POS] + NPC_POS + LM_POS:
            if pos.distance_to(q) < 330: bad = true
        for o in out:
            if pos.distance_to(o["pos"]) < 300: bad = true
        if bad: continue
        out.append({"kind": kinds[out.size() % kinds.size()], "pos": pos, "seed": rng.randf()})
    obs_cache = out
    obs_stage = stage()
    return out

func collides(pos: Vector2) -> bool:
    if pos.x < 70 or pos.x > WORLD.x - 70 or pos.y < 330 or pos.y > WORLD.y - 80:
        return true
    for o in obstacles():
        var q: Vector2 = o["pos"]
        match o["kind"]:
            "house":
                if Rect2(q.x - 130, q.y - 95, 260, 125).has_point(pos): return true
            "stall":
                if Rect2(q.x - 105, q.y - 70, 210, 95).has_point(pos): return true
            "pond":
                var d = (pos - q) / Vector2(185, 95)
                if d.length() < 1.0: return true
            "tree":
                if pos.distance_to(q + Vector2(0, -10)) < 62: return true
            "rock":
                if pos.distance_to(q) < 78: return true
    for q in NPC_POS + LM_POS:
        if pos.distance_to(q) < 58: return true
    if pos.distance_to(BOSS_POS) < 95: return true
    return false

func try_move(delta: Vector2) -> Vector2:
    var np := hero_pos
    var cand := Vector2(hero_pos.x + delta.x, hero_pos.y)
    if not collides(cand): np.x = cand.x
    cand = Vector2(np.x, hero_pos.y + delta.y)
    if not collides(cand): np.y = cand.y
    return np

func begin_transition(to: String, text: String, pages: Array = []):
    trans_t = 0.0
    trans_dur = 1.0 if to == "battle" else 0.8
    trans_to = to
    trans_text = text
    trans_pages = pages
    trans_mid = false
    joy = Vector2.ZERO
    joy_active = false
    hero_vel = Vector2.ZERO
    if to == "battle":
        sfx("whoosh", -4, 0.8)

func trail_pos(dist: float) -> Vector2:
    if trail.is_empty():
        return hero_pos
    var acc := 0.0
    var prev: Vector2 = hero_pos
    for p in trail:
        var seg = prev.distance_to(p)
        if acc + seg >= dist:
            return prev.lerp(p, (dist - acc) / max(seg, 0.001))
        acc += seg
        prev = p
    return prev

func _process(d):
    t += d
    enc_cool = max(0, enc_cool - d)
    # 命中頓幀：世界短暫凍結，操作感的關鍵
    var ed = d
    if hitstop_t > 0:
        hitstop_t -= d
        ed = d * 0.08
    # 按鈕按壓 / 對話打字機 / 受傷紅暈
    if not btn_press.is_empty():
        btn_press["t"] = float(btn_press.get("t", 0.0)) + d
        if float(btn_press["t"]) > 0.3:
            btn_press = {}
    hurt_vig_t = max(0, hurt_vig_t - d)
    if not dialog_pages.is_empty():
        var page = str(dialog_pages[0])
        if dialog_page_ref != page:
            dialog_page_ref = page
            dialog_chars = 0.0
        if dialog_chars < page.length():
            var before = int(dialog_chars)
            dialog_chars += d * 58.0
            if int(dialog_chars) / 4 != before / 4:
                sfx("blip", -20, randf_range(0.92, 1.1))
    # 粒子（物件池回收，不每幀 filter 配置新陣列）
    var pi := parts.size() - 1
    while pi >= 0:
        var p = parts[pi]
        p["t"] = float(p["t"]) + ed
        p["vel"] = p["vel"] + Vector2(0, float(p["grav"])) * ed
        p["pos"] = p["pos"] + p["vel"] * ed
        p["rot"] = float(p.get("rot", 0.0)) + ed * 6.0
        if float(p["t"]) >= float(p["life"]):
            parts.remove_at(pi)
            if parts_pool.size() < PARTS_MAX:
                parts_pool.append(p)
        pi -= 1
    # 特效計時 + 投射物拖尾
    var fi := fx.size() - 1
    while fi >= 0:
        var f = fx[fi]
        f["t"] = float(f["t"]) + ed
        if f["kind"] == "proj" and float(f["t"]) < float(f["dur"]):
            var pp = clamp(float(f["t"]) / float(f["dur"]), 0.0, 1.0)
            var cur: Vector2 = f["from"].lerp(f["pos"], pp) + Vector2(0, -sin(pp * PI) * 46.0)
            burst(cur, f["col"], 2, 36, 6, 30, 0.32, str(f.get("shape", "circle")))
        if float(f["t"]) >= float(f["dur"]):
            fx.remove_at(fi)
        fi -= 1
    # 每 30 秒自動存檔（閃退重進接續）
    if state in ["map", "battle"] and not G.is_empty() and G.has("party"):
        autosave_t += d
        if autosave_t >= 30.0:
            autosave_t = 0.0
            save_game(true)
    # 敵人閃白/擊退/死亡/血條殘影
    for e in enemies:
        e["flash"] = max(0.0, float(e.get("flash", 0)) - ed)
        e["kx"] = lerpf(float(e.get("kx", 0)), 0.0, 1.0 - exp(-ed * 9.0))
        if int(e["hp"]) <= 0 and float(e.get("death_t", -1)) >= 0:
            e["death_t"] = float(e["death_t"]) + ed
        var disp = float(e.get("disp_hp", e["hp"]))
        e["disp_hp"] = move_toward(disp, float(maxi(int(e["hp"]), 0)), ed * float(e["maxhp"]) * 0.85)
    for idx in actor_flash.keys():
        actor_flash[idx] = max(0.0, float(actor_flash[idx]) - ed)
        if float(actor_flash[idx]) <= 0.0:
            actor_flash.erase(idx)
    # 轉場
    if trans_t >= 0:
        trans_t += d
        if trans_t >= trans_dur * 0.5 and not trans_mid:
            trans_mid = true
            state = trans_to
            trim_tex_cache()  # 場景切換釋放上一場景紋理（地圖 props/NPC、舊背景、舊怪物）
            sfx("thump", -10, 1.15)
            if trans_to == "battle":
                win_started = false
                member_disp = []
                for m in party():
                    member_disp.append(float(m["hp"]))
                begin_ally_turns()
            elif trans_to == "map" or trans_to == "ending":
                play_music("bgm_town")
                enc_cool = 2.5
                cam_init = false
                if not trans_pages.is_empty():
                    show_dialog(trans_pages)
        if trans_t >= trans_dur:
            trans_t = -1.0
            trans_pages = []
    # ---- 移動：類比搖桿 + 加減速 + 碰撞滑動 ----
    hero_moving = false
    var input_vec := Vector2.ZERO
    if trans_t < 0 and state == "map" and dialog_pages.is_empty() and overlay == "":
        input_vec = joy
        if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A): input_vec.x -= 1
        if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D): input_vec.x += 1
        if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W): input_vec.y -= 1
        if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S): input_vec.y += 1
        if input_vec.length() > 1.0:
            input_vec = input_vec.normalized()
        var mag = input_vec.length()
        if mag < 0.12:
            input_vec = Vector2.ZERO
            mag = 0.0
        else:
            # 死區重映射 + 曲線：輕推慢走、推滿全速
            var m2 = (mag - 0.12) / 0.88
            input_vec = input_vec.normalized() * pow(m2, 1.25)
    var target_vel = input_vec * MAX_SPEED
    var rate = 2400.0 if input_vec != Vector2.ZERO else 3000.0
    hero_vel = hero_vel.move_toward(target_vel, rate * d)
    if hero_vel.length() > 6.0 and state == "map" and trans_t < 0:
        if abs(hero_vel.x) > 42.0:
            hero_dir = sign(hero_vel.x)
        var before_pos = hero_pos
        var np = try_move(hero_vel * d)
        var moved = np.distance_to(before_pos)
        # 撞牆時把被擋方向的速度吃掉，沿牆滑動不黏
        if abs(np.x - before_pos.x) < abs(hero_vel.x) * d * 0.4:
            hero_vel.x *= 0.25
        if abs(np.y - before_pos.y) < abs(hero_vel.y) * d * 0.4:
            hero_vel.y *= 0.25
        hero_pos = np
        if moved > 0.4:
            hero_moving = true
            var spd_ratio = clamp(hero_vel.length() / MAX_SPEED, 0.0, 1.0)
            walk_t += d * lerpf(6.0, 13.5, spd_ratio)
            # 腳步聲跟步伐相位同步 + 落地塵土
            if int(walk_t / PI) != int(last_step_phase / PI):
                step_side = not step_side
                sfx("step1" if step_side else "step2", lerpf(-24.0, -13.0, spd_ratio), randf_range(0.92, 1.08))
                if spd_ratio > 0.55:
                    dust(hero_pos + Vector2(randf_range(-10, 10), 2), 2)
            last_step_phase = walk_t
            step_acc += moved
            if trail.is_empty() or trail[0].distance_to(hero_pos) > 9:
                trail.push_front(hero_pos)
                if trail.size() > 260: trail.pop_back()
            if step_acc > 460 and enc_cool <= 0 and dialog_pages.is_empty() and overlay == "":
                step_acc = 0
                if randf() < 0.4:
                    start_battle(false)
    else:
        hero_vel = hero_vel.move_toward(Vector2.ZERO, 3000.0 * d)
    # 跟隨者：沿軌跡弧長取點 + 平滑插值（不再跳格）
    var n_party = party().size() if state != "title" and state != "create" else 0
    while follower_pos.size() < maxi(n_party - 1, 0):
        follower_pos.append(hero_pos)
        follower_dir.append(1.0)
    for j in range(follower_pos.size()):
        var want = trail_pos(150.0 + j * 108.0)
        var old: Vector2 = follower_pos[j]
        var np2 = old.lerp(want, 1.0 - exp(-d * 7.0))
        if abs(np2.x - old.x) > 0.6:
            follower_dir[j] = sign(np2.x - old.x)
        follower_pos[j] = np2
    var ywant = trail_pos(92.0) + Vector2(46.0 * hero_dir, 16)
    if yaya_pos == Vector2.ZERO:
        yaya_pos = ywant
    var yold = yaya_pos
    yaya_pos = yaya_pos.lerp(ywant, 1.0 - exp(-d * 6.0))
    if abs(yaya_pos.x - yold.x) > 0.5:
        yaya_dir = sign(yaya_pos.x - yold.x)
    # ---- 鏡頭：平滑跟隨 + 速度前瞻 ----
    var cam_target = Vector2(
        clamp(hero_pos.x + hero_vel.x * 0.16 - 360, 0, WORLD.x - 720),
        clamp(hero_pos.y + hero_vel.y * 0.13 - 700, 0, WORLD.y - 1280))
    if not cam_init or cam.distance_to(cam_target) > 900:
        cam = cam_target
        cam_init = true
    else:
        cam = cam.lerp(cam_target, 1.0 - exp(-d * 5.2))
    shake = max(0, shake - d)
    trauma = max(0.0, trauma - d * 2.6)
    for f in floats:
        f.t += ed
    floats = floats.filter(func(f): return f.t < 1.05)
    queue_redraw()

func _draw():
    btns = []
    match state:
        "title": draw_title()
        "create": draw_create()
        "map": draw_map()
        "battle": draw_battle()
        "ending": draw_ending()
        "gallery": draw_gallery()
    draw_fx()
    if overlay != "":
        draw_overlay()
    if not dialog_pages.is_empty():
        draw_dialog()
    for p in parts:
        var pa = clamp(1.0 - float(p["t"]) / float(p["life"]), 0.0, 1.0)
        var pc: Color = p["col"]
        var pcol = Color(pc, pc.a * pa)
        var psz = float(p["size"]) * (0.5 + 0.5 * pa)
        var ppos: Vector2 = p["pos"]
        match str(p.get("shape", "circle")):
            "spark":
                var dir: Vector2 = p["vel"].normalized() if p["vel"].length() > 1.0 else Vector2.RIGHT
                draw_line(ppos - dir * psz * 1.9, ppos + dir * psz * 1.9, pcol, maxf(2.0, psz * 0.45))
            "star":
                draw_colored_polygon(star_pts(ppos, psz * 1.7, psz * 0.62, 4, float(p.get("rot", 0.0))), pcol)
            "leaf":
                draw_colored_polygon(leaf_pts(ppos, psz * 1.9, float(p.get("rot", 0.0))), pcol)
            "shard":
                var ra = float(p.get("rot", 0.0))
                draw_colored_polygon(PackedVector2Array([ppos + Vector2(0, -psz * 1.7).rotated(ra), ppos + Vector2(psz, psz).rotated(ra), ppos + Vector2(-psz, psz).rotated(ra)]), pcol)
            "flame":
                draw_colored_polygon(PackedVector2Array([ppos + Vector2(0, -psz * 2.1), ppos + Vector2(psz * 0.95, psz * 0.7), ppos + Vector2(0, psz * 1.15), ppos + Vector2(-psz * 0.95, psz * 0.7)]), pcol)
            "drop":
                draw_colored_polygon(PackedVector2Array([ppos + Vector2(0, -psz * 1.8), ppos + Vector2(psz * 0.9, psz * 0.55), ppos + Vector2(0, psz * 1.2), ppos + Vector2(-psz * 0.9, psz * 0.55)]), pcol)
            "coin":
                draw_circle(ppos, psz, pcol)
                draw_arc(ppos, psz * 0.62, 0, TAU, 18, Color(0.85, 0.6, 0.15, pa), 2.5)
            "feather":
                draw_colored_polygon(leaf_pts(ppos, psz * 2.2, float(p.get("rot", 0.0))), pcol)
                draw_line(ppos - Vector2(cos(float(p.get("rot", 0.0))), sin(float(p.get("rot", 0.0)))) * psz * 1.6, ppos + Vector2(cos(float(p.get("rot", 0.0))), sin(float(p.get("rot", 0.0)))) * psz * 1.6, Color(1, 1, 1, 0.7 * pa), 2.0)
            _:
                draw_circle(ppos, psz, pcol)
    for f in floats:
        var ft = float(f.t)
        var pop = 1.0 + 0.85 * exp(-ft * 11.0) * cos(ft * 22.0)
        var base = 62.0 if f.get("big", false) else 48.0
        var rise = 118.0 * (1.0 - pow(1.0 - clamp(ft / 0.75, 0.0, 1.0), 3.0))
        var alpha = clamp(1.0 - max(0.0, ft - 0.72) / 0.33, 0.0, 1.0)
        var fpos = f.pos + Vector2(0, -rise)
        label(f.text, fpos, int(base * pop), Color(f.color, alpha), HORIZONTAL_ALIGNMENT_CENTER, 460, 8)
    if trans_t >= 0:
        draw_transition()

func draw_title():
    draw_texture_rect(get_tex("bg_title"), Rect2(0, 0, 720, 1280), false)
    for i in range(24):
        draw_rect(Rect2(0, 720 + i * 24, 720, 24), Color(0.05, 0.08, 0.16, 0.66 * float(i) / 23.0))
    label("勇者傳說", Vector2(0, 905), 104, Color(1, 0.92, 0.72), HORIZONTAL_ALIGNMENT_CENTER, 720, 10)
    label("～ 羈絆之光 ～", Vector2(0, 968), 42, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 720, 6)
    label("台灣環島17站・完整版", Vector2(0, 1018), 30, Color(1, 0.9, 0.55), HORIZONTAL_ALIGNMENT_CENTER, 720, 5)
    if has_save():
        var cont_txt = "▶  繼續冒險"
        if not save_peek.is_empty() and not D.is_empty():
            var ps = clampi(int(save_peek.get("stage", 0)), 0, D["TW"].size() - 1)
            cont_txt = "▶ 繼續冒險（%s）" % str(city(ps)["n"])
        add_btn(Rect2(120, 1026, 480, 80), "continue", cont_txt, 38)
        add_btn(Rect2(150, 1118, 420, 80), "new", "新的冒險", 40)
    else:
        add_btn(Rect2(150, 1046, 420, 88), "new", "▶  開始冒險", 44)
    add_btn(Rect2(110, 1210, 240, 56), "toggle_music", "♪ 音樂：" + ("開" if music_on else "關"), 28)
    add_btn(Rect2(370, 1210, 240, 56), "toggle_sfx", "音效：" + ("開" if sfx_on else "關"), 28)
    if not audio_unlocked:
        panel(Rect2(190, 28, 340, 54), Color(0.07, 0.11, 0.24, 0.85), GOLD, 27)
        label("♪ 點一下畫面開啟音樂", Vector2(190, 64), 27, Color(1, 0.95, 0.7), HORIZONTAL_ALIGNMENT_CENTER, 340)

func draw_create():
    draw_texture_rect(get_tex("bg_title"), Rect2(0, 0, 720, 1280), false)
    draw_rect(Rect2(0, 0, 720, 1280), Color(0.04, 0.07, 0.16, 0.55))
    panel(Rect2(36, 70, 648, 1130), Color(0.07, 0.11, 0.24, 0.94), GOLD, 28)
    label("創建勇者", Vector2(36, 150), 54, Color(1, 0.9, 0.55), HORIZONTAL_ALIGNMENT_CENTER, 648, 5)
    sprite("hero_%s_%s" % [create_gender, create_cls], Vector2(290, 430), 230)
    sprite("yaya", Vector2(450, 430), 150)
    label("芽芽會全程陪你環島！", Vector2(36, 478), 28, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 648)
    add_btn(Rect2(90, 505, 400, 76), "cname", "名字：%s（改名）" % current_name(), 32)
    add_btn(Rect2(506, 505, 124, 76), "cname_random", "隨機", 32)
    add_btn(Rect2(90, 596, 262, 76), "cgender_m", ("● " if create_gender == "m" else "") + "男生", 36, Color(1, 0.9, 0.6) if create_gender == "m" else CREAM)
    add_btn(Rect2(368, 596, 262, 76), "cgender_f", ("● " if create_gender == "f" else "") + "女生", 36, Color(1, 0.9, 0.6) if create_gender == "f" else CREAM)
    label("選擇職業", Vector2(90, 730), 34, Color(1, 0.9, 0.55))
    var keys = ["hero", "knight", "mage", "priest", "thief", "hunter"]
    for i in range(6):
        var k = keys[i]
        var r = Rect2(90 + (i % 2) * 278, 748 + (i / 2) * 92, 262, 80)
        add_btn(r, "ccls_" + k, ("● " if create_cls == k else "") + D["CLS"][k]["n"], 36, Color(1, 0.9, 0.6) if create_cls == k else CREAM)
    wrap_label(D["CLS"][create_cls]["d"], Vector2(90, 1052), 29, CREAM, 540)
    add_btn(Rect2(150, 1096, 420, 84), "cstart", "出發環島！", 42)

func npcs_for(i: int) -> Array:
    var bad = ["scam", "thief", "lotto", "fortune", "ring", "invest"]
    var kinds = ["influ", "mayor", "star", ["joke", "gossip", "granny", "taxi"][i % 4], ["joke", "gossip", "granny", "taxi"][(i + 2) % 4], "teacher", bad[i % 6]]
    if i % 3 == 1:
        kinds.append(bad[(i + 3) % 6])
    if i in [1, 7, 12]:
        kinds.append("guru")
    if i == 12:
        kinds.append("pres")
    var out = []
    for j in range(kinds.size()):
        var k = kinds[j]
        var names = NPC_NAMES[k]
        var nm = names[(i + j) % names.size()]
        if k == "mayor":
            var cname = city(i)["n"].replace("縣市", "市")
            nm = cname + nm
        out.append({"kind": k, "name": nm, "pos": NPC_POS[j % NPC_POS.size()]})
    return out

func mats_have(i: int) -> int:
    var n = 0
    for m in D["MATS"][i]:
        if int(G.get("mats", {}).get(m[0], 0)) > 0:
            n += 1
    return n

func prop_for(kind: String, sd: float) -> Array:
    # 依城市主題選水彩素材，回傳 [素材名, 高度]
    var th = city(stage())["th"]
    var idx = int(sd * 97.0)
    match kind:
        "house":
            var pool = ["house1", "farmhouse", "shophouse"]
            if th == "city": pool = ["cityhouse", "shophouse", "house1"]
            elif th == "old": pool = ["shophouse", "house1", "temple"]
            elif th == "coast" or th == "beach": pool = ["house1", "lighthouse", "farmhouse"]
            elif th == "farm": pool = ["farmhouse", "mill", "house1"]
            elif th == "mount" or th == "forest": pool = ["farmhouse", "house1", "gate"]
            return [pool[idx % pool.size()], 320.0]
        "stall":
            return [["stall1", "stall2"][idx % 2], 285.0]
        "tree":
            var pool = ["banyan", "pine", "sakura"]
            if th == "beach" or th == "coast": pool = ["palm", "banyan", "palm"]
            elif th == "forest" or th == "mount": pool = ["pine", "bamboo", "banyan"]
            elif th == "farm" or th == "lake": pool = ["banyan", "sakura", "bamboo"]
            return [pool[idx % pool.size()], 330.0]
        "rock":
            return ["rock", 270.0]
        "pond":
            return ["pond", 300.0]
    return ["house1", 320.0]

func draw_prop(o: Dictionary):
    var p: Vector2 = o["pos"] - cam
    if p.x < -340 or p.x > 1060 or p.y < -420 or p.y > 1620:
        return
    var sd: float = o["seed"]
    var pick = prop_for(o["kind"], sd)
    var tx: Texture2D = get_tex("prop_" + pick[0])
    var h: float = pick[1] * (0.92 + sd * 0.16)
    var w = h * tx.get_width() / tx.get_height()
    # 接地陰影（柔邊橢圓）
    draw_ellipse(p + Vector2(0, 8), Vector2(w * 0.44, 24), Color(0.05, 0.1, 0.05, 0.18))
    draw_ellipse(p + Vector2(0, 6), Vector2(w * 0.36, 17), Color(0.05, 0.1, 0.05, 0.22))
    draw_texture_rect(tx, Rect2(p.x - w / 2, p.y - h + 14, w, h), false)

func draw_map():
    var i = stage()
    var c = city(i)
    var th = c["th"]
    var bg = get_tex("map_" + th) if has_tex_file("map_" + th) else get_tex("bg_map")
    # 大世界 2160x3840（3x3畫面），背景鏡像平鋪（邊緣連續無接縫），鏡頭跟隨
    for tx in range(3):
        for ty in range(3):
            var rp = Vector2(tx * 720, ty * 1280) - cam
            if rp.x > 720 or rp.y > 1280 or rp.x < -720 or rp.y < -1280:
                continue
            var sx = -1.0 if tx % 2 == 1 else 1.0
            var sy = -1.0 if ty % 2 == 1 else 1.0
            draw_set_transform(rp + Vector2(720 if sx < 0 else 0, 1280 if sy < 0 else 0), 0, Vector2(sx, sy))
            draw_texture_rect(bg, Rect2(0, 0, 720, 1280), false)
            draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
    var art = D["CITY_ART"][i]
    var accent = Color.html(art["accent"])
    draw_rect(Rect2(0, 0, 720, 1280), Color(accent, 0.06))
    # 道路（中央大道＋橫向路，幫助辨認可行走區）
    draw_rect(Rect2(1080 - 125 - cam.x, -cam.y, 250, WORLD.y), Color(0.93, 0.86, 0.68, 0.13))
    for ry in [1700.0, 2600.0]:
        draw_rect(Rect2(-cam.x, ry - 88 - cam.y, WORLD.x, 176), Color(0.93, 0.86, 0.68, 0.11))
    # 依 y 排序繪製（深度感，不能穿牆也看得出來）
    var items := []
    for o in obstacles():
        items.append({"y": o["pos"].y, "kind": "prop", "o": o})
    for j in range(c["lm"].size()):
        items.append({"y": LM_POS[j].y, "kind": "lm", "j": j})
    items.append({"y": BOSS_POS.y, "kind": "boss"})
    var npcs = npcs_for(i)
    for j in range(npcs.size()):
        items.append({"y": npcs[j]["pos"].y, "kind": "npc", "j": j})
    items.append({"y": hero_pos.y, "kind": "hero"})
    items.sort_custom(func(a, b): return a["y"] < b["y"])
    var boss_name = "魔王 撒旦諾斯" if i == 16 else c["boss"][0]
    var cleared = G.get("boss_clear", {}).has(str(i))
    for it in items:
        match it["kind"]:
            "prop":
                draw_prop(it["o"])
            "lm":
                var j = it["j"]
                var p = LM_POS[j] - cam
                if p.x < -220 or p.x > 940 or p.y < -260 or p.y > 1500: continue
                var done = G.get("lm_done", {}).has("%d_%d" % [i, j])
                var lm_pool = ["temple", "gate", "lighthouse", "lantern"]
                if th == "city": lm_pool = ["gate", "cityhouse", "temple", "lantern"]
                elif th == "farm": lm_pool = ["mill", "temple", "gate", "lantern"]
                elif th == "forest" or th == "mount": lm_pool = ["lantern", "gate", "temple", "pine"]
                var ltx: Texture2D = get_tex("prop_" + lm_pool[j % lm_pool.size()])
                var lh = 300.0
                var lw = lh * ltx.get_width() / ltx.get_height()
                draw_ellipse(p + Vector2(0, 8), Vector2(lw * 0.44, 24), Color(0.05, 0.1, 0.05, 0.2))
                draw_texture_rect(ltx, Rect2(p.x - lw / 2, p.y - lh + 14, lw, lh), false, Color(1, 1, 1, 0.75 if done else 1.0))
                draw_circle(p + Vector2(lw * 0.32, -lh + 40), 30, Color(accent, 0.95))
                draw_arc(p + Vector2(lw * 0.32, -lh + 40), 30, 0, TAU, 36, GOLD, 4)
                label("★" if not done else "✓", p + Vector2(lw * 0.32 - 30, -lh + 56), 36, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 60, 4)
                nameplate(p + Vector2(0, -lh - 26), c["lm"][j]["n"], 25)
            "boss":
                var bp = BOSS_POS - cam
                if bp.x > -320 and bp.x < 1040 and bp.y > -420 and bp.y < 1600:
                    draw_ellipse(bp + Vector2(0, 10), Vector2(150, 30), Color(0.4, 0.05, 0.3, 0.35))
                    draw_monster(boss_name, c["boss"][1] if c["boss"] else "demon", c["boss"][2] if c["boss"] and c["boss"][2] is Array else ["#3a2a6a", "#1a0b2e"], bp + Vector2(0, 70), 210, true)
                    nameplate(bp + Vector2(0, -178), ("✓ " if cleared else "頭目 ") + boss_name, 27)
            "npc":
                var j = it["j"]
                var n = npcs[j]
                var p = n["pos"] - cam
                if p.x < -200 or p.x > 920 or p.y < -300 or p.y > 1500: continue
                sprite(npc_sprite(str(n["kind"])), p, 140)
                nameplate(p + Vector2(0, -150), n["name"], 23)
            "hero":
                var spd_r = clamp(hero_vel.length() / MAX_SPEED, 0.0, 1.0)
                var bob = abs(sin(walk_t)) * lerpf(3.0, 12.0, spd_r) if hero_moving else sin(t * 2.2) * 2.0
                var hp = hero_pos - cam
                for j in range(1, party().size()):
                    var fp = (follower_pos[j - 1] if j - 1 < follower_pos.size() else hero_pos) - cam
                    var fbob = abs(sin(walk_t - j * 1.3)) * 8.0 * spd_r if hero_moving else sin(t * 2.0 + j) * 1.6
                    sprite(member_sprite(party()[j]), fp + Vector2(0, -fbob), 122, Color.WHITE,
                        (follower_dir[j - 1] if j - 1 < follower_dir.size() else hero_dir) < 0,
                        clamp(hero_vel.x / MAX_SPEED, -1, 1) * 0.05, Vector2(1.0, 1.0 + sin(walk_t * 2.0 - j) * 0.025 * spd_r))
                var yp = yaya_pos - cam
                var ybob = abs(sin(walk_t * 1.55)) * 11.0 * spd_r if hero_moving else sin(t * 3.1) * 1.8
                sprite("yaya", yp + Vector2(0, -ybob), 96, Color.WHITE, yaya_dir < 0,
                    clamp(hero_vel.x / MAX_SPEED, -1, 1) * 0.07, Vector2(1.0, 1.0 + sin(walk_t * 3.1) * 0.035 * spd_r))
                sprite(member_sprite(party()[0]), hp + Vector2(0, -bob), 152, Color.WHITE, hero_dir < 0,
                    clamp(hero_vel.x / MAX_SPEED, -1, 1) * 0.06, Vector2(1.0, 1.0 + sin(walk_t * 2.0) * 0.03 * spd_r))
                nameplate(hp + Vector2(0, -176 - bob), "%s Lv%d" % [party()[0]["name"], int(party()[0]["lv"])], 24)
    # 頂欄
    panel(Rect2(16, 16, 688, 108), Color(0.07, 0.12, 0.24, 0.92), GOLD, 20)
    label("%s・%s" % [c["n"], c["town"]], Vector2(38, 66), 40, Color(1, 0.9, 0.55))
    var hero = party()[0]
    var hs = member_stats(hero)
    label("Lv%d  HP %d/%d  MP %d/%d" % [int(hero["lv"]), int(hero["hp"]), hs["maxhp"], int(hero["mp"]), hs["maxmp"]], Vector2(38, 108), 27, CREAM)
    label("%d G" % int(G["gold"]), Vector2(500, 66), 32, Color(1, 0.9, 0.55), HORIZONTAL_ALIGNMENT_RIGHT, 180)
    label("材料 %d/3" % mats_have(i), Vector2(500, 108), 27, CREAM, HORIZONTAL_ALIGNMENT_RIGHT, 180)
    label(art["land"], Vector2(0, 158), 27, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 720, 5)
    # 小地圖
    var mm = Rect2(588, 176, 112, 200)
    panel(mm, Color(0.05, 0.09, 0.18, 0.78), Color(GOLD, 0.8), 14)
    var sc = Vector2(mm.size.x / WORLD.x, mm.size.y / WORLD.y)
    for j in range(c["lm"].size()):
        draw_circle(mm.position + LM_POS[j] * sc, 5, Color(1, 0.85, 0.3))
    for n in npcs:
        draw_circle(mm.position + n["pos"] * sc, 4, Color(0.55, 0.9, 1))
    draw_circle(mm.position + BOSS_POS * sc, 7, Color(0.95, 0.3, 0.35))
    draw_circle(mm.position + hero_pos * sc, 6, Color.WHITE)
    draw_arc(mm.position + hero_pos * sc, 9, 0, TAU, 24, Color(0.2, 0.9, 0.4), 3)
    # 控制
    var jb = joy_base if joy_active else joy_home
    draw_circle(jb, 74, Color(0.05, 0.1, 0.2, 0.45 if joy_active else 0.32))
    draw_arc(jb, 74, 0, TAU, 48, Color(1, 1, 1, 0.7 if joy_active else 0.45), 3)
    draw_circle(jb + joy * 44, 34, Color(1, 1, 1, 0.92 if joy_active else 0.7))
    add_btn(Rect2(452, 1078, 128, 92), "interact", "互動", 36, Color(0.85, 0.42, 0.16, 0.96), Color.WHITE)
    add_btn(Rect2(592, 1078, 112, 92), "town", "城鎮", 36)
    add_btn(Rect2(452, 1182, 252, 76), "wild", "野外戰鬥", 32)
    add_btn(Rect2(16, 140, 132, 52), "toggle_music", "♪ " + ("開" if music_on else "關"), 26)
    add_btn(Rect2(156, 140, 132, 52), "toggle_sfx", "音效" + ("開" if sfx_on else "關"), 26)

func draw_transition():
    var p = clamp(trans_t / trans_dur, 0.0, 1.0)
    var cover = sin(p * PI)  # 中間最濃
    # 旋渦
    var center = Vector2(360, 600)
    for k in range(5):
        var r = 90.0 + k * 95.0 + cover * 130.0
        var a0 = t * (5.0 + k) + k * 1.3
        draw_arc(center, r, a0, a0 + PI * 1.25, 48, Color(0.1, 0.12, 0.35, 0.55 * cover), 34)
        draw_arc(center, r * 0.82, -a0, -a0 + PI, 40, Color(0.95, 0.75, 0.3, 0.5 * cover), 10)
    draw_rect(Rect2(0, 0, 720, 1280), Color(0.03, 0.04, 0.12, 0.78 * cover))
    # 閃爍（進戰鬥前）
    if trans_to == "battle" and p < 0.5 and int(trans_t * 14) % 2 == 0:
        draw_rect(Rect2(0, 0, 720, 1280), Color(1, 1, 1, 0.16))
    # 中點白閃
    var flash = max(0.0, 1.0 - abs(p - 0.5) * 9.0)
    if flash > 0:
        draw_rect(Rect2(0, 0, 720, 1280), Color(1, 1, 1, flash * 0.85))
    # 敵人剪影/登場（戰鬥轉場）
    if trans_to == "battle" and not enemies.is_empty():
        var e = enemies[0]
        var a = enemy_art(e)
        var eh = 300.0 * clamp(cover * 1.4, 0.0, 1.0)
        if eh > 30:
            draw_monster(e["name"], a[0], a[1], Vector2(360, 560), eh, e.get("boss", false), false, e.get("elite", false))
    # 橫幅
    var slide = clamp(1.0 - abs(p - 0.5) * 2.6, 0.0, 1.0)
    var bw = 720.0 * slide
    if bw > 40:
        var slam = 1.0 + 0.55 * exp(-abs(p - 0.5) * 14.0)
        panel(Rect2(360 - bw / 2, 640, bw, 104), Color(0.07, 0.11, 0.26, 0.96), GOLD, 8)
        label(trans_text, Vector2(360 - bw / 2, 640 + 52 + 22 * slam), int(44 * slam), Color(1, 0.92, 0.6), HORIZONTAL_ALIGNMENT_CENTER, bw, 5)

func draw_gallery():
    draw_rect(Rect2(0, 0, 720, 1280), Color(0.08, 0.12, 0.22))
    label("怪物造型抽查（各站特色）", Vector2(0, 64), 38, Color(1, 0.9, 0.55), HORIZONTAL_ALIGNMENT_CENTER, 720, 4)
    var picks = ["m0_0", "m0_1", "m1_0", "m2_3", "m4_2", "m5_0", "m6_1", "m7_0", "m9_3", "m11_2", "m12_3", "b2", "b7", "b12", "b14", "demon"]
    for idx in range(picks.size()):
        var e = make_enemy(picks[idx])
        var col = idx % 4
        var row = idx / 4
        var feet = Vector2(95 + col * 178, 330 + row * 268)
        var a = enemy_art(e)
        draw_monster(e["name"], a[0], a[1], feet, 168, e.get("boss", false), false, e.get("elite", false))
        label(e["name"], feet + Vector2(-88, 34), 21, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 176, 3)


func draw_dialog():
    panel(Rect2(28, 820, 664, 300), NAVY, GOLD, 24)
    var page = str(dialog_pages[0])
    var shown = page.substr(0, mini(int(dialog_chars), page.length()))
    wrap_label(shown, Vector2(56, 884), 32, CREAM, 608, 6)
    if dialog_typing():
        if int(t * 3.0) % 2 == 0:
            label("▾", Vector2(620, 1096), 30, Color(1, 0.9, 0.5))
    elif dialog_pages.size() > 1:
        label("點一下繼續 ▶", Vector2(470, 1096), 27, Color(1, 0.9, 0.5))
    elif dialog_choices.size() > 0:
        for i in range(dialog_choices.size()):
            add_btn(Rect2(56, 1032 - (dialog_choices.size() - 1 - i) * 0, 608, 0), "noop", "", 1)  # placeholder removed below
            btns.pop_back()
        # 選項列在對話框下方
        for i in range(dialog_choices.size()):
            var r = Rect2(56, 1132 + i * 0, 608, 64)
            # 多選項時往上疊
            r.position.y = 1132 - (dialog_choices.size() - 1 - i) * 72
            add_btn(r, "choice_%d" % i, dialog_choices[i], 31)
    else:
        label("點一下關閉 ▶", Vector2(470, 1096), 27, Color(1, 0.9, 0.5))

# ---------- 城鎮/商店/裝備/環島 ----------
func recruit_candidate() -> Dictionary:
    var i = stage()
    for id in D["CHARS"]:
        if id == "hero":
            continue
        var ch = D["CHARS"][id]
        if int(ch.get("town", -1)) == i and not G.get("recruited", {}).has(id):
            return {"id": id, "ch": ch}
    return {}

func draw_overlay():
    draw_rect(Rect2(0, 0, 720, 1280), Color(0.03, 0.05, 0.12, 0.72))
    panel(Rect2(30, 60, 660, 1160), Color(0.07, 0.11, 0.24, 0.97), GOLD, 28)
    var titles = {"town": "城鎮", "shop": "商店", "gear": "裝備", "travel": "環島地圖", "party": "夥伴", "help": "玩法說明"}
    label(titles.get(overlay, ""), Vector2(30, 132), 48, Color(1, 0.9, 0.55), HORIZONTAL_ALIGNMENT_CENTER, 660, 4)
    label("%d G   羈絆 %d" % [int(G["gold"]), int(G["bond"])], Vector2(30, 176), 29, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 660)
    add_btn(Rect2(170, 1128, 380, 76), "close_overlay", "關閉", 36)
    match overlay:
        "town": draw_town_menu()
        "shop": draw_shop()
        "gear": draw_gear()
        "travel": draw_travel()
        "party": draw_party()
        "help": draw_help()

func draw_town_menu():
    var c = city(stage())
    wrap_label("%s・%s\n%s" % [c["n"], c["town"], c["td"]], Vector2(66, 232), 30, CREAM, 588, 4)
    var y = 380
    var inn_cost = 20 + stage() * 15
    add_btn(Rect2(90, y, 540, 84), "inn", "旅館休息（%d G・全員回復）" % inn_cost, 34); y += 100
    add_btn(Rect2(90, y, 540, 84), "open_shop", "商店（道具・裝備）", 34); y += 100
    add_btn(Rect2(90, y, 540, 84), "open_gear", "裝備管理", 34); y += 100
    add_btn(Rect2(90, y, 540, 84), "open_party", "夥伴狀態", 34); y += 100
    var rec = recruit_candidate()
    if not rec.is_empty():
        add_btn(Rect2(90, y, 540, 84), "recruit", "招募夥伴：%s（%s）" % [rec["ch"]["name"], D["CLS"][rec["ch"]["cls"]]["n"]], 34, Color(1, 0.9, 0.6))
        y += 100
    add_btn(Rect2(90, y, 540, 84), "open_travel", "環島地圖（前往其他站）", 34); y += 100
    add_btn(Rect2(90, y, 262, 84), "save", "存檔", 34)
    add_btn(Rect2(368, y, 262, 84), "open_help", "玩法說明", 34)

func shop_items() -> Array:
    var i = stage()
    var items = ["herb", "antidote", "ether"]
    if i >= 1: items.append("phoenix")
    if i >= 5: items.append("hiherb")
    if i >= 11: items.append("elixir")
    return items

func shop_gear() -> Array:
    var tier = mini(4, 1 + stage() / 4)
    var out = []
    for id in D["GEAR"]:
        var g = D["GEAR"][id]
        if int(g["tier"]) == tier and int(g["p"]) > 0:
            out.append(id)
    out.sort()
    return out.slice(0, 8)

func gear_txt(st: Dictionary) -> String:
    var names = {"atk": "攻", "def": "防", "mag": "魔", "spd": "速", "hp": "HP"}
    var parts = []
    for k in st:
        parts.append("%s+%d" % [names.get(k, k), int(st[k])])
    return " ".join(parts)

func draw_shop():
    label("道具（點一下購買）", Vector2(66, 228), 32, Color(1, 0.9, 0.55))
    var y = 248
    for id in shop_items():
        var it = D["IT"][id]
        var have = int(G["items"].get(id, 0))
        add_btn(Rect2(66, y, 588, 66), "buy_item_" + id, "%s  %dG  持有%d  %s" % [it["n"], int(it["p"]), have, it["d"]], 28)
        y += 76
    y += 14
    label("裝備（買入背包，再到裝備管理穿上）", Vector2(66, y + 30), 32, Color(1, 0.9, 0.55))
    y += 48
    for id in shop_gear():
        var g = D["GEAR"][id]
        add_btn(Rect2(66, y, 588, 62), "buy_gear_" + id, "%s  %dG  %s" % [g["n"], int(g["p"]), gear_txt(g["st"])], 28)
        y += 70
        if y > 1040:
            break

func draw_gear():
    label("點裝備＝給隊長穿上（舊裝回背包）", Vector2(66, 228), 29, CREAM)
    var hero = party()[0]
    var y = 252
    label("隊長目前裝備：", Vector2(66, y + 28), 30, Color(1, 0.9, 0.55)); y += 44
    for slot in ["weapon", "shield", "armor", "helm", "boots", "acc"]:
        var gid = hero["gear"].get(slot, "")
        var gname = D["GEAR"][gid]["n"] if gid != "" and D["GEAR"].has(gid) else "（無）"
        label("%s：%s" % [D["SLOT"][slot]["n"], gname], Vector2(86, y + 28), 29, CREAM)
        y += 40
    y += 12
    label("背包裝備：", Vector2(66, y + 28), 30, Color(1, 0.9, 0.55)); y += 44
    var bag = G.get("gear_bag", [])
    if bag.is_empty():
        label("（空的，去商店買或打頭目拿稀世珍寶）", Vector2(86, y + 28), 28, CREAM)
    for idx in range(mini(bag.size(), 8)):
        var gid = bag[idx]
        var g = D["GEAR"][gid]
        add_btn(Rect2(66, y, 588, 62), "equip_%d" % idx, "%s  %s" % [g["n"], gear_txt(g["st"])], 28)
        y += 70
    add_btn(Rect2(90, 1036, 540, 76), "auto_equip", "全隊自動穿最強裝備", 32)

func draw_party():
    var y = 220
    for m in party():
        var s = member_stats(m)
        panel(Rect2(56, y, 608, 138), Color(0.12, 0.18, 0.36, 0.95), GOLD, 20)
        sprite(member_sprite(m), Vector2(128, y + 132), 126)
        label("%s  %s Lv%d" % [m["name"], D["CLS"][m["cls"]]["n"], int(m["lv"])], Vector2(205, y + 44), 34, Color(1, 0.9, 0.55))
        label("HP %d/%d  MP %d/%d  攻%d 防%d 魔%d 速%d" % [int(m["hp"]), s["maxhp"], int(m["mp"]), s["maxmp"], s["atk"], s["def"], s["mag"], s["spd"]], Vector2(205, y + 88), 28, CREAM)
        label("經驗 %d/%d" % [int(m["exp"]), exp_next(int(m["lv"]))], Vector2(205, y + 124), 26, CREAM)
        y += 152
    wrap_label("芽芽（胡麻柴・小毛妹）\n戰鬥中會隨機咬怪、擋招、找金幣；羈絆越高幫忙越勤。", Vector2(66, y + 36), 29, CREAM, 588, 3)

func draw_travel():
    label("打倒頭目解鎖下一站", Vector2(66, 224), 29, CREAM)
    var y = 244
    for i in range(17):
        var c = city(i)
        var unlocked = i <= int(G["unlocked"])
        var cleared = G.get("boss_clear", {}).has(str(i))
        var txt = "%d. %s・%s%s" % [i + 1, c["n"], c["town"], " ✓" if cleared else ("" if unlocked else "（未解鎖）")]
        var r = Rect2(56 + (i % 2) * 312, y + (i / 2) * 84, 300, 72)
        add_btn(r, "travel_%d" % i, txt, 25, Color(1, 0.9, 0.6) if i == stage() else (CREAM if unlocked else Color(0.55, 0.55, 0.58)))

func draw_help():
    var txt = "目標：環島17站（屏東→台東），每站收集3種材料、打倒頭目，最後在台東三仙台挑戰魔王撒旦諾斯。\n\n・移動：左下搖桿，地圖很大鏡頭會跟著你（右上小地圖看位置）；建築/樹/池塘不能穿，靠近地標/NPC/頭目按「互動」\n・地標：認識在地知識＋獎勵；NPC：聊天、地理老師考題、反詐騙大使（165）、也有詐騙犯要小心！\n・戰鬥：攻擊/技能/道具/笑話考題；答對暴擊，連對5題得珍寶裝備\n・芽芽：隨機咬怪、擋招、找金幣\n・城鎮：旅館休息、商店、裝備、招募夥伴、存檔、環島移動\n・全滅：扣10%金幣回城鎮休息\n\n一聽、二掛、三查證，詐騙查證打165！\n\n音樂：Life of Riley／Carefree／Exhilarate／Five Armies — Kevin MacLeod (incompetech.com)，CC BY 4.0\n音效：Kenney RPG／Digital／UI Audio，CC0"
    wrap_label(txt, Vector2(66, 240), 30, CREAM, 588, 24)

# ---------- 怪物繪製（依原版 art 形狀/配色） ----------
func col_of(v, fallback: String) -> Color:
    if v is String and v.begins_with("#"):
        return Color.html(v)
    return Color.html(fallback)

func monster_palette(shape: String, cols, name: String) -> Array:
    var defs = {
        "fish": ["#4a7ab8", "#24406e"], "flyfish": ["#5ab8d8", "#2a6a9a"], "shrimp": ["#ff8a5a", "#c84a2a"],
        "duck": ["#c8a878", "#7a5a34"], "gull": ["#f2f4f6", "#9ab4c4"], "trotter": ["#a85a34", "#6e3418"],
        "wind": ["#bfe8f2", "#6ab8cc"], "cloud": ["#8a8aa2", "#4a4a62"], "onion": ["#e8c8f0", "#a86ab8"],
        "leek": ["#eef4e2", "#4a9a3a"], "sugarapple": ["#7ab84a", "#3f7024"], "fruit": ["#e85a6a", "#9a2a3a"],
        "box": ["#e8743a", "#9a4a1a"], "chip": ["#2a8a6a", "#14503c"], "tower": ["#6ac0a8", "#2a6a5a"],
        "train": ["#4a4a55", "#1c1c22"], "plane": ["#eef2f8", "#c83a4a"], "tetra": ["#b8bcc2", "#787c84"],
        "bullet": ["#d8a83a", "#8a5f14"], "cup": ["#f0d0a8", "#a8703a"], "jar": ["#7a4a2a", "#40240f"],
        "bowl": ["#f4f0e8", "#c83a3a"], "bun": ["#f6e8d2", "#c8a878"], "ball": ["#e8d8f4", "#9a7ab8"],
        "disc": ["#e8b85a", "#a8741f"], "egg": ["#8a5a34", "#54340f"], "bean": ["#d8b878", "#9a7434"],
        "sausage": ["#c85a3a", "#7a2f16"], "puppet": ["#e8c8a8", "#8a2a3a"], "lion": ["#e8b84a", "#a8601a"],
        "monkey": ["#a87848", "#64401f"], "sheep": ["#f6f2ea", "#b8a88e"], "zombie": ["#8ab87a", "#4a6a3a"],
        "tree": ["#4a9a4a", "#24501f"], "bigtree": ["#3f8a3f", "#1c4218"], "rock": ["#9a9aa2", "#5a5a64"],
        "lantern": ["#f0a83a", "#c85a14"], "balloon": ["#e85a7a", "#9a2a4a"], "umbrella": ["#e84a4a", "#8a1f1f"],
        "demon": ["#5a3a8a", "#1a0b2e"], "REdragon": ["#3a9a7a", "#17503c"], "REtbird": ["#f08a2a", "#b83a14"],
        "REgolem": ["#8a8a92", "#4a4a52"], "turtle": ["#5a8a4a", "#2a4a2a"],
    }
    var d = defs.get(shape, ["#c89ae0", "#8a5aa8"])
    var c1 = col_of(cols[0], d[0]) if cols is Array and cols.size() > 0 else Color.html(d[0])
    var c2 = col_of(cols[1], d[1]) if cols is Array and cols.size() > 1 else Color.html(d[1])
    # 同形狀不同怪：依名字微調色相，避免長一樣
    var h = float(abs(hash(name)) % 100) / 100.0
    c1 = c1.lerp(Color.from_hsv(h, 0.45, 0.92), 0.14)
    return [c1, c2]

func monster_face(center: Vector2, w: float, height: float, dy := 0.0, angry := true):
    var ey = center.y - height * 0.08 + dy
    for sx in [-1, 1]:
        var ex = center.x + sx * w * 0.19
        draw_circle(Vector2(ex, ey), w * 0.105, Color.WHITE)
        draw_circle(Vector2(ex, ey + 3), w * 0.052, Color(0.12, 0.1, 0.1))
        draw_circle(Vector2(ex + 3, ey - 3), w * 0.02, Color.WHITE)
        if angry:
            draw_line(Vector2(ex - sx * w * 0.11, ey - height * 0.13), Vector2(ex + sx * w * 0.11, ey - height * 0.045), Color(0.2, 0.14, 0.1), 7)
        draw_ellipse(Vector2(center.x + sx * w * 0.34, center.y + height * 0.08 + dy), Vector2(w * 0.11, height * 0.05), Color(1, 0.55, 0.6, 0.5))
    draw_arc(center + Vector2(0, height * 0.14 + dy), w * 0.13, PI * 1.08, PI * 1.92, 24, Color(0.35, 0.16, 0.14), 6)
    var fang = PackedVector2Array([center + Vector2(-w * 0.07, height * 0.11 + dy), center + Vector2(-w * 0.02, height * 0.11 + dy), center + Vector2(-w * 0.045, height * 0.2 + dy)])
    draw_colored_polygon(fang, Color.WHITE)

func draw_monster(name: String, shape: String, cols, feet: Vector2, height: float, boss := false, flash := false, elite := false):
    # 精緻水彩精靈優先（平面幾何繪製只作未知形狀備援）
    var mkey = monster_tex_key(name, shape)
    if mkey != "" and has_tex_file("mon_" + mkey):
        var cc = feet + Vector2(0, -height * 0.48)
        draw_ellipse(feet + Vector2(0, -4), Vector2(height * 0.4, 13), Color(0, 0, 0, 0.3))
        if boss:
            draw_arc(cc, height * 0.66, t * 1.6, t * 1.6 + PI * 1.5, 44, Color(0.75, 0.4, 1, 0.55), 9)
            draw_arc(cc, height * 0.75, -t * 1.2, -t * 1.2 + PI, 44, Color(1, 0.8, 0.3, 0.45), 6)
        if elite:
            draw_arc(cc, height * 0.6, 0, TAU, 44, Color(1, 0.82, 0.25, 0.8), 6)
        var mtint = Color(1, 0.45, 0.45) if flash else Color.WHITE
        if shape in ["cloud", "gull"]:
            mtint = Color(0.82, 0.85, 0.95) if not flash else mtint
        elif shape in ["sugarapple", "leek"]:
            mtint = Color(0.75, 1, 0.7) if not flash else mtint
        elif shape == "REtbird":
            mtint = Color(1, 0.72, 0.45) if not flash else mtint
        elif shape == "balloon":
            mtint = Color(1, 0.75, 0.85) if not flash else mtint
        sprite("mon_" + mkey, feet, height, mtint)
        return
    if shape == "" or shape == "ball" and name.contains("史萊姆"):
        shape = "slime"
    var pal = monster_palette(shape, cols, name)
    var c1: Color = pal[0]
    var c2: Color = pal[1]
    if flash:
        c1 = Color(1, 0.45, 0.45)
    var w = height * 0.92
    var c = feet + Vector2(0, -height * 0.48)
    draw_ellipse(feet + Vector2(0, -4), Vector2(w * 0.42, 13), Color(0, 0, 0, 0.3))
    if boss:
        draw_arc(c, w * 0.72, t * 1.6, t * 1.6 + PI * 1.5, 44, Color(0.75, 0.4, 1, 0.55), 9)
        draw_arc(c, w * 0.82, -t * 1.2, -t * 1.2 + PI, 44, Color(1, 0.8, 0.3, 0.45), 6)
    if elite:
        draw_arc(c, w * 0.66, 0, TAU, 44, Color(1, 0.82, 0.25, 0.8), 6)
    var feet_drawn := false
    match shape:
        "fish", "flyfish":
            var tail = PackedVector2Array([c + Vector2(w * 0.34, 0), c + Vector2(w * 0.78, -height * 0.34), c + Vector2(w * 0.66, 0), c + Vector2(w * 0.78, height * 0.34)])
            draw_colored_polygon(tail, c2)
            if shape == "flyfish":
                for sx in [-1, 1]:
                    var wing = PackedVector2Array([c + Vector2(0, -height * 0.2), c + Vector2(sx * w * 0.85, -height * 0.62), c + Vector2(sx * w * 0.5, -height * 0.05)])
                    draw_colored_polygon(wing, Color(0.75, 0.92, 1, 0.85))
            draw_ellipse(c, Vector2(w * 0.58, height * 0.4), c1)
            draw_ellipse(c + Vector2(-w * 0.08, height * 0.14), Vector2(w * 0.42, height * 0.24), Color(1, 1, 1, 0.5))
            for i in range(4):
                draw_arc(c + Vector2(-w * 0.3 + i * w * 0.2, 0), height * 0.3, -1.1, 1.1, 20, Color(c2, 0.55), 5)
            var fin = PackedVector2Array([c + Vector2(-w * 0.05, -height * 0.36), c + Vector2(w * 0.22, -height * 0.62), c + Vector2(w * 0.34, -height * 0.3)])
            draw_colored_polygon(fin, c2)
            draw_ellipse(c + Vector2(-w * 0.55, height * 0.08), Vector2(w * 0.1, height * 0.07), Color(0.95, 0.55, 0.6))
            monster_face(c + Vector2(-w * 0.16, -height * 0.04), w * 0.8, height * 0.85)
            feet_drawn = true
        "shrimp":
            for i in range(6):
                var a = -2.4 + i * 0.52
                var seg = c + Vector2(cos(a) * w * 0.42, sin(a) * height * 0.38)
                draw_circle(seg, w * (0.3 - i * 0.028), c1 if i % 2 == 0 else c1.lightened(0.18))
                draw_arc(seg, w * (0.3 - i * 0.028), a, a + 2.2, 18, c2, 5)
            for sx in [-1, 1]:
                draw_arc(c + Vector2(sx * w * 0.2, -height * 0.42), w * 0.42, -PI * 0.9, -PI * 0.25, 24, c2, 6)
                draw_line(c + Vector2(sx * w * 0.3, height * 0.3), c + Vector2(sx * w * 0.55, height * 0.52), c2, 7)
            var fan = PackedVector2Array([c + Vector2(w * 0.4, height * 0.3), c + Vector2(w * 0.82, height * 0.12), c + Vector2(w * 0.78, height * 0.55)])
            draw_colored_polygon(fan, c2)
            monster_face(c + Vector2(-w * 0.3, -height * 0.28), w * 0.72, height * 0.8)
            feet_drawn = true
        "duck", "gull":
            if shape == "gull":
                for sx in [-1, 1]:
                    var wing = PackedVector2Array([c + Vector2(sx * w * 0.2, -height * 0.1), c + Vector2(sx * w * 0.95, -height * 0.55), c + Vector2(sx * w * 0.72, height * 0.12)])
                    draw_colored_polygon(wing, Color(c1, 0.95))
                    draw_line(c + Vector2(sx * w * 0.2, -height * 0.08), c + Vector2(sx * w * 0.9, -height * 0.5), c2, 5)
            draw_ellipse(c + Vector2(0, height * 0.14), Vector2(w * 0.52, height * 0.36), c1)
            draw_circle(c + Vector2(-w * 0.34, -height * 0.3), w * 0.3, c1)
            if shape == "duck":
                draw_ellipse(c + Vector2(w * 0.12, height * 0.1), Vector2(w * 0.34, height * 0.22), c2)
                draw_circle(c + Vector2(-w * 0.34, -height * 0.3), w * 0.3, Color(0.25, 0.55, 0.4))
                draw_arc(c + Vector2(-w * 0.34, -height * 0.18), w * 0.28, 0.3, PI - 0.3, 20, Color.WHITE, 8)
            var beak = PackedVector2Array([c + Vector2(-w * 0.58, -height * 0.34), c + Vector2(-w * 0.92, -height * 0.24), c + Vector2(-w * 0.56, -height * 0.16)])
            draw_colored_polygon(beak, Color(0.98, 0.68, 0.18))
            monster_face(c + Vector2(-w * 0.3, -height * 0.34), w * 0.62, height * 0.7)
        "trotter":
            draw_ellipse(c, Vector2(w * 0.52, height * 0.46), c1)
            draw_ellipse(c + Vector2(0, -height * 0.3), Vector2(w * 0.4, height * 0.2), c1.lightened(0.22))
            for i in range(3):
                draw_arc(c + Vector2(0, -height * 0.18 + i * height * 0.2), w * 0.48, 0.25, PI - 0.25, 28, Color(c2, 0.6), 7)
            draw_rect(Rect2(c.x - 13, c.y - height * 0.78, 26, height * 0.34), Color(0.97, 0.94, 0.86))
            draw_circle(c + Vector2(-17, -height * 0.8), 19, Color(0.97, 0.94, 0.86))
            draw_circle(c + Vector2(17, -height * 0.8), 19, Color(0.97, 0.94, 0.86))
            for dx in [-0.26, 0.0, 0.26]:
                draw_ellipse(feet + Vector2(w * dx, -10), Vector2(w * 0.13, 15), c2)
            monster_face(c, w, height)
            feet_drawn = true
        "wind", "cloud":
            if shape == "wind":
                for k in range(3):
                    var cc = c + Vector2((k - 1) * w * 0.3, (k % 2) * height * 0.16 - height * 0.1)
                    for i in range(3):
                        draw_arc(cc, w * (0.34 - i * 0.09), t * 2.0 + i * 2.1, t * 2.0 + i * 2.1 + PI * 1.45, 32, Color(c1, 0.9 - i * 0.18), 15 - i * 3)
                draw_ellipse(c + Vector2(0, height * 0.28), Vector2(w * 0.5, height * 0.2), Color(c1, 0.65))
            else:
                for off in [Vector2(-w * 0.36, height * 0.08), Vector2(w * 0.36, height * 0.08), Vector2(0, -height * 0.22), Vector2(-w * 0.18, -height * 0.05), Vector2(w * 0.2, -height * 0.05)]:
                    draw_circle(c + off, w * 0.34, c1)
                draw_rect(Rect2(c.x - w * 0.52, c.y, w * 1.04, height * 0.24), c1)
                for i in range(5):
                    var rx = c.x - w * 0.42 + i * w * 0.21
                    draw_line(Vector2(rx, c.y + height * 0.34), Vector2(rx - 14, c.y + height * 0.58), Color(0.45, 0.75, 1, 0.9), 6)
                var bolt = PackedVector2Array([c + Vector2(w * 0.08, height * 0.3), c + Vector2(-w * 0.12, height * 0.62), c + Vector2(w * 0.04, height * 0.62), c + Vector2(-w * 0.1, height * 0.92), c + Vector2(w * 0.3, height * 0.52), c + Vector2(w * 0.14, height * 0.52)])
                draw_colored_polygon(bolt, Color(1, 0.88, 0.3))
            monster_face(c, w, height)
            feet_drawn = true
        "onion", "leek", "sugarapple", "fruit":
            if shape == "leek":
                for dx in [-0.3, -0.12, 0.08, 0.28]:
                    var leaf = PackedVector2Array([c + Vector2(w * dx, -height * 0.28), c + Vector2(w * dx * 2.0, -height * 0.92), c + Vector2(w * (dx + 0.14), -height * 0.24)])
                    draw_colored_polygon(leaf, Color(0.3, 0.72, 0.32))
                var body = PackedVector2Array([c + Vector2(-w * 0.34, -height * 0.3), c + Vector2(w * 0.34, -height * 0.3), c + Vector2(w * 0.42, height * 0.48), c + Vector2(-w * 0.42, height * 0.48)])
                draw_colored_polygon(body, c1)
                for i in range(4):
                    draw_line(c + Vector2(-w * 0.3 + i * w * 0.2, -height * 0.26), c + Vector2(-w * 0.34 + i * w * 0.22, height * 0.44), Color(c2, 0.4), 5)
            elif shape == "sugarapple":
                for row in range(5):
                    for col in range(5 - abs(row - 2)):
                        var pp = c + Vector2((col - (4 - abs(row - 2)) / 2.0) * w * 0.24, -height * 0.36 + row * height * 0.2)
                        draw_circle(pp, w * 0.17, c1 if (row + col) % 2 == 0 else c1.lightened(0.16))
                        draw_arc(pp, w * 0.17, 0.4, PI - 0.4, 16, Color(c2, 0.6), 4)
                draw_line(c + Vector2(0, -height * 0.48), c + Vector2(w * 0.12, -height * 0.72), Color(0.45, 0.3, 0.16), 10)
                draw_ellipse(c + Vector2(w * 0.3, -height * 0.66), Vector2(w * 0.24, height * 0.09), Color(0.35, 0.72, 0.32))
            elif shape == "fruit" and name.contains("葡萄"):
                for row in range(4):
                    for col in range(4 - row):
                        draw_circle(c + Vector2((col - (3 - row) / 2.0) * w * 0.3, -height * 0.3 + row * height * 0.24), w * 0.19, Color(0.48, 0.3, 0.72) if (row + col) % 2 == 0 else Color(0.62, 0.42, 0.85))
                draw_ellipse(c + Vector2(w * 0.26, -height * 0.58), Vector2(w * 0.3, height * 0.11), Color(0.35, 0.72, 0.32))
                draw_line(c + Vector2(0, -height * 0.44), c + Vector2(w * 0.1, -height * 0.68), Color(0.45, 0.3, 0.16), 9)
            else:
                for dx in [-0.2, 0.0, 0.2]:
                    draw_line(c + Vector2(w * dx, -height * 0.42), c + Vector2(w * dx * 1.9, -height * 0.82), Color(0.28, 0.72, 0.32), 12)
                draw_ellipse(c, Vector2(w * 0.52, height * 0.5), c1)
                for i in range(4):
                    draw_arc(c + Vector2((i - 1.5) * w * 0.16, 0), height * 0.46, -1.25, 1.25, 26, Color(c2, 0.5), 5)
                    draw_arc(c + Vector2((i - 1.5) * w * 0.16, 0), height * 0.46, PI - 1.25, PI + 1.25, 26, Color(c2, 0.35), 5)
                if shape == "fruit":
                    draw_ellipse(c + Vector2(w * 0.28, -height * 0.6), Vector2(w * 0.26, height * 0.1), Color(0.35, 0.72, 0.32))
                    if name.contains("草莓"):
                        for i in range(12):
                            draw_circle(c + Vector2(sin(i * 2.7) * w * 0.36, cos(i * 1.9) * height * 0.34), 5, Color(1, 0.9, 0.75))
            monster_face(c, w, height)
        "box", "chip", "tower", "train", "plane", "tetra", "bullet":
            if shape == "box":
                draw_rect(Rect2(c.x - w * 0.52, c.y - height * 0.5, w * 1.04, height), c1)
                draw_rect(Rect2(c.x - w * 0.52, c.y - height * 0.5, w * 1.04, height), c2, false, 7)
                for i in range(6):
                    draw_line(c + Vector2(-w * 0.52 + i * w * 0.21, -height * 0.5), c + Vector2(-w * 0.52 + i * w * 0.21, height * 0.5), Color(c2, 0.55), 6)
                draw_rect(Rect2(c.x - w * 0.3, c.y - height * 0.66, w * 0.6, height * 0.18), c2)
                if name.contains("便當"):
                    draw_rect(Rect2(c.x - w * 0.44, c.y - height * 0.58, w * 0.88, height * 0.14), Color(0.95, 0.92, 0.85))
                    draw_circle(c + Vector2(-w * 0.24, -height * 0.51), 15, Color(0.9, 0.45, 0.3))
                    draw_circle(c + Vector2(w * 0.16, -height * 0.51), 15, Color(0.4, 0.75, 0.35))
            elif shape == "chip":
                for i in range(6):
                    var px = c.x - w * 0.45 + i * w * 0.18
                    draw_rect(Rect2(px, c.y - height * 0.68, 12, height * 0.2), Color(0.85, 0.88, 0.9))
                    draw_rect(Rect2(px, c.y + height * 0.48, 12, height * 0.2), Color(0.85, 0.88, 0.9))
                draw_rect(Rect2(c.x - w * 0.52, c.y - height * 0.5, w * 1.04, height), c1)
                draw_rect(Rect2(c.x - w * 0.52, c.y - height * 0.5, w * 1.04, height), Color(0.9, 0.95, 0.92), false, 5)
                for i in range(5):
                    var pp = c + Vector2(sin(i * 2.3) * w * 0.36, cos(i * 1.7) * height * 0.36)
                    draw_line(c, pp, Color(0.75, 0.95, 0.45, 0.85), 4)
                    draw_circle(pp, 7, Color(0.95, 0.85, 0.3))
                draw_circle(c, w * 0.2, c2)
            elif shape == "tower":
                var pts = PackedVector2Array([c + Vector2(-w * 0.42, height * 0.5), c + Vector2(-w * 0.26, -height * 0.62), c + Vector2(w * 0.26, -height * 0.62), c + Vector2(w * 0.42, height * 0.5)])
                draw_colored_polygon(pts, c1)
                for row in range(6):
                    var yy = -height * 0.48 + row * height * 0.16
                    var half = lerpf(w * 0.28, w * 0.42, row / 5.0)
                    draw_line(c + Vector2(-half, yy), c + Vector2(half, yy), c2, 6)
                    for col in range(3):
                        draw_rect(Rect2(c.x - half + 12 + col * half * 0.62, c.y + yy + 7, 22, 18), Color(1, 0.92, 0.55, 0.9))
                draw_line(c + Vector2(0, -height * 0.62), c + Vector2(0, -height * 0.92), c2, 7)
                draw_circle(c + Vector2(0, -height * 0.94), 10, Color(1, 0.3, 0.3))
            elif shape == "train":
                draw_rect(Rect2(c.x - w * 0.62, c.y - height * 0.28, w * 1.1, height * 0.62), c1)
                draw_rect(Rect2(c.x + w * 0.18, c.y - height * 0.62, w * 0.42, height * 0.96), c2)
                draw_rect(Rect2(c.x + w * 0.26, c.y - height * 0.52, w * 0.26, height * 0.3), Color(0.7, 0.9, 0.98))
                draw_rect(Rect2(c.x - w * 0.52, c.y - height * 0.62, w * 0.2, height * 0.36), c2)
                for i in range(3):
                    draw_circle(c + Vector2(-w * 0.42 + i * 16, -height * (0.74 + i * 0.1)), 20 + i * 9, Color(1, 1, 1, 0.75))
                draw_circle(c + Vector2(-w * 0.62, 0), w * 0.2, c2)
                draw_circle(c + Vector2(-w * 0.62, 0), w * 0.1, Color(1, 0.9, 0.5))
                for dx in [-0.42, -0.05, 0.38]:
                    draw_circle(feet + Vector2(w * dx, -16), w * 0.16, Color(0.18, 0.18, 0.2))
                    draw_circle(feet + Vector2(w * dx, -16), w * 0.07, Color(0.8, 0.82, 0.85))
                monster_face(c + Vector2(-w * 0.18, -height * 0.05), w * 0.72, height * 0.8)
                feet_drawn = true
            elif shape == "plane":
                for sx in [-1, 1]:
                    var wing = PackedVector2Array([c + Vector2(sx * w * 0.1, 0), c + Vector2(sx * w * 0.98, height * 0.3), c + Vector2(sx * w * 0.86, height * 0.48), c + Vector2(sx * w * 0.12, height * 0.3)])
                    draw_colored_polygon(wing, c2)
                draw_ellipse(c, Vector2(w * 0.34, height * 0.58), c1)
                draw_ellipse(c + Vector2(0, -height * 0.42), Vector2(w * 0.24, height * 0.22), Color(0.65, 0.88, 0.98))
                for i in range(4):
                    draw_circle(c + Vector2(0, -height * 0.12 + i * height * 0.17), 11, Color(0.45, 0.75, 0.95))
                var tail = PackedVector2Array([c + Vector2(-w * 0.12, height * 0.42), c + Vector2(-w * 0.55, height * 0.72), c + Vector2(w * 0.55, height * 0.72), c + Vector2(w * 0.12, height * 0.42)])
                draw_colored_polygon(tail, c2)
                monster_face(c + Vector2(0, -height * 0.18), w * 0.66, height * 0.72)
                feet_drawn = true
            elif shape == "tetra":
                for ang in [-0.5, 0.5, 2.6]:
                    var leg = PackedVector2Array([c + Vector2(0, -height * 0.2), c + Vector2(cos(ang) * w * 0.72, height * 0.48), c + Vector2(cos(ang) * w * 0.4, height * 0.5)])
                    draw_colored_polygon(leg, c2)
                var pts = PackedVector2Array([c + Vector2(-w * 0.5, height * 0.34), c + Vector2(0, -height * 0.58), c + Vector2(w * 0.5, height * 0.34)])
                draw_colored_polygon(pts, c1)
                draw_line(c + Vector2(0, -height * 0.58), c + Vector2(0, height * 0.34), c2, 6)
                monster_face(c + Vector2(0, height * 0.02), w * 0.8, height * 0.8)
                feet_drawn = true
            else:  # bullet
                var pts = PackedVector2Array([c + Vector2(-w * 0.3, height * 0.5), c + Vector2(-w * 0.3, -height * 0.18), c + Vector2(0, -height * 0.72), c + Vector2(w * 0.3, -height * 0.18), c + Vector2(w * 0.3, height * 0.5)])
                draw_colored_polygon(pts, c1)
                draw_rect(Rect2(c.x - w * 0.32, c.y + height * 0.34, w * 0.64, height * 0.18), c2)
                draw_line(c + Vector2(-w * 0.14, -height * 0.3), c + Vector2(-w * 0.14, height * 0.3), Color(1, 1, 1, 0.55), 8)
                monster_face(c + Vector2(0, height * 0.05), w * 0.66, height * 0.75)
            if shape in ["box", "chip", "tower"]:
                monster_face(c, w * 0.92, height * 0.92)
        "cup", "jar", "bowl", "bun", "ball", "disc", "egg", "bean", "sausage":
            if shape == "cup":
                var pts = PackedVector2Array([c + Vector2(-w * 0.46, -height * 0.42), c + Vector2(w * 0.46, -height * 0.42), c + Vector2(w * 0.36, height * 0.5), c + Vector2(-w * 0.36, height * 0.5)])
                draw_colored_polygon(pts, Color(c1, 0.92))
                draw_ellipse(c + Vector2(0, -height * 0.42), Vector2(w * 0.46, height * 0.1), Color(0.72, 0.48, 0.28))
                draw_line(c + Vector2(w * 0.16, -height * 0.44), c + Vector2(w * 0.48, -height * 0.86), Color(0.9, 0.3, 0.4), 17)
                for i in range(7):
                    draw_circle(c + Vector2(-w * 0.3 + (i % 4) * w * 0.2, height * (0.3 + (i / 4) * 0.16)), 17, Color(0.2, 0.13, 0.1))
                draw_rect(Rect2(c.x - w * 0.46, c.y - height * 0.5, w * 0.92, 14), Color(1, 1, 1, 0.65))
            elif shape == "jar":
                draw_ellipse(c + Vector2(0, height * 0.08), Vector2(w * 0.52, height * 0.44), c1)
                draw_rect(Rect2(c.x - w * 0.3, c.y - height * 0.58, w * 0.6, height * 0.24), c2)
                draw_ellipse(c + Vector2(0, -height * 0.58), Vector2(w * 0.34, height * 0.09), c2.lightened(0.2))
                draw_rect(Rect2(c.x - w * 0.34, c.y - height * 0.08, w * 0.68, height * 0.34), Color(0.96, 0.9, 0.76))
                draw_rect(Rect2(c.x - w * 0.34, c.y - height * 0.08, w * 0.68, height * 0.34), Color(0.75, 0.25, 0.2), false, 5)
                draw_circle(c + Vector2(0, height * 0.09), w * 0.13, Color(0.8, 0.25, 0.2))
            elif shape == "bowl":
                for i in range(3):
                    draw_arc(c + Vector2(-w * 0.26 + i * w * 0.26, -height * 0.52), w * 0.15, PI * 0.9, PI * 1.9, 20, Color(1, 1, 1, 0.75), 7)
                draw_ellipse(c + Vector2(0, -height * 0.3), Vector2(w * 0.56, height * 0.17), Color(0.98, 0.88, 0.66))
                for i in range(6):
                    draw_circle(c + Vector2(sin(i * 2.4) * w * 0.4, -height * 0.32 + cos(i * 1.8) * 12), 15, Color.from_hsv(fmod(i * 0.17, 1.0), 0.6, 0.92))
                var pts = PackedVector2Array()
                for i in range(25):
                    var a = PI * i / 24.0
                    pts.append(c + Vector2(cos(a) * w * 0.58, -height * 0.28 + sin(a) * height * 0.72))
                draw_colored_polygon(pts, c1)
                draw_arc(c + Vector2(0, -height * 0.28), w * 0.58, 0, PI, 32, c2, 8)
                draw_line(c + Vector2(w * 0.2, -height * 0.4), c + Vector2(w * 0.72, -height * 0.8), Color(0.55, 0.36, 0.18), 8)
                draw_line(c + Vector2(w * 0.34, -height * 0.38), c + Vector2(w * 0.84, -height * 0.68), Color(0.55, 0.36, 0.18), 8)
            elif shape == "bun":
                draw_ellipse(c + Vector2(0, height * 0.34), Vector2(w * 0.62, height * 0.18), Color(0.78, 0.58, 0.34))
                for i in range(6):
                    draw_line(c + Vector2(-w * 0.55 + i * w * 0.22, height * 0.24), c + Vector2(-w * 0.55 + i * w * 0.22, height * 0.46), Color(0.55, 0.38, 0.2), 5)
                draw_ellipse(c, Vector2(w * 0.54, height * 0.46), c1)
                for i in range(8):
                    var a = -PI * 0.85 + i * PI * 0.24
                    draw_line(c + Vector2(cos(a) * w * 0.14, -height * 0.34), c + Vector2(cos(a) * w * 0.46, -height * 0.34 + sin(a) * height * 0.3 + height * 0.28), Color(c2, 0.65), 5)
                draw_circle(c + Vector2(0, -height * 0.38), 15, c1.darkened(0.08))
                if name.contains("三明治"):
                    draw_rect(Rect2(c.x - w * 0.52, c.y - height * 0.05, w * 1.04, height * 0.13), Color(0.45, 0.78, 0.35))
                    draw_rect(Rect2(c.x - w * 0.52, c.y + height * 0.1, w * 1.04, height * 0.12), Color(0.95, 0.55, 0.45))
            elif shape == "disc":
                draw_ellipse(c + Vector2(0, height * 0.3), Vector2(w * 0.6, height * 0.2), c2)
                draw_ellipse(c + Vector2(0, height * 0.12), Vector2(w * 0.6, height * 0.24), c1)
                draw_ellipse(c + Vector2(0, -height * 0.08), Vector2(w * 0.54, height * 0.22), c1.lightened(0.14))
                for i in range(9):
                    draw_circle(c + Vector2(sin(i * 2.9) * w * 0.42, -height * 0.1 + cos(i * 2.2) * height * 0.12), 8, Color(1, 0.95, 0.8, 0.9))
                if name.contains("蚵仔") or name.contains("烏魚"):
                    for i in range(5):
                        draw_ellipse(c + Vector2(-w * 0.36 + i * w * 0.18, -height * 0.16), Vector2(17, 11), Color(0.45, 0.55, 0.5))
            elif shape == "egg":
                draw_ellipse(c, Vector2(w * 0.42, height * 0.54), c1)
                draw_ellipse(c + Vector2(-w * 0.14, -height * 0.2), Vector2(w * 0.14, height * 0.24), Color(1, 1, 1, 0.35))
                draw_polyline(PackedVector2Array([c + Vector2(-w * 0.3, -height * 0.3), c + Vector2(-w * 0.12, -height * 0.2), c + Vector2(-w * 0.28, -height * 0.08), c + Vector2(-w * 0.08, 0)]), c2, 5)
            elif shape == "bean":
                if name.contains("咖啡"):
                    draw_ellipse(c, Vector2(w * 0.44, height * 0.54), Color(0.42, 0.25, 0.13))
                    draw_arc(c, height * 0.5, -1.2, 1.2, 28, Color(0.2, 0.11, 0.05), 9)
                    draw_arc(c, height * 0.5, PI - 1.2, PI + 1.2, 28, Color(0.2, 0.11, 0.05), 9)
                else:
                    draw_ellipse(c + Vector2(0, -height * 0.24), Vector2(w * 0.4, height * 0.32), c1)
                    draw_ellipse(c + Vector2(0, height * 0.26), Vector2(w * 0.46, height * 0.34), c1)
                    for i in range(10):
                        draw_circle(c + Vector2(sin(i * 2.6) * w * 0.3, -height * 0.36 + (i % 5) * height * 0.18), 6, Color(c2, 0.6))
            elif shape == "sausage":
                draw_line(c + Vector2(0, height * 0.55), c + Vector2(0, -height * 0.85), Color(0.72, 0.52, 0.3), 9)
                for i in range(3):
                    var yy = -height * 0.34 + i * height * 0.34
                    draw_ellipse(c + Vector2(0, yy), Vector2(w * 0.34, height * 0.2), c1 if i % 2 == 0 else c1.lightened(0.13))
                    draw_arc(c + Vector2(0, yy), w * 0.3, 0.3, PI - 0.3, 20, Color(1, 1, 1, 0.4), 6)
                if name.contains("蝦捲"):
                    draw_ellipse(c + Vector2(0, height * 0.42), Vector2(w * 0.4, height * 0.14), Color(0.95, 0.75, 0.4))
            else:  # ball 麻糬/芋圓/貢丸
                draw_circle(c, w * 0.52, c1)
                draw_circle(c + Vector2(-w * 0.18, -height * 0.2), w * 0.2, Color(1, 1, 1, 0.45))
                for i in range(8):
                    draw_circle(c + Vector2(sin(i * 2.8) * w * 0.4, cos(i * 2.1) * height * 0.38), 6, Color(1, 1, 1, 0.65))
            monster_face(c + Vector2(0, -height * 0.02), w * 0.9, height * 0.9)
        "puppet", "lion", "monkey", "sheep", "zombie", "tree", "bigtree", "rock", "lantern", "balloon", "umbrella", "turtle":
            if shape == "puppet":
                for sx in [-1, 1]:
                    draw_line(c + Vector2(sx * w * 0.55, -height * 0.95), c + Vector2(sx * w * 0.62, height * 0.05), Color(1, 1, 1, 0.7), 3)
                    draw_line(c + Vector2(sx * w * 0.2, -height * 0.95), c + Vector2(sx * w * 0.3, -height * 0.55), Color(1, 1, 1, 0.7), 3)
                var robe = PackedVector2Array([c + Vector2(-w * 0.3, -height * 0.18), c + Vector2(w * 0.3, -height * 0.18), c + Vector2(w * 0.58, height * 0.52), c + Vector2(-w * 0.58, height * 0.52)])
                draw_colored_polygon(robe, Color(0.25, 0.35, 0.85))
                draw_line(c + Vector2(0, -height * 0.18), c + Vector2(0, height * 0.5), Color(1, 0.85, 0.3), 8)
                for sx in [-1, 1]:
                    draw_line(c + Vector2(sx * w * 0.3, -height * 0.05), c + Vector2(sx * w * 0.66, height * 0.08), Color(0.25, 0.35, 0.85), 30)
                    draw_circle(c + Vector2(sx * w * 0.68, height * 0.09), 17, c1)
                draw_circle(c + Vector2(0, -height * 0.42), w * 0.34, c1)
                draw_arc(c + Vector2(0, -height * 0.5), w * 0.36, PI, TAU, 28, Color(0.15, 0.12, 0.12), 20)
                for sx in [-1, 1]:
                    var plume = PackedVector2Array([c + Vector2(sx * w * 0.24, -height * 0.68), c + Vector2(sx * w * 0.72, -height * 1.0), c + Vector2(sx * w * 0.42, -height * 0.6)])
                    draw_colored_polygon(plume, Color(0.9, 0.3, 0.35))
                    draw_ellipse(c + Vector2(sx * w * 0.22, -height * 0.34), Vector2(15, 9), Color(0.92, 0.35, 0.4, 0.8))
                monster_face(c + Vector2(0, -height * 0.42), w * 0.62, height * 0.66)
                feet_drawn = true
            elif shape == "lion":
                for i in range(14):
                    var a = TAU * i / 14.0
                    draw_circle(c + Vector2(cos(a) * w * 0.46, sin(a) * height * 0.44), w * 0.2, Color(0.85, 0.45, 0.16) if i % 2 == 0 else Color(0.95, 0.62, 0.2))
                draw_circle(c, w * 0.48, c1)
                for sx in [-1, 1]:
                    draw_circle(c + Vector2(sx * w * 0.34, -height * 0.4), w * 0.14, c2)
                    draw_arc(c + Vector2(sx * w * 0.2, -height * 0.24), w * 0.13, PI, TAU, 18, Color(0.25, 0.15, 0.08), 7)
                draw_ellipse(c + Vector2(0, height * 0.16), Vector2(w * 0.3, height * 0.2), Color(1, 0.92, 0.78))
                # 劍獅咬劍
                draw_line(c + Vector2(-w * 0.62, height * 0.22), c + Vector2(w * 0.62, height * 0.22), Color(0.85, 0.88, 0.92), 11)
                var tip = PackedVector2Array([c + Vector2(w * 0.62, height * 0.15), c + Vector2(w * 0.86, height * 0.22), c + Vector2(w * 0.62, height * 0.29)])
                draw_colored_polygon(tip, Color(0.85, 0.88, 0.92))
                draw_rect(Rect2(c.x - w * 0.72, c.y + height * 0.16, 18, height * 0.13), Color(0.5, 0.3, 0.14))
                monster_face(c + Vector2(0, -height * 0.06), w * 0.86, height * 0.86)
            elif shape == "monkey":
                draw_arc(c + Vector2(w * 0.52, height * 0.2), w * 0.36, -1.8, 1.4, 28, c2, 13)
                draw_ellipse(c + Vector2(0, height * 0.22), Vector2(w * 0.44, height * 0.34), c1)
                draw_ellipse(c + Vector2(0, height * 0.28), Vector2(w * 0.28, height * 0.24), Color(0.95, 0.85, 0.68))
                for sx in [-1, 1]:
                    draw_circle(c + Vector2(sx * w * 0.44, -height * 0.34), w * 0.19, c1)
                    draw_circle(c + Vector2(sx * w * 0.44, -height * 0.34), w * 0.1, Color(0.95, 0.72, 0.62))
                    draw_line(c + Vector2(sx * w * 0.38, height * 0.08), c + Vector2(sx * w * 0.68, height * 0.34), c1, 24)
                draw_circle(c + Vector2(0, -height * 0.34), w * 0.4, c1)
                draw_ellipse(c + Vector2(0, -height * 0.24), Vector2(w * 0.32, height * 0.26), Color(0.96, 0.86, 0.7))
                draw_arc(c + Vector2(w * 0.58, height * 0.42), w * 0.26, 0.4, 2.4, 22, Color(0.98, 0.85, 0.3), 14)
                monster_face(c + Vector2(0, -height * 0.3), w * 0.7, height * 0.74)
            elif shape == "sheep":
                for i in range(16):
                    var a = TAU * i / 16.0
                    draw_circle(c + Vector2(cos(a) * w * 0.42, sin(a) * height * 0.4), w * 0.24, c1)
                draw_circle(c, w * 0.46, c1)
                for sx in [-1, 1]:
                    draw_arc(c + Vector2(sx * w * 0.42, -height * 0.34), w * 0.17, 0, TAU * 0.85, 24, Color(0.82, 0.7, 0.52), 11)
                    draw_ellipse(c + Vector2(sx * w * 0.46, -height * 0.18), Vector2(w * 0.15, height * 0.08), Color(0.45, 0.4, 0.42))
                draw_ellipse(c + Vector2(0, -height * 0.08), Vector2(w * 0.3, height * 0.34), Color(0.42, 0.38, 0.4))
                monster_face(c + Vector2(0, -height * 0.08), w * 0.58, height * 0.66, 0, false)
            elif shape == "zombie":
                draw_rect(Rect2(c.x - w * 0.4, c.y - height * 0.05, w * 0.8, height * 0.58), Color(0.35, 0.42, 0.55))
                draw_line(c + Vector2(0, -height * 0.05), c + Vector2(0, height * 0.5), Color(0.9, 0.9, 0.88), 7)
                for sx in [-1, 1]:
                    draw_line(c + Vector2(sx * w * 0.36, height * 0.05), c + Vector2(sx * w * 0.78, -height * 0.12), c1, 30)
                    draw_circle(c + Vector2(sx * w * 0.8, -height * 0.13), 19, c1)
                draw_circle(c + Vector2(0, -height * 0.36), w * 0.38, c1)
                for i in range(5):
                    draw_line(c + Vector2(-w * 0.26 + i * w * 0.13, -height * 0.66), c + Vector2(-w * 0.3 + i * w * 0.15, -height * 0.5), Color(0.2, 0.2, 0.22), 8)
                draw_line(c + Vector2(w * 0.16, -height * 0.52), c + Vector2(w * 0.3, -height * 0.36), Color(0.3, 0.45, 0.28), 5)
                for i in range(4):
                    draw_line(c + Vector2(w * (0.18 + i * 0.035), -height * (0.5 - i * 0.04)), c + Vector2(w * (0.24 + i * 0.035), -height * (0.44 - i * 0.04)), Color(0.25, 0.2, 0.16), 4)
                monster_face(c + Vector2(0, -height * 0.34), w * 0.68, height * 0.72)
            elif shape == "tree" or shape == "bigtree":
                draw_rect(Rect2(c.x - w * 0.14, c.y - height * 0.05, w * 0.28, height * 0.56), Color(0.45, 0.3, 0.17))
                for sx in [-1, 1]:
                    draw_line(c + Vector2(sx * w * 0.1, height * 0.05), c + Vector2(sx * w * 0.58, -height * 0.22), Color(0.45, 0.3, 0.17), 24)
                    draw_line(c + Vector2(0, height * 0.48), c + Vector2(sx * w * 0.42, height * 0.56), Color(0.4, 0.27, 0.15), 16)
                for off in [Vector2(-w * 0.42, -height * 0.34), Vector2(w * 0.42, -height * 0.34), Vector2(0, -height * 0.58), Vector2(-w * 0.2, -height * 0.14), Vector2(w * 0.22, -height * 0.14)]:
                    draw_circle(c + off, w * 0.36, c1)
                    draw_circle(c + off + Vector2(-14, -16), w * 0.2, c1.lightened(0.22))
                for i in range(7):
                    draw_circle(c + Vector2(sin(i * 2.5) * w * 0.52, -height * 0.36 + cos(i * 1.8) * height * 0.24), 11, Color(0.95, 0.5, 0.3))
                monster_face(c + Vector2(0, height * 0.08), w * 0.72, height * 0.76)
                feet_drawn = true
            elif shape == "rock":
                var pts = PackedVector2Array([c + Vector2(-w * 0.56, height * 0.48), c + Vector2(-w * 0.44, -height * 0.24), c + Vector2(-w * 0.1, -height * 0.58), c + Vector2(w * 0.38, -height * 0.44), c + Vector2(w * 0.58, height * 0.1), c + Vector2(w * 0.44, height * 0.48)])
                draw_colored_polygon(pts, c1)
                var pts2 = PackedVector2Array([c + Vector2(-w * 0.1, -height * 0.58), c + Vector2(w * 0.38, -height * 0.44), c + Vector2(w * 0.58, height * 0.1), c + Vector2(w * 0.1, height * 0.48), c + Vector2(-w * 0.05, 0)])
                draw_colored_polygon(pts2, c2)
                draw_polyline(PackedVector2Array([c + Vector2(-w * 0.36, -height * 0.2), c + Vector2(-w * 0.18, 0), c + Vector2(-w * 0.34, height * 0.24)]), Color(0.32, 0.32, 0.38), 5)
                draw_ellipse(c + Vector2(-w * 0.2, -height * 0.5), Vector2(w * 0.24, height * 0.08), Color(0.4, 0.68, 0.36, 0.85))
                monster_face(c, w, height)
            elif shape == "lantern":
                draw_circle(c, w * 0.72, Color(1, 0.75, 0.3, 0.22))
                draw_ellipse(c, Vector2(w * 0.5, height * 0.56), c1)
                for i in range(5):
                    draw_arc(c + Vector2((i - 2) * w * 0.13, 0), height * 0.54, -1.3, 1.3, 26, Color(c2, 0.65), 5)
                    draw_arc(c + Vector2((i - 2) * w * 0.13, 0), height * 0.54, PI - 1.3, PI + 1.3, 26, Color(c2, 0.45), 5)
                draw_rect(Rect2(c.x - w * 0.24, c.y - height * 0.66, w * 0.48, height * 0.13), Color(0.55, 0.35, 0.16))
                draw_rect(Rect2(c.x - w * 0.24, c.y + height * 0.53, w * 0.48, height * 0.13), Color(0.55, 0.35, 0.16))
                for i in range(5):
                    draw_line(c + Vector2(-w * 0.18 + i * w * 0.09, height * 0.66), c + Vector2(-w * 0.2 + i * w * 0.1, height * 0.88), Color(0.9, 0.3, 0.3), 5)
                draw_line(c + Vector2(0, -height * 0.66), c + Vector2(0, -height * 0.92), Color(0.4, 0.28, 0.14), 5)
                monster_face(c, w * 0.9, height * 0.9)
                feet_drawn = true
            elif shape == "balloon":
                for i in range(6):
                    var a0 = PI * (0.08 + i * 0.14)
                    draw_arc(c + Vector2(0, -height * 0.22), w * 0.56, a0, a0 + 0.32, 14, Color.from_hsv(i / 6.0, 0.72, 0.95), 34)
                draw_ellipse(c + Vector2(0, -height * 0.22), Vector2(w * 0.56, height * 0.5), Color(c1, 0.35))
                for sx in [-1, 1]:
                    draw_line(c + Vector2(sx * w * 0.34, height * 0.16), c + Vector2(sx * w * 0.22, height * 0.44), Color(0.45, 0.32, 0.18), 5)
                draw_rect(Rect2(c.x - w * 0.26, c.y + height * 0.42, w * 0.52, height * 0.3), Color(0.68, 0.48, 0.26))
                for i in range(4):
                    draw_line(c + Vector2(-w * 0.26 + i * w * 0.17, height * 0.42), c + Vector2(-w * 0.26 + i * w * 0.17, height * 0.72), Color(0.48, 0.32, 0.16), 5)
                monster_face(c + Vector2(0, -height * 0.24), w * 0.9, height * 0.9)
                feet_drawn = true
            elif shape == "umbrella":
                var pts = PackedVector2Array()
                for i in range(25):
                    var a = PI + PI * i / 24.0
                    pts.append(c + Vector2(cos(a) * w * 0.72, -height * 0.05 + sin(a) * height * 0.52))
                draw_colored_polygon(pts, c1)
                for i in range(5):
                    var a = PI + PI * i / 4.0
                    draw_line(c + Vector2(0, -height * 0.57), c + Vector2(cos(a) * w * 0.72, -height * 0.05 + sin(a) * height * 0.52), Color(c2, 0.7), 5)
                draw_line(c + Vector2(0, -height * 0.62), c + Vector2(0, height * 0.5), Color(0.35, 0.25, 0.16), 9)
                draw_arc(c + Vector2(w * 0.14, height * 0.5), w * 0.14, 0, PI, 20, Color(0.35, 0.25, 0.16), 9)
                for i in range(6):
                    var rx = c.x - w * 0.62 + i * w * 0.25
                    draw_line(Vector2(rx, c.y - height * 0.02), Vector2(rx - 12, c.y + height * 0.24), Color(0.5, 0.8, 1, 0.85), 5)
                monster_face(c + Vector2(0, -height * 0.18), w * 0.86, height * 0.86)
            else:  # turtle 龜山島
                draw_ellipse(c + Vector2(0, height * 0.18), Vector2(w * 0.62, height * 0.38), c2)
                draw_ellipse(c + Vector2(0, height * 0.05), Vector2(w * 0.56, height * 0.4), c1)
                for i in range(6):
                    var pp = c + Vector2(sin(i * 2.4) * w * 0.36, -height * 0.12 + cos(i * 1.7) * height * 0.2)
                    draw_arc(pp, w * 0.15, 0, TAU, 6, Color(c2, 0.8), 5)
                var isle = PackedVector2Array([c + Vector2(-w * 0.3, -height * 0.3), c + Vector2(w * 0.05, -height * 0.72), c + Vector2(w * 0.42, -height * 0.34)])
                draw_colored_polygon(isle, Color(0.4, 0.68, 0.38))
                draw_circle(c + Vector2(-w * 0.62, -height * 0.08), w * 0.22, Color(0.62, 0.82, 0.52))
                for sx in [-1, 1]:
                    draw_ellipse(feet + Vector2(sx * w * 0.42, -12), Vector2(w * 0.18, 14), c2)
                monster_face(c + Vector2(-w * 0.58, -height * 0.12), w * 0.5, height * 0.6)
                feet_drawn = true
        "demon", "REdragon", "REtbird", "REgolem":
            if shape == "REdragon":
                for i in range(7):
                    var pp = c + Vector2(sin(i * 0.9) * w * 0.42, height * 0.42 - i * height * 0.15)
                    draw_circle(pp, w * (0.3 - i * 0.02), c1 if i % 2 == 0 else c1.lightened(0.15))
                    var spike = PackedVector2Array([pp + Vector2(-14, -w * 0.22), pp + Vector2(0, -w * 0.48), pp + Vector2(14, -w * 0.22)])
                    draw_colored_polygon(spike, c2)
                var head = c + Vector2(sin(6 * 0.9) * w * 0.42, -height * 0.52)
                draw_ellipse(head, Vector2(w * 0.36, height * 0.26), c1)
                draw_ellipse(head + Vector2(-w * 0.3, height * 0.08), Vector2(w * 0.24, height * 0.13), c1.lightened(0.18))
                for sx in [-1, 1]:
                    draw_line(head + Vector2(sx * w * 0.16, -height * 0.2), head + Vector2(sx * w * 0.42, -height * 0.46), Color(0.95, 0.85, 0.55), 9)
                    draw_arc(head + Vector2(-w * 0.42, height * 0.1), w * 0.3, 2.6, 4.4, 20, Color(0.95, 0.9, 0.75), 5)
                monster_face(head + Vector2(-w * 0.08, -height * 0.04), w * 0.66, height * 0.72)
                feet_drawn = true
            elif shape == "REtbird":
                for sx in [-1, 1]:
                    for k in range(3):
                        var wing = PackedVector2Array([c + Vector2(sx * w * 0.18, -height * 0.05), c + Vector2(sx * w * (0.95 - k * 0.12), -height * (0.62 - k * 0.2)), c + Vector2(sx * w * (0.6 - k * 0.08), height * 0.22)])
                        draw_colored_polygon(wing, Color.from_hsv(0.05 + k * 0.035, 0.88, 0.95))
                    for k in range(3):
                        draw_arc(c + Vector2(sx * w * 0.2, height * 0.34), w * (0.42 + k * 0.14), 0.5 if sx > 0 else 1.9, 1.7 if sx > 0 else 3.1, 24, Color.from_hsv(0.02 + k * 0.04, 0.9, 0.95), 13)
                draw_ellipse(c, Vector2(w * 0.42, height * 0.5), c1)
                draw_circle(c + Vector2(0, -height * 0.48), w * 0.3, c1.lightened(0.12))
                for i in range(5):
                    var a = -PI * 0.85 + i * PI * 0.18
                    draw_line(c + Vector2(cos(a) * w * 0.16, -height * 0.68), c + Vector2(cos(a) * w * 0.44, -height * 0.68 + sin(a) * height * 0.3), Color(0.95, 0.35, 0.2), 10)
                var beak = PackedVector2Array([c + Vector2(-w * 0.14, -height * 0.42), c + Vector2(w * 0.14, -height * 0.42), c + Vector2(0, -height * 0.24)])
                draw_colored_polygon(beak, Color(0.98, 0.72, 0.2))
                monster_face(c + Vector2(0, -height * 0.5), w * 0.56, height * 0.62)
            elif shape == "REgolem":
                draw_rect(Rect2(c.x - w * 0.52, c.y - height * 0.42, w * 1.04, height * 0.92), c1)
                for sx in [-1, 1]:
                    draw_rect(Rect2(c.x + sx * w * 0.52 - (w * 0.3 if sx > 0 else 0), c.y - height * 0.34, w * 0.3, height * 0.72), c2)
                    draw_circle(c + Vector2(sx * w * 0.67, height * 0.44), w * 0.19, c1)
                    draw_rect(Rect2(c.x + sx * w * 0.34 - w * 0.17, c.y + height * 0.48, w * 0.34, height * 0.2), c2)
                for i in range(4):
                    draw_line(c + Vector2(-w * 0.52, -height * 0.42 + i * height * 0.24), c + Vector2(w * 0.52, -height * 0.42 + i * height * 0.24), Color(c2, 0.75), 6)
                    draw_line(c + Vector2(-w * 0.3 + i * w * 0.2, -height * 0.42), c + Vector2(-w * 0.3 + i * w * 0.2, height * 0.5), Color(c2, 0.55), 5)
                draw_circle(c + Vector2(0, height * 0.14), w * 0.17, Color(0.45, 0.95, 0.85))
                draw_circle(c + Vector2(0, height * 0.14), w * 0.1, Color(0.9, 1, 0.98))
                draw_ellipse(c + Vector2(-w * 0.3, -height * 0.44), Vector2(w * 0.28, height * 0.09), Color(0.4, 0.68, 0.36))
                monster_face(c + Vector2(0, -height * 0.22), w * 0.8, height * 0.8)
                feet_drawn = true
            else:  # demon
                for sx in [-1, 1]:
                    var wing = PackedVector2Array([c + Vector2(sx * w * 0.3, -height * 0.3), c + Vector2(sx * w * 1.0, -height * 0.78), c + Vector2(sx * w * 0.78, -height * 0.28), c + Vector2(sx * w * 0.95, height * 0.08), c + Vector2(sx * w * 0.38, height * 0.12)])
                    draw_colored_polygon(wing, Color(0.22, 0.1, 0.38, 0.92))
                    var horn = PackedVector2Array([c + Vector2(sx * w * 0.3, -height * 0.52), c + Vector2(sx * w * 0.62, -height * 0.92), c + Vector2(sx * w * 0.12, -height * 0.62)])
                    draw_colored_polygon(horn, Color(0.92, 0.85, 0.7))
                draw_arc(c + Vector2(w * 0.55, height * 0.3), w * 0.36, -0.6, 1.8, 26, c2, 12)
                var tip = PackedVector2Array([c + Vector2(w * 0.82, height * 0.5), c + Vector2(w * 1.0, height * 0.68), c + Vector2(w * 0.66, height * 0.66)])
                draw_colored_polygon(tip, Color(0.9, 0.3, 0.35))
                draw_ellipse(c, Vector2(w * 0.52, height * 0.54), c1)
                draw_ellipse(c + Vector2(0, height * 0.2), Vector2(w * 0.34, height * 0.3), Color(0.85, 0.6, 0.9, 0.5))
                draw_line(c + Vector2(w * 0.62, height * 0.55), c + Vector2(w * 0.62, -height * 0.62), Color(0.55, 0.42, 0.2), 9)
                for dx in [-0.14, 0.0, 0.14]:
                    draw_line(c + Vector2(w * (0.62 + dx), -height * 0.62), c + Vector2(w * (0.62 + dx), -height * 0.88), Color(0.85, 0.88, 0.92), 7)
                draw_line(c + Vector2(w * 0.48, -height * 0.62), c + Vector2(w * 0.76, -height * 0.62), Color(0.85, 0.88, 0.92), 7)
                monster_face(c, w, height)
        _:  # slime / ball / 未知：依名字變化（觸角/斑點/條紋）
            var h = abs(hash(name)) % 3
            draw_ellipse(c + Vector2(0, height * 0.06), Vector2(w * 0.54, height * 0.46), Color(c1, 0.92))
            draw_ellipse(c + Vector2(-w * 0.18, -height * 0.18), Vector2(w * 0.2, height * 0.16), Color(1, 1, 1, 0.5))
            if h == 0:
                for sx in [-1, 1]:
                    draw_line(c + Vector2(sx * w * 0.2, -height * 0.4), c + Vector2(sx * w * 0.42, -height * 0.72), c2, 8)
                    draw_circle(c + Vector2(sx * w * 0.44, -height * 0.74), 15, Color(1, 0.85, 0.3))
            elif h == 1:
                for i in range(7):
                    draw_circle(c + Vector2(sin(i * 2.6) * w * 0.38, cos(i * 2.0) * height * 0.32), 14, Color(c2, 0.55))
            else:
                for i in range(3):
                    draw_arc(c + Vector2(0, -height * 0.18 + i * height * 0.22), w * 0.5, 0.3, PI - 0.3, 28, Color(c2, 0.55), 9)
            monster_face(c, w, height)
    if not feet_drawn:
        draw_circle(c + Vector2(-w * 0.56, height * 0.1), w * 0.12, c1)
        draw_circle(c + Vector2(w * 0.56, height * 0.1), w * 0.12, c1)
        draw_ellipse(feet + Vector2(-w * 0.24, -8), Vector2(w * 0.17, 12), c2)
        draw_ellipse(feet + Vector2(w * 0.24, -8), Vector2(w * 0.17, 12), c2)
    if boss:
        var cy = c.y - height * 0.62
        var crown = PackedVector2Array()
        for i in range(7):
            var x = c.x - w * 0.3 + w * 0.6 * i / 6.0
            crown.append(Vector2(x, cy - (height * 0.17 if i % 2 == 0 else height * 0.05)))
        crown.append(Vector2(c.x + w * 0.3, cy + height * 0.05))
        crown.append(Vector2(c.x - w * 0.3, cy + height * 0.05))
        draw_colored_polygon(crown, Color(1, 0.82, 0.25))
        draw_circle(c + Vector2(0, cy - height * 0.02), 10, Color(0.9, 0.25, 0.35))


func enemy_art(e: Dictionary) -> Array:
    var art = e.get("art", {})
    if art is Dictionary:
        return [str(art.get("s", "ball")), art.get("c", [])]
    return ["ball", []]

func draw_battle():
    var i = battle_stage
    var c = city(i)
    var th = "dark" if (battle_boss and i == 16) else c["th"]
    if th == "coast":
        th = "beach"
    var bg = get_tex("battle_" + th) if has_tex_file("battle_" + th) else get_tex("bg_battle")
    var off = shake_off()
    draw_texture_rect(bg, Rect2(off - Vector2(24, 24), Vector2(768, 1328)), false)
    if battle_boss:
        draw_rect(Rect2(0, 0, 720, 1280), Color(0.25, 0.03, 0.1, 0.18))
    panel(Rect2(18, 18, 430, 72), Color(0.07, 0.12, 0.24, 0.85), GOLD, 20)
    label("%s%s" % [c["n"], "・頭目戰" if battle_boss else ""], Vector2(40, 66), 36, Color(1, 0.9, 0.55))
    # 敵人
    var n = enemies.size()
    for idx in range(n):
        var e = enemies[idx]
        var death = float(e.get("death_t", -1))
        if int(e["hp"]) <= 0 and (death < 0 or death > 0.5):
            continue
        var ex = 720.0 * (idx + 1) / (n + 1) + 60
        var eh = 300.0 if e.get("boss", false) else (240.0 if n == 1 else 195.0)
        var lunge: Vector2 = e.get("lunge_off", Vector2.ZERO)
        var feet = Vector2(ex, 720) + off + lunge + Vector2(float(e.get("kx", 0)), sin(t * 2.6 + idx) * 6)
        var a = enemy_art(e)
        if death >= 0:
            var dp = clamp(death / 0.5, 0.0, 1.0)
            feet += Vector2(0, dp * 46)
            draw_monster(e["name"], a[0], a[1], feet, eh * (1.0 - dp * 0.35), e.get("boss", false), true, e.get("elite", false))
            draw_circle(feet + Vector2(0, -eh * 0.4), eh * 0.42 * dp, Color(1, 1, 1, 0.35 * (1.0 - dp)))
            continue
        if idx == target_idx and not busy:
            var ring_r = 86.0 + sin(t * 5.0) * 7.0
            draw_arc(feet + Vector2(0, 6), ring_r, 0, TAU, 40, Color(1, 0.85, 0.25, 0.85), 5)
        draw_monster(e["name"], a[0], a[1], feet, eh, e.get("boss", false), float(e.get("flash", 0)) > 0, e.get("elite", false))
        nameplate(feet + Vector2(0, -eh - 34), e["name"], 25)
        hpbar(feet + Vector2(-110, 14), int(e["hp"]), int(e["maxhp"]), Color(0.92, 0.32, 0.3), 220, float(e.get("disp_hp", e["hp"])))
        if idx == target_idx and not busy:
            label("▼", feet + Vector2(-40, -eh - 78 + sin(t * 5.0) * 7.0), 40, Color(1, 0.85, 0.25), HORIZONTAL_ALIGNMENT_CENTER, 80, 5)
        btns.append({"r": Rect2(feet.x - 110, feet.y - eh, 220, eh), "id": "target_%d" % idx})
    # 隊伍（左下橫列）
    var members = party()
    while member_disp.size() < members.size():
        member_disp.append(float(members[member_disp.size()]["hp"]))
    for idx in range(members.size()):
        var m = members[idx]
        member_disp[idx] = move_toward(float(member_disp[idx]), float(maxi(int(m["hp"]), 0)), 0.016 * member_stats(m)["maxhp"] * 0.9)
        var aoff: Vector2 = actor_off.get(idx, Vector2.ZERO)
        var feet = Vector2(92 + idx * 104, 958) + aoff + off * 0.5
        var tint = Color.WHITE
        if int(m["hp"]) <= 0:
            tint = Color(0.45, 0.45, 0.5, 0.75)
        elif float(actor_flash.get(idx, 0)) > 0:
            tint = Color(1, 0.5, 0.5)
        var idle_bob = sin(t * 2.6 + idx * 1.4) * 3.0 if int(m["hp"]) > 0 else 0.0
        sprite(member_sprite(m), feet + Vector2(0, idle_bob), 172, tint)
        var s = member_stats(m)
        nameplate(feet + Vector2(0, -186), "%s Lv%d" % [m["name"], int(m["lv"])], 20)
        hpbar(feet + Vector2(-46, 8), int(m["hp"]), s["maxhp"], Color(0.35, 0.88, 0.45), 92, float(member_disp[idx]))
        label("MP %d/%d" % [int(m["mp"]), s["maxmp"]], feet + Vector2(-52, 58), 20, Color(0.75, 0.9, 1), HORIZONTAL_ALIGNMENT_CENTER, 104, 4)
        if idx == cur_ally and not busy:
            label("▼", feet + Vector2(-40, -232 + sin(t * 5.0) * 6.0), 36, Color(1, 0.85, 0.25), HORIZONTAL_ALIGNMENT_CENTER, 80, 5)
    var yfeet = Vector2(648, 958) + yaya_off + Vector2(0, sin(t * 3.4) * 2.5)
    sprite("yaya", yfeet, 118)
    nameplate(yfeet + Vector2(0, -146), "芽芽", 22)
    if hurt_vig_t > 0:
        var va = clamp(hurt_vig_t / 0.45, 0.0, 1.0) * 0.32
        draw_rect(Rect2(0, 0, 720, 90), Color(0.85, 0.1, 0.1, va))
        draw_rect(Rect2(0, 1190, 720, 90), Color(0.85, 0.1, 0.1, va))
        draw_rect(Rect2(0, 0, 60, 1280), Color(0.85, 0.1, 0.1, va * 0.8))
        draw_rect(Rect2(660, 0, 60, 1280), Color(0.85, 0.1, 0.1, va * 0.8))
    # 訊息＋指令
    panel(Rect2(20, 1022, 680, 70), NAVY, GOLD, 20)
    wrap_label(log_text, Vector2(42, 1068), 29, CREAM, 640, 2)
    if busy:
        return
    if battle_menu == "main" and cur_ally >= 0:
        var m = members[cur_ally]
        var btn_labels = ["攻擊", "技能", "道具", "笑話考題"]
        for k in range(4):
            var r = Rect2(28 + (k % 2) * 348, 1106 + (k / 2) * 84, 336, 76)
            add_btn(r, "bact_%d" % k, btn_labels[k], 36)
        add_btn(Rect2(560, 1106 - 84, 132, 68), "bflee", "逃跑", 30)
    elif battle_menu == "skill" and cur_ally >= 0:
        var m = members[cur_ally]
        var skills = learned_skills(m)
        for k in range(mini(skills.size(), 6)):
            var sk = D["SK"][skills[k]]
            var r = Rect2(28 + (k % 2) * 348, 1106 + (k / 2) * 0, 336, 76)
            r.position.y = 1106 - (mini(skills.size(), 6) - 1 - k) / 2 * 84 + ((k / 2) * 0)
            # 由下往上兩欄排列
            var rows = (mini(skills.size(), 6) + 1) / 2
            r.position.y = 1106 + (k / 2) * 84 - (rows - 1) * 84
            add_btn(r, "bskill_" + skills[k], "%s MP%d" % [sk["n"], int(sk["mp"])], 31, CREAM if int(m["mp"]) >= int(sk["mp"]) else Color(0.6, 0.6, 0.62))
        add_btn(Rect2(560, 1022 - 84, 132, 68), "bback", "返回", 30)
    elif battle_menu == "item":
        var ids = []
        for id in D["IT"]:
            if int(G["items"].get(id, 0)) > 0:
                ids.append(id)
        if ids.is_empty():
            label("沒有道具了", Vector2(28, 1150), 32, CREAM, HORIZONTAL_ALIGNMENT_LEFT, 400, 5)
        for k in range(mini(ids.size(), 6)):
            var rows = (mini(ids.size(), 6) + 1) / 2
            var r = Rect2(28 + (k % 2) * 348, 1106 + (k / 2) * 84 - (rows - 1) * 84, 336, 76)
            add_btn(r, "bitem_" + ids[k], "%s ×%d" % [D["IT"][ids[k]]["n"], int(G["items"][ids[k]])], 31)
        add_btn(Rect2(560, 1022 - 84, 132, 68), "bback", "返回", 30)
    elif battle_menu == "quiz" and not quiz_cur.is_empty():
        panel(Rect2(44, 250, 632, 560), Color(0.07, 0.11, 0.26, 0.97), GOLD, 26)
        label("笑話考題（連對 %d/5）" % quiz_streak, Vector2(76, 322), 38, Color(1, 0.9, 0.5))
        wrap_label(quiz_cur["q"], Vector2(76, 392), 34, CREAM, 568, 4)
        var opts = quiz_cur["opts"]
        for k in range(opts.size()):
            add_btn(Rect2(80, 540 + k * 88, 560, 76), "bquiz_%d" % k, "%d. %s" % [k + 1, opts[k]], 31)

func learned_skills(m: Dictionary) -> Array:
    var out = []
    for pair in D["CLS"][m["cls"]]["sk"]:
        if int(m["lv"]) >= int(pair[0]):
            out.append(pair[1])
    return out

func draw_ending():
    draw_texture_rect(get_tex("bg_title"), Rect2(0, 0, 720, 1280), false)
    draw_rect(Rect2(0, 0, 720, 1280), Color(0.04, 0.07, 0.16, 0.45))
    panel(Rect2(46, 300, 628, 560), Color(0.07, 0.11, 0.24, 0.95), GOLD, 28)
    label("台灣和平了！", Vector2(46, 410), 62, Color(1, 0.92, 0.6), HORIZONTAL_ALIGNMENT_CENTER, 628, 6)
    wrap_label("魔王撒旦諾斯倒下了，黑霧散去。\n你和芽芽環島17站，守護了這塊土地。\n\n羈絆值：%d\n芽芽：主人，我們回家吃罐罐汪！\n\n（副本：各站暗黑頭目與稀世珍寶還等著你，繼續冒險吧！）" % int(G.get("bond", 0)), Vector2(86, 480), 33, CREAM, 548, 10)
    add_btn(Rect2(170, 900, 380, 84), "ending_continue", "繼續冒險", 38)

# ---------- 戰鬥 ----------
func make_enemy(key: String) -> Dictionary:
    var base = D["EN"][key]
    var e = base.duplicate(true)
    e["key"] = key
    e["name"] = base.get("n", key)
    e["maxhp"] = int(base["hp"])
    e["hp"] = int(base["hp"])
    e["flash"] = 0.0
    e["kx"] = 0.0
    e["lunge_off"] = Vector2.ZERO
    e["death_t"] = -1.0
    e["disp_hp"] = float(base["hp"])
    e["boss"] = base.has("boss")
    e["elite"] = base.get("art", {}).get("elite", 0) == 1 if base.get("art") is Dictionary else false
    if key == "demon":
        e["art"] = {"s": "demon", "c": ["#4a2a7a", "#1a0b2e"]}
    return e

func start_battle(boss: bool):
    if trans_t >= 0 or state == "battle":
        return
    var i = stage()
    battle_stage = i
    battle_boss = boss
    enemies = []
    if boss:
        if i == 16:
            enemies.append(make_enemy("demon"))
        else:
            enemies.append(make_enemy("b%d" % i))
            # 頭目護衛（精英小怪）
            var n = city(i)["mon"].size()
            enemies.append(make_enemy("g%d_%d" % [i, randi() % n]))
        log_text = "頭目 %s 出現了！" % enemies[0]["name"]
        play_music("bgm_boss")
    else:
        var count = 1 + (1 if randf() < 0.55 else 0) + (1 if randf() < 0.25 else 0)
        var n = city(i)["mon"].size()
        for k in range(count):
            enemies.append(make_enemy("m%d_%d" % [i, randi() % n]))
        log_text = "野生%s出現了！芽芽準備好了！" % enemies[0]["name"]
        play_music("bgm_battle")
    overlay = ""
    target_idx = 0
    quiz_used_battle = false
    save_game(true)  # 進戰鬥前自動存檔，閃退重進回到戰鬥前狀態
    sfx("quiz")
    begin_transition("battle", ("頭目 %s 出現！" % enemies[0]["name"]) if boss else ("野生%s出現！" % enemies[0]["name"]))

func alive_enemies() -> Array:
    return enemies.filter(func(e): return int(e["hp"]) > 0)
func alive_party() -> Array:
    var out = []
    for idx in range(party().size()):
        if int(party()[idx]["hp"]) > 0:
            out.append(idx)
    return out

func begin_ally_turns():
    ally_queue = alive_party()
    next_ally()

func next_ally():
    battle_menu = "main"
    if alive_enemies().is_empty():
        battle_win()
        return
    while not ally_queue.is_empty():
        cur_ally = ally_queue.pop_front()
        if int(party()[cur_ally]["hp"]) > 0:
            log_text = "%s 的回合（點怪物選目標）" % party()[cur_ally]["name"]
            return
    cur_ally = -1
    enemy_turn()

func enemy_pos(idx: int) -> Vector2:
    var n = enemies.size()
    return Vector2(720.0 * (idx + 1) / (n + 1) + 60, 560)

func calc_damage(atk: float, defv: float, powv: float, elem_a: String, elem_d: String, crit_chance := 0.1) -> Array:
    var crit = randf() < crit_chance
    var dmg = atk * powv * 100.0 / (100.0 + defv * 4.0) * randf_range(0.9, 1.1) * elem_mult(elem_a, elem_d)
    if crit:
        dmg *= 1.7
    return [maxi(1, int(round(dmg))), crit]

func hit_enemy(idx: int, dmg: int, crit: bool, who: String, magic := false, fx_done := false):
    if idx < 0 or idx >= enemies.size():
        return
    var e = enemies[idx]
    e["hp"] = int(e["hp"]) - dmg
    e["flash"] = 0.22
    e["kx"] = 64.0 if crit else 38.0
    if not fx_done:
        spawn_fx("hero_arc", enemy_pos(idx) + Vector2(0, 40), Color(1, 0.85, 0.35), Color.WHITE, 1.0, 0.45)
    add_trauma(0.62 if crit else 0.38)
    hitstop_t = 0.085 if crit else 0.05
    sfx("thump", -3, randf_range(0.92, 1.05))
    sfx("hit", -6, randf_range(0.95, 1.1))
    if crit:
        sfx("crit", -5)
    burst(enemy_pos(idx) + Vector2(0, 30), Color(1, 0.85, 0.35) if crit else Color(1, 0.97, 0.85), 24 if crit else 13, 380 if crit else 280, 8, 620, 0.5, "spark")
    if int(e["hp"]) <= 0 and float(e.get("death_t", -1)) < 0:
        e["death_t"] = 0.0
        burst(enemy_pos(idx) + Vector2(0, 40), Color(1, 1, 1, 0.9), 26, 320, 9, 300, 0.8, "star")
        sfx("pop", -4, 0.7)
    add_float(("暴擊 " if crit else "") + "-%d" % dmg, enemy_pos(idx) + Vector2(0, -190), Color(1, 0.85, 0.2) if crit else Color.WHITE, crit)
    log_text = "%s！%s 受到 %d 傷害" % [who, e["name"], dmg]

func tween_off(getter: Callable, setter: Callable, to: Vector2, dur: float, ease_pow := 2.0):
    var from: Vector2 = getter.call()
    var el := 0.0
    while el < dur:
        await get_tree().process_frame
        el += get_process_delta_time()
        var p = clamp(el / dur, 0.0, 1.0)
        var e = 1.0 - pow(1.0 - p, ease_pow)
        setter.call(from.lerp(to, e))
    setter.call(to)

func ally_attack(powv: float, elem: String, who: String, all := false, magic := false, force_crit := false, sid := ""):
    if cur_ally < 0 or cur_ally >= party().size() or alive_enemies().is_empty() or trans_t >= 0:
        return
    var _t0 = Time.get_ticks_msec()
    var actor = cur_ally
    var m = party()[actor]
    var st = member_stats(m)
    var atk = float(st["mag"] if magic else st["atk"])
    var crit_ch = 0.25 if m["cls"] == "thief" else 0.1
    var style = member_style(m)
    var sk: Dictionary = D["SK"].get(sid, {}) if sid != "" else {}
    var targets: Array = []
    if all:
        for idx in range(enemies.size()):
            if int(enemies[idx]["hp"]) > 0:
                targets.append(idx)
    else:
        if target_idx >= enemies.size() or int(enemies[target_idx]["hp"]) <= 0:
            target_idx = enemies.find(alive_enemies()[0])
        targets = [target_idx]
    var home := Vector2.ZERO
    var actor_feet = Vector2(92 + actor * 104, 958)
    var ranged = magic or bool(style["ranged"])
    if ranged:
        # 遠程職業/夥伴（法師星芒、祭司聖印、獵人箭、莉娜火球、小芸水彈、菲兒羽箭）：蓄力 -> 投射物 -> 專屬爆發
        sfx("magic" if magic else "whoosh", -6, 1.1 if magic else 1.35)
        await tween_off(func(): return actor_off.get(actor, Vector2.ZERO),
            func(v): actor_off[actor] = v, Vector2(0, -34), 0.2, 2.0)
        var cast_col: Color = style["col"]
        if sid != "":
            cast_col = elem_colors(skill_elem(sid, sk, elem))[0]
        burst(actor_feet + Vector2(0, -128), cast_col, 14, 150, 8, -260, 0.6, str(style["shape"]))
        var proj_shape = str(style["shape"])
        if sid != "":
            proj_shape = elem_shape(skill_elem(sid, sk, elem))
        for idx in targets:
            spawn_proj(actor_feet + Vector2(24, -128), enemy_pos(idx) + Vector2(0, 30), cast_col, style["col2"], proj_shape, 0.2)
        await get_tree().create_timer(0.2).timeout
        sfx("thump", -4, 1.05)
        for idx in targets:
            if sid != "":
                spawn_skill_fx(m, sid, sk, actor_feet, enemy_pos(idx) + Vector2(0, 30), all)
            else:
                spawn_style_fx(m, actor_feet, enemy_pos(idx) + Vector2(0, 30))
            var r = calc_damage(atk, float(enemies[idx]["def"]), powv, elem, str(enemies[idx].get("elem", "")), 1.0 if force_crit else crit_ch)
            hit_enemy(idx, r[0], r[1], who, true, true)
        await get_tree().create_timer(0.16).timeout
        await tween_off(func(): return actor_off.get(actor, Vector2.ZERO),
            func(v): actor_off[actor] = v, home, 0.2, 2.0)
        last_attack_dur = (Time.get_ticks_msec() - _t0) / 1000.0
    else:
        # 近戰（勇者光斬、騎士十字斬、盜賊殘影、巴恩大地斬、阿影影縫）：後撤蓄力 -> 突進 -> 專屬斬擊 -> 回位
        var tp = enemy_pos(targets[0])
        await tween_off(func(): return actor_off.get(actor, Vector2.ZERO),
            func(v): actor_off[actor] = v, Vector2(-26, 6), 0.13, 2.0)
        sfx("whoosh", -5, randf_range(1.0, 1.12))
        if str(style["kind"]) == "thief_shadow" or str(style["kind"]) == "shadow_x":
            burst(actor_feet + Vector2(0, -80), style["col2"], 12, 120, 9, -40, 0.5, "circle")
        var dash_to = (tp + Vector2(-150, 130)) - actor_feet
        await tween_off(func(): return actor_off.get(actor, Vector2.ZERO),
            func(v): actor_off[actor] = v, dash_to, 0.15, 1.4)
        for idx in targets:
            if sid != "":
                spawn_skill_fx(m, sid, sk, actor_feet, enemy_pos(idx) + Vector2(0, 30), all)
            else:
                spawn_style_fx(m, actor_feet, enemy_pos(idx) + Vector2(0, 30))
            var r = calc_damage(atk, float(enemies[idx]["def"]), powv, elem, str(enemies[idx].get("elem", "")), 1.0 if force_crit else crit_ch)
            hit_enemy(idx, r[0], r[1], who, false, true)
        await get_tree().create_timer(0.15).timeout
        await tween_off(func(): return actor_off.get(actor, Vector2.ZERO),
            func(v): actor_off[actor] = v, home, 0.24, 2.2)
        last_attack_dur = (Time.get_ticks_msec() - _t0) / 1000.0

func after_ally_action():
    busy = true
    await get_tree().create_timer(0.22).timeout
    busy = false
    if alive_enemies().is_empty():
        battle_win()
        return
    next_ally()

func do_attack():
    if busy or cur_ally < 0:
        return
    busy = true
    await ally_attack(1.0, str(party()[cur_ally]["elem"]), party()[cur_ally]["name"] + " 攻擊")
    after_ally_action()

func do_skill(sid: String):
    if busy or cur_ally < 0:
        return
    var m = party()[cur_ally]
    var sk = D["SK"][sid]
    if int(m["mp"]) < int(sk["mp"]):
        log_text = "MP 不足！"
        sfx("hurt")
        return
    busy = true
    m["mp"] = int(m["mp"]) - int(sk["mp"])
    var s = member_stats(m)
    match sk["type"]:
        "phys", "mag":
            var hits = int(sk.get("hits", 1))
            for h in range(hits):
                await ally_attack(float(sk["pow"]), str(sk.get("elem", m["elem"])), "%s %s" % [m["name"], sk["n"]], sk["tgt"] == "all", sk["type"] == "mag", false, sid)
                if h < hits - 1:
                    await get_tree().create_timer(0.08).timeout
            if sk.has("steal") and randf() < 0.6:
                var g = randi_range(10, 30 + stage() * 10)
                G["gold"] = int(G["gold"]) + g
                add_float("+%dG" % g, Vector2(300, 420), Color(1, 0.9, 0.4))
        "heal":
            sfx("heal")
            var amount = int(s["mag"] * float(sk["pow"]) + float(sk.get("flat", 0)))
            var heal_target_idx := 0
            if sk["tgt"] == "allies":
                for mm in party():
                    if int(mm["hp"]) > 0:
                        mm["hp"] = mini(member_stats(mm)["maxhp"], int(mm["hp"]) + amount)
                log_text = "%s %s！全員回復 %d" % [m["name"], sk["n"], amount]
            else:
                var target = party()[0]
                for mm in party():
                    if int(mm["hp"]) > 0 and int(mm["hp"]) < int(target["hp"]):
                        target = mm
                heal_target_idx = party().find(target)
                target["hp"] = mini(member_stats(target)["maxhp"], int(target["hp"]) + amount)
                log_text = "%s %s！%s 回復 %d" % [m["name"], sk["n"], target["name"], amount]
            add_float("+" + str(amount), Vector2(240, 700), Color(0.5, 1, 0.6), true)
            if sk["tgt"] == "allies":
                for j in range(party().size()):
                    if int(party()[j]["hp"]) > 0:
                        spawn_heal_fx(Vector2(92 + j * 104, 880), true)
            else:
                spawn_heal_fx(Vector2(92 + heal_target_idx * 104, 880))
        "revive":
            sfx("heal")
            var revived = false
            for j in range(party().size()):
                var mm = party()[j]
                if int(mm["hp"]) <= 0:
                    mm["hp"] = member_stats(mm)["maxhp"] / 2
                    log_text = "%s 復活了！" % mm["name"]
                    spawn_heal_fx(Vector2(92 + j * 104, 880), true, true)
                    revived = true
                    break
            if not revived:
                log_text = "沒有倒下的夥伴…"
        "buff":
            sfx("heal")
            m["buff_def"] = int(m.get("buff_def", 0)) + 1
            log_text = "%s %s！防禦提升" % [m["name"], sk["n"]]
            if sk["tgt"] == "allies":
                for j in range(party().size()):
                    if int(party()[j]["hp"]) > 0:
                        spawn_buff_fx(Vector2(92 + j * 104, 880), Color(1, 0.88, 0.45) if sid == "bless" else Color(0.55, 0.85, 1))
            else:
                spawn_buff_fx(Vector2(92 + cur_ally * 104, 880))
    after_ally_action()

func do_item(id: String):
    if busy or cur_ally < 0:
        return
    busy = true
    var it = D["IT"][id]
    if int(G["items"].get(id, 0)) <= 0:
        busy = false
        return
    G["items"][id] = int(G["items"][id]) - 1
    sfx("heal")
    spawn_heal_fx(Vector2(92 + cur_ally * 104, 880))
    if id == "elixir":
        for mm in party():
            var s = member_stats(mm)
            mm["hp"] = s["maxhp"]
            mm["mp"] = s["maxmp"]
        log_text = "萬靈藥！全員復活、HP/MP 全滿！"
    elif id == "phoenix":
        var revived = false
        for mm in party():
            if int(mm["hp"]) <= 0:
                mm["hp"] = member_stats(mm)["maxhp"] / 2
                log_text = "鳳凰之羽！%s 復活了！" % mm["name"]
                revived = true
                break
        if not revived:
            log_text = "沒有倒下的夥伴，羽毛先收好…"
            G["items"][id] = int(G["items"][id]) + 1
            busy = false
            return
    else:
        var target = party()[cur_ally]
        if it.has("hp"):
            target["hp"] = mini(member_stats(target)["maxhp"], int(target["hp"]) + int(it["hp"]))
        if it.has("mp"):
            target["mp"] = mini(member_stats(target)["maxmp"], int(target["mp"]) + int(it["mp"]))
        log_text = "%s 使用%s！" % [target["name"], it["n"]]
    after_ally_action()

func quiz_pool() -> Array:
    var pool = []
    var i = stage()
    for q in D["TWINFO"][i]["quiz"]:
        pool.append(q)
    for q in D["MAYORQ"][i]:
        pool.append(q)
    for q in D["BRAIN"]:
        pool.append([q[0], q[1], q[2], q[3], "腦筋急轉彎，答對就是聰明！"])
    for q in D["LIFEQ"]:
        pool.append(q)
    for q in D["FRAUDQ"]:
        pool.append(q)
    return pool

func bag_pick(pool: Array, bag_name: String):
    if not used_bags.has(bag_name) or used_bags[bag_name].is_empty():
        var idxs = range(pool.size())
        idxs.shuffle()
        used_bags[bag_name] = idxs
    return pool[used_bags[bag_name].pop_back()]

func open_quiz():
    var q = bag_pick(quiz_pool(), "quiz")
    var opts = [q[1], q[2], q[3]]
    opts.shuffle()
    quiz_cur = {"q": q[0], "opts": opts, "answer": q[1], "explain": q[4] if q.size() > 4 else ""}
    battle_menu = "quiz"

func answer_quiz(idx: int):
    if busy or cur_ally < 0:
        return
    busy = true
    var m = party()[cur_ally]
    battle_menu = "main"
    if quiz_cur["opts"][idx] == quiz_cur["answer"]:
        quiz_streak += 1
        sfx("quiz")
        log_text = "答對了！%s" % quiz_cur["explain"]
        await ally_attack(2.3, "light", m["name"] + " 考題暴擊", false, true, true, "flash")
        if quiz_streak >= 5:
            quiz_streak = 0
            var treasures = ["tw", "twm", "twb", "twd", "ts", "ta", "th", "tb"]
            var got = treasures[randi() % treasures.size()]
            G["gear_bag"].append(got)
            show_dialog(["連續答對5題！獲得珍寶裝備「%s」！\n到城鎮→裝備管理穿上吧。" % D["GEAR"][got]["n"]])
    else:
        quiz_streak = 0
        log_text = "答錯了…正解是「%s」。%s" % [quiz_cur["answer"], quiz_cur["explain"]]
        sfx("hurt")
    quiz_cur = {}
    after_ally_action()

func yaya_assist():
    var bond = int(G["bond"])
    if randf() > 0.3 + bond * 0.002:
        return
    var alive = alive_enemies()
    if alive.is_empty():
        return
    sfx("bark")
    var roll = randf()
    if roll < 0.55:
        var e = alive[randi() % alive.size()]
        var idx = enemies.find(e)
        var dmg = randi_range(6, 12) + stage() * 3 + bond / 10
        sfx("whoosh", -8, 1.5)
        var yto = (enemy_pos(idx) + Vector2(-120, 150)) - Vector2(648, 958)
        await tween_off(func(): return yaya_off, func(v): yaya_off = v, yto, 0.16, 1.4)
        spawn_yaya_fx(enemy_pos(idx) + Vector2(0, 30))
        hit_enemy(idx, dmg, false, "芽芽撲咬", false, true)
        add_float("汪！", Vector2(600, 740), Color(1, 0.8, 0.5), true)
        await get_tree().create_timer(0.12).timeout
        await tween_off(func(): return yaya_off, func(v): yaya_off = v, Vector2.ZERO, 0.22, 2.2)
    elif roll < 0.8:
        var g = randi_range(8, 25 + stage() * 8)
        G["gold"] = int(G["gold"]) + g
        log_text = "芽芽在草叢裡找到 %d G！" % g
        add_float("+%dG" % g, Vector2(600, 740), Color(1, 0.9, 0.4), true)
        burst(Vector2(648, 880), Color(1, 0.88, 0.35), 14, 170, 7, -200, 0.7, "coin")
        sfx("coin")
    else:
        for mm in party():
            if int(mm["hp"]) > 0:
                mm["hp"] = mini(member_stats(mm)["maxhp"], int(mm["hp"]) + 12 + stage() * 2)
        log_text = "芽芽搖尾巴打氣，全員回復！"
        sfx("heal")
        for j in range(party().size()):
            if int(party()[j]["hp"]) > 0:
                spawn_heal_fx(Vector2(92 + j * 104, 880))
    G["bond"] = bond + 1

func hurt_member(tidx: int, dmg: int, crit: bool):
    var m = party()[tidx]
    m["hp"] = int(m["hp"]) - dmg
    actor_flash[tidx] = 0.3
    actor_off[tidx] = Vector2(-16, 20)
    hurt_vig_t = 0.45
    add_trauma(0.55 if crit else 0.4)
    hitstop_t = max(hitstop_t, 0.07 if crit else 0.045)
    sfx("thump", -5, 0.85)
    sfx("hurt", -8, randf_range(0.95, 1.05))
    burst(Vector2(92 + tidx * 104, 880), Color(1, 0.55, 0.5), 13, 260, 7, 560, 0.45, "spark")
    add_float("-%d" % dmg, Vector2(92 + tidx * 104, 740), Color(1, 0.45, 0.45), crit)
    # 受擊後彈回（非同步，不擋流程）
    _spring_back(tidx)

func _spring_back(tidx: int):
    await get_tree().create_timer(0.09).timeout
    await tween_off(func(): return actor_off.get(tidx, Vector2.ZERO),
        func(v): actor_off[tidx] = v, Vector2.ZERO, 0.28, 2.6)

func enemy_turn():
    busy = true
    await get_tree().create_timer(0.4).timeout
    await yaya_assist()
    await get_tree().create_timer(0.25).timeout
    if alive_enemies().is_empty():
        busy = false
        battle_win()
        return
    for e in enemies:
        if int(e["hp"]) <= 0:
            continue
        var acts = int(e.get("acts", 1))
        for a in range(acts):
            var targets = alive_party()
            if targets.is_empty():
                break
            var tidx = targets[randi() % targets.size()]
            var m = party()[tidx]
            var st = member_stats(m)
            var defv = float(st["def"]) * (1.5 if int(m.get("buff_def", 0)) > 0 else 1.0)
            var skill = null
            if e.has("sk"):
                for pair in e["sk"]:
                    if randf() < float(pair[0]):
                        skill = pair[1]
                        break
            var eidx = enemies.find(e)
            if skill != null and skill["type"] == "heal":
                e["hp"] = mini(int(e["maxhp"]), int(e["hp"]) + 120)
                log_text = "%s %s，回復了！" % [e["name"], skill["n"]]
                sfx("heal", -6)
                spawn_heal_fx(enemy_pos(eidx) + Vector2(0, 40))
                add_float("+120", enemy_pos(eidx) + Vector2(0, -160), Color(0.5, 1, 0.6), true)
                await get_tree().create_timer(0.55).timeout
            elif skill != null and skill["tgt"] == "all":
                log_text = "%s %s！" % [e["name"], skill["n"]]
                sfx("magic", -5, 0.85)
                await tween_off(func(): return e.get("lunge_off", Vector2.ZERO),
                    func(v): e["lunge_off"] = v, Vector2(0, -56), 0.24, 2.0)
                add_trauma(0.7)
                sfx("thump", -2, 0.75)
                var skill_elem_name = "thunder" if str(skill["n"]).contains("雷") else str(skill.get("elem", e.get("elem", "dark")))
                for ti2 in alive_party():
                    spawn_elem_fx(skill_elem_name, Vector2(92 + ti2 * 104, 880), true)
                for ti in alive_party():
                    var mm = party()[ti]
                    var r = calc_damage(float(e["mag"] if skill["type"] == "mag" else e["atk"]), float(member_stats(mm)["def"]), float(skill["pow"]), str(skill.get("elem", e.get("elem", ""))), str(mm["elem"]), 0.05)
                    hurt_member(ti, r[0], r[1])
                log_text = "%s %s！全員受傷" % [e["name"], skill["n"]]
                await get_tree().create_timer(0.2).timeout
                await tween_off(func(): return e.get("lunge_off", Vector2.ZERO),
                    func(v): e["lunge_off"] = v, Vector2.ZERO, 0.26, 2.2)
            else:
                var powv = float(skill["pow"]) if skill != null else 1.0
                var atk = float(e["mag"] if skill != null and skill["type"] == "mag" else e["atk"])
                var r = calc_damage(atk, defv, powv, str(e.get("elem", "")), str(m["elem"]), 0.06)
                var dmg = r[0]
                # 前搖後撤 -> 撲向目標 -> 命中 -> 回位
                await tween_off(func(): return e.get("lunge_off", Vector2.ZERO),
                    func(v): e["lunge_off"] = v, Vector2(24, -14), 0.16, 2.0)
                sfx("whoosh", -7, 0.85)
                var eto = (Vector2(92 + tidx * 104, 958) + Vector2(86, -190)) - Vector2(720.0 * (eidx + 1) / (enemies.size() + 1) + 60, 720)
                await tween_off(func(): return e.get("lunge_off", Vector2.ZERO),
                    func(v): e["lunge_off"] = v, eto, 0.17, 1.4)
                if tidx == 0 and randf() < 0.18:
                    dmg = maxi(1, dmg / 3)
                    log_text = "芽芽擋下了攻擊！%s 只受 %d 傷害" % [m["name"], dmg]
                    sfx("bark")
                    await tween_off(func(): return yaya_off, func(v): yaya_off = v, Vector2(-430, -30), 0.12, 1.4)
                    hurt_member(tidx, dmg, false)
                    await tween_off(func(): return yaya_off, func(v): yaya_off = v, Vector2.ZERO, 0.24, 2.2)
                else:
                    log_text = "%s %s！%s 受到 %d 傷害" % [e["name"], skill["n"] if skill != null else "攻擊", m["name"], dmg]
                    if skill != null:
                        var se = "thunder" if str(skill["n"]).contains("雷") else str(skill.get("elem", e.get("elem", "dark")))
                        spawn_elem_fx(se, Vector2(92 + tidx * 104, 880))
                    else:
                        var ec = elem_colors(str(e.get("elem", "dark")))
                        spawn_fx("yaya_claw", Vector2(92 + tidx * 104, 880), ec[0], ec[1], 0.95, 0.42)
                    hurt_member(tidx, dmg, r[1])
                await get_tree().create_timer(0.16).timeout
                await tween_off(func(): return e.get("lunge_off", Vector2.ZERO),
                    func(v): e["lunge_off"] = v, Vector2.ZERO, 0.26, 2.2)
            await get_tree().create_timer(0.14).timeout
            if alive_party().is_empty():
                busy = false
                battle_lose()
                return
    busy = false
    begin_ally_turns()

func gain_exp(m: Dictionary, amount: int) -> Array:
    var msgs = []
    m["exp"] = int(m["exp"]) + amount
    while int(m["exp"]) >= exp_next(int(m["lv"])):
        m["exp"] = int(m["exp"]) - exp_next(int(m["lv"]))
        m["lv"] = int(m["lv"]) + 1
        var s = member_stats(m)
        m["hp"] = s["maxhp"]
        m["mp"] = s["maxmp"]
        msgs.append("%s 升級到 Lv%d！" % [m["name"], int(m["lv"])])
        var learned = learned_skills(m)
        var cls_skills = D["CLS"][m["cls"]]["sk"]
        for pair in cls_skills:
            if int(pair[0]) == int(m["lv"]):
                msgs.append("學會新技能「%s」！" % D["SK"][pair[1]]["n"])
    return msgs

func battle_win():
    if state != "battle" or trans_t >= 0 or win_started:
        return
    win_started = true
    busy = true
    cur_ally = -1
    var total_exp = 0
    var total_gold = 0
    var drops = []
    for e in enemies:
        total_exp += int(e.get("exp", 0))
        total_gold += int(e.get("g", 0))
        # 材料掉落
        var i = battle_stage
        for mat in D["MATS"][i]:
            if mat[1] == e["name"] and randf() < 0.55:
                G["mats"][mat[0]] = int(G["mats"].get(mat[0], 0)) + 1
                drops.append("材料「%s」" % mat[0])
        if randf() < 0.12:
            var item = ["herb", "ether", "antidote"][randi() % 3]
            G["items"][item] = int(G["items"].get(item, 0)) + 1
            drops.append(D["IT"][item]["n"])
    G["gold"] = int(G["gold"]) + total_gold
    var pages = ["勝利！獲得 %d 經驗、%d G。" % [total_exp, total_gold]]
    if not drops.is_empty():
        pages[0] += "\n掉落：" + "、".join(drops)
    var level_msgs = []
    for m in party():
        if int(m["hp"]) > 0:
            level_msgs += gain_exp(m, total_exp)
    # 勝利慶祝：彩帶 + 經驗/金幣跳字 + 升級光柱
    sfx("win", -3)
    for k in range(3):
        burst(Vector2(140 + k * 220, 420), [Color(1, 0.85, 0.3), Color(0.5, 0.9, 1), Color(1, 0.6, 0.75)][k], 30, 420, 8, 640, 1.0, "star")
    add_float("+%d EXP" % total_exp, Vector2(360, 560), Color(0.65, 0.95, 1), true)
    add_float("+%d G" % total_gold, Vector2(360, 640), Color(1, 0.9, 0.4), true)
    log_text = "勝利！獲得 %d 經驗、%d G" % [total_exp, total_gold]
    if not level_msgs.is_empty():
        await get_tree().create_timer(0.45).timeout
        sfx("levelup", -3)
        for j in range(party().size()):
            spawn_fx("priest_seal", Vector2(92 + j * 104, 880), Color(1, 0.88, 0.35), Color.WHITE, 0.9, 0.8)
            burst(Vector2(92 + j * 104, 900), Color(1, 0.88, 0.35), 20, 190, 9, -460, 1.0, "star")
            add_float("LEVEL UP!", Vector2(92 + j * 104, 720), Color(1, 0.88, 0.3), true)
        pages.append("\n".join(level_msgs))
    await get_tree().create_timer(0.85).timeout
    busy = false
    var was_boss = battle_boss
    var i = battle_stage
    if was_boss:
        if not G["boss_clear"].has(str(i)):
            G["boss_clear"][str(i)] = true
            var rare_id = "r%d" % i
            G["gear_bag"].append(rare_id)
            pages.append("打倒頭目！獲得稀世珍寶「%s」！\n到裝備管理穿上吧。" % D["GEAR"][rare_id]["n"])
        if i == 16:
            G["cleared"] = true
            save_game(true)
            begin_transition("ending", "勝利！台灣和平了！", pages)
            return
        if int(G["unlocked"]) < i + 1:
            G["unlocked"] = i + 1
            pages.append("通往下一站【%s】的路打通了！\n城鎮→環島地圖前往。" % city(i + 1)["n"])
    save_game(true)
    begin_transition("map", "勝利！", pages)

func battle_lose():
    var lost = int(G["gold"]) / 10
    G["gold"] = int(G["gold"]) - lost
    for m in party():
        m["hp"] = maxi(1, member_stats(m)["maxhp"] / 2)
        m["mp"] = member_stats(m)["maxmp"] / 2
    save_game(true)
    begin_transition("map", "全滅了…回城鎮休息", ["全滅了……芽芽把大家拖回城鎮休息。\n掉了 %d G（10%%）。先去旅館休息、買裝備再挑戰吧！" % lost])

# ---------- 地圖互動 ----------
func interact():
    var i = stage()
    var c = city(i)
    # 頭目
    if hero_pos.distance_to(BOSS_POS) < 230:
        var need = []
        for mat in D["MATS"][i]:
            if int(G["mats"].get(mat[0], 0)) <= 0:
                need.append("%s（打%s掉落）" % [mat[0], mat[1]])
        var boss_name = "魔王 撒旦諾斯" if i == 16 else c["boss"][0]
        if need.is_empty():
            show_dialog(["封印材料齊全！挑戰頭目【%s】？" % boss_name], ["挑戰！", "先準備一下"], "boss_confirm")
        else:
            show_dialog(["頭目城被封印結界擋住，還缺材料：\n" + "\n".join(need) + "\n\n野外戰鬥打指定小怪收集吧！"])
        return
    # 地標
    for j in range(c["lm"].size()):
        if hero_pos.distance_to(LM_POS[j]) < 180:
            visit_landmark(j)
            return
    # NPC
    var npcs = npcs_for(i)
    for n in npcs:
        if hero_pos.distance_to(n["pos"]) < 180:
            talk_npc(n)
            return
    show_dialog(["附近沒有可互動的對象。靠近地標★、NPC 或頭目再按互動。"])

func visit_landmark(j: int):
    var i = stage()
    var c = city(i)
    var lm = c["lm"][j]
    var info = D["LMINFO"].get(lm["n"], {})
    var pages = ["【%s】\n%s" % [lm["n"], info.get("desc", lm["d"])]]
    var key = "%d_%d" % [i, j]
    if not G["lm_done"].has(key):
        G["lm_done"][key] = true
        match lm.get("ev", "gift"):
            "gift":
                var g = int(lm.get("g", 60 + i * 25))
                G["gold"] = int(G["gold"]) + g
                if lm.has("it"):
                    G["items"][lm["it"]] = int(G["items"].get(lm["it"], 0)) + 1
                    pages.append("獲得 %d G 與「%s」！" % [g, D["IT"][lm["it"]]["n"]])
                else:
                    pages.append("發現寶箱！獲得 %d G。" % g)
                sfx("coin")
            "heal":
                for m in party():
                    m["hp"] = member_stats(m)["maxhp"]
                pages.append("在這裡休息，HP 全員回復！")
                sfx("heal")
            "mp":
                for m in party():
                    m["mp"] = member_stats(m)["maxmp"]
                pages.append("泉水讓 MP 全員回復！")
                sfx("heal")
            "shop":
                var g = 40 + i * 15
                G["gold"] = int(G["gold"]) + g
                G["items"]["herb"] = int(G["items"].get("herb", 0)) + 1
                pages.append("在地攤販請客！獲得 %d G 與藥草。" % g)
                sfx("coin")
            _:
                var g = 30 + i * 10
                G["gold"] = int(G["gold"]) + g
                pages.append("探索發現 %d G。" % g)
        save_game(true)
    show_dialog(pages)

func talk_npc(n: Dictionary):
    var i = stage()
    var c = city(i)
    var kind = n["kind"]
    var name = n["name"]
    match kind:
        "influ":
            var g = randi_range(30, 90) + i * 10
            G["gold"] = int(G["gold"]) + g
            show_dialog(["%s：家人們！這位勇者太帥了，直播抖內刷起來！\n（獲得 %d G）" % [name, g]])
            sfx("coin")
        "mayor":
            show_dialog(["%s：%s的路燈、公園、建設都在進行中！拜託勇者打倒頭目，還我們安寧。" % [name, c["n"]],
                "政見我都寫在競選公報了。對了，%s" % D["TOWNINFO"][i].get("fact", "")])
        "pres":
            show_dialog(["%s：勇者，台灣的和平就交給你和芽芽了。團結、堅韌，我們一起守護這塊土地！" % name,
                "芽芽：汪！（總統好！）"])
        "star":
            var song = D["SONGS"][randi() % D["SONGS"].size()]
            show_dialog(["%s 唱起《%s》：%s" % [name, song[0], song[1]],
                "歌聲讓全員精神一振，MP 回復！"])
            for m in party():
                m["mp"] = mini(member_stats(m)["maxmp"], int(m["mp"]) + 15)
            sfx("heal")
        "guru":
            show_dialog(["%s：台股明天會漲！這支明牌保證賺，訂閱我的頻道只要 9999！" % name],
                ["給他 200G 訂閱", "投資有賺有賠，拒絕"], "guru")
        "joke":
            var joke = bag_pick(D["JOKES"], "jokes")
            var g = randi_range(10, 40)
            G["gold"] = int(G["gold"]) + g
            show_dialog(["%s：%s" % [name, joke[0]], "……%s\n（笑到噴飯，路人打賞 %d G）" % [joke[1], g]])
            sfx("coin")
        "gossip":
            var facts = [D["TOWNINFO"][i].get("fact", ""), D["TOWNINFO"][i].get("food", "")]
            show_dialog(["%s：我跟你說喔——%s" % [name, facts[randi() % 2]],
                "還有啊，頭目怕的材料就是這三種：" + "、".join(D["MATS"][i].map(func(m): return m[0]))])
        "granny":
            for m in party():
                m["hp"] = member_stats(m)["maxhp"]
            show_dialog(["%s：乖孫欸，吃飽沒？阿嬤煮了%s，來來來吃一碗！" % [name, D["TOWNINFO"][i].get("food", "好料")],
                "（全員 HP 回復！阿嬤的愛最強）"])
            sfx("heal")
        "taxi":
            var topic = D["POLITICS"][randi() % D["POLITICS"].size()]
            show_dialog(["%s：少年仔，%s" % [name, topic[0]], topic[1] + "\n（運將的政論節目結束）"])
        "teacher":
            var q = bag_pick(D["TWINFO"][i]["quiz"], "teacher")
            var opts = [q[1], q[2], q[3]]
            opts.shuffle()
            show_dialog(["%s：%s在地考題！\n%s" % [name, c["n"], q[0]]], opts, "teacher_quiz", {"answer": q[1], "explain": q[4] if q.size() > 4 else ""})
        "scam", "lotto", "thief", "fortune", "ring", "invest":
            var fr = D["FRAUD"][randi() % D["FRAUD"].size()]
            show_dialog(["%s：%s" % [name, fr[1]]],
                ["照他說的做", "一聽二掛三查證，打165！"], "fraud", {"title": fr[0], "explain": fr[2]})
        _:
            show_dialog(["%s：%s" % [name, c["td"]]])

func dialog_choice(idx: int):
    var cb = dialog_cb
    var ctx = dialog_ctx
    dialog_pages = []
    dialog_choices = []
    dialog_cb = ""
    dialog_ctx = {}
    match cb:
        "boss_confirm":
            if idx == 0:
                start_battle(true)
        "guru":
            if idx == 0:
                if int(G["gold"]) >= 200:
                    G["gold"] = int(G["gold"]) - 200
                    show_dialog(["你付了 200G…明牌股票隔天跌停。\n投資老師早就跑了。投資有風險，保證獲利都是騙人的！"])
                else:
                    show_dialog(["錢不夠…老師翻白眼走人。反而躲過一劫！"])
            else:
                show_dialog(["你拒絕了。保證獲利、穩賺不賠——這就是詐騙話術！"])
        "teacher_quiz":
            # 選項文字在 dialog_choices 已清掉，用 ctx 記錄
            pass
        "fraud":
            if idx == 0:
                var lost = mini(int(G["gold"]), 150 + stage() * 30)
                G["gold"] = int(G["gold"]) - lost
                show_dialog(["上當了！損失 %d G。\n【%s】%s\n記住：一聽、二掛、三查證，詐騙專線 165！" % [lost, ctx["title"], ctx["explain"]]])
                sfx("hurt")
            else:
                var g = 50 + stage() * 10
                G["gold"] = int(G["gold"]) + g
                show_dialog(["你識破詐騙並報警，警方頒發獎金 %d G！\n【%s】%s" % [g, ctx["title"], ctx["explain"]]])
                sfx("coin")

# ---------- 輸入 ----------
func _unhandled_input(ev):
    var pos := Vector2(-1, -1)
    var pressed := false
    var released := false
    if ev is InputEventScreenTouch:
        pos = ev.position
        pressed = ev.pressed
        released = not ev.pressed
    elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
        pos = ev.position
        pressed = ev.pressed
        released = not ev.pressed
    elif ev is InputEventScreenDrag or ev is InputEventMouseMotion:
        if joy_active:
            update_joy(ev.position)
        return
    else:
        return
    if released:
        joy_active = false
        joy = Vector2.ZERO
        joy_base = joy_home
        return
    if not pressed:
        return
    unlock_audio()
    if trans_t >= 0:
        return
    # 對話優先
    if not dialog_pages.is_empty():
        if dialog_pages.size() > 1:
            dialog_next()
            return
        if dialog_choices.size() > 0:
            for b in btns:
                if b["r"].has_point(pos) and b["id"].begins_with("choice_"):
                    var idx = int(b["id"].substr(7))
                    if dialog_cb == "teacher_quiz":
                        var picked = dialog_choices[idx]
                        var ctx = dialog_ctx
                        dialog_pages = []
                        dialog_choices = []
                        dialog_cb = ""
                        if picked == ctx["answer"]:
                            var g = 40 + stage() * 15
                            G["gold"] = int(G["gold"]) + g
                            show_dialog(["答對了！%s\n地理老師獎勵 %d G。" % [ctx["explain"], g]])
                            sfx("coin")
                        else:
                            show_dialog(["答錯了，正解是「%s」。%s" % [ctx["answer"], ctx["explain"]]])
                    else:
                        dialog_choice(idx)
                    return
            return
        dialog_next()
        return
    # 按鈕優先（右側/上方），其餘左下區為浮動搖桿：按哪裡哪裡就是中心
    for i in range(btns.size() - 1, -1, -1):
        var b = btns[i]
        if b["r"].has_point(pos):
            btn_press = {"id": b["id"], "t": 0.0}
            on_button(b["id"])
            return
    if state == "map" and overlay == "" and pos.x < 430 and pos.y > 720:
        joy_active = true
        joy_base = pos
        update_joy(pos)
        return

func update_joy(pos: Vector2):
    var v = pos - joy_base
    if v.length() > 84:
        # 拖太遠時底座跟著滑，搖桿永遠跟手
        joy_base += v.normalized() * (v.length() - 84)
        v = v.normalized() * 84
    joy = v / 84.0

func on_button(id: String):
    if id == "toggle_music":
        music_on = not music_on
        if music_on:
            var keep = music_name
            music_name = ""
            play_music(keep if keep != "" else "bgm_title")
        else:
            $Music.stop()
        return
    if id == "toggle_sfx":
        sfx_on = not sfx_on
        if sfx_on:
            sfx("coin")
        return
    sfx("click", -6, randf_range(0.96, 1.06))
    sfx("pop", -14, randf_range(0.95, 1.1))
    if id == "new":
        state = "create"
    elif id == "continue":
        if not load_game():
            show_dialog(["存檔讀不到，開始新冒險吧。"])
            state = "create"
    elif id == "cname":
        prompt_name()
    elif id == "cname_random":
        custom_name = ""
        create_name_idx = (create_name_idx + 1) % NAME_POOL.size()
    elif id == "cgender_m":
        create_gender = "m"
    elif id == "cgender_f":
        create_gender = "f"
    elif id.begins_with("ccls_"):
        create_cls = id.substr(5)
    elif id == "cstart":
        new_game()
    elif id == "interact":
        interact()
    elif id == "wild":
        start_battle(false)
    elif id == "town":
        overlay = "town"
    elif id == "close_overlay":
        overlay = ""
    elif id == "open_shop":
        overlay = "shop"
    elif id == "open_gear":
        overlay = "gear"
    elif id == "open_party":
        overlay = "party"
    elif id == "open_travel":
        overlay = "travel"
    elif id == "open_help":
        overlay = "help"
    elif id == "inn":
        var cost = 20 + stage() * 15
        if int(G["gold"]) >= cost:
            G["gold"] = int(G["gold"]) - cost
            for m in party():
                var s = member_stats(m)
                m["hp"] = s["maxhp"]
                m["mp"] = s["maxmp"]
            sfx("heal")
            save_game(true)
            show_dialog(["在旅館睡了一晚，全員 HP/MP 全滿！芽芽也睡飽了汪。"])
        else:
            show_dialog(["金幣不夠住旅館（需 %d G）。去野外戰鬥賺錢，或找阿嬤吃飯！" % cost])
    elif id == "save":
        save_game()
    elif id == "recruit":
        var rec = recruit_candidate()
        if not rec.is_empty():
            var ch = rec["ch"]
            var need_lv = int(ch.get("needLv", 0))
            var need_gold = int(ch.get("needGold", 0))
            if int(party()[0]["lv"]) < need_lv:
                show_dialog(["%s：你等級還不夠（需 Lv%d），練強一點再來找我。" % [ch["name"], need_lv]])
            elif int(G["gold"]) < need_gold:
                show_dialog(["%s：我的出場費是 %d G，先去賺錢吧。" % [ch["name"], need_gold]])
            else:
                G["gold"] = int(G["gold"]) - need_gold
                G["recruited"][rec["id"]] = true
                var lv = maxi(1, int(party()[0]["lv"]))
                party().append(new_member(rec["id"], ch["name"], ch["cls"], ch["elem"], lv))
                sfx("levelup")
                save_game(true)
                show_dialog(["%s 加入隊伍了！（%s）\n%s" % [ch["name"], D["CLS"][ch["cls"]]["n"], ch.get("desc", "")]])
    elif id.begins_with("buy_item_"):
        var iid = id.substr(9)
        var price = int(D["IT"][iid]["p"])
        if int(G["gold"]) >= price:
            G["gold"] = int(G["gold"]) - price
            G["items"][iid] = int(G["items"].get(iid, 0)) + 1
            sfx("coin")
        else:
            show_dialog(["金幣不夠！"])
    elif id.begins_with("buy_gear_"):
        var gid = id.substr(9)
        var price = int(D["GEAR"][gid]["p"])
        if int(G["gold"]) >= price:
            G["gold"] = int(G["gold"]) - price
            G["gear_bag"].append(gid)
            sfx("coin")
            show_dialog(["買了「%s」，到裝備管理穿上。" % D["GEAR"][gid]["n"]])
        else:
            show_dialog(["金幣不夠！"])
    elif id.begins_with("equip_"):
        var idx = int(id.substr(6))
        if idx < G["gear_bag"].size():
            var gid = G["gear_bag"][idx]
            var slot = D["GEAR"][gid]["slot"]
            var hero = party()[0]
            var old = hero["gear"].get(slot, "")
            hero["gear"][slot] = gid
            G["gear_bag"].remove_at(idx)
            if old != "":
                G["gear_bag"].append(old)
            sfx("heal")
    elif id == "auto_equip":
        auto_equip()
        show_dialog(["全隊已穿上背包裡最強的裝備！"])
    elif id.begins_with("travel_"):
        var dest = int(id.substr(7))
        if dest <= int(G["unlocked"]):
            G["stage"] = dest
            hero_pos = SPAWN
            hero_vel = Vector2.ZERO
            cam_init = false
            trail = []
            follower_pos = []
            yaya_pos = Vector2.ZERO
            overlay = ""
            var c = city(dest)
            trim_tex_cache()
            save_game(true)
            show_dialog(["抵達【%s・%s】\n%s" % [c["n"], c["town"], c["td"]]])
        else:
            show_dialog(["還沒解鎖！先打倒前一站頭目。"])
    elif id == "ending_continue":
        state = "map"
    elif id.begins_with("target_"):
        target_idx = int(id.substr(7))
    elif id == "bact_0":
        do_attack()
    elif id == "bact_1":
        battle_menu = "skill"
    elif id == "bact_2":
        battle_menu = "item"
    elif id == "bact_3":
        open_quiz()
    elif id == "bback":
        battle_menu = "main"
    elif id == "bflee":
        if battle_boss:
            log_text = "頭目戰不能逃跑！"
        elif randf() < 0.75:
            sfx("whoosh", -4, 1.2)
            dust(Vector2(300, 950), 14)
            begin_transition("map", "成功逃跑！", ["成功逃跑了！芽芽跑得比誰都快。"])
        else:
            log_text = "逃跑失敗！"
            ally_queue = []
            cur_ally = -1
            enemy_turn()
    elif id.begins_with("bskill_"):
        do_skill(id.substr(7))
    elif id.begins_with("bitem_"):
        do_item(id.substr(6))
    elif id.begins_with("bquiz_"):
        answer_quiz(int(id.substr(6)))

func auto_equip():
    for m in party():
        for slot in ["weapon", "shield", "armor", "helm", "boots", "acc"]:
            var best_idx = -1
            var best_score = -1
            var cur = m["gear"].get(slot, "")
            var cur_score = gear_score(cur)
            for idx in range(G["gear_bag"].size()):
                var gid = G["gear_bag"][idx]
                if D["GEAR"][gid]["slot"] == slot:
                    var sc = gear_score(gid)
                    if sc > best_score:
                        best_score = sc
                        best_idx = idx
            if best_idx >= 0 and best_score > cur_score:
                var gid = G["gear_bag"][best_idx]
                m["gear"][slot] = gid
                G["gear_bag"].remove_at(best_idx)
                if cur != "":
                    G["gear_bag"].append(cur)

func gear_score(gid: String) -> int:
    if gid == "" or not D["GEAR"].has(gid):
        return 0
    var total = 0
    for k in D["GEAR"][gid]["st"]:
        total += int(D["GEAR"][gid]["st"][k])
    return total

# ---------- QC：特效展示 + 記憶體/長時間模擬 ----------
func qc_setup_party():
    create_cls = "hero"
    new_game()
    dialog_pages = []
    party()[0]["lv"] = 20
    party().append(new_member("barn", "巴恩", "knight", "earth", 20))
    party().append(new_member("yun", "小芸", "priest", "water", 20))
    party().append(new_member("lina", "莉娜", "mage", "fire", 20))
    party().append(new_member("shadow", "阿影", "thief", "dark", 20))
    party().append(new_member("fei", "菲兒", "hunter", "wind", 20))
    for m in party():
        var s = member_stats(m)
        m["hp"] = s["maxhp"]
        m["mp"] = s["maxmp"]

func qc_fx():
    print("QC-FX data TW=", D["TW"].size(), " EN=", D["EN"].size(), " SK=", D["SK"].size())
    await get_tree().create_timer(0.5).timeout
    qc_setup_party()
    state = "battle"
    battle_stage = 12
    battle_boss = false
    enemies = []
    busy = true
    cur_ally = -1
    log_text = "特效展示"
    trim_tex_cache()
    var spots = [Vector2(185, 345), Vector2(535, 345), Vector2(185, 655), Vector2(535, 655)]
    var hero_m = party()[0]
    var groups = [
        [["勇者・光之斬", "style", hero_m], ["騎士・金十字斬", "style", new_member("hero", "騎士", "knight", "earth", 20)], ["法師・紫星芒", "style", new_member("hero", "法師", "mage", "fire", 20)], ["祭司・金光聖印", "style", new_member("hero", "祭司", "priest", "water", 20)]],
        [["盜賊・暗影殘像", "style", new_member("hero", "盜賊", "thief", "dark", 20)], ["獵人・綠箭矢", "style", new_member("hero", "獵人", "hunter", "wind", 20)], ["巴恩・大地重斬", "style", party()[1]], ["小芸・水藍漣漪", "style", party()[2]]],
        [["莉娜・火焰爆裂", "style", party()[3]], ["阿影・影縫X斬", "style", party()[4]], ["菲兒・風羽箭", "style", party()[5]], ["芽芽・爪痕汪", "yaya", null]],
        [["火・火柱爆炸", "elem", "fire"], ["水・冰晶水浪", "elem", "water"], ["風・旋風葉刃", "elem", "wind"], ["土・岩石尖刺", "elem", "earth"]],
        [["光・法陣光柱", "elem", "light"], ["暗・暗影漩渦", "elem", "dark"], ["雷・閃電鏈", "elem", "thunder"], ["治癒・綠金光塵", "heal", ""]],
    ]
    for gi in range(groups.size()):
        fx = []
        parts = []
        for k in range(4):
            var item = groups[gi][k]
            match str(item[1]):
                "style": spawn_style_fx(item[2], spots[k] + Vector2(-120, 160), spots[k], true, str(item[0]))
                "yaya": spawn_yaya_fx(spots[k], str(item[0])); add_float("汪！", spots[k] + Vector2(0, -120), Color(1, 0.8, 0.5), true)
                "elem": spawn_elem_fx(str(item[2]), spots[k], true, str(item[0]))
                "heal": spawn_heal_fx(spots[k], true, false, str(item[0]))
        await get_tree().create_timer(0.16).timeout
        await shot("qc-fx-%d.png" % (gi + 1))
        print("QC-FX group ", gi + 1, " fx=", fx.size(), " parts=", parts.size(), " tex=", tex.size(), " vram=", snappedf(tex_est_vram(), 0.01))
        await get_tree().create_timer(0.55).timeout
    # 全體技：隕石 + 箭雨
    fx = []
    parts = []
    spawn_skill_fx(party()[3], "meteor", D["SK"]["meteor"], Vector2(360, 880), Vector2(360, 460), true, "隕石術・全體")
    spawn_skill_fx(party()[5], "barrage", D["SK"]["barrage"], Vector2(360, 880), Vector2(360, 460), true, "萬箭齊發・全體")
    await get_tree().create_timer(0.18).timeout
    await shot("qc-fx-6.png")
    print("QC-FX all-target parts=", parts.size(), " parts_peak=", parts_peak, " fx_peak=", fx_peak)
    print("QC-FX DONE tex=", tex.size(), " vram_mb=", snappedf(tex_est_vram(), 0.01), " nodes=", get_tree().get_node_count())
    get_tree().quit()

func qc_mem():
    print("QC-MEM start tex=", tex.size(), " vram_mb=", snappedf(tex_est_vram(), 0.01), " nodes=", get_tree().get_node_count())
    await get_tree().create_timer(0.5).timeout
    qc_setup_party()
    var peak_tex := 0
    var peak_vram := 0.0
    # 17 站地圖全走一遍（切城市釋放舊紋理）
    for i in range(17):
        G["stage"] = i
        state = "map"
        overlay = ""
        dialog_pages = []
        hero_pos = Vector2(1080, 2200)
        cam_init = false
        trim_tex_cache()
        await get_tree().create_timer(0.22).timeout
        peak_tex = maxi(peak_tex, tex.size())
        peak_vram = maxf(peak_vram, tex_est_vram())
        print("QC-MEM map stage=", i, " ", city(i)["n"], " tex=", tex.size(), " vram_mb=", snappedf(tex_est_vram(), 0.01))
    # 連續 20 場戰鬥（每場用不同角色普攻+技能，含頭目）
    var nodes_before = get_tree().get_node_count()
    for b in range(20):
        G["stage"] = b % 17
        state = "map"
        dialog_pages = []
        for m in party():
            var s = member_stats(m)
            m["hp"] = s["maxhp"]
            m["mp"] = s["maxmp"]
        while trans_t >= 0:
            await get_tree().create_timer(0.1).timeout
        start_battle(b % 5 == 4)
        await get_tree().create_timer(1.25).timeout
        if state != "battle":
            print("QC-MEM battle ", b, " FAILED to enter state=", state)
            continue
        for e in enemies:
            e["hp"] = 1
        cur_ally = b % party().size()
        ally_queue = []
        busy = false
        if b % 2 == 0:
            do_attack()
        else:
            var skills = learned_skills(party()[cur_ally])
            do_skill(skills[skills.size() - 1])
        var waited := 0.0
        while state == "battle" and waited < 8.0:
            await get_tree().create_timer(0.25).timeout
            waited += 0.25
            if state == "battle" and not busy and cur_ally >= 0:
                for e in enemies:
                    if int(e["hp"]) > 0:
                        e["hp"] = 1
                do_attack()
        dialog_pages = []
        peak_tex = maxi(peak_tex, tex.size())
        peak_vram = maxf(peak_vram, tex_est_vram())
        print("QC-MEM battle ", b + 1, "/20 state=", state, " tex=", tex.size(), " vram_mb=", snappedf(tex_est_vram(), 0.01),
            " parts=", parts.size(), " fx=", fx.size(), " nodes=", get_tree().get_node_count(), " sfx_cache=", sfx_cache.size())
    # 粒子/特效壓力：同時放滿
    for k in range(12):
        spawn_elem_fx(["fire", "water", "wind", "earth", "light", "dark", "thunder"][k % 7], Vector2(120 + (k % 4) * 160, 300 + (k / 4) * 220), true)
    print("QC-MEM stress parts=", parts.size(), " (cap ", PARTS_MAX, ") fx=", fx.size(), " (cap ", FX_MAX, ")")
    await get_tree().create_timer(1.0).timeout
    print("QC-MEM DONE peak_tex=", peak_tex, " peak_vram_mb=", snappedf(peak_vram, 0.01),
        " tex_peak_count=", tex_peak_count, " tex_peak_vram_mb=", snappedf(tex_peak_vram, 0.01),
        " parts_peak=", parts_peak, " fx_peak=", fx_peak,
        " nodes_before=", nodes_before, " nodes_after=", get_tree().get_node_count(),
        " sfx_cache=", sfx_cache.size(), " save_exists=", has_save())
    get_tree().quit()

# ---------- QC 模擬 ----------
func qc():
    print("QC data: TW=", D["TW"].size(), " EN=", D["EN"].size(), " GEAR=", D["GEAR"].size(), " SK=", D["SK"].size(),
        " JOKES=", D["JOKES"].size(), " BRAIN=", D["BRAIN"].size(), " FRAUDQ=", D["FRAUDQ"].size(), " LMINFO=", D["LMINFO"].size())
    await get_tree().create_timer(0.6).timeout
    await shot("qc-title.png")
    state = "create"
    set_custom_name("陳小志")
    print("QC rename current=", current_name())
    await get_tree().create_timer(0.4).timeout
    await shot("qc-create.png")
    create_cls = "hero"
    new_game()
    print("QC rename in game=", G.get("name"), " party=", party()[0].get("name"))
    dialog_pages = []
    await get_tree().create_timer(0.4).timeout
    await shot("qc-map0.png")
    # 碰撞測試：走到房子旁往房子走，位置不應進入碰撞區
    var obs = obstacles()
    var house = obs[0]
    for o in obs:
        if o["kind"] == "house" and o["pos"].x > 560:
            house = o
            break
    hero_pos = house["pos"] + Vector2(-260, 0)
    var before = hero_pos
    for k in range(60):
        hero_pos = try_move(Vector2(12, 0))
    print("QC collision house=", house["pos"], " before=", before, " after=", hero_pos, " inside=", collides(hero_pos), " blocked=", hero_pos.x < house["pos"].x - 100)
    hero_pos = Vector2(1080, 1500)
    trail = []
    await get_tree().create_timer(0.4).timeout
    await shot("qc-map-scroll.png")
    hero_pos = BOSS_POS + Vector2(0, 420)
    await get_tree().create_timer(0.4).timeout
    await shot("qc-map-boss.png")
    hero_pos = SPAWN
    # ---- 手感量測：加速/煞停/鏡頭延遲 ----
    dialog_pages = []
    enc_cool = 999.0
    hero_vel = Vector2.ZERO
    cam_init = false
    await get_tree().create_timer(0.3).timeout
    var feel_start = hero_pos
    var t90 := -1.0
    var tick0 = Time.get_ticks_msec()
    joy = Vector2(0, -1)
    while Time.get_ticks_msec() - tick0 < 1000:
        await get_tree().process_frame
        if t90 < 0 and hero_vel.length() >= MAX_SPEED * 0.9:
            t90 = (Time.get_ticks_msec() - tick0) / 1000.0
    var cam_lag = abs((hero_pos.y - 700) - cam.y)
    print("FEEL accel_t90=", snapped(t90, 2), "s speed=", snapped(hero_vel.length(), 1), " dist1s=", snapped(feel_start.distance_to(hero_pos), 1), " cam_lag=", snapped(cam_lag, 1), " fps=", Engine.get_frames_per_second())
    await shot("qc-move.png")
    joy = Vector2.ZERO
    var stop_start = hero_pos
    tick0 = Time.get_ticks_msec()
    while hero_vel.length() > 8.0 and Time.get_ticks_msec() - tick0 < 1000:
        await get_tree().process_frame
    print("FEEL stop_time=", snapped((Time.get_ticks_msec() - tick0) / 1000.0, 2), "s stop_dist=", snapped(stop_start.distance_to(hero_pos), 1))
    # 類比半推速度
    hero_pos = SPAWN
    hero_vel = Vector2.ZERO
    cam_init = false
    joy = Vector2(0, -0.5)
    await get_tree().create_timer(0.8).timeout
    print("FEEL half_tilt_speed=", snapped(hero_vel.length(), 1), " (full=", MAX_SPEED, ")")
    joy = Vector2.ZERO
    hero_pos = SPAWN
    hero_vel = Vector2.ZERO
    # 對話打字機截圖
    show_dialog(["芽芽：主人，核心手感打磨中，移動要跟手、打擊要有頓幀汪！這段文字會一個字一個字跳出來，點一下可以跳過。"])
    await get_tree().create_timer(0.45).timeout
    await shot("qc-dialog-typing.png")
    print("FEEL dialog_chars=", int(dialog_chars), "/", str(dialog_pages[0]).length())
    dialog_pages = []
    enc_cool = 0.0
    # 怪物多樣性
    state = "gallery"
    await get_tree().create_timer(0.4).timeout
    await shot("qc-monsters.png")
    state = "map"
    # 模擬打野怪勝利+升級
    party()[0]["lv"] = 8
    G["gender"] = "f"
    party()[0]["cls"] = "hero"
    party().append(new_member("barn", "巴恩", "knight", "earth", 8))
    party().append(new_member("lina", "莉娜", "mage", "fire", 8))
    party().append(new_member("shadow", "阿影", "thief", "dark", 8))
    party().append(new_member("yun", "小芸", "priest", "water", 8))
    print("QC sprites hero=", member_sprite(party()[0]), " barn=", member_sprite(party()[1]), " lina=", member_sprite(party()[2]), " shadow=", member_sprite(party()[3]), " yun=", member_sprite(party()[4]))
    print("QC music stream=", $Music.stream, " playing=", $Music.playing, " vol=", $Music.volume_db)
    for m in party():
        var s = member_stats(m)
        m["hp"] = s["maxhp"]
        m["mp"] = s["maxmp"]
    start_battle(false)
    await get_tree().create_timer(0.42).timeout
    await shot("qc-transition.png")
    print("QC transition mid state=", state, " trans_t=", trans_t)
    await get_tree().create_timer(0.9).timeout
    await shot("qc-battle0.png")
    print("QC after transition state=", state)
    for e in enemies:
        e["hp"] = 1
    var atk_t0 = Time.get_ticks_msec()
    do_attack()
    await get_tree().create_timer(0.34).timeout
    await shot("qc-impact.png")
    while busy:
        await get_tree().create_timer(0.05).timeout
    print("FEEL attack_anim=", snapped(last_attack_dur, 2), "s attack_total_incl_win=", snapped((Time.get_ticks_msec() - atk_t0) / 1000.0, 2), "s state=", state)
    await get_tree().create_timer(1.2).timeout
    if state == "battle":
        do_attack()
        await get_tree().create_timer(1.2).timeout
    if state == "battle":
        do_attack()
        await get_tree().create_timer(1.2).timeout
    await get_tree().create_timer(1.4).timeout
    print("QC after wild win state=", state, " gold=", G["gold"], " exp=", party()[0]["exp"])
    dialog_pages = []
    # 考題
    start_battle(false)
    await get_tree().create_timer(1.3).timeout
    open_quiz()
    await get_tree().create_timer(0.4).timeout
    await shot("qc-quiz.png")
    var correct = quiz_cur["opts"].find(quiz_cur["answer"])
    answer_quiz(correct)
    await get_tree().create_timer(1.2).timeout
    print("QC quiz streak=", quiz_streak)
    # 跳台北地圖+商店
    state = "map"
    G["stage"] = 12
    G["unlocked"] = 16
    hero_pos = Vector2(1080, 2200)
    dialog_pages = []
    await get_tree().create_timer(0.4).timeout
    await shot("qc-map12.png")
    overlay = "shop"
    await get_tree().create_timer(0.4).timeout
    await shot("qc-shop.png")
    overlay = "travel"
    await get_tree().create_timer(0.4).timeout
    await shot("qc-travel.png")
    overlay = ""
    # 台東魔王戰
    G["stage"] = 16
    party()[0]["lv"] = 32
    for m in party():
        var s2 = member_stats(m)
        m["hp"] = s2["maxhp"]
        m["mp"] = s2["maxmp"]
    start_battle(true)
    await get_tree().create_timer(1.3).timeout
    await shot("qc-boss16.png")
    # 存讀檔
    save_game(true)
    var gold_before = G["gold"]
    G = {}
    var ok = load_game()
    print("QC save/load ok=", ok, " gold match=", G.get("gold") == gold_before, " stage=", G.get("stage"), " name=", G.get("name"))
    print("QC audio music=", music_name, " playing=", $Music.playing, " vol_db=", $Music.volume_db, " stream_len=", $Music.stream.get_length() if $Music.stream else -1)
    unlock_audio()
    print("QC audio unlocked=", audio_unlocked, " playing=", $Music.playing)
    print("QC DONE")
    get_tree().quit()

func shot(name: String):
    queue_redraw()
    await get_tree().process_frame
    await get_tree().process_frame
    await RenderingServer.frame_post_draw
    var img = get_viewport().get_texture().get_image()
    img.save_png("user://" + name)
    print("QC shot ", name)
