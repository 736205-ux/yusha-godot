extends Node2D
# 勇者傳說 Godot 版垂直切片：台南・安平（水彩美術大修）
var font: Font
var state := "title"
var hero_pos := Vector2(360, 900)
var hero_hp := 60; var hero_max := 60
var mon_hp := 45; var mon_max := 45
var joy := Vector2.ZERO; var joy_active := false
var dialog := ""
var quiz_open := false; var quiz_idx := 0
var floats: Array = []
var slash_t := 0.0; var shake := 0.0; var mon_flash := 0.0; var hero_flash := 0.0
var busy := false; var log_text := "野生洋蔥怪出現了！"
var tex := {}
var t := 0.0
var quizzes = [
	{"q":"台南安平古堡最早是誰蓋的？","a":["荷蘭人","西班牙人","日本人"],"ok":0},
	{"q":"笑話：為什麼洋蔥怪哭了？","a":["被自己辣到","沒錢買罐罐","散步遲到"],"ok":0},
	{"q":"接到陌生電話要你匯款，先打幾號查證？","a":["165","119","1100"],"ok":0},
	{"q":"台南名產擔仔麵源自哪裡？","a":["台南","台北","高雄"],"ok":0},
]
var npcs = [
	{"pos":Vector2(175,735),"name":"阿婆","spr":"grandma","line":"阿婆：少年仔，運河邊有洋蔥怪，\n答對笑話考題打牠特別痛喔！"},
	{"pos":Vector2(505,760),"name":"廟公","spr":"elder","line":"廟公：安平古堡在北邊。\n陌生電話談錢先打165查證！"},
]
var obstacles = [Rect2(120,90,480,260), Rect2(430,480,290,240), Rect2(0,1085,720,195), Rect2(0,760,110,180), Rect2(600,820,120,180)]
const GOLD := Color(0.85,0.65,0.25)
const CREAM := Color(0.99,0.96,0.88)
const INK := Color(0.16,0.13,0.10)
func _ready():
	font = load("res://font.ttf")
	for n in ["bg_title","bg_map","bg_battle"]:
		tex[n] = load("res://assets/%s.jpg" % n)
	for n in ["hero","yaya","monster","grandma","elder"]:
		var f = {"hero":"hero2","yaya":"yaya2","monster":"monster2","grandma":"npc_grandma","elder":"npc_elder"}[n]
		tex[n] = load("res://assets/%s.png" % f)
	$Music.stream = load("res://audio/town.wav"); $Music.play()
	set_process(true)
	if "--qc" in OS.get_cmdline_user_args(): qc()
func sfx(n):
	$Sfx.stream = load("res://audio/%s.wav" % n); $Sfx.play()
func label(txt,pos,size,col=Color.WHITE,align=HORIZONTAL_ALIGNMENT_LEFT,w=680,outline=0):
	if outline>0:
		draw_string_outline(font,pos,txt,align,w,size,outline,Color(0.1,0.08,0.05,0.85))
	draw_string(font,pos,txt,align,w,size,col)
func panel(r:Rect2,fill:Color,border=GOLD,radius=18):
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill; sb.border_color = border
	sb.set_border_width_all(3); sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0,0,0,0.35); sb.shadow_size = 8; sb.shadow_offset = Vector2(0,4)
	draw_style_box(sb,r)
func sprite(name:String,feet:Vector2,height:float,mod=Color.WHITE):
	var tx: Texture2D = tex[name]
	var w = height * tx.get_width() / tx.get_height()
	# 接地陰影
	draw_ellipse(feet+Vector2(0,-4),Vector2(w*0.36,10),Color(0,0,0,0.28))
	draw_texture_rect(tx,Rect2(feet.x-w/2,feet.y-height,w,height),false,mod)
func draw_ellipse(c:Vector2,r:Vector2,col:Color):
	var pts := PackedVector2Array()
	for i in range(28):
		var a = TAU*i/28.0
		pts.append(c+Vector2(cos(a)*r.x,sin(a)*r.y))
	draw_colored_polygon(pts,col)
func _process(d):
	t += d
	if state=="map" and dialog=="":
		var v = joy
		if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A): v.x-=1
		if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D): v.x+=1
		if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W): v.y-=1
		if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S): v.y+=1
		if v.length()>0.1:
			var np = hero_pos + v.normalized()*280*d
			np.x=clamp(np.x,45,675); np.y=clamp(np.y,390,1060)
			var blocked=false
			for o in obstacles: if o.has_point(np): blocked=true
			if not blocked: hero_pos=np
	slash_t=max(0,slash_t-d); shake=max(0,shake-d); mon_flash=max(0,mon_flash-d); hero_flash=max(0,hero_flash-d)
	for f in floats: f.t+=d; f.pos.y-=60*d
	floats=floats.filter(func(f): return f.t<1.1)
	queue_redraw()
func _draw():
	if state=="title": draw_title()
	elif state=="map": draw_map()
	else: draw_battle()
func draw_title():
	draw_texture_rect(tex.bg_title,Rect2(0,0,720,1280),false)
	# 下方漸層壓暗襯托標題（原版構圖：標題在下三分之一）
	for i in range(24):
		var a = 0.62 * float(i)/23.0
		draw_rect(Rect2(0,760+i*22,720,22),Color(0.05,0.08,0.16,a))
	label("勇者傳說",Vector2(0,950),104,Color(1,0.92,0.72),HORIZONTAL_ALIGNMENT_CENTER,720,10)
	label("～ 羈絆之光 ～",Vector2(0,1015),42,CREAM,HORIZONTAL_ALIGNMENT_CENTER,720,6)
	panel(Rect2(150,1060,420,92),CREAM,GOLD,46)
	label("▶  開始冒險",Vector2(150,1122),44,INK,HORIZONTAL_ALIGNMENT_CENTER,420)
	label("台南篇・安平  音樂請開聲音",Vector2(0,1215),27,Color(1,1,1,0.9),HORIZONTAL_ALIGNMENT_CENTER,720,4)
func draw_map():
	draw_texture_rect(tex.bg_map,Rect2(0,0,720,1280),false)
	# 頂欄
	panel(Rect2(18,18,684,84),Color(0.07,0.12,0.24,0.88),GOLD,20)
	label("台南・安平",Vector2(42,76),42,Color(1,0.9,0.55))
	label("HP %d/%d   芽芽同行中" % [hero_hp,hero_max],Vector2(380,74),30,CREAM)
	# 地標名牌
	nameplate(Vector2(360,392),"安平古堡")
	nameplate(Vector2(565,745),"天后宮")
	# 洋蔥怪出沒（運河邊）
	var bob = sin(t*3.0)*5.0
	sprite("monster",Vector2(612,1035+bob),105)
	nameplate(Vector2(612,955+bob),"洋蔥怪！")
	for n in npcs:
		sprite(n.spr,n.pos,118)
		nameplate(n.pos+Vector2(0,-132),n.name)
	sprite("yaya",hero_pos+Vector2(62,14),86)
	sprite("hero",hero_pos,132,Color(1,0.45,0.45) if hero_flash>0 else Color.WHITE)
	# 搖桿與對話鈕
	draw_circle(Vector2(118,1145),74,Color(0.05,0.1,0.2,0.45))
	draw_arc(Vector2(118,1145),74,0,TAU,48,Color(1,1,1,0.55),3)
	draw_circle(Vector2(118,1145)+joy*38,34,Color(1,1,1,0.85))
	draw_circle(Vector2(602,1145),64,Color(0.85,0.42,0.16,0.94))
	draw_arc(Vector2(602,1145),64,0,TAU,48,GOLD,4)
	label("對話",Vector2(547,1160),36,Color.WHITE,HORIZONTAL_ALIGNMENT_CENTER,110,4)
	if dialog!="":
		panel(Rect2(28,872,664,168),Color(0.07,0.11,0.24,0.96),GOLD,22)
		draw_multiline_string(font,Vector2(56,932),dialog,HORIZONTAL_ALIGNMENT_LEFT,610,33,-1,CREAM)
		label("點一下繼續 ▸",Vector2(490,1018),26,Color(1,0.9,0.5))
func nameplate(c:Vector2,txt:String):
	var w = 30 + txt.length()*30
	panel(Rect2(c.x-w/2,c.y-24,w,44),Color(0.07,0.11,0.24,0.78),Color(GOLD,0.8),22)
	label(txt,Vector2(c.x-w/2,c.y+8),27,CREAM,HORIZONTAL_ALIGNMENT_CENTER,w)
func hpbar(pos:Vector2,hp:int,mx:int,col:Color,w=250.0):
	panel(Rect2(pos-Vector2(4,4),Vector2(w+8,30)),Color(0.05,0.08,0.16,0.85),Color(1,1,1,0.5),15)
	var sb := StyleBoxFlat.new(); sb.bg_color=col; sb.set_corner_radius_all(11)
	draw_style_box(sb,Rect2(pos,Vector2(w*max(hp,0)/mx,22)))
func draw_battle():
	var off = Vector2(randf_range(-8,8),randf_range(-8,8)) if shake>0 else Vector2.ZERO
	draw_texture_rect(tex.bg_battle,Rect2(0,0,720,1280),false)
	panel(Rect2(18,18,360,72),Color(0.07,0.12,0.24,0.85),GOLD,20)
	label("台南・安平草原",Vector2(40,66),36,Color(1,0.9,0.55))
	# 怪物（右上大隻）
	var mfeet = Vector2(505,760)+off+Vector2(0,sin(t*2.6)*6)
	sprite("monster",mfeet,330,Color(1,0.4,0.4) if mon_flash>0 else Color.WHITE)
	nameplate(Vector2(505,392)+off,"洋蔥怪 Lv.3")
	hpbar(Vector2(385,778)+off,mon_hp,mon_max,Color(0.92,0.32,0.3),240)
	# 勇者與芽芽（左下）
	sprite("hero",Vector2(150,905)+off,235,Color(1,0.45,0.45) if hero_flash>0 else Color.WHITE)
	sprite("yaya",Vector2(285,905),140)
	hpbar(Vector2(55,922),hero_hp,hero_max,Color(0.35,0.88,0.45),240)
	if slash_t>0:
		for i in range(3):
			draw_line(mfeet+Vector2(-120,-260+i*70),mfeet+Vector2(110,-140+i*70),Color(1,1,0.65,0.95),9)
			draw_line(mfeet+Vector2(-120,-260+i*70),mfeet+Vector2(110,-140+i*70),Color(1,1,1),3)
	for f in floats:
		label(f.text,f.pos,54,f.color,HORIZONTAL_ALIGNMENT_LEFT,400,8)
	panel(Rect2(20,962,680,78),Color(0.07,0.11,0.24,0.94),GOLD,20)
	label(log_text,Vector2(44,1013),31,CREAM)
	var btns=["攻擊","技能","笑話考題","逃跑"]
	for i in range(4):
		var r=Rect2(28+(i%2)*348,1058+(i/2)*102,336,88)
		panel(r,CREAM if not busy else Color(0.75,0.73,0.7),GOLD,24)
		label(btns[i],r.position+Vector2(0,58),38,INK,HORIZONTAL_ALIGNMENT_CENTER,336)
	if quiz_open:
		panel(Rect2(44,300,632,520),Color(0.07,0.11,0.26,0.97),GOLD,26)
		var q=quizzes[quiz_idx]
		label("笑話考題",Vector2(76,372),40,Color(1,0.9,0.5))
		label(q.q,Vector2(76,440),33,CREAM,HORIZONTAL_ALIGNMENT_LEFT,575)
		for i in range(3):
			var r=Rect2(80,492+i*102,560,82)
			panel(r,CREAM,GOLD,22)
			label("%d. %s"%[i+1,q.a[i]],r.position+Vector2(28,55),34,INK)
	if state=="win":
		panel(Rect2(70,420,580,340),Color(0.08,0.22,0.14,0.97),GOLD,28)
		label("勝利！",Vector2(70,535),68,Color(1,0.92,0.6),HORIZONTAL_ALIGNMENT_CENTER,580,6)
		draw_multiline_string(font,Vector2(70,615),"獲得 50 金幣＋洋蔥一顆\n芽芽：主人今天及格！",HORIZONTAL_ALIGNMENT_CENTER,580,36,-1,CREAM)
		label("點一下回地圖",Vector2(70,725),30,Color(1,0.9,0.5),HORIZONTAL_ALIGNMENT_CENTER,580)
func add_float(txt,pos,col): floats.append({"text":txt,"pos":pos,"color":col,"t":0.0})
func attack(dmg,crit=false):
	if busy or state!="battle": return
	busy=true; slash_t=.35; mon_flash=.35; shake=.25; sfx("hit")
	mon_hp-=dmg; add_float(("暴擊 " if crit else "")+"-%d"%dmg,Vector2(430,400),Color(1,.85,.2) if crit else Color.WHITE)
	log_text="勇者攻擊！洋蔥怪受到 %d 傷害"%dmg
	await get_tree().create_timer(.7).timeout
	if mon_hp<=0:
		state="win"; sfx("win"); busy=false; return
	hero_flash=.35; shake=.3; sfx("hurt"); var d2=randi_range(5,10); hero_hp=max(1,hero_hp-d2)
	add_float("-%d"%d2,Vector2(110,650),Color(1,.45,.45)); log_text="洋蔥怪反擊！勇者受到 %d 傷害"%d2
	await get_tree().create_timer(.6).timeout; busy=false
func _unhandled_input(e):
	var pressed=false; var pos=Vector2.ZERO
	if e is InputEventMouseButton and e.pressed: pressed=true; pos=e.position
	if e is InputEventScreenTouch and e.pressed: pressed=true; pos=e.position
	if e is InputEventScreenDrag:
		if joy_active: joy=(e.position-Vector2(118,1145))/60.0; joy=joy.limit_length(1)
		return
	if e is InputEventScreenTouch and not e.pressed: joy=Vector2.ZERO; joy_active=false; return
	if e is InputEventMouseMotion and joy_active:
		joy=(e.position-Vector2(118,1145))/60.0; joy=joy.limit_length(1); return
	if e is InputEventMouseButton and not e.pressed: joy=Vector2.ZERO; joy_active=false; return
	if e is InputEventKey and e.pressed and (e.keycode==KEY_E or e.keycode==KEY_ENTER):
		if state=="title": state="map"; sfx("click")
		elif state=="map": interact()
		return
	if not pressed: return
	if state=="title":
		if Rect2(150,1060,420,92).has_point(pos): state="map"; sfx("click")
	elif state=="win":
		state="map"; mon_hp=mon_max; hero_pos=Vector2(360,900)
	elif state=="map":
		if dialog!="": dialog=""; return
		if pos.distance_to(Vector2(602,1145))<84: interact(); return
		if pos.distance_to(Vector2(612,990))<115: start_battle(); return
		joy_active=true
		joy=(pos-Vector2(118,1145))/60.0; joy=joy.limit_length(1)
	elif state=="battle":
		if quiz_open:
			for i in range(3):
				if Rect2(80,492+i*102,560,82).has_point(pos):
					quiz_open=false
					if i==quizzes[quiz_idx].ok: sfx("quiz"); log_text="答對了！芽芽笑到暴擊！"; attack(22,true)
					else: log_text="答錯了…洋蔥怪笑你。"; attack(4)
					quiz_idx=(quiz_idx+1)%quizzes.size()
			return
		if busy: return
		for i in range(4):
			var r=Rect2(28+(i%2)*348,1058+(i/2)*102,336,88)
			if r.has_point(pos):
				sfx("click")
				if i==0: attack(randi_range(10,16))
				elif i==1: log_text="羈絆之光！"; attack(randi_range(14,20))
				elif i==2: quiz_open=true
				else: state="map"; hero_pos=Vector2(360,900)
func interact():
	for n in npcs:
		if hero_pos.distance_to(n.pos)<150: dialog=n.line; sfx("click"); return
	if hero_pos.distance_to(Vector2(612,990))<190: start_battle(); return
	dialog="芽芽：汪！找阿婆聊天，\n或去運河邊打洋蔥怪！"
func start_battle():
	state="battle"; mon_hp=mon_max; log_text="野生洋蔥怪出現了！芽芽準備好了！"; sfx("quiz")
func qc():
	await get_tree().create_timer(.5).timeout
	for st in ["title","map","battle"]:
		state=st
		if st=="map": dialog=npcs[0].line
		if st=="battle": dialog=""; quiz_open=false
		await get_tree().create_timer(.4).timeout
		var img=get_viewport().get_texture().get_image()
		img.save_png("res://qc-%s.png"%st)
	print("QC_DONE")
	get_tree().quit()
