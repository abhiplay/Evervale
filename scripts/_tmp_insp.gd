extends SceneTree
func _init():
	var d = "res://assets/generated/garden_quest_topdown/"
	for f in DirAccess.get_files_at(d):
		if not f.ends_with(".png"): continue
		var im = Image.load_from_file(ProjectSettings.globalize_path(d + f))
		var w = im.get_width(); var h = im.get_height()
		var data = im.get_data()
		var hist = [0,0,0,0,0,0,0,0]
		for i in range(w*h):
			hist[data[i*4+3] >> 5] += 1
		print(f, " alpha hist(8 bins) ", hist)
		# components at alpha>153
		var lab = PackedInt32Array(); lab.resize(w*h)
		var n = 0; var boxes = []
		for s in range(w*h):
			if data[s*4+3] > 153 and lab[s] == 0:
				n += 1
				var st = [s]; lab[s] = n
				var x0=w;var y0=h;var x1=0;var y1=0;var cnt=0
				while st.size() > 0:
					var p = st.pop_back()
					var px = p % w; var py = p / w
					cnt += 1
					x0=min(x0,px);x1=max(x1,px);y0=min(y0,py);y1=max(y1,py)
					for dd in [[1,0],[-1,0],[0,1],[0,-1]]:
						var qx = px+dd[0]; var qy = py+dd[1]
						if qx<0 or qy<0 or qx>=w or qy>=h: continue
						var q = qy*w+qx
						if lab[q]==0 and data[q*4+3] > 153:
							lab[q]=n; st.append(q)
				if cnt > 800: boxes.append([cnt,x0,y0,x1,y1])
		boxes.sort_custom(func(a,b): return a[0]>b[0])
		print("   comps>800px: ", boxes.slice(0,14))
	quit()
