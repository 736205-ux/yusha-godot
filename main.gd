extends Node2D
# 勇者傳說 Godot 版垂直切片：台南
var font: Font
var state := "title"
var hero_pos := Vector2(360, 760)
var hero_hp := 60; var hero_max := 60
var mon_hp := 45; var mon_max := 45
var joy := Vector2.ZERO; var joy_active := false; var joy_origin := Vector2.ZERO
var dialog := ""
var quiz_open := false; var quiz_idx := 0
var floats: Array = []  # {pos,text,color,t}
var slash_t := 0.0; var shake := 0.0; var mon_flash := 0.0; var hero_flash := 0.0
var busy := false; var log_text := "野生洋蔥怪出現了！"
var tex := {}
var quizzes = [
	{"q":"台南安平古堡最早是誰蓋的？","a":["荷蘭人","西班牙人","日本人"],"ok":0},
	{"q":"笑話：為什麼洋蔥怪哭了？","a":["被自己辣到","沒錢買罐罐","散步遲到"],"ok":0},
	{"q":"接到陌生電話要你匯款，先打幾號查證？","a":["165","119","1100"],"ok":0},
	{"q":"台南名產擔仔麵源自哪裡？","a":["台南","台北","高雄"],"ok":0},
]
var npcs = [
	{"pos":Vector2(180,560),"name":"阿婆","line":"阿婆：少年仔，東邊草地有洋蔥怪，\n答對笑話考題打牠特別痛喔！"},
	{"pos":Vector2(540,430),"name":"廟公","line":"廟公：安平古堡在北邊。陌生電話談錢\n先打165，一聽二掛三查證！"},
]
var obstacles = [Rect2(240,120,240,170), Rect2(470,600,180,150), Rect2(60,820,150,120), Rect2(0,1020,720,60)]
func _ready():
	font = load("res://font.ttf")
	for n in ["hero","yaya","npc","monster","grass","path","water","tree","house","castle","temple"]:
		tex[n] = load("res://assets/%s.png" % n)
	$Music.stream = load("res://audio/town.wav"); $Music.play()
	set_process(true)
	if "--qc" in OS.get_cmdline_user_args(): qc()
func sfx(n):
	$Sfx.stream = load("res://audio/%s.wav" % n); $Sfx.play()
func label(t,pos,size,col=Color.WHITE,align=HORIZONTAL_ALIGNMENT_LEFT,w=680):
	draw_string(font,pos,t,align,w,size,col)
func panel(r,col):
	draw_rect(r,col); draw_rect(r,Color(1,1,1,.85),false,3)
func _process(d):
	if state=="map" and dialog=="":
		var v = joy
		if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A): v.x-=1
		if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D): v.x+=1
		if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W): v.y-=1
		if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S): v.y+=1
		if v.length()>0.1:
			var np = hero_pos + v.normalized()*260*d
			np.x=clamp(np.x,40,680); np.y=clamp(np.y,300,1000)
			var blocked=false
			for o in obstacles: if o.has_point(np+Vector2(0,20)): blocked=true
			if not blocked: hero_pos=np
	slash_t=max(0,slash_t-d); shake=max(0,shake-d); mon_flash=max(0,mon_flash-d); hero_flash=max(0,hero_flash-d)
	for f in floats: f.t+=d; f.pos.y-=55*d
	floats=floats.filter(func(f): return f.t<1.1)
	queue_redraw()
func _draw():
	if state=="title": draw_title()
	elif state=="map": draw_map()
	else: draw_battle()
func draw_title():
	draw_rect(Rect2(0,0,720,1280),Color(.35,.65,.95))
	draw_rect(Rect2(0,900,720,380),Color(.35,.75,.4))
	for i in range(6): draw_texture(tex.tree,Vector2(20+i*120,830))
	draw_texture(tex.castle,Vector2(264,430))
	label("勇者傳說",Vector2(20,240),96,Color(1,.9,.3),HORIZONTAL_ALIGNMENT_CENTER)
	label("～ 羈絆之光 ～  Godot 版",Vector2(20,320),40,Color.WHITE,HORIZONTAL_ALIGNMENT_CENTER)
	draw_texture(tex.hero,Vector2(280,700)); draw_texture(tex.yaya,Vector2(390,730))
	panel(Rect2(160,1020,400,90),Color(.15,.45,.9))
	label("開始冒險",Vector2(160,1082),44,Color.WHITE,HORIZONTAL_ALIGNMENT_CENTER,400)
	label("台南篇・垂直切片  音樂請開聲音",Vector2(20,1180),28,Color.WHITE,HORIZONTAL_ALIGNMENT_CENTER)
func draw_map():
	for x in range(15):
		for y in range(27):
			var t = tex.grass
			if y>=21: t=tex.water
			elif x==7 or y==13: t=tex.path
			draw_texture_rect(t,Rect2(x*48,y*48,48,48),false)
	draw_rect(Rect2(0,0,720,110),Color(.1,.25,.5,.92))
	label(" 台南・安平",Vector2(24,70),44,Color(1,.9,.4))
	label("HP %d/%d  芽芽同行中" % [hero_hp,hero_max],Vector2(400,70),32)
	draw_texture(tex.castle,Vector2(264,120))
	label("安平古堡",Vector2(300,340),30,Color(.2,.15,.1))
	draw_texture(tex.temple,Vector2(480,600)); label("天后宮",Vector2(540,800),30,Color(.2,.15,.1))
	draw_texture(tex.house,Vector2(60,830)); draw_texture(tex.house,Vector2(90,360))
	for p in [Vector2(40,480),Vector2(620,330),Vector2(620,860),Vector2(300,900)]:
		draw_texture(tex.tree,p)
	for n in npcs:
		draw_texture(tex.npc,n.pos-Vector2(36,36)); label(n.name,n.pos+Vector2(-30,-48),26,Color(.15,.15,.15))
	# monster zone
	draw_texture(tex.monster,Vector2(560,920))
	label("洋蔥怪出沒！",Vector2(520,910),28,Color(.7,.1,.1))
	draw_texture(tex.yaya,hero_pos+Vector2(34,6))
	var mod = Color(1,.4,.4) if hero_flash>0 else Color.WHITE
	draw_texture(tex.hero,hero_pos-Vector2(36,40),mod)
	# joystick
	draw_circle(Vector2(120,1130),72,Color(0,0,0,.30))
	draw_circle(Vector2(120,1130)+joy*36,34,Color(1,1,1,.75))
	draw_circle(Vector2(600,1130),62,Color(.9,.45,.15,.9))
	label("對話",Vector2(545,1145),36,Color.WHITE,HORIZONTAL_ALIGNMENT_CENTER,110)
	if dialog!="":
		panel(Rect2(30,880,660,150),Color(.08,.12,.25,.95))
		label(dialog,Vector2(55,930),32,Color.WHITE,HORIZONTAL_ALIGNMENT_LEFT,610)
		label("點一下繼續 ",Vector2(500,1010),26,Color(1,.9,.4))
func hpbar(pos,hp,mx,col):
	draw_rect(Rect2(pos,Vector2(260,26)),Color(.2,.2,.2))
	draw_rect(Rect2(pos,Vector2(260*max(hp,0)/mx,26)),col)
func draw_battle():
	var off = Vector2(randf_range(-8,8),randf_range(-8,8)) if shake>0 else Vector2.ZERO
	draw_rect(Rect2(0,0,720,1280),Color(.55,.8,1))
	draw_texture(tex.castle,Vector2(40,180)+off)
	draw_rect(Rect2(0,760,720,520),Color(.4,.78,.42))
	label("台南・安平草原",Vector2(24,70),40,Color(.1,.25,.5))
	var mpos=Vector2(400,430)+off
	draw_texture(tex.monster,mpos,Color(1,.35,.35) if mon_flash>0 else Color.WHITE)
	label("洋蔥怪 Lv.3",Vector2(400,420),34,Color(.15,.15,.15))
	hpbar(Vector2(400,720),mon_hp,mon_max,Color(.9,.3,.3))
	draw_texture(tex.hero,Vector2(90,760)+off,Color(1,.4,.4) if hero_flash>0 else Color.WHITE)
	draw_texture(tex.yaya,Vector2(190,800))
	label("勇者＆芽芽",Vector2(70,750),32,Color(.15,.15,.15))
	hpbar(Vector2(70,880),hero_hp,hero_max,Color(.3,.85,.4))
	if slash_t>0:
		for i in range(3):
			draw_line(mpos+Vector2(10,20+i*45),mpos+Vector2(170,80+i*45),Color(1,1,.6),8)
	for f in floats:
		label(f.text,f.pos,52,f.color)
	panel(Rect2(20,940,680,90),Color(.08,.12,.25,.95))
	label(log_text,Vector2(40,998),32)
	var btns=[" 攻擊"," 技能"," 笑話考題"," 逃跑"]
	for i in range(4):
		var r=Rect2(30+(i%2)*350,1050+(i/2)*105,320,88)
		panel(r,Color(.15,.45,.9) if not busy else Color(.4,.4,.4))
		label(btns[i],r.position+Vector2(0,58),38,Color.WHITE,HORIZONTAL_ALIGNMENT_CENTER,320)
	if quiz_open:
		panel(Rect2(40,300,640,520),Color(.1,.15,.35,.98))
		var q=quizzes[quiz_idx]
		label(" 笑話考題",Vector2(70,375),40,Color(1,.9,.4))
		label(q.q,Vector2(70,445),34,Color.WHITE,HORIZONTAL_ALIGNMENT_LEFT,580)
		for i in range(3):
			var r=Rect2(80,500+i*100,560,80); panel(r,Color(.2,.55,.85))
			label("%d. %s"%[i+1,q.a[i]],r.position+Vector2(25,54),34)
	if state=="win":
		panel(Rect2(60,420,600,330),Color(.1,.3,.15,.97))
		label(" 勝利！",Vector2(60,530),64,Color(1,.9,.3),HORIZONTAL_ALIGNMENT_CENTER,600)
		label("獲得 50 金幣＋洋蔥一顆\n芽芽：主人今天及格！",Vector2(60,610),36,Color.WHITE,HORIZONTAL_ALIGNMENT_CENTER,600)
		label("點一下回地圖",Vector2(60,720),30,Color(1,.9,.4),HORIZONTAL_ALIGNMENT_CENTER,600)
func add_float(t,pos,col): floats.append({"text":t,"pos":pos,"color":col,"t":0.0})
func attack(dmg,crit=false):
	if busy or state!="battle": return
	busy=true; slash_t=.35; mon_flash=.35; shake=.25; sfx("hit")
	mon_hp-=dmg; add_float(("暴擊 " if crit else "")+"-%d"%dmg,Vector2(430,400),Color(1,.85,.2) if crit else Color.WHITE)
	log_text="勇者攻擊！洋蔥怪受到 %d 傷害"%dmg
	await get_tree().create_timer(.7).timeout
	if mon_hp<=0:
		state="win"; sfx("win"); busy=false; return
	hero_flash=.35; shake=.3; sfx("hurt"); var d2=randi_range(5,10); hero_hp=max(1,hero_hp-d2)
	add_float("-%d"%d2,Vector2(110,730),Color(1,.4,.4)); log_text="洋蔥怪反擊！勇者受到 %d 傷害"%d2
	await get_tree().create_timer(.6).timeout; busy=false
func _unhandled_input(e):
	var pressed=false; var pos=Vector2.ZERO
	if e is InputEventMouseButton and e.pressed: pressed=true; pos=e.position
	if e is InputEventScreenTouch and e.pressed: pressed=true; pos=e.position
	if e is InputEventScreenDrag:
		if joy_active: joy=(e.position-joy_origin)/60.0; joy=joy.limit_length(1)
		return
	if e is InputEventScreenTouch and not e.pressed: joy=Vector2.ZERO; joy_active=false; return
	if e is InputEventMouseMotion and joy_active:
		joy=(e.position-joy_origin)/60.0; joy=joy.limit_length(1); return
	if e is InputEventMouseButton and not e.pressed: joy=Vector2.ZERO; joy_active=false; return
	if e is InputEventKey and e.pressed and (e.keycode==KEY_E or e.keycode==KEY_ENTER):
		if state=="title": state="map"; sfx("click")
		elif state=="map": interact()
		return
	if not pressed: return
	if state=="title":
		if Rect2(160,1020,400,90).has_point(pos): state="map"; sfx("click")
	elif state=="win":
		state="map"; mon_hp=mon_max; hero_pos=Vector2(360,760)
	elif state=="map":
		if dialog!="": dialog=""; return
		if pos.distance_to(Vector2(600,1130))<80: interact(); return
		if pos.distance_to(Vector2(560,960))<110: start_battle(); return
		joy_active=true; joy_origin=Vector2(120,1130)
		joy=(pos-joy_origin)/60.0; joy=joy.limit_length(1)
	elif state=="battle":
		if quiz_open:
			for i in range(3):
				if Rect2(80,500+i*100,560,80).has_point(pos):
					quiz_open=false
					if i==quizzes[quiz_idx].ok: sfx("quiz"); log_text="答對了！芽芽笑到暴擊！"; attack(22,true)
					else: log_text="答錯了…洋蔥怪笑你。"; attack(4)
					quiz_idx=(quiz_idx+1)%quizzes.size()
			return
		if busy: return
		for i in range(4):
			var r=Rect2(30+(i%2)*350,1050+(i/2)*105,320,88)
			if r.has_point(pos):
				sfx("click")
				if i==0: attack(randi_range(10,16))
				elif i==1: log_text="羈絆之光！"; attack(randi_range(14,20))
				elif i==2: quiz_open=true
				else: state="map"; hero_pos=Vector2(360,760)
func interact():
	for n in npcs:
		if hero_pos.distance_to(n.pos)<130: dialog=n.line; sfx("click"); return
	if hero_pos.distance_to(Vector2(600,960))<170: start_battle(); return
	dialog="芽芽：汪！去找阿婆聊天，或去東邊打洋蔥怪！"
func start_battle():
	state="battle"; mon_hp=mon_max; log_text="野生洋蔥怪出現了！芽芽準備好了！"; sfx("quiz")
func qc():
	await get_tree().create_timer(.5).timeout
	for st in ["title","map","battle"]:
		state=st
		if st=="map": dialog=npcs[0].line
		if st=="battle": dialog=""; quiz_open=true
		await get_tree().create_timer(.4).timeout
		var img=get_viewport().get_texture().get_image()
		img.save_png("res://qc-%s.png"%st)
	print("QC_DONE")
	get_tree().quit()
