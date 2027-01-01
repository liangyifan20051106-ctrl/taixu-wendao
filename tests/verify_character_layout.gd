extends SceneTree
## Logical landscape size verification for 16:9, 20:9, 16:10 and 3:2.
var failures:=0
func _initialize(): call_deferred("_run")
func check(ok:bool,msg:String):
	print("[","通过" if ok else "失败","] ",msg)
	if not ok: failures+=1
func _run():
	var scene=load("res://scenes/CharacterCreation.tscn")
	for dims in [Vector2i(1920,1080),Vector2i(2400,1080),Vector2i(1920,1200),Vector2i(1920,1292)]:
		var v:=SubViewport.new()
		v.size=dims
		root.add_child(v)
		var panel=scene.instantiate()
		v.add_child(panel)
		await process_frame
		await process_frame
		var s:Vector2=panel._stage.size
		check(is_equal_approx(s.x/s.y,16.0/9.0) and s.x<=dims.x+1 and s.y<=dims.y+1,"横屏 "+str(dims)+"：保持比例且画面在可见范围")
		for i in range(8):
			panel.call("_jump_step",i)
			await process_frame
			await process_frame
			check(panel._body.size.y<=panel._scroll.size.y+1.0 and panel._next.size.y>=62.0,"第 %d 页一屏布局和按钮高度"%(i+1))
		panel.call("_jump_step",0)
		var prior:int=panel.draft["appearance"]
		panel.call("_random_appearance")
		check(panel.draft["appearance"]!=prior,"随机完整形象切换")
		panel._avatar.play_greeting()
		check(panel._avatar._greeting and panel._avatar._sprite.texture.atlas==panel._avatar.GREET,"当前完整形象切换行礼帧")
		panel._avatar.call("_end_greeting")
		check(not panel._avatar._greeting and panel._avatar._sprite.texture.atlas==panel._avatar.IDLE,"行礼后复原待机帧")
		v.queue_free()
		await process_frame
	print("横屏布局测试失败数：",failures)
	quit(0 if failures==0 else 1)
