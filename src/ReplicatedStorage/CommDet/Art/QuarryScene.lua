-- The old sand quarry at night (Case 02, the tracker's payoff picture): plastic burning in the
-- pit, the truck that brought the bundles, thick smoke drifting over the pines towards the lit
-- windows of the primary school. Built only from GUI frames, in the painted style of
-- Art.RiverScene: layered UIGradients, soft concentric glows, CanvasGroups and a few calm
-- TweenService loops. No image assets.
--
-- Light: the fire is the key light (warm, from the pit floor), the moon is a cool fill and rim
-- light from the upper left, the school windows are small warm points in the distance.
--
-- QuarryScene.build(UI, parent, { pos = UDim2, size = Vector2, z = number }) returns { frame = CanvasGroup }
-- (a CanvasGroup, so the whole picture can fade in with GroupTransparency).
-- The picture is painted at 560 x 330 (RouteMap.W x RouteMap.H); another size is scaled to fit.
local TweenService = game:GetService("TweenService")

local QuarryScene = {}

local W, H = 560, 330 -- painting size

function QuarryScene.build(UI, parent, o)
	o = o or {}
	local F = UI.F
	local size = o.size or Vector2.new(W, H)
	local rng = Random.new(41)
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
	local rgb = Color3.fromRGB

	local FIRE = rgb(255, 148, 58)
	local FIRE_DEEP = rgb(214, 70, 24)
	local MOON = rgb(198, 208, 236)
	local fx, fy = 300, 262 -- base of the fire

	local tweens = 0 -- looping tweens (brief: about 40 at most)
	local function loop(obj, t, props, delay)
		tweens += 1
		TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, delay or 0), props):Play()
	end
	local function rise(obj, t, props, delay)
		tweens += 1
		TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, false, delay or 0), props):Play()
	end

	local frame = UI.new("CanvasGroup", { Name = "QuarryScene", BackgroundColor3 = BLACK, BorderSizePixel = 0, Position = o.pos or UDim2.fromOffset(30, 70),
		Size = UDim2.fromOffset(size.X, size.Y), ZIndex = o.z or 20, Parent = parent })
	UI.stroke(rgb(12, 14, 18), 6).Parent = frame
	-- everything is painted on a 560 x 330 stage; scale it if the caller asks for another size
	local stage = frame
	if size.X ~= W or size.Y ~= H then
		local k = math.min(size.X / W, size.Y / H)
		stage = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H), Parent = frame })
		UI.new("UIScale", { Scale = k, Parent = stage })
	end

	local function fr(p)
		if p.Parent == nil then p.Parent = stage end
		return UI.frame(p)
	end
	local function round(obj, r) UI.corner(r or UDim.new(0.5, 0)).Parent = obj; return obj end
	local function grad(obj, cols, rot, transp)
		local seq
		if typeof(cols[1]) == "Color3" then
			seq = ColorSequence.new(cols[1], cols[2])
		else
			local kps = {}
			for _, k in cols do table.insert(kps, ColorSequenceKeypoint.new(k[1], k[2])) end
			seq = ColorSequence.new(kps)
		end
		local g = UI.new("UIGradient", { Color = seq, Rotation = rot or 90, Parent = obj })
		if transp then
			local kps = {}
			for _, k in transp do table.insert(kps, NumberSequenceKeypoint.new(k[1], k[2])) end
			g.Transparency = NumberSequence.new(kps)
		end
		return g
	end
	local FADE_X = { { 0, 1 }, { 0.3, 0 }, { 0.7, 0 }, { 1, 1 } }
	-- soft round light: concentric ellipses, biggest first
	local function glow(x, y, w, h, col, n, alpha, par)
		local out = {}
		for i = n, 1, -1 do
			local k = i / n
			out[i] = round(fr({ BackgroundColor3 = col, BackgroundTransparency = alpha, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(math.floor(w * k), math.floor(h * k)), Parent = par }))
		end
		return out
	end
	-- how strongly the fire lights a point (0..1)
	local function heat(x, y)
		local dx, dy = (x - fx) / 270, (y - fy) / 190
		return math.clamp(1 - math.sqrt(dx * dx + dy * dy), 0, 1)
	end
	local SAND_COLD, SAND_LIT = rgb(66, 62, 74), rgb(240, 156, 82)
	local function sandAt(x, y, boost)
		local k = math.clamp(heat(x, y) * (boost or 1), 0, 1)
		return SAND_COLD:Lerp(SAND_LIT, k ^ 0.8)
	end
	-- the walls catch the light from further away (the fire is below them, facing them)
	local function wallAt(x, y)
		local dx, dy = (x - fx) / 360, (y - fy) / 260
		local k = math.clamp(1 - math.sqrt(dx * dx + dy * dy), 0, 1)
		return SAND_COLD:Lerp(SAND_LIT, math.clamp(k * 1.25, 0, 1) ^ 0.9)
	end

	------------------------------------------------------------------ sky
	local sky = fr({ BackgroundColor3 = WHITE, Size = UDim2.new(1, 0, 0, 160) })
	grad(sky, { { 0, rgb(3, 5, 14) }, { 0.45, rgb(12, 14, 34) }, { 0.8, rgb(40, 30, 48) }, { 1, rgb(92, 50, 42) } })
	-- stars, fewer near the fire glow
	for i = 1, 80 do
		local sx, sy = rng:NextInteger(2, W - 2), rng:NextInteger(2, 112)
		local big = i % 11 == 0
		local sz = big and 3 or rng:NextInteger(1, 2)
		local fade = math.clamp(heat(sx, sy + 60) * 1.6, 0, 0.9)
		local st = round(fr({ BackgroundColor3 = rgb(232, 234, 255), BackgroundTransparency = math.max(rng:NextNumber(0.05, 0.6), fade),
			Position = UDim2.fromOffset(sx, sy), Size = UDim2.fromOffset(sz, sz) }))
		if big then
			round(fr({ BackgroundColor3 = rgb(200, 210, 255), BackgroundTransparency = 0.9, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(9, 9), Parent = st }))
		end
		if i % 16 == 0 then loop(st, rng:NextNumber(1.4, 2.8), { BackgroundTransparency = 0.92 }) end
	end
	-- moon (upper left): soft halo, disc, maria
	local mx, my = 66, 44
	glow(mx, my, 180, 180, MOON, 12, 0.978)
	local disc = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(mx, my), Size = UDim2.fromOffset(28, 28) }))
	grad(disc, { rgb(250, 248, 236), rgb(196, 196, 186) }, 45)
	for _, c in { { 6, 7, 7 }, { 15, 13, 5 }, { 10, 18, 4 }, { 18, 5, 3 } } do
		round(fr({ BackgroundColor3 = rgb(170, 170, 160), BackgroundTransparency = 0.55, Position = UDim2.fromOffset(c[1], c[2]), Size = UDim2.fromOffset(c[3], c[3]), Parent = disc }))
	end
	-- thin night clouds, lit from below on the side of the fire
	local function cloud(x, y, s, alpha, warm)
		local cg = UI.new("CanvasGroup", { BackgroundTransparency = 1, GroupTransparency = alpha, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(160 * s, 40 * s), Parent = stage })
		for _, b in { { 0, 16, 60, 18 }, { 24, 6, 56, 26 }, { 62, 0, 54, 30 }, { 100, 10, 52, 22 }, { 10, 22, 136, 14 } } do
			local p = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(b[1] * s, b[2] * s), Size = UDim2.fromOffset(b[3] * s, b[4] * s), Parent = cg }))
			grad(p, { rgb(62, 66, 92), rgb(30, 30, 46):Lerp(rgb(120, 60, 40), warm) })
		end
		return cg
	end
	local c1 = cloud(96, 30, 1.0, 0.55, 0.15)
	rise(c1, 140, { Position = c1.Position + UDim2.fromOffset(160, 0) })
	cloud(400, 14, 0.8, 0.65, 0.05)
	-- the fire lights the low sky and the smoke from below
	glow(fx + 10, 150, 660, 280, FIRE, 16, 0.973)

	------------------------------------------------------------------ far forest (hazy spruces)
	-- spruce: stacked diamonds; lightSide -1 = lit from the left, 1 = from the right
	local function spruce(x, baseY, h, col, rim, lightSide, par)
		fr({ BackgroundColor3 = col, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(x, baseY), Size = UDim2.fromOffset(math.max(2, math.floor(h * 0.04)), math.floor(h * 0.2)), Parent = par })
		local n = h > 120 and 7 or (h > 60 and 5 or 4)
		for i = 1, n do
			local k = (i - 1) / (n - 1)
			local r = h * 0.2 * (1 - 0.72 * k) -- half width of this tier
			local cy = (baseY - h * 0.1 - r) + ((baseY - h + r * 0.9) - (baseY - h * 0.1 - r)) * k
			local s = math.max(3, math.floor(r * 1.414))
			local d = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + (i % 2 == 0 and 1 or -1) * h * 0.012, cy),
				Size = UDim2.fromOffset(s, s), Rotation = 45, Parent = par })
			if rim then
				if lightSide < 0 then
					grad(d, { { 0, rim }, { 0.22, col }, { 1, col } }, -45)
				else
					grad(d, { { 0, col }, { 0.78, col }, { 1, rim } }, -45)
				end
			else
				grad(d, { col, col })
			end
		end
	end
	local x = -8
	while x < W + 10 do
		local h = rng:NextInteger(30, 54)
		local warm = heat(x, 200) * 0.5
		local col = rgb(30, 34, 52):Lerp(rgb(70, 44, 44), warm)
		spruce(x, 140, h, col, nil, 0)
		x += rng:NextInteger(9, 15)
	end
	-- mist between the far trees and the school
	local mist = fr({ BackgroundColor3 = rgb(70, 64, 86), Position = UDim2.fromOffset(0, 112), Size = UDim2.new(1, 0, 0, 30) })
	grad(mist, { WHITE, WHITE }, 90, { { 0, 1 }, { 0.6, 0.6 }, { 1, 0.75 } })

	------------------------------------------------------------------ the school behind the trees
	local sx0, sBase = 408, 140
	local SW, SH = 118, 30
	-- warm spill of the windows on the trees around
	glow(sx0 + SW / 2, sBase - SH / 2, 220, 90, rgb(255, 196, 110), 6, 0.95)
	local school = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(sx0, sBase - SH), Size = UDim2.fromOffset(SW, SH) })
	grad(school, { rgb(58, 52, 66), rgb(30, 28, 38) }, 0)
	-- roof, parapet and the lower gym wing
	local roof = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(-3, -5), Size = UDim2.new(1, 6, 0, 6), Parent = school })
	grad(roof, { rgb(96, 92, 116), rgb(40, 38, 50) }, 0)
	local wing = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(sx0 - 34, sBase - 18), Size = UDim2.fromOffset(36, 18) })
	grad(wing, { rgb(44, 40, 54), rgb(30, 28, 38) }, 0)
	fr({ BackgroundColor3 = rgb(70, 68, 86), Position = UDim2.fromOffset(-2, -3), Size = UDim2.new(1, 4, 0, 3), Parent = wing })
	for i = 0, 2 do
		local lit = i ~= 1
		local wcol = lit and rgb(255, 220, 150) or rgb(54, 56, 72)
		local wwin = fr({ BackgroundColor3 = wcol, Position = UDim2.fromOffset(4 + i * 11, 6), Size = UDim2.fromOffset(7, 5), Parent = wing })
		if lit then grad(wwin, { rgb(255, 236, 180), rgb(240, 170, 90) }) end
	end
	-- windows: two floors, most lit (evening cleaning, the caretaker), one dark
	local litList = {}
	for r = 0, 1 do
		for c = 0, 8 do
			local lit = not ((r == 0 and c == 3) or (r == 1 and (c == 6 or c == 7)) or (r == 0 and c == 8))
			local wx, wy = 6 + c * 12, 5 + r * 13
			local win = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(wx, wy), Size = UDim2.fromOffset(7, 8), Parent = school })
			if lit then
				grad(win, { rgb(255, 240, 190), rgb(246, 170, 86) })
				-- window cross
				fr({ BackgroundColor3 = rgb(110, 80, 50), BackgroundTransparency = 0.3, Position = UDim2.fromOffset(3, 0), Size = UDim2.new(0, 1, 1, 0), Parent = win })
				table.insert(litList, win)
			else
				grad(win, { rgb(52, 56, 74), rgb(34, 36, 50) })
			end
		end
	end
	for i, win in litList do
		if i % 2 == 1 then
			round(fr({ BackgroundColor3 = rgb(255, 204, 120), BackgroundTransparency = 0.88, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(20, 18), Parent = win }))
		end
	end
	-- entrance lamp and door
	fr({ BackgroundColor3 = rgb(255, 226, 160), Position = UDim2.fromOffset(SW - 12, SH - 9), Size = UDim2.fromOffset(6, 9), Parent = school })
	glow(sx0 + SW - 9, sBase - 12, 30, 24, rgb(255, 220, 150), 4, 0.9)
	-- flagpole
	fr({ BackgroundColor3 = rgb(110, 110, 128), Position = UDim2.fromOffset(sx0 + SW - 4, sBase - SH - 28), Size = UDim2.fromOffset(1, 28) })
	local flag = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(sx0 + SW - 3, sBase - SH - 28), Size = UDim2.fromOffset(12, 7) })
	grad(flag, { { 0, rgb(120, 34, 40) }, { 0.4, rgb(120, 34, 40) }, { 0.41, rgb(200, 196, 196) }, { 0.59, rgb(200, 196, 196) }, { 0.6, rgb(120, 34, 40) }, { 1, rgb(96, 28, 34) } })

	------------------------------------------------------------------ mid forest: tall Scots pines, firelit trunks
	local function scotsPine(x, baseY, h, lean)
		local k = heat(x, baseY + 40)
		local trunkLit = rgb(30, 26, 30):Lerp(rgb(214, 112, 56), k ^ 0.9)
		local trunkDark = rgb(12, 12, 16)
		local tw = math.max(2, math.floor(h / 30))
		local tr = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(x, baseY), Size = UDim2.fromOffset(tw, math.floor(h * 0.86)), Rotation = lean })
		-- the side facing the fire is lit
		if x < fx then grad(tr, { trunkDark, trunkLit }, 0) else grad(tr, { trunkLit, trunkDark }, 0) end
		local top = baseY - h
		local crownDark = rgb(10, 14, 16)
		local crownLit = crownDark:Lerp(rgb(150, 70, 34), k * 0.85)
		for b = 1, 7 do
			local bw = math.floor(h * rng:NextNumber(0.1, 0.2))
			local bh = math.floor(bw * rng:NextNumber(0.45, 0.65))
			local side = (b % 2 == 0) and 1 or -1
			local bx = x + side * rng:NextInteger(0, math.floor(h * 0.1)) + lean * 0.4
			local by = top + (b - 1) * h * 0.045 + rng:NextInteger(-3, 3)
			local blob = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(bx, by), Size = UDim2.fromOffset(bw, bh) }), UDim.new(0.5, 0))
			-- moonlight on top, firelight underneath
			grad(blob, { { 0, crownDark:Lerp(rgb(84, 92, 120), 0.4) }, { 0.35, crownDark }, { 1, crownLit } })
		end
		-- a bare branch or two
		if h > 70 then
			for s = -1, 1, 2 do
				fr({ BackgroundColor3 = trunkDark, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + s * 6, top + h * 0.38), Size = UDim2.fromOffset(12, 1), Rotation = s * -28 })
			end
		end
	end
	-- dark spruce underwood first, then the pines
	x = -14
	while x < W + 10 do
		local h = rng:NextInteger(34, 60)
		local k = heat(x, 190)
		spruce(x, 144, h, rgb(12, 16, 20):Lerp(rgb(40, 22, 18), k * 0.7), rgb(80, 88, 116):Lerp(rgb(220, 110, 50), k), x < fx and 1 or -1)
		x += rng:NextInteger(16, 30)
		if x > sx0 - 40 and x < sx0 + SW + 6 then x = sx0 + SW + 6 end -- keep the school visible
	end
	for _, p in { { 18, 104 }, { 52, 92 }, { 96, 110 }, { 142, 96 }, { 178, 112 }, { 224, 100 }, { 262, 116 }, { 300, 104 }, { 338, 118 }, { 372, 98 },
		{ 402, 108 }, { 436, 116 }, { 474, 102 }, { 514, 112 }, { 546, 96 } } do
		scotsPine(p[1] + rng:NextInteger(-4, 4), 146, p[2], rng:NextNumber(-1.5, 1.5))
	end

	------------------------------------------------------------------ quarry walls: three sand terraces
	-- forest floor at the rim
	local rim = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(0, 138), Size = UDim2.new(1, 0, 0, 10) })
	grad(rim, { rgb(20, 20, 26), rgb(34, 26, 26) })
	local faces = { { 144, 178 }, { 184, 210 }, { 215, 234 } } -- top, bottom of each face
	local LEDGE_COLD, LEDGE_LIT = rgb(60, 60, 78), rgb(150, 92, 62)
	for fi, f in faces do
		local y0, y1 = f[1], f[2]
		local ym = (y0 + y1) / 2
		-- the face and the ledge above it, in narrow strips: each strip shaded by the firelight and
		-- nudged up or down a little, so the terraces are not ruler-straight
		local sx, SEG = -6, 24
		while sx < W + 6 do
			local yo = math.floor(2.6 * math.sin(sx / 57 + fi * 1.9) + 1.4 * math.sin(sx / 23 + fi) + 0.5)
			local seg = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(sx, y0 + yo), Size = UDim2.fromOffset(SEG + 1, y1 - y0 + 3 - yo) })
			grad(seg, { wallAt(sx, ym), wallAt(sx + SEG, ym) }, 0)
			local ld = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(sx, y0 + yo - 6), Size = UDim2.fromOffset(SEG + 1, 7) })
			local k0, k1 = heat(sx, ym + 30), heat(sx + SEG, ym + 30)
			grad(ld, { LEDGE_COLD:Lerp(LEDGE_LIT, math.min(1, k0 * 1.3)), LEDGE_COLD:Lerp(LEDGE_LIT, math.min(1, k1 * 1.3)) }, 0)
			sx += SEG
		end
		-- soft shadow just under the lip of each ledge
		local sh = fr({ BackgroundColor3 = BLACK, Position = UDim2.fromOffset(0, y0 - 2), Size = UDim2.new(1, 0, 0, 9) })
		grad(sh, { WHITE, WHITE }, 90, { { 0, 0.45 }, { 1, 1 } })
		-- erosion gullies and slumps
		for _ = 1, 12 + fi * 2 do
			local gx = rng:NextInteger(0, W)
			local gh = rng:NextInteger(math.floor((y1 - y0) * 0.4), y1 - y0)
			local g = fr({ BackgroundColor3 = sandAt(gx, ym, 1.1):Lerp(BLACK, 0.4), Position = UDim2.fromOffset(gx, y0 + 2), Size = UDim2.fromOffset(rng:NextInteger(1, 3), gh),
				Rotation = rng:NextNumber(-6, 6) })
			grad(g, { WHITE, WHITE }, 90, { { 0, 0.3 }, { 1, 1 } })
			-- the lit ridge beside each gully
			local r = fr({ BackgroundColor3 = sandAt(gx, ym, 1.5):Lerp(WHITE, 0.2), Position = UDim2.fromOffset(gx + (gx < fx and 2 or -2), y0 + 2), Size = UDim2.fromOffset(1, math.floor(gh * 0.7)) })
			grad(r, { WHITE, WHITE }, 90, { { 0, 0.5 }, { 1, 1 } })
		end
		-- fans of loose sand at the foot of the face
		for _ = 1, 6 do
			local cx = rng:NextInteger(10, W - 10)
			local fan = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(cx, y1 + 3), Size = UDim2.fromOffset(rng:NextInteger(30, 60), rng:NextInteger(6, 9)) }))
			grad(fan, { sandAt(cx, y1, 1.5):Lerp(WHITE, 0.08), sandAt(cx, y1, 1.3) }, 90, { { 0, 0.5 }, { 1, 0 } })
		end
		-- a ragged edge: a few clumps of sand and roots hanging over the face
		for _ = 1, 9 do
			local bx = rng:NextInteger(-10, W)
			local bump = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(bx, y0 - 1), Size = UDim2.fromOffset(rng:NextInteger(10, 26), rng:NextInteger(3, 5)) }), UDim.new(0.4, 0))
			local c = LEDGE_COLD:Lerp(LEDGE_LIT, math.min(1, heat(bx, ym + 30) * 1.3))
			grad(bump, { c, c:Lerp(BLACK, 0.45) })
		end
		-- a cool moonlit highlight on the very edge
		local hl = fr({ BackgroundColor3 = rgb(170, 178, 210), BackgroundTransparency = 0.75, Position = UDim2.fromOffset(0, y0 - 6), Size = UDim2.new(1, 0, 0, 1) })
		grad(hl, { WHITE, WHITE }, 0, { { 0, 0.1 }, { 0.45, 0.85 }, { 0.6, 0.85 }, { 1, 0.5 } })
	end
	-- sand martin burrows in the top face
	for _ = 1, 10 do
		local bx, by = rng:NextInteger(404, 452), rng:NextInteger(152, 162)
		round(fr({ BackgroundColor3 = rgb(40, 24, 20), BackgroundTransparency = 0.35, Position = UDim2.fromOffset(bx, by), Size = UDim2.fromOffset(3, 2) }))
	end
	-- grass and heather tufts along the top rim
	for _ = 1, 34 do
		local tx = rng:NextInteger(0, W)
		round(fr({ BackgroundColor3 = rgb(16, 18, 20), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(tx, 140), Size = UDim2.fromOffset(rng:NextInteger(6, 16), rng:NextInteger(3, 6)) }))
	end
	-- sand texture on the walls
	for _ = 1, 110 do
		local px, py = rng:NextInteger(0, W), rng:NextInteger(140, 234)
		local light = rng:NextNumber() < 0.5
		fr({ BackgroundColor3 = light and sandAt(px, py, 1.2):Lerp(WHITE, 0.25) or sandAt(px, py, 0.8):Lerp(BLACK, 0.4),
			BackgroundTransparency = rng:NextNumber(0.35, 0.7), Position = UDim2.fromOffset(px, py), Size = UDim2.fromOffset(rng:NextInteger(1, 2), 1) })
	end
	-- the near side walls of the pit, in shadow
	local lw = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(-20, 230), Size = UDim2.fromOffset(150, 220), Rotation = 14 })
	grad(lw, { rgb(26, 26, 34), rgb(56, 52, 62) }, 0, { { 0, 0 }, { 0.75, 0.05 }, { 1, 1 } })
	local rw = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(W + 24, 236), Size = UDim2.fromOffset(160, 220), Rotation = -14 })
	grad(rw, { rgb(70, 50, 48), rgb(22, 22, 30) }, 0, { { 0, 1 }, { 0.25, 0.05 }, { 1, 0 } })

	------------------------------------------------------------------ smoke: thick, black-brown, leaning towards the school
	local smoke = UI.new("CanvasGroup", { BackgroundTransparency = 1, GroupTransparency = 0.06, Size = UDim2.fromScale(1, 1), Parent = stage })
	-- the path of the column: up from the fire, bent east by the wind, sinking over the school
	local path = { Vector2.new(fx + 6, 196), Vector2.new(fx + 14, 150), Vector2.new(fx + 34, 104), Vector2.new(fx + 80, 66), Vector2.new(fx + 150, 52), Vector2.new(fx + 220, 60), Vector2.new(fx + 290, 76) }
	local function along(t)
		local n = #path - 1
		local f = math.clamp(t, 0, 0.9999) * n
		local i = math.floor(f) + 1
		return path[i]:Lerp(path[i + 1], f - (i - 1))
	end
	local function puff(p, s, k, transp, par)
		local pf = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(p.X, p.Y), Size = UDim2.fromOffset(s, math.floor(s * (0.8 - 0.36 * k))), Parent = par }))
		local mid = rgb(22, 18, 20):Lerp(rgb(58, 56, 68), k ^ 0.8)    -- plastic smoke: nearly black at first
		local top = mid:Lerp(rgb(70, 70, 86):Lerp(rgb(126, 128, 150), k), math.clamp(k * 2.2, 0, 1)) -- moonlit top, once it spreads
		local bottom = mid:Lerp(rgb(190, 92, 40), math.max(0, 1 - k * 6) * 0.8) -- firelit underside, only just above the flames
		grad(pf, { { 0, top }, { 0.3, mid }, { 0.75, mid }, { 1, bottom } }, 90, { { 0, transp + 0.3 }, { 0.5, transp }, { 1, transp + 0.25 } })
		return pf
	end
	-- a thinner second column from the back of the pile, joining the main one
	for i = 1, 9 do
		local k = i / 9
		local p = Vector2.new(fx - 30 + k * 34, 200 - k * 104) + Vector2.new(rng:NextInteger(-4, 4), rng:NextInteger(-4, 4))
		puff(p, math.floor(18 + k * 30), 0.1 + k * 0.4, 0.25 + k * 0.4, smoke)
	end
	local drifters = {}
	for i = 1, 46 do
		local k = (i - 1) / 45
		local wob = math.sin(i * 1.7) * (4 + k * 10)
		local p = along(k) + Vector2.new(rng:NextInteger(-10, 10), wob)
		local s = math.floor(44 + k * 86 + rng:NextInteger(-8, 8))
		local pf = puff(p, s, k, 0.04 + k ^ 1.2 * 0.74, smoke)
		if i % 8 == 3 then table.insert(drifters, { pf, s, p, k }) end
	end
	-- billows: small dark lobes on the edges of the young column
	for i = 1, 10 do
		local k = i / 10 * 0.45
		local p = along(k) + Vector2.new((i % 2 == 0 and 1 or -1) * (8 + k * 26), rng:NextInteger(-6, 6))
		puff(p, math.floor(20 + k * 50), k, 0.35 + k * 0.5, smoke)
	end
	-- smoke settling into the forest around the school
	local haze = UI.new("CanvasGroup", { BackgroundTransparency = 1, GroupTransparency = 0.2, Size = UDim2.fromScale(1, 1), Parent = stage })
	for i, b in { { 400, 92, 220, 26 }, { 470, 110, 200, 22 }, { 360, 120, 160, 18 }, { 520, 74, 160, 30 }, { 430, 132, 220, 14 } } do
		local hz = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(b[1], b[2]), Size = UDim2.fromOffset(b[3], b[4]), Parent = haze }))
		grad(hz, { rgb(86, 84, 96), rgb(58, 52, 58) }, 90, { { 0, 0.72 }, { 0.5, 0.5 }, { 1, 0.75 } })
		local _ = i
	end
	loop(haze, 7, { Position = UDim2.fromOffset(14, 2) })

	------------------------------------------------------------------ pit floor
	local floor = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(0, 232), Size = UDim2.new(1, 0, 1, -232) })
	grad(floor, { { 0, rgb(118, 74, 50) }, { 0.45, rgb(70, 46, 38) }, { 1, rgb(24, 20, 22) } })
	-- moon-cool far left, fire-warm middle
	local floorL = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(0, 232), Size = UDim2.new(0.5, 0, 1, -232) })
	grad(floorL, { rgb(40, 42, 58), rgb(40, 42, 58) }, 0, { { 0, 0.15 }, { 0.6, 0.75 }, { 1, 1 } })
	-- pool of firelight on the sand
	glow(fx, fy + 4, 540, 130, FIRE, 16, 0.94)
	glow(fx, fy + 2, 200, 44, rgb(255, 196, 110), 5, 0.82)
	-- tyre tracks running in from the left to the truck, and on to the pile
	for _, t in { { 0, 318, 168, 288, 2 }, { 0, 304, 168, 276, 2 }, { 200, 288, 262, 280, 1 } } do
		local a, b = Vector2.new(t[1], t[2]), Vector2.new(t[3], t[4])
		local tr = UI.thread(stage, a, b, { width = 5, color = rgb(20, 16, 18), z = 1 })
		tr.BackgroundTransparency = 0.45
		grad(tr, { WHITE, WHITE }, 0, { { 0, 0.6 }, { 0.5, 0.1 }, { 1, 0.3 } })
		local edge = UI.thread(stage, a + Vector2.new(0, 3), b + Vector2.new(0, 3), { width = 1, color = rgb(190, 130, 90), z = 1 })
		edge.BackgroundTransparency = 0.6
		local _ = t[5]
	end
	-- wind ripples and grain in the sand
	for _ = 1, 16 do
		local rx, ry = rng:NextInteger(0, W), rng:NextInteger(244, 320)
		local rp = fr({ BackgroundColor3 = sandAt(rx, ry, 1.3):Lerp(WHITE, 0.15), BackgroundTransparency = 0.55, Position = UDim2.fromOffset(rx, ry),
			Size = UDim2.fromOffset(rng:NextInteger(16, 40), 1), Rotation = rng:NextNumber(-5, 5) })
		grad(rp, { WHITE, WHITE }, 0, FADE_X)
	end
	for _ = 1, 120 do
		local px, py = rng:NextInteger(0, W), rng:NextInteger(236, 328)
		local light = rng:NextNumber() < 0.45
		fr({ BackgroundColor3 = light and sandAt(px, py, 1.3):Lerp(WHITE, 0.2) or rgb(10, 8, 10), BackgroundTransparency = rng:NextNumber(0.35, 0.75),
			Position = UDim2.fromOffset(px, py), Size = UDim2.fromOffset(rng:NextInteger(1, 3), rng:NextInteger(1, 2)) })
	end

	------------------------------------------------------------------ the truck (left), tipper raised, tail lights on
	local tx, base = 42, 284 -- left end, ground line
	-- long shadow thrown away from the fire, and a contact shadow
	local ls = fr({ BackgroundColor3 = BLACK, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromOffset(tx + 150, base + 2), Size = UDim2.fromOffset(220, 16), Rotation = 4 })
	grad(ls, { WHITE, WHITE }, 0, { { 0, 1 }, { 0.5, 0.55 }, { 1, 0.25 } })
	round(fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.35, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(tx + 82, base), Size = UDim2.fromOffset(170, 10) }))
	local GREEN_D, GREEN_L = rgb(16, 30, 22), rgb(150, 110, 52)
	-- chassis
	local ch = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(tx + 4, base - 22), Size = UDim2.fromOffset(152, 7) })
	grad(ch, { rgb(10, 10, 12), rgb(70, 40, 26) }, 0)
	-- tipper body, hinged at the back, front raised
	local L, BH, ang = 100, 34, 13
	local hinge = Vector2.new(tx + 156, base - 22)
	local th = math.rad(ang)
	local off = Vector2.new(L / 2 * math.cos(th) - BH / 2 * math.sin(th), L / 2 * math.sin(th) + BH / 2 * math.cos(th))
	local bc = hinge - off
	-- hydraulic ram under the raised front
	UI.thread(stage, Vector2.new(tx + 64, base - 20), Vector2.new(tx + 70, base - 44), { width = 3, color = rgb(70, 62, 60), z = 1 })
	local box = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(bc.X, bc.Y), Size = UDim2.fromOffset(L, BH), Rotation = ang })
	UI.corner(2).Parent = box
	grad(box, { { 0, GREEN_D }, { 0.6, rgb(26, 52, 36) }, { 1, GREEN_D:Lerp(GREEN_L, 0.9) } }, 0)
	-- ribs, top rail and a firelit edge
	for k = 1, 5 do
		fr({ BackgroundColor3 = rgb(8, 18, 12), BackgroundTransparency = 0.25, Position = UDim2.fromOffset(k * 16, 2), Size = UDim2.fromOffset(2, BH - 4), Parent = box })
	end
	fr({ BackgroundColor3 = rgb(70, 92, 70), Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 2), Parent = box })
	local edge = fr({ BackgroundColor3 = rgb(255, 150, 70), BackgroundTransparency = 0.25, Position = UDim2.new(1, -2, 0, 0), Size = UDim2.new(0, 2, 1, 0), Parent = box })
	grad(edge, { WHITE, WHITE }, 90, { { 0, 0.6 }, { 1, 0 } })
	-- the company's own eco label on the side: a ring and the name
	local mark = round(fr({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(30, BH / 2), Size = UDim2.fromOffset(18, 18), Parent = box }))
	UI.stroke(rgb(108, 168, 116), 2.5, 0.3).Parent = mark
	UI.text({ Text = "EKO APRITE", FontFace = F.sansBold, TextSize = 8, TextColor3 = rgb(118, 168, 124), TextTransparency = 0.3, TextWrapped = false,
		Position = UDim2.fromOffset(44, BH / 2 - 5), Size = UDim2.fromOffset(50, 10), Parent = box })
	-- grime and rust streaks
	for k = 1, 6 do
		local s = fr({ BackgroundColor3 = rgb(70, 46, 30), BackgroundTransparency = 0.5, Position = UDim2.fromOffset(6 + k * 14 + rng:NextInteger(-3, 3), BH - 12), Size = UDim2.fromOffset(2, 11), Parent = box })
		grad(s, { WHITE, WHITE }, 90, { { 0, 1 }, { 1, 0.2 } })
	end
	-- cab: shadow side away from the fire, windows catching the glow
	local cab = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(tx, base - 58), Size = UDim2.fromOffset(40, 40) })
	UI.corner(5).Parent = cab
	grad(cab, { rgb(10, 20, 14), rgb(30, 58, 40) }, 0)
	local glass = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(4, 5), Size = UDim2.fromOffset(28, 14), Parent = cab })
	UI.corner(3).Parent = glass
	grad(glass, { { 0, rgb(24, 30, 44) }, { 0.6, rgb(60, 50, 60) }, { 1, rgb(214, 120, 64) } }, 20)
	fr({ BackgroundColor3 = rgb(255, 200, 150), BackgroundTransparency = 0.55, Position = UDim2.fromOffset(20, 6), Size = UDim2.fromOffset(2, 12), Rotation = 20, Parent = glass })
	fr({ BackgroundColor3 = rgb(6, 12, 8), Position = UDim2.fromOffset(18, 20), Size = UDim2.fromOffset(1, 18), Parent = cab })
	fr({ BackgroundColor3 = rgb(140, 120, 100), Position = UDim2.fromOffset(22, 24), Size = UDim2.fromOffset(6, 2), Parent = cab })
	-- bumper, mirror, step
	fr({ BackgroundColor3 = rgb(20, 20, 22), Position = UDim2.fromOffset(tx - 4, base - 22), Size = UDim2.fromOffset(10, 8) })
	fr({ BackgroundColor3 = rgb(16, 16, 18), Position = UDim2.fromOffset(tx - 5, base - 54), Size = UDim2.fromOffset(4, 10) })
	-- wheels: tyre, rim lit on the fire side, hub
	for _, wx in { tx + 20, tx + 112, tx + 136 } do
		local tyre = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(wx, base - 10), Size = UDim2.fromOffset(22, 22) }))
		grad(tyre, { rgb(6, 6, 8), rgb(60, 36, 26) }, 0)
		local rimw = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(11, 11), Parent = tyre }))
		grad(rimw, { rgb(40, 40, 44), rgb(200, 140, 96) }, 0)
		round(fr({ BackgroundColor3 = rgb(20, 20, 22), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(4, 4), Parent = rimw }))
	end
	fr({ BackgroundColor3 = rgb(12, 12, 14), Position = UDim2.fromOffset(tx + 104, base - 26), Size = UDim2.fromOffset(46, 4) }) -- mudguard
	-- tail lights
	local tlx, tly = tx + 158, base - 26
	local tail = round(fr({ BackgroundColor3 = rgb(255, 70, 56), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(tlx, tly), Size = UDim2.fromOffset(5, 4) }), UDim.new(0, 1))
	local _ = tail
	local tg = glow(tlx, tly, 34, 22, rgb(255, 60, 50), 4, 0.86)
	loop(tg[4], 1.1, { BackgroundTransparency = 0.97 })
	-- bundles slid off the back, waiting their turn
	local plasticCols = { rgb(70, 130, 190), rgb(214, 74, 66), rgb(236, 206, 84), rgb(232, 232, 226), rgb(80, 164, 110), rgb(160, 110, 180) }
	for i, b in { { 206, 288, 30, 20, -8 }, { 228, 280, 26, 18, 10 }, { 190, 296, 28, 18, 4 } } do
		local bx, by, bw, bh = b[1], b[2], b[3], b[4]
		local k = heat(bx, by)
		local bale = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(bx, by), Size = UDim2.fromOffset(bw, bh), Rotation = b[5] })
		UI.corner(3).Parent = bale
		grad(bale, { rgb(40, 40, 46), rgb(40, 40, 46):Lerp(rgb(220, 130, 70), k) }, 0)
		for _ = 1, 6 do
			local pc = plasticCols[rng:NextInteger(1, #plasticCols)]
			fr({ BackgroundColor3 = pc:Lerp(BLACK, 0.4):Lerp(FIRE, k * 0.3), Position = UDim2.fromOffset(rng:NextInteger(2, bw - 9), rng:NextInteger(2, bh - 6)),
				Size = UDim2.fromOffset(rng:NextInteger(4, 8), rng:NextInteger(3, 5)), Rotation = rng:NextInteger(-30, 30), Parent = bale })
		end
		-- straps
		for s = 1, 2 do
			fr({ BackgroundColor3 = rgb(20, 20, 20), Position = UDim2.fromOffset(math.floor(bw * s / 3), 0), Size = UDim2.new(0, 1, 1, 0), Parent = bale })
		end
		local _ = i
	end

	------------------------------------------------------------------ the burning pile
	-- charred bales at the back, glowing cracks
	for i = 1, 7 do
		local bx = fx - 64 + i * 17 + rng:NextInteger(-4, 4)
		local by = fy + 6 - (i % 3) * 6
		local bw, bh = rng:NextInteger(24, 36), rng:NextInteger(16, 24)
		local bale = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(bx, by), Size = UDim2.fromOffset(bw, bh), Rotation = rng:NextInteger(-18, 18) })
		UI.corner(3).Parent = bale
		grad(bale, { rgb(36, 22, 18), rgb(12, 8, 8) })
		UI.stroke(rgb(255, 128, 40), 1.5, 0.3).Parent = bale
		for _ = 1, 2 do
			fr({ BackgroundColor3 = rgb(255, 170, 70), BackgroundTransparency = 0.2, Position = UDim2.fromOffset(rng:NextInteger(2, bw - 12), rng:NextInteger(3, bh - 4)),
				Size = UDim2.fromOffset(rng:NextInteger(6, 12), 1), Rotation = rng:NextInteger(-30, 30), Parent = bale })
		end
	end
	-- flames: many narrow tongues under one envelope (tallest in the middle), leaning with the
	-- wind towards the school; red-brown tips, orange bodies, yellow to white at the base
	glow(fx + 6, fy - 44, 230, 180, rgb(255, 120, 40), 7, 0.93) -- heat haze behind the flames
	local function tongue(dx, w, hmax, R, lean, cTip, cBody, cBase, transp, animate)
		local env = math.clamp(1 - (dx / R) ^ 2, 0, 1)
		local h = math.floor(hmax * (0.35 + 0.65 * env) * rng:NextNumber(0.75, 1.05))
		local cx = fx + dx + math.sin(math.rad(lean)) * h * 0.45 -- keep the foot in the pile when leaning
		-- a wide body and a narrow tip on the same axis make a tapered tongue
		local body = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(fx + dx + math.sin(math.rad(lean)) * h * 0.31, fy + 8),
			Size = UDim2.fromOffset(w, math.floor(h * 0.62)), Rotation = lean }))
		grad(body, { cBody, cBase }, 90, { { 0, 0.6 + transp * 0.4 }, { 0.4, transp }, { 1, transp + 0.15 } })
		local tw = math.max(4, math.floor(w * 0.62))
		local fl = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(cx, fy + 8), Size = UDim2.fromOffset(tw, math.floor(h * 0.92)), Rotation = lean }))
		grad(fl, { { 0, cTip }, { 0.45, cBody }, { 1, cBase } }, 90, { { 0, 1 }, { 0.2, 0.45 + transp * 0.5 }, { 0.5, transp }, { 1, transp + 0.2 } })
		if animate then
			loop(fl, rng:NextNumber(0.24, 0.5), { Size = UDim2.fromOffset(math.max(3, tw - 2), math.floor(h * rng:NextNumber(0.66, 0.84))), Rotation = lean + rng:NextNumber(-4, 4) }, rng:NextNumber(0, 0.3))
		end
	end
	for i = 1, 11 do
		local dx = -66 + (i - 1) * 13 + rng:NextInteger(-3, 3)
		tongue(dx, rng:NextInteger(13, 20), 128, 78, 6 + dx * 0.06 + rng:NextNumber(-3, 3), rgb(110, 26, 14), rgb(206, 58, 20), rgb(255, 120, 36), 0.22, i % 3 == 1)
	end
	for i = 1, 10 do
		local dx = -50 + (i - 1) * 11 + rng:NextInteger(-3, 3)
		tongue(dx, rng:NextInteger(10, 16), 96, 60, 4 + dx * 0.05 + rng:NextNumber(-3, 3), rgb(214, 64, 20), rgb(255, 132, 34), rgb(255, 184, 70), 0.08, i % 2 == 0)
	end
	for i = 1, 7 do
		local dx = -32 + (i - 1) * 10 + rng:NextInteger(-2, 2)
		tongue(dx, rng:NextInteger(8, 12), 62, 40, 2 + rng:NextNumber(-3, 3), rgb(255, 146, 40), rgb(255, 204, 84), rgb(255, 240, 176), 0.04, i % 4 == 2)
	end
	-- white-hot core
	local core = glow(fx, fy - 6, 130, 44, rgb(255, 232, 160), 7, 0.78)
	loop(core[3], 0.35, { BackgroundTransparency = 0.9 })
	local white = glow(fx + 2, fy - 3, 56, 14, rgb(255, 252, 236), 3, 0.55)
	loop(white[1], 0.28, { BackgroundTransparency = 0.8 })
	for i = 1, 3 do
		local wt = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(fx - 16 + i * 9, fy - 2), Size = UDim2.fromOffset(7, 18 + i * 3) }))
		grad(wt, { rgb(255, 230, 150), rgb(255, 252, 236) }, 90, { { 0, 1 }, { 0.4, 0.2 }, { 1, 0 } })
	end
	-- breathing glow of the whole fire on the scene
	local breath = glow(fx, fy - 30, 380, 240, FIRE, 3, 0.94)
	loop(breath[3], 0.9, { BackgroundTransparency = 0.985 })
	loop(breath[2], 1.3, { BackgroundTransparency = 0.98 }, 0.4)
	-- melting pile in front: black lumps with hot edges
	for _ = 1, 8 do
		local lx = fx + rng:NextInteger(-60, 60)
		local lump = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(lx, fy + rng:NextInteger(4, 12)),
			Size = UDim2.fromOffset(rng:NextInteger(12, 26), rng:NextInteger(6, 10)), Rotation = rng:NextInteger(-10, 10) }), UDim.new(0.4, 0))
		grad(lump, { rgb(255, 150, 60), rgb(30, 16, 12) }, 90, { { 0, 0 }, { 0.3, 0 }, { 1, 0 } })
	end

	------------------------------------------------------------------ burnt plastic on the sand
	-- melted puddles: black, glossy, flat, reflecting the flames
	for _ = 1, 8 do
		local px = fx + rng:NextInteger(-150, 150)
		local py = fy + rng:NextInteger(16, 42)
		local pw = rng:NextInteger(16, 36)
		for j = 0, 1 do
			local pud = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(px + j * rng:NextInteger(-10, 10), py + j * 2),
				Size = UDim2.fromOffset(math.floor(pw * (1 - j * 0.35)), 3 + (1 - j) * 2) }))
			grad(pud, { rgb(30, 20, 18), rgb(8, 6, 8) })
		end
		local spec = fr({ BackgroundColor3 = rgb(255, 176, 96), BackgroundTransparency = 0.3 + (1 - heat(px, py)) * 0.5, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(px + (px < fx and 3 or -3), py - 1), Size = UDim2.fromOffset(math.floor(pw * 0.5), 1) })
		grad(spec, { WHITE, WHITE }, 0, FADE_X)
	end
	-- bottles, film and cans: the closer to the fire, the more charred
	for _ = 1, 36 do
		local px = fx + rng:NextInteger(-170, 200)
		local py = fy + rng:NextInteger(12, 54)
		local k = heat(px, py)
		local charred = rng:NextNumber() < k * 0.8
		local base0 = plasticCols[rng:NextInteger(1, #plasticCols)]
		local c = charred and rgb(22, 16, 14) or base0:Lerp(BLACK, 0.35):Lerp(FIRE, k * 0.4)
		local bt = round(fr({ BackgroundColor3 = c, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(px, py),
			Size = UDim2.fromOffset(rng:NextInteger(6, 12), rng:NextInteger(3, 5)), Rotation = rng:NextInteger(-50, 50) }), UDim.new(0, 2))
		if not charred and rng:NextNumber() < 0.5 then
			-- a highlight on the side towards the fire
			fr({ BackgroundColor3 = rgb(255, 210, 160), BackgroundTransparency = 0.45, Position = UDim2.fromOffset(1, 0), Size = UDim2.new(1, -2, 0, 1), Parent = bt })
		end
	end
	-- hot embers lying in the ash around the pile
	for _ = 1, 22 do
		local ex = fx + rng:NextInteger(-80, 90)
		local e = round(fr({ BackgroundColor3 = rng:NextNumber() < 0.5 and rgb(255, 110, 40) or rgb(255, 190, 90), BackgroundTransparency = rng:NextNumber(0, 0.4),
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(ex, fy + rng:NextInteger(6, 26)), Size = UDim2.fromOffset(rng:NextInteger(1, 3), rng:NextInteger(1, 2)) }))
		local _ = e
	end

	------------------------------------------------------------------ embers rising into the smoke
	for gi = 1, 3 do
		local eg = UI.new("CanvasGroup", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 0), Size = UDim2.fromScale(1, 1), Parent = stage })
		for _ = 1, 9 do
			local ex = fx + rng:NextInteger(-40, 60)
			local ey = fy - rng:NextInteger(30, 90)
			round(fr({ BackgroundColor3 = rng:NextNumber() < 0.6 and rgb(255, 196, 96) or rgb(255, 120, 50), AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(ex, ey), Size = UDim2.fromOffset(2, 2), Parent = eg }))
		end
		rise(eg, 3.2, { Position = UDim2.fromOffset(40, -130), GroupTransparency = 1 }, (gi - 1) * 1.05)
	end
	-- a few embers caught high in the smoke (static, so the picture always shows some)
	for _ = 1, 14 do
		local k = rng:NextNumber(0.05, 0.5)
		local p = along(k) + Vector2.new(rng:NextInteger(-26, 26), rng:NextInteger(-16, 16))
		round(fr({ BackgroundColor3 = rgb(255, 170, 80), BackgroundTransparency = 0.1 + k * 1.4, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(p.X, p.Y), Size = UDim2.fromOffset(2, 2) }))
	end

	------------------------------------------------------------------ foreground: the near rim and framing pines
	local fg = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(0, H - 22), Size = UDim2.new(1, 0, 0, 22) })
	grad(fg, { rgb(20, 16, 18), rgb(6, 6, 8) })
	for _ = 1, 22 do
		local bx = rng:NextInteger(-10, W)
		local bump = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(bx, H - 21), Size = UDim2.fromOffset(rng:NextInteger(20, 50), rng:NextInteger(6, 12)) }))
		local c = rgb(20, 16, 18):Lerp(rgb(90, 50, 34), heat(bx, H - 40) * 0.8)
		grad(bump, { c, rgb(10, 8, 10) })
	end
	-- dry grass blades on the rim, catching the firelight at their tips
	for _ = 1, 40 do
		local gx = rng:NextInteger(0, W)
		local gh = rng:NextInteger(6, 16)
		local blade = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(gx, H - 16 + rng:NextInteger(0, 6)), Size = UDim2.fromOffset(1, gh),
			Rotation = rng:NextInteger(-24, 24) })
		grad(blade, { rgb(10, 8, 8):Lerp(rgb(200, 120, 70), heat(gx, H - 30) * 0.9), rgb(10, 8, 8) })
	end
	-- framing pines, nearly black, with a warm rim on the side facing the fire
	spruce(-2, H + 12, 200, rgb(5, 7, 9), rgb(110, 52, 30), 1)
	spruce(W + 4, H + 14, 220, rgb(6, 8, 10), rgb(120, 56, 32), -1)

	------------------------------------------------------------------ handwritten note, vignette, grain
	UI.text({ Text = "the school", FontFace = F.hand, TextSize = 15, TextColor3 = rgb(236, 222, 186), TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(sx0 + 4, sBase - SH - 50), Size = UDim2.fromOffset(100, 18), Rotation = -3, Parent = stage })
	local arrow = fr({ BackgroundColor3 = rgb(236, 222, 186), BackgroundTransparency = 0.25, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(sx0 + 58, sBase - SH - 19),
		Size = UDim2.fromOffset(1, 16), Rotation = 8 })
	local _ = arrow
	for _, r in { -40, 40 } do
		fr({ BackgroundColor3 = rgb(236, 222, 186), BackgroundTransparency = 0.25, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(sx0 + 57, sBase - SH - 10),
			Size = UDim2.fromOffset(1, 6), Rotation = r })
	end
	for _, v in { { UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 70), 90, 0.35 }, { UDim2.new(0, 0, 1, -80), UDim2.new(1, 0, 0, 80), 270, 0.25 },
		{ UDim2.new(0, 0, 0, 0), UDim2.new(0, 90, 1, 0), 0, 0.4 }, { UDim2.new(1, -90, 0, 0), UDim2.new(0, 90, 1, 0), 180, 0.4 } } do
		local vg = fr({ BackgroundColor3 = BLACK, Position = v[1], Size = v[2] })
		grad(vg, { WHITE, WHITE }, v[3], { { 0, v[4] }, { 1, 1 } })
	end
	for _ = 1, 60 do
		fr({ BackgroundColor3 = rng:NextNumber() < 0.5 and WHITE or BLACK, BackgroundTransparency = rng:NextNumber(0.88, 0.95),
			Position = UDim2.fromOffset(rng:NextInteger(0, W), rng:NextInteger(0, H)), Size = UDim2.fromOffset(1, 1) })
	end

	local _ = tweens
	return { frame = frame }
end

return QuarryScene
