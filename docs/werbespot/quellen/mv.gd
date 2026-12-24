extends SceneTree
# mv.gd -- game=kart|stellar|golf out= from= len= track= kart= level= seed= arena= hole= power= club=
var A := {}; var g; var n := 0; var T0 := 0; var fake := 1000000
func _initialize(): run.call_deferred()
func f(k,d) -> float: return float(A.get(k,d))
func snap():
	RenderingServer.render_loop_enabled=true
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%05d.jpg"%[A.out,n],.95); n+=1
	RenderingServer.render_loop_enabled=false
	if n%10==1: print("BILD ",n," ",(Time.get_ticks_msec()-T0)/1000.0," s")
func pilot():
	var p:Vector3=g.player.position; var ahead:float=7.0+absf(g.speed)*.42
	var aim:Vector3=g._track_position(g.distance+ahead,f("lane","0"))
	var to:=aim-p; to.y=0
	var fwd:Vector3=-g.player.global_basis.z; fwd.y=0
	var a:float=fwd.signed_angle_to(to,Vector3.UP)
	g.steering=clampf(-a*2.6,-1,1); g.auto_gas=true
	g.brake=1.0 if absf(a)>.55 and g.speed>16 else 0.0
	if A.has("drift"): g.drifting=absf(g.steering)>.3 and not g.airborne
	if g.ability and g.ability.needs_tap() and g.elapsed>f("boostat","2.5"): g.ability.press()
func run():
	for a in OS.get_cmdline_user_args(): A[a.get_slice("=",0)]=a.get_slice("=",1)
	DirAccess.make_dir_recursive_absolute(A.out); T0=Time.get_ticks_msec()
	Input.emulate_touch_from_mouse=true
	RenderingServer.render_loop_enabled=false
	seed(int(f("seed","5")))
	await call(A.game)
	print("FERTIG ",n); quit()
func kart():
	g=load("res://scripts/games/kart_island.gd").new(); root.add_child(g); g.set_process(false); g.set_physics_process(false)
	for i in 3: await process_frame
	g._start_selected_race({"mode":A.get("mode","race"),"driver":"fox","kart":A.get("kart","comet"),"track":A.get("track","sonnenhafen"),"difficulty":A.get("level","flott")})
	await process_frame
	g.preview_left=0.0; g.countdown=0.0; g.racing=true
	var box=g.message.get_parent()
	var t:=0.0; var k:=0
	while t<f("from","2")+f("len","5") and not g.finished:
		for i in 2: pilot(); g._race_physics_step(1.0/50)
		if g.has_method("_process"): g._process(1.0/25)
		if g.has_method("_layout_ability"): g._layout_ability()
		t+=.04; k+=1
		if t>=f("from","2"):
			if g.message.text.begins_with("W: Gas"):
				g.message.text=""
				g.message.get_parent().hide()
			else: g.message.get_parent().show()
			g._update_camera(.04,false); await snap()
		elif k%12==0: await process_frame
	print("STAND ",g.distance," ",g.track_length," v ",g.speed)
func stellar():
	g=load("res://scripts/games/kart_stellar/league.gd").new(); root.add_child(g)
	for i in 4: await process_frame
	g._garage(); g.demo=true
	g.cfg.arena=int(f("arena","0")); g.cfg.quality=int(f("quality","4")); g.cfg.size=int(f("size","2")); g.cfg.mode=A.get("mode","normal"); g.cfg.sound=false; g.cfg.music=false
	g._begin(); g.set_process(false)
	while g.phase=="ready": g._process(.04)
	# Erst ohne Bild bis zum Tor vorspulen, dann dieselbe Partie mit Bild aufnehmen.
	var t:=0.0; 
	while t<f("from","0") and g.phase!="goal": g._process(.04); t+=.04
	var stop:=f("len","6"); var u:=0.0
	while u<stop:
		var before:String=g.phase
		g._process(.04); u+=.04; t+=.04
		if before!=g.phase: print("PHASE ",g.phase," bei ",t," bild ",n)
		if not A.has("dry"): await snap()
	print("STAND ",g.phase," ",t)
func golf():
	root.get_node("HostBridge")._options={"childKey":"film-%d"%Time.get_ticks_usec(),"soundEnabled":false,"reduceAnimations":false}
	g=load("res://scenes/games/golf.tscn").instantiate(); root.add_child(g); await process_frame
	if g.phase=="intro": g.finish_intro()
	for i in 4: await process_frame
	g.turn_clock.now_source=func(): return fake
	g.start_course(A.get("cmode","course"),int(f("hole","3")),true)
	g.set_process(false); g.set_physics_process(false)
	for i in 3: await process_frame
	if g.phase=="intro": g.finish_intro()
	if A.has("club"): g.choose_club(A.club)
	var u:=0.0; var done:=false
	while u<f("len","7"):
		if not done and u>=f("hitat","1.2"): done=true; g.hit({"power":f("power","0.7")}); print("SCHLAG ",g.phase," ",g.club)
		for i in 2: g._physics_process(.02)
		g._process(.04)
		for c in g.find_children("*","AnimationPlayer",true,false): pass
		u+=.04
		fake+=40000
		if u<f("from","0"): continue
		await snap()
	print("STAND ",g.phase)

func survey():
	root.get_node("HostBridge")._options={"childKey":"film-%d"%Time.get_ticks_usec(),"soundEnabled":false,"reduceAnimations":false}
	g=load("res://scenes/games/golf.tscn").instantiate(); root.add_child(g); await process_frame
	if g.phase=="intro": g.finish_intro()
	var c=load("res://scripts/games/golf/golf_courses.gd")
	for m in str(A.get("modes","course")).split(","):
		var e=c.courses(m)
		for i in range(int(f("a","0")),e.size(),int(f("step","3"))):
			print("PLATZ ",n," ",m," ",i,"/",e.size()," ",e[i].title," ",e[i].get("theme",""))
			g.start_course(m,i,true)
			for k in 3: await process_frame
			await snap()
