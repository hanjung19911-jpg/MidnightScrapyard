extends Control

const CARS = preload("res://cars.png")
const PARTS = preload("res://parts.png")
const YARD = preload("res://yard.png")
const CUT = [Rect2(125,22,1005,413),Rect2(35,435,1186,437),Rect2(10,876,1234,378)]
const NAMES = ["민트  73","더스트  250","블레이즈  GT"]
const SERIES = ["도심형 경차","작업용 픽업","클래식 머슬카"]
const TYPES = ["엔진","타이어","터보","서스펜션"]
const GRADES = ["","일반","양호","고급","희귀","전설"]
const COLORS = ["ffffff","dde3e4","77d4ba","7dc8ff","d4a1ff","ffc55c"]
const INK = Color("202321")
const SOFT = Color("ccc5b8")
const GOLD = Color("ffac32")
const GREEN = Color("a9e2be")
var face := SystemFont.new()
var strong := SystemFont.new()
var ui := Control.new()
var storage = "user://career.cfg"
var money = 500
var day = 1
var owned = [true,false,false]
var chassis = 0
var fitted = [1,1,1,1]
var stock = [[],[],[],[]]
var donor = -1
var remaining = []
var offers = []
var lot = 0
var part = 0
var page = 0
var best = 0.0
var memo = ""
var save_failed = false
var circuit_best=0.0
const PAPER = Color("f4e6c6")
const RUST = Color("ac401e")
var motor := AudioStreamPlayer.new()
var rng := RandomNumberGenerator.new()

func _ready():
	rng.randomize()
	for f in [face,strong]:
		f.font_names = ["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","DejaVu Sans"]
	strong.font_weight = 800
	add_child(ui)
	ui.size = Vector2(1280,720)
	add_child(motor)
	motor.stream = tone(60,.5,true)
	motor.volume_db = -15
	if not restore():
		refresh()
	page = 1 if donor>=0 else 0
	show_page()

func tone(freq,duration,loop=false):
	var wav = AudioStreamWAV.new()
	wav.mix_rate = 22050
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	var count = int(duration*22050)
	var data = PackedByteArray()
	data.resize(count*2)
	for i in count:
		var a = TAU*freq*i/22050.0
		var sample = sin(a)+.4*sin(2*a)+.22*sin(4*a)+.09*sin(9*a)
		data.encode_s16(2*i,int(sample*6800*(1.0 if loop else pow(1.0-float(i)/count,3))))
	wav.data = data
	if loop:
		wav.loop_end=count
		wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
	return wav

func ping(freq=420):
	var a=AudioStreamPlayer.new()
	add_child(a)
	a.stream=tone(freq,.16)
	a.finished.connect(a.queue_free)
	a.play()

const FIELDS = ["money","day","owned","chassis","fitted","stock","donor","remaining","offers","lot","best"]
func save():
	var cfg = ConfigFile.new()
	for field in FIELDS:
		cfg.set_value("career",field,get(field))
	cfg.set_value("career","circuit_best",circuit_best)
	save_failed = cfg.save(storage+".tmp")!=OK
	if not save_failed:
		save_failed = DirAccess.rename_absolute(ProjectSettings.globalize_path(storage+".tmp"),ProjectSettings.globalize_path(storage))!=OK

func restore():
	var cfg = ConfigFile.new()
	if cfg.load(storage)!=OK:
		return false
	for field in FIELDS:
		if not cfg.has_section_key("career",field):
			return false
	for field in FIELDS:
		set(field,cfg.get_value("career",field))
	circuit_best=cfg.get_value("career","circuit_best",0.)
	return true

func refresh():
	offers=[]
	for i in 3:
		var price = [110,170,245][i]+rng.randi_range(0,4)*10
		offers.append([price,price+rng.randi_range(0,4)*20,rng.randi_range(0,3),false])
	lot=0
	save()

func style(color,r=9):
	var s=StyleBoxFlat.new()
	s.bg_color=color
	s.set_corner_radius_all(r)
	return s

func put(n,x,y,w,h):
	ui.add_child(n)
	n.position=Vector2(x,y)
	n.size=Vector2(w,h)
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return n

func panel(x,y,w,h,color=INK,r=9):
	var p=put(Panel.new(),x,y,w,h)
	p.add_theme_stylebox_override("panel",style(color,r))
	return p

func label(txt,x,y,w,h,sz=18,col=Color.WHITE,bold=false,align=0):
	var l=put(Label.new(),x,y,w,h)
	l.add_theme_font_override("font",strong if bold else face)
	l.add_theme_font_size_override("font_size",sz)
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment=align
	l.add_theme_color_override("font_color",col)
	l.text=txt
	return l

func btn(txt,x,y,w,h,fn,accent=false,enabled=true):
	var b=put(Button.new(),x,y,w,h)
	b.text=txt
	b.mouse_filter=Control.MOUSE_FILTER_STOP
	b.focus_mode=Control.FOCUS_NONE
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",strong)
	b.add_theme_font_size_override("font_size",17)
	for key in ["normal","pressed","hover","disabled"]:
		var color = GOLD if accent else Color("363936")
		if key=="hover": color=color.lightened(.13)
		if key=="disabled": color=Color("2a2c29")
		var plate=style(color,4)
		plate.border_color=color.lightened(.16)
		plate.set_border_width_all(1)
		plate.shadow_color=Color("0d0c0b99")
		plate.shadow_offset=Vector2(0,3 if key!="pressed" else 0)
		plate.shadow_size=1
		b.add_theme_stylebox_override(key,plate)
		b.add_theme_color_override("font_color" if key=="normal" else "font_"+key+"_color",Color("a9aaa1") if key=="disabled" else INK if accent else PAPER)
	b.disabled=not enabled
	b.pressed.connect(func():
		ping()
		fn.call())
	return b

func picture(tex,rect,x,y,w,h):
	var pic=TextureRect.new()
	pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if rect.size.x>0:
		var atlas=AtlasTexture.new()
		atlas.atlas=tex
		atlas.region=rect
		atlas.filter_clip=true
		pic.texture=atlas
	else:
		pic.texture=tex
	return put(pic,x,y,w,h)

func car(id,x,y,w):
	var h=w*CUT[id].size.y/CUT[id].size.x
	var shadow=panel(x+w*.04,y-21,w*.92,21,Color("18110b88"),10)
	var st=shadow.get_theme_stylebox("panel")
	st.shadow_color=Color("150c0888")
	st.shadow_size=15
	return picture(CARS,CUT[id],x,y-h,w,h)

func icon(i,x,y,s):
	return picture(PARTS,Rect2(i%2*627,int(i/2)*627,627,627),x,y,s,s)

func go(p):
	page=p
	memo=""
	show_page()

var bay

func show_page():
	if is_instance_valid(bay):
		remove_child(bay)
		bay.queue_free()
		bay=null
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	motor.stop()

	for child in ui.get_children():
		ui.remove_child(child)
		child.queue_free()
	if page==1 and donor>=0:
		bay=preload("res://bay.gd").new()
		bay.game=self
		add_child(bay)
		return
	if page==3:
		bay=preload("res://circuit.gd").new()
		bay.game=self
		add_child(bay)
		return
	picture(YARD,Rect2(),0,0,1280,720)
	panel(0,0,1280,77,INK,0)
	picture(preload("res://logo.png"),Rect2(),21,0,226,74)
	panel(0,74,1280,4,GOLD,0)
	for i in 4:
		var x=279+i*149
		var tab=btn(["폐차 경매","분해 작업","내 차고","서킷 경주"][i],x,11,144,52,go.bind(i),page==i)
		tab.add_theme_stylebox_override("normal",style(Color("393732") if page==i else INK,2))
		tab.add_theme_color_override("font_color",GOLD if page==i else PAPER)
		tab.add_theme_color_override("font_hover_color",INK if page==i else PAPER)
		if page==i: panel(x,62,144,5,GOLD,0)
	label("DAY  %02d"%day,933,0,99,75,18,PAPER,true,2)
	panel(1067,13,176,49,Color("121916"),4)
	label("$ %d"%money,1078,12,151,48,27,GREEN,true,2)
	if page==0: auction()
	elif page==1: strip()
	else: garage()
	if save_failed: memo="저장 실패 · 저장 폴더를 확인하세요"
	if memo!="":
		panel(30,95,760,47,Color("202321ef"))
		label(memo,45,95,730,47,17,GOLD,true,1)

func deck(y):
	panel(0,y,1280,720-y,INK,0)
	panel(0,y,1280,5,GOLD,0)
	for i in 16:
		var stripe=panel(948+i*18,y,9,5,INK,0)
		stripe.rotation = -.4

func board(x,y,w,h):
	var base=panel(x,y,w,h,INK,6)
	var metal=base.get_theme_stylebox("panel")
	metal.set_border_width_all(3)
	metal.border_color=Color("726c5f")
	metal.shadow_size=6
	metal.shadow_color=Color("00000070")
	for dx in [10,w-17]:
		for dy in [10,h-17]:
			panel(x+dx,y+dy,7,7,Color("aaa394"),4)
			panel(x+dx+1,y+dy+3,5,1,INK,0)

func auction():
	var offer=offers[lot]
	car(lot,38,528,[703,747,750][lot])
	panel(826,109,420,426,Color("24201c"),7)
	panel(833,116,406,412,PAPER,3)
	panel(833,116,406,52,RUST,2)
	label("SALVAGE    /    AUCTION",856,117,240,50,15,PAPER,true)
	label("LOT   0%d"%[lot+1],1100,117,110,50,20,PAPER,true,2)
	label(NAMES[lot],858,179,360,55,36,INK,true)
	label(SERIES[lot]+"   ·   "+("차체 보유" if owned[lot] else "낙찰 시 차체 해금"),860,232,350,30,17,Color("594936"))
	for i in 30:
		panel(855+i*12,278,7,2,Color("b4a484"),0)
	label("감정 메모",858,291,335,27,15,RUST,true)
	label(TYPES[offer[2]]+" 양호 예상   /   나머지 미확인",858,318,350,34,19,INK,true)
	label("다음 입찰가",858,366,138,50,18,INK,true)
	label("$ %d"%offer[0],990,355,219,63,39,RUST,true,2)
	var busy=donor>=0
	if not busy and offer[0]>money:
		memo="자금 부족   ·   서킷 경주로 상금을 벌거나 다른 차에 입찰하세요."
	btn("분해 작업 계속" if busy else "입찰하기     /     $20 단위",856,436,360,64,go.bind(1) if busy else bid,true,busy or offer[0]<=money)
	deck(560)
	for i in 3:
		var x=29+i*302
		btn("",x,583,286,111,select_lot.bind(i),i==lot)
		picture(CARS,CUT[i],x+10,599,135,75)
		var c=INK if i==lot else Color.WHITE
		label(NAMES[i],x+157,600,125,34,16,c,true)
		label("$ %d"%offers[i][0],x+157,638,116,31,18,c)
	btn("다음 경매일   →",952,584,288,58,next_day,false,not busy)
	label("낙찰 전에는 비용이 들지 않습니다",944,655,304,33,15,SOFT,false,1)

func select_lot(i):
	lot=i
	go(0)

func next_day():
	if donor>=0: return
	day+=1
	refresh()
	go(0)

func bid():
	var o=offers[lot]
	if donor>=0 or money<o[0]: return
	if o[0]<o[1]:
		o[0]+=20
		memo="다른 참가자가 입찰했어!   다음 입찰가 $%d   ·   포기하면 지출 없음"%o[0]
	else:
		money-=o[0]
		donor=lot
		owned[lot]=true
		remaining=[]
		for i in 4:
			var roll=rng.randf()
			var grade=5 if roll<.055 else 4 if roll<.19 else 3 if roll<.42 else 2 if roll<.7 else 1
			remaining.append(max(grade,3 if i==o[2] else 1))
		page=1
		memo="낙찰!   $%d 지불   ·   부품을 분리해 등급을 확인하세요"%o[0]
	save()
	show_page()

func value(i,g):
	return [18,12,16,10][i]*[0,1,2,4,8,16][g]

func strip():
	if donor<0:
		panel(335,239,610,218)
		label("분해할 차량이 없습니다",335,274,610,57,26,Color.WHITE,true,1)
		btn("경매장으로",433,361,414,62,go.bind(0),true)
		return

func store_part(i):
	if donor<0 or not remaining[i]: return
	stock[i].append(remaining[i])
	stock[i].sort()
	remaining[i]=0
	save()

func scrap():
	if donor<0 or remaining.max()!=0: return
	money+=95
	donor=-1
	next_day()
	memo="고철 판매 완료   + $95   ·   차고에서 부품을 조합하세요"
	page=2
	show_page()

func garage():
	car(chassis,37,516,734)
	board(807,103,443,434)
	label("부품 창고",834,122,260,45,25,GOLD,true)
	label("보유 %d개"%stock[part].size(),1040,122,180,45,17,SOFT,false,2)
	if stock[part].is_empty():
		icon(part,955,185,149)
		label("보관 중인 "+TYPES[part]+" 없음",820,359,420,50,21,Color.WHITE,true,1)
		btn("분해 작업으로" if donor>=0 else "경매장으로",837,444,383,58,go.bind(1 if donor>=0 else 0),true)
	else:
		var g=stock[part].back()
		icon(part,950,166,155)
		label(GRADES[g]+" "+TYPES[part],820,320,420,46,24,Color(COLORS[g]),true,1)
		label("최고 등급 장착  /  최저 등급 판매",819,355,420,31,16,SOFT,false,1)
		var bonus=["출력 +54마력 · 중량 +19kg","코너 접지력 증가","출력 +26마력","조향 반응 향상"][part]
		label("등급당 "+bonus,819,390,420,31,16,GREEN,false,1)
		btn("교체 장착",834,439,178,63,equip,true)
		btn("판매  $%d"%value(part,stock[part][0]),1024,439,194,63,sell)
	btn("‹   차체 변경   ›",36,161,174,48,cycle)
	panel(221,161,454,48)
	label("%s    ·    %d마력    ·    %dkg"%[NAMES[chassis],power(),weight()],232,161,433,48,17,Color.WHITE,true,1)
	deck(558)
	for i in 4:
		var x=28+i*310
		btn("",x,581,293,113,select_part.bind(i),part==i)
		icon(i,x+11,592,92)
		label(TYPES[i],x+115,596,161,37,18,INK if part==i else Color.WHITE,true)
		label("장착   "+GRADES[fitted[i]],x+115,635,156,36,17,INK if part==i else Color(COLORS[fitted[i]]))

func select_part(i):
	part=i
	go(2)

func cycle():
	for i in range(1,4):
		var n=(chassis+i)%3
		if owned[n]:
			memo="경매에서 다른 차체를 해금하세요" if n==chassis else ""
			chassis=n
			save()
			show_page()
			return

func equip():
	if stock[part].is_empty(): return
	var old=fitted[part]
	fitted[part]=stock[part].pop_back()
	stock[part].append(old)
	stock[part].sort()
	memo=TYPES[part]+" 교체 완료   ·   기존 부품은 창고에 보관"
	save()
	show_page()

func sell():
	if stock[part].is_empty(): return
	var price=value(part,stock[part].pop_front())
	money+=price
	memo="부품 판매 완료   + $%d"%price
	save()
	show_page()

func power():
	return [64,120,175][chassis]+(fitted[0]-1)*54+(fitted[2]-1)*26
func weight():
	return [780,1810,1390][chassis]+fitted[0]*19
