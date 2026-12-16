extends Control

const CARS = preload("res://cars.png")
const PARTS = preload("res://parts.png")
const YARD = preload("res://yard.png")
const TRACK = preload("res://track.png")
const CUT = [Rect2(125,22,1005,413),Rect2(35,435,1186,437),Rect2(10,876,1234,378)]
const NAMES = ["민트  73","더스트  250","블레이즈  GT"]
const SERIES = ["도심형 경차","작업용 픽업","클래식 머슬카"]
const TYPES = ["엔진","타이어","터보","서스펜션"]
const GRADES = ["","일반","양호","고급","희귀","전설"]
const COLORS = ["ffffff","dde3e4","77d4ba","7dc8ff","d4a1ff","ffc55c"]
const INK = Color("101d26")
const SOFT = Color("adc1c9")
const GOLD = Color("ffc347")
const GREEN = Color("70e6bb")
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
var speed = 0.0
var meters = 0.0
var elapsed = 0.0
var gear = 1
var penalty = 0.0
var boost = 0.0
var rolling = false
var road = []
var wheels = []
var gauge
var hint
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
		var color = GOLD if accent else Color("2a414e")
		if key=="hover": color=color.lightened(.13)
		if key=="disabled": color=Color("29343a")
		b.add_theme_stylebox_override(key,style(color,7))
		b.add_theme_color_override("font_color" if key=="normal" else "font_"+key+"_color",Color("78909a") if key=="disabled" else INK if accent else Color.WHITE)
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

func show_page():
	motor.stop()
	rolling=false
	for child in ui.get_children():
		ui.remove_child(child)
		child.queue_free()
	if page==3:
		track()
		return
	picture(YARD,Rect2(),0,0,1280,720)
	panel(0,0,1280,77,INK,0)
	label("SCRAP",32,0,121,76,31,GOLD,true)
	label("KING",146,0,100,76,31,Color.WHITE,true)
	for i in 4:
		btn(["폐차 경매","분해 작업","내 차고","400m 주행"][i],295+i*146,16,134,45,go.bind(i),page==i)
	label("DAY  %02d"%day,928,0,102,76,17,SOFT,true,2)
	label("$ %d"%money,1040,0,201,76,29,GREEN,true,2)
	if page==0: auction()
	elif page==1: strip()
	else: garage()
	if save_failed: memo="저장 실패 · 저장 폴더를 확인하세요"
	if memo!="":
		panel(30,95,760,47,Color("101d26ef"))
		label(memo,45,95,730,47,17,GOLD,true,1)

func auction():
	var offer=offers[lot]
	car(lot,38,528,[703,747,750][lot])
	panel(829,110,414,420,Color("101d26f5"),14)
	label("LOT   0%d    /    03"%[lot+1],859,133,330,25,16,GOLD,true)
	label(NAMES[lot],858,160,350,56,35,Color.WHITE,true)
	label(SERIES[lot]+"   ·   "+("차체 보유" if owned[lot] else "낙찰 시 차체 해금"),860,216,352,30,17,SOFT)
	panel(859,268,352,1,Color("43545b"),0)
	label("감정사 메모",859,282,335,28,16,SOFT)
	label(TYPES[offer[2]]+" 상태 양호 예상   ·   나머지 미확인",859,314,350,32,17,GREEN,true)
	label("다음 입찰가",859,365,138,50,17,SOFT)
	label("$ %d"%offer[0],994,358,218,60,34,GOLD,true,2)
	var busy=donor>=0
	if not busy and offer[0]>money:
		memo="자금 부족   ·   400m 주행으로 상금을 벌거나 다른 차에 입찰하세요."
	btn("분해 작업 계속" if busy else "입찰하기    + $20 단위",859,431,352,66,go.bind(1) if busy else bid,true,busy or offer[0]<=money)
	panel(0,560,1280,160,INK,0)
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
	var sprite=car(donor,37,528,735)
	var coords=[
		[Vector2(.835,.415),Vector2(.819,.785),Vector2(.613,.527),Vector2(.204,.65)],
		[Vector2(.82,.411),Vector2(.825,.78),Vector2(.619,.508),Vector2(.261,.63)],
		[Vector2(.81,.403),Vector2(.819,.759),Vector2(.598,.521),Vector2(.23,.581)]
	]
	for i in 4:
		var pt=sprite.position+sprite.size*coords[donor][i]
		if remaining[i]>0:
			btn(str(i+1),pt.x-21,pt.y-21,42,42,detach.bind(i),true)
		else:
			panel(pt.x-14,pt.y-14,28,28,INK,14)
			label("✓",pt.x-14,pt.y-14,28,28,16,GREEN,true,1)
	panel(812,108,437,422)
	label("분해   /   "+NAMES[donor],837,126,391,48,26,GOLD,true)
	for i in 4:
		var y=185+i*81
		icon(i,831,y,70)
		label(str(i+1)+"   "+TYPES[i],911,y,160,70,19,Color.WHITE,true)
		btn("분리하기" if remaining[i] else "보관 완료",1071,y+9,150,51,detach.bind(i),remaining[i]>0,remaining[i]>0)
	panel(0,563,1280,157,INK,0)
	label("부품은 내 차고에 보관됩니다",40,581,700,51,23,Color.WHITE,true)
	label("네 부품을 모두 분리하면 차체를 고철로 판매할 수 있습니다.",40,636,720,44,17,SOFT)
	btn("내 차고",771,605,167,65,go.bind(2))
	btn("고철 판매   + $95",954,605,286,65,scrap,true,remaining.max()==0)

func detach(i):
	if donor<0 or not remaining[i]: return
	var g=remaining[i]
	stock[i].append(g)
	stock[i].sort()
	remaining[i]=0
	memo="%s 분리 완료    /    %s 등급    ·    매입가 $%d"%[TYPES[i],GRADES[g],value(i,g)]
	save()
	show_page()
	var recovered=icon(i,320,300,155)
	var lift=recovered.create_tween()
	lift.tween_property(recovered,"position:y",188,.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	lift.tween_interval(.35)
	lift.tween_property(recovered,"modulate:a",0,.25)
	lift.tween_callback(recovered.queue_free)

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
	panel(807,103,443,434)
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
		var bonus=["출력 +54마력 · 중량 +19kg","출발 접지력 증가","출력 +26마력","가속 시 접지력 증가"][part]
		label("등급당 "+bonus,819,390,420,31,16,GREEN,false,1)
		btn("교체 장착",834,439,178,63,equip,true)
		btn("판매  $%d"%value(part,stock[part][0]),1024,439,194,63,sell)
	btn("‹   차체 변경   ›",36,161,174,48,cycle)
	panel(221,161,454,48)
	label("%s    ·    %d마력    ·    %dkg"%[NAMES[chassis],power(),weight()],232,161,433,48,17,Color.WHITE,true,1)
	panel(0,558,1280,162,INK,0)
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

func track():
	speed=0.
	meters=0.
	elapsed=0.
	gear=1
	penalty=0.
	boost=0.
	road.clear()
	wheels.clear()
	for i in 2:
		var scenery=picture(TRACK,Rect2(),1280*i,0,1280,720)
		scenery.flip_h=i==1
		road.append(scenery)
	var w=[444.,534.,545.][chassis]
	var sprite=car(chassis,119,546,w)
	var ratio=w/CUT[chassis].size.x
	var hubs=[[334,950,347,173],[341,1008,772,192],[296,1026,1161,187]][chassis]
	for i in 2:
		var center=sprite.position+(Vector2(hubs[i],hubs[2])-CUT[chassis].position)*ratio
		var size=hubs[3]*ratio
		var wheel=picture(PARTS,Rect2(694,58,505,515),center.x-size/2,center.y-size/2,size,size)
		wheel.pivot_offset=Vector2.ONE*size/2
		wheels.append(wheel)
	panel(0,0,1280,88,INK,0)
	label("400 M    /    드래그",32,15,320,56,23,GOLD,true)
	label("목표   14.00초     ·     최고 기록   "+("%.2f초"%best if best else "없음"),345,15,628,56,19,Color.WHITE,true,1)
	btn("차고 복귀   Esc",1065,17,184,53,go.bind(2))
	panel(0,577,1280,143,INK,0)
	gauge=label("",35,590,1190,58,31,Color.WHITE,true)
	hint=label("",35,656,1200,40,18,GREEN,true)
	instruments()

func limit():
	return [0,14,25,38,54,82][gear]

func instruments():
	gauge.text="%03d km/h       %d단        %03d / 400 m        %.2f 초        $ %d"%[speed*3.6,gear,meters,elapsed,money]
	var tip="W 또는 ↑ 가속     S 감속     Space 기어 올리기     ·     초록 신호에 맞춰 변속하세요"
	if penalty>0: tip="너무 빠른 변속   ·   가속 손실"
	elif boost>0: tip="완벽한 변속!   ·   가속 보너스"
	elif speed>=limit()*.84 and gear<5: tip="지금 변속!    SPACE"
	hint.text=tip

func shift_up():
	if gear==5 or penalty>0 or speed<3 or meters>=400: return
	if speed>=limit()*.84:
		boost=.65
		ping(880)
	else:
		boost=0.0
		penalty=1.1
		ping(135)
	gear+=1

func _input(event):
	if page!=3 or not event is InputEventKey or not event.pressed or event.echo: return
	match event.physical_keycode:
		KEY_SPACE: shift_up()
		KEY_ESCAPE: go(2)

func _physics_process(dt):
	if page!=3 or meters>=400: return
	drive(dt,Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP),Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))

func drive(dt,gas,brake):
	if meters>=400: return
	if not rolling:
		if not gas: return
		rolling=true
		motor.play()
	elapsed+=dt
	boost=maxf(0,boost-dt)
	penalty=maxf(0,penalty-dt)
	var grip=4.6+fitted[1]*.95+fitted[3]*.46
	var thrust=power()*620.0/(weight()*maxf(speed,9))
	var acc=minf(grip,thrust)
	if boost>0: acc*=1.35
	if penalty>0: acc*=.19
	speed=clampf(speed+dt*((acc if gas else -1.9)-.00046*speed*speed-(11 if brake else 0)),0,limit())
	meters+=speed*dt
	motor.pitch_scale=.65+speed/limit()*1.85
	for wheel in wheels:
		wheel.rotation+=speed*dt/.33
	for i in 2:
		road[i].position.x=fposmod(i*1280-meters*12+1280,2560)-1280
	instruments()
	if meters>=400:
		meters=400
		motor.stop()
		var record=best==0 or elapsed<best
		if record: best=elapsed
		var prize=200 if elapsed<=14 else 100 if elapsed<=18 else 55
		money+=prize
		save()
		instruments()
		panel(683,163,543,298,INK,14)
		label("폐차왕 달성!" if elapsed<=14 else "개인 신기록" if record else "완주",716,186,451,49,26,GOLD,true)
		label("%.2f 초     + $%d"%[elapsed,prize],716,242,485,75,39,Color.WHITE,true)
		btn("다시 도전",716,349,229,69,go.bind(3),true)
		btn("차고로",958,349,232,69,go.bind(2))
		hint.text="저장 실패" if save_failed else "기록과 상금이 저장됐습니다."
