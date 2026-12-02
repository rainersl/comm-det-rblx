-- River scene for the water test. Built only from GUI frames: layered gradients,
-- concentric glows and CanvasGroups for soft, painted-looking light and water.
-- Animation: a few looping tweens on groups of frames (not one tween per frame), so it stays light on phones.
local TweenService = game:GetService("TweenService")

local RiverScene = {}

local W, H = 400, 430
local HORIZON = 238

function RiverScene.build(UI, parent, o)
	local C, F = UI.C, UI.F
	local night = o.night == true
	local evening = o.slot == "Evening"
	local morning = o.slot == "Morning" and not night
	local pid = o.point.id
	local rng = Random.new(#pid * 31 + (night and 3 or 0) + 7)
	-- second generator for the added detail, so the original layout (stars, hills, trees, ripples) stays where it was
	local rng2 = Random.new(#pid * 17 + (night and 11 or 0) + (evening and 5 or 0) + 101)
	local WHITE = Color3.new(1, 1, 1)
	local BLACK = Color3.new(0, 0, 0)

	local function fr(p) return UI.frame(p) end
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
	local function fade(obj, rot, transp) return grad(obj, { WHITE, WHITE }, rot, transp) end
	local FADE_X = { { 0, 1 }, { 0.25, 0 }, { 0.75, 0 }, { 1, 1 } } -- soft ends left/right
	local function loop(obj, t, props, delay)
		TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, delay or 0), props):Play()
	end
	local function drift(obj, t, props, delay)
		TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, false, delay or 0), props):Play()
	end
	-- an invisible container (for animating many frames with one tween)
	local function group(props)
		props.BackgroundTransparency = 1
		return fr(props)
	end
	local function canvas(props)
		props.BackgroundTransparency = 1
		return UI.new("CanvasGroup", props)
	end
	local NIGHT, DUSK = Color3.fromRGB(10, 14, 30), Color3.fromRGB(96, 54, 72)
	local function lit(c, k)
		k = k or 0.78
		if night then return c:Lerp(NIGHT, k) end
		if evening then return c:Lerp(DUSK, k * 0.38) end
		return c
	end

	local scene = fr({ BackgroundColor3 = Color3.new(0, 0, 0), Position = UDim2.fromOffset(30, 76), Size = UDim2.fromOffset(W, H), ClipsDescendants = true, Parent = parent })
	UI.stroke(C.wood, 6).Parent = scene

	------------------------------------------------------------------ sky
	local skyTop, skyMid, skyLow
	if night then
		skyTop, skyMid, skyLow = Color3.fromRGB(4, 6, 16), Color3.fromRGB(14, 20, 44), Color3.fromRGB(46, 54, 88)
	elseif evening then
		skyTop, skyMid, skyLow = Color3.fromRGB(38, 46, 96), Color3.fromRGB(156, 106, 132), Color3.fromRGB(252, 180, 112)
	elseif morning then
		skyTop, skyMid, skyLow = Color3.fromRGB(86, 136, 188), Color3.fromRGB(156, 190, 216), Color3.fromRGB(236, 230, 214)
	else
		skyTop, skyMid, skyLow = Color3.fromRGB(80, 134, 190), Color3.fromRGB(142, 182, 216), Color3.fromRGB(224, 234, 234)
	end
	local function haze(c, a) return c:Lerp(skyLow, a) end
	local sky = fr({ BackgroundColor3 = WHITE, Size = UDim2.new(1, 0, 0, HORIZON + 4), Parent = scene })
	grad(sky, { { 0, skyTop }, { 0.62, skyMid }, { 1, skyLow } })

	if night then
		for i = 1, 70 do
			local big = i % 9 == 0
			local sz = big and 3 or rng:NextInteger(1, 2)
			local st = round(fr({ BackgroundColor3 = Color3.fromRGB(232, 234, 255), BackgroundTransparency = rng:NextNumber(0.05, 0.65),
				Position = UDim2.fromOffset(rng:NextInteger(2, W - 2), rng:NextInteger(2, 190)), Size = UDim2.fromOffset(sz, sz), Parent = scene }))
			if big then
				round(fr({ BackgroundColor3 = Color3.fromRGB(200, 210, 255), BackgroundTransparency = 0.93, AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(9, 9), Parent = st }))
			end
			if i % 4 == 0 then
				local t = rng:NextNumber(1.2, 2.8)
				if i % 12 == 0 then loop(st, t, { BackgroundTransparency = 0.92 }) end -- only a few twinkle
			end
		end
		-- faint band of the Milky Way
		local band = fr({ BackgroundColor3 = Color3.fromRGB(150, 160, 210), BackgroundTransparency = 0.9, AnchorPoint = Vector2.new(0.5, 0.5), Rotation = -28,
			Position = UDim2.fromOffset(270, 90), Size = UDim2.fromOffset(520, 60), Parent = scene })
		fade(band, 90, { { 0, 1 }, { 0.5, 0.2 }, { 1, 1 } })
	end

	-- warm haze along the horizon (sun glow by day, a dull town glow at night)
	local hz = fr({ BackgroundColor3 = night and Color3.fromRGB(120, 92, 96) or skyLow:Lerp(WHITE, 0.3), Position = UDim2.fromOffset(0, HORIZON - 80), Size = UDim2.new(1, 0, 0, 84), Parent = scene })
	fade(hz, 90, { { 0, 1 }, { 1, night and 0.8 or 0.45 } })

	-- sun or moon with a soft glow
	local lx, ly, lightCol = 84, 64, Color3.fromRGB(255, 246, 222)
	if night then lightCol = Color3.fromRGB(226, 230, 214)
	elseif evening then lx, ly, lightCol = 92, 200, Color3.fromRGB(255, 188, 118) end
	for i = 16, 1, -1 do
		local r = 22 + i * (night and 6 or 9)
		round(fr({ BackgroundColor3 = lightCol, BackgroundTransparency = night and 0.982 or 0.975, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(lx, ly), Size = UDim2.fromOffset(r * 2, r * 2), Parent = scene }))
	end
	local disc = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(lx, ly),
		Size = UDim2.fromOffset(night and 34 or 42, night and 34 or 42), Parent = scene }))
	if night then
		grad(disc, { Color3.fromRGB(248, 246, 232), Color3.fromRGB(198, 196, 182) }, 45)
		for _, c in { { 8, 9, 8 }, { 19, 17, 6 }, { 12, 22, 4 }, { 22, 7, 3 } } do
			round(fr({ BackgroundColor3 = Color3.fromRGB(176, 174, 160), BackgroundTransparency = 0.55, Position = UDim2.fromOffset(c[1], c[2]), Size = UDim2.fromOffset(c[3], c[3]), Parent = disc }))
		end
		-- thin halo ring in the damp air
		local ring = round(fr({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(lx, ly), Size = UDim2.fromOffset(78, 78), Parent = scene }))
		UI.stroke(Color3.fromRGB(210, 214, 230), 2, 0.86).Parent = ring
	else
		grad(disc, { lightCol:Lerp(WHITE, 0.4), lightCol }, 45)
	end

	-- clouds: opaque puffs inside a CanvasGroup so the whole cloud fades softly; lit on the side facing the sun/moon
	local function cloud(x, y, s, alpha)
		local top, bottom
		if night then top, bottom = Color3.fromRGB(52, 58, 86), Color3.fromRGB(24, 28, 48)
		elseif evening then top, bottom = Color3.fromRGB(255, 226, 206), Color3.fromRGB(178, 120, 140)
		else top, bottom = WHITE, Color3.fromRGB(198, 208, 226) end
		local cg = UI.new("CanvasGroup", { BackgroundTransparency = 1, GroupTransparency = alpha, Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(150 * s, 56 * s), Parent = scene })
		for _, b in { { 0, 24, 54, 28 }, { 20, 10, 52, 40 }, { 50, 0, 60, 50 }, { 92, 12, 50, 38 }, { 10, 30, 124, 24 } } do
			local p = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(b[1] * s, b[2] * s), Size = UDim2.fromOffset(b[3] * s, b[4] * s), Parent = cg }))
			grad(p, { top, bottom })
		end
		-- silver lining on the lit edge
		local lining = round(fr({ BackgroundColor3 = night and Color3.fromRGB(150, 156, 190) or (evening and Color3.fromRGB(255, 214, 160) or WHITE), BackgroundTransparency = 0.35,
			Position = UDim2.fromOffset(52 * s, 0), Size = UDim2.fromOffset(56 * s, 6 * s), Parent = cg }))
		fade(lining, 0, FADE_X)
		drift(cg, 90 + rng:NextInteger(0, 60), { Position = cg.Position + UDim2.fromOffset(120, 0) })
		return cg
	end
	if night then
		cloud(150, 60, 1.1, 0.55); cloud(-40, 140, 0.9, 0.6)
	else
		cloud(150, 40, 1.0, 0.08); cloud(-30, 110, 0.75, 0.15); cloud(250, 120, 0.6, 0.2)
		-- a thin high streak of cirrus
		local cirrus = fr({ BackgroundColor3 = evening and Color3.fromRGB(255, 210, 190) or WHITE, BackgroundTransparency = 0.55, Rotation = -4,
			Position = UDim2.fromOffset(196, 22), Size = UDim2.fromOffset(170, 3), Parent = scene })
		fade(cirrus, 0, FADE_X)
	end

	-- birds far away (day and evening): a few V shapes drifting across together
	if not night then
		local flock = group({ Position = UDim2.fromOffset(150, 70), Size = UDim2.fromOffset(120, 60), Parent = scene })
		local bc = evening and Color3.fromRGB(46, 36, 52) or Color3.fromRGB(64, 72, 88)
		for k, b in { { 10, 20, 7 }, { 30, 10, 6 }, { 44, 24, 5 }, { 62, 16, 4 } } do
			local bird = group({ Position = UDim2.fromOffset(b[1], b[2]), Size = UDim2.fromOffset(b[3] * 2, b[3]), Parent = flock })
			for side = -1, 1, 2 do
				local wing = fr({ BackgroundColor3 = bc, BackgroundTransparency = 0.1 + k * 0.06, AnchorPoint = Vector2.new(0.5, 0.5), Rotation = side * 24,
					Position = UDim2.new(0.5, side * b[3] * 0.45, 0.5, 0), Size = UDim2.fromOffset(b[3], 1.5), Parent = bird })
				UI.corner(UDim.new(0.5, 0)).Parent = wing
			end
		end
		loop(flock, 14, { Position = UDim2.fromOffset(204, 58) })
	end

	------------------------------------------------------------------ distance
	-- hills, hazier the further they are
	for layer = 1, 2 do
		local col = haze(lit(Color3.fromRGB(70, 98, 86), 0.7), layer == 1 and 0.62 or 0.38)
		local x = -80
		while x < W + 40 do
			local w = rng:NextInteger(170, 260)
			local h = rng:NextInteger(60, 90) - layer * 14
			local hill = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(x, HORIZON - 14 - h * 0.5 + layer * 8), Size = UDim2.fromOffset(w, h), Parent = scene }))
			grad(hill, { col:Lerp(WHITE, 0.06), col })
			x += math.floor(w * 0.62)
		end
	end
	-- ground haze over the hills
	local hillHaze = fr({ BackgroundColor3 = skyLow, Position = UDim2.fromOffset(0, HORIZON - 40), Size = UDim2.new(1, 0, 0, 30), Parent = scene })
	fade(hillHaze, 90, { { 0, 1 }, { 1, night and 0.75 or (morning and 0.35 or 0.6) } })

	local function house(x, baseY, w, h, roofCol, wallCol)
		local roofS = w * 0.72
		local roof = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 45,
			Position = UDim2.fromOffset(x + w / 2, baseY - h), Size = UDim2.fromOffset(roofS, roofS), Parent = scene })
		grad(roof, { roofCol:Lerp(WHITE, 0.12), roofCol:Lerp(Color3.new(0, 0, 0), 0.25) }, 45)
		local wall = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(x, baseY - h), Size = UDim2.fromOffset(w, h), Parent = scene })
		grad(wall, { wallCol, wallCol:Lerp(Color3.new(0, 0, 0), 0.22) }, 0)
		local win = fr({ BackgroundColor3 = night and Color3.fromRGB(255, 210, 130) or lit(Color3.fromRGB(70, 80, 96)), Position = UDim2.fromOffset(x + w * 0.35, baseY - h * 0.7),
			Size = UDim2.fromOffset(math.max(4, w * 0.25), math.max(4, h * 0.3)), Parent = scene })
		local dark = night and rng:NextNumber() < 0.4
		if dark then win.BackgroundColor3 = lit(Color3.fromRGB(70, 80, 96)) end
		-- chimney and, on lit windows at night, a soft glow
		fr({ BackgroundColor3 = roofCol:Lerp(BLACK, 0.3), Position = UDim2.fromOffset(x + w * 0.7, baseY - h - roofS * 0.42), Size = UDim2.fromOffset(3, 6), Parent = scene })
		if night and not dark then
			round(fr({ BackgroundColor3 = Color3.fromRGB(255, 200, 120), BackgroundTransparency = 0.9, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(x + w * 0.35 + math.max(4, w * 0.25) / 2, baseY - h * 0.55), Size = UDim2.fromOffset(18, 14), Parent = scene }))
		end
	end

	if pid == "pipe" then
		-- fertiliser plant behind the trees
		local wallA, wallB = lit(Color3.fromRGB(132, 136, 142), 0.66), lit(Color3.fromRGB(84, 88, 96), 0.66)
		local rimCol = night and Color3.fromRGB(170, 180, 210) or Color3.fromRGB(236, 238, 240)
		local rust = lit(Color3.fromRGB(140, 84, 46), 0.66)
		if night then
			-- the plant's lights make the damp air glow
			for i = 8, 1, -1 do
				round(fr({ BackgroundColor3 = Color3.fromRGB(255, 176, 96), BackgroundTransparency = 0.978, AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset(266, 190), Size = UDim2.fromOffset(150 + i * 26, 60 + i * 14), Parent = scene }))
			end
		end
		local side = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(150, 176), Size = UDim2.fromOffset(60, 54), Parent = scene })
		grad(side, { wallA:Lerp(wallB, 0.3), wallB }, 0)
		fr({ BackgroundColor3 = lit(Color3.fromRGB(110, 112, 118), 0.66), Position = UDim2.fromOffset(147, 172), Size = UDim2.fromOffset(64, 5), Parent = scene })
		local hall = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(200, 150), Size = UDim2.fromOffset(140, 80), Parent = scene })
		grad(hall, { wallA, wallB }, 0)
		-- corrugated cladding: thin light and dark ribs
		for k = 0, 27 do
			fr({ BackgroundColor3 = k % 2 == 0 and wallA:Lerp(WHITE, 0.12) or wallB:Lerp(BLACK, 0.25), BackgroundTransparency = 0.78,
				Position = UDim2.fromOffset(202 + k * 5, 151), Size = UDim2.fromOffset(1, 79), Parent = scene })
		end
		for k = 0, 10 do
			fr({ BackgroundColor3 = wallB:Lerp(BLACK, 0.25), BackgroundTransparency = 0.8, Position = UDim2.fromOffset(152 + k * 5, 177), Size = UDim2.fromOffset(1, 53), Parent = scene })
		end
		-- rust streaks running down from the roof edge
		for _, rs in { { 214, 22 }, { 247, 34 }, { 283, 18 }, { 318, 28 }, { 168, 20 } } do
			local s = fr({ BackgroundColor3 = rust, Position = UDim2.fromOffset(rs[1], rs[1] < 200 and 177 or 151), Size = UDim2.fromOffset(3, rs[2]), Parent = scene })
			fade(s, 90, { { 0, 0.35 }, { 1, 1 } })
		end
		fr({ BackgroundColor3 = lit(Color3.fromRGB(164, 166, 170), 0.66), Position = UDim2.fromOffset(196, 146), Size = UDim2.fromOffset(148, 5), Parent = scene })
		-- roller door in the side building
		local door = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(162, 202), Size = UDim2.fromOffset(26, 28), Parent = scene })
		grad(door, { lit(Color3.fromRGB(150, 150, 146), 0.7), lit(Color3.fromRGB(96, 96, 94), 0.7) })
		for k = 0, 5 do
			fr({ BackgroundColor3 = lit(Color3.fromRGB(70, 70, 70), 0.7), BackgroundTransparency = 0.5, Position = UDim2.fromOffset(162, 205 + k * 4), Size = UDim2.fromOffset(26, 1), Parent = scene })
		end
		-- company sign
		local sign = fr({ BackgroundColor3 = lit(Color3.fromRGB(46, 112, 64), 0.6), Position = UDim2.fromOffset(208, 153), Size = UDim2.fromOffset(58, 11), Parent = scene })
		UI.text({ Text = "ZAĻĀ DRUVA", FontFace = F.mono, TextSize = 7, TextColor3 = lit(Color3.fromRGB(236, 240, 226), 0.45), TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center, Size = UDim2.fromScale(1, 1), Parent = sign })
		-- process pipe from the hall down towards the outfall
		local pipeCol = lit(Color3.fromRGB(150, 150, 144), 0.66)
		local vp = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(330, 151), Size = UDim2.fromOffset(5, 40), Parent = scene })
		grad(vp, { pipeCol:Lerp(WHITE, 0.15), pipeCol:Lerp(BLACK, 0.3) }, 0)
		for k = 0, 2 do
			fr({ BackgroundColor3 = pipeCol:Lerp(BLACK, 0.4), Position = UDim2.fromOffset(329, 158 + k * 12), Size = UDim2.fromOffset(7, 2), Parent = scene })
		end
		-- silo
		local silo = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(344, 124), Size = UDim2.fromOffset(34, 106), Parent = scene }), UDim.new(0, 10))
		grad(silo, { { 0, wallB }, { 0.35, wallA:Lerp(WHITE, 0.08) }, { 1, wallB:Lerp(Color3.new(0, 0, 0), 0.2) } }, 0)
		local dome = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(348, 118), Size = UDim2.fromOffset(26, 12), Parent = scene }))
		grad(dome, { wallA:Lerp(WHITE, 0.1), wallB }, 0)
		for _, by in { 146, 172, 198 } do
			fr({ BackgroundColor3 = wallB:Lerp(BLACK, 0.3), BackgroundTransparency = 0.4, Position = UDim2.fromOffset(345, by), Size = UDim2.fromOffset(32, 1), Parent = scene })
		end
		-- ladder up the silo
		for _, lxp in { 367, 372 } do
			fr({ BackgroundColor3 = wallB:Lerp(BLACK, 0.35), Position = UDim2.fromOffset(lxp, 128), Size = UDim2.fromOffset(1, 100), Parent = scene })
		end
		for k = 0, 10 do
			fr({ BackgroundColor3 = wallB:Lerp(BLACK, 0.35), BackgroundTransparency = 0.2, Position = UDim2.fromOffset(367, 132 + k * 9), Size = UDim2.fromOffset(6, 1), Parent = scene })
		end
		-- moonlight / daylight catching the left edges
		for _, e in { { 200, 150, 80 }, { 344, 128, 98 }, { 150, 176, 54 } } do
			local edge = fr({ BackgroundColor3 = rimCol, BackgroundTransparency = night and 0.55 or 0.45, Position = UDim2.fromOffset(e[1], e[2]), Size = UDim2.fromOffset(1, e[3]), Parent = scene })
			fade(edge, 90, { { 0, 0 }, { 1, 0.8 } })
		end
		-- chimneys with warning bands
		for ci, ch in { { 296, 64, 14 }, { 318, 92, 10 } } do
			local c = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(ch[1], ch[2]), Size = UDim2.fromOffset(ch[3], 152 - ch[2]), Parent = scene })
			grad(c, { { 0, wallB }, { 0.4, wallA }, { 1, wallB } }, 0)
			for k = 0, 1 do
				fr({ BackgroundColor3 = lit(Color3.fromRGB(176, 60, 50), 0.6), Position = UDim2.fromOffset(0, 6 + k * 12), Size = UDim2.new(1, 0, 0, 5), Parent = c })
			end
			fr({ BackgroundColor3 = wallB:Lerp(BLACK, 0.4), Position = UDim2.fromOffset(-1, -2), Size = UDim2.new(1, 2, 0, 3), Parent = c })
			if night then
				local beacon = round(fr({ BackgroundColor3 = Color3.fromRGB(255, 60, 50), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(4, 4), Parent = c }))
				local bglow = round(fr({ BackgroundColor3 = Color3.fromRGB(255, 70, 60), BackgroundTransparency = 0.82, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10), Parent = beacon }))
				loop(bglow, 0.9, { BackgroundTransparency = 1 })
			end
			-- smoke plume: puffs grow, thin out and lean with the wind; the whole plume sways as one
			local smoke = UI.new("CanvasGroup", { BackgroundTransparency = 1, GroupTransparency = night and 0.55 or 0.3,
				Position = UDim2.fromOffset(ch[1] - 20, ch[2] - 80), Size = UDim2.fromOffset(130, 84), Parent = scene })
			local sc = night and Color3.fromRGB(78, 80, 96) or Color3.fromRGB(226, 226, 222)
			local under = night and Color3.fromRGB(150, 110, 80) or sc:Lerp(Color3.new(0, 0, 0), 0.15) -- lit from below by the plant at night
			for k = 1, 7 do
				local p = round(fr({ BackgroundColor3 = WHITE, BackgroundTransparency = math.max(0, (k - 3) * 0.12),
					Position = UDim2.fromOffset(14 + k * 12, 66 - k * 10), Size = UDim2.fromOffset(16 + k * 7, 13 + k * 5), Parent = smoke }))
				grad(p, { sc, k <= 2 and under or sc:Lerp(Color3.new(0, 0, 0), 0.15) })
			end
			loop(smoke, 3.2 + ci * 0.9, { Position = smoke.Position + UDim2.fromOffset(6, -4), GroupTransparency = (night and 0.55 or 0.3) + 0.12 })
		end
		-- windows (lit ones get a soft glow and a frame bar)
		for r = 0, 1 do
			for c = 0, 7 do
				local on = night and ((r * 3 + c) % 4 ~= 0)
				local wcol = on and Color3.fromRGB(255, 208, 120) or lit(Color3.fromRGB(64, 72, 84), 0.66)
				local wx, wy = 210 + c * 16, 166 + r * 22
				if on then
					for g = 1, 3 do
						round(fr({ BackgroundColor3 = Color3.fromRGB(255, 196, 110), BackgroundTransparency = 0.955, AnchorPoint = Vector2.new(0.5, 0.5),
							Position = UDim2.fromOffset(wx + 4, wy + 4), Size = UDim2.fromOffset(8 + g * 6, 8 + g * 5), Parent = scene }))
					end
				end
				local wf = fr({ BackgroundColor3 = wcol, Position = UDim2.fromOffset(wx, wy), Size = UDim2.fromOffset(8, 9), Parent = scene })
				if not on and not night then
					-- daylight: the sky reflects in the top of the glass
					fr({ BackgroundColor3 = skyMid, BackgroundTransparency = 0.5, Size = UDim2.new(1, 0, 0, 3), Parent = wf })
				end
				fr({ BackgroundColor3 = on and Color3.fromRGB(120, 80, 40) or wallB:Lerp(BLACK, 0.3), BackgroundTransparency = 0.3, Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 1), Parent = wf })
			end
		end
		-- floodlights on the roof: lamps on at night, washing the wall below
		for _, fx in { 206, 326 } do
			fr({ BackgroundColor3 = lit(Color3.fromRGB(60, 60, 64), 0.4), Position = UDim2.fromOffset(fx, 141), Size = UDim2.fromOffset(8, 4), Parent = scene })
			if night then
				round(fr({ BackgroundColor3 = Color3.fromRGB(255, 240, 200), Position = UDim2.fromOffset(fx + 1, 144), Size = UDim2.fromOffset(6, 2), Parent = scene }))
				local wash = fr({ BackgroundColor3 = Color3.fromRGB(255, 220, 160), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(fx + 4, 146), Size = UDim2.fromOffset(40, 50), Parent = scene })
				grad(wash, { WHITE, WHITE }, 90, { { 0, 0.7 }, { 1, 1 } })
				for g = 1, 3 do
					round(fr({ BackgroundColor3 = Color3.fromRGB(255, 230, 180), BackgroundTransparency = 0.94, AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromOffset(fx + 4, 145), Size = UDim2.fromOffset(6 + g * 8, 6 + g * 6), Parent = scene }))
				end
			end
		end
		-- door lamp
		if night then
			round(fr({ BackgroundColor3 = Color3.fromRGB(255, 226, 170), Position = UDim2.fromOffset(173, 197), Size = UDim2.fromOffset(4, 3), Parent = scene }))
			for g = 1, 3 do
				round(fr({ BackgroundColor3 = Color3.fromRGB(255, 220, 160), BackgroundTransparency = 0.94, AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset(175, 199), Size = UDim2.fromOffset(6 + g * 8, 6 + g * 7), Parent = scene }))
			end
		end
	elseif pid == "beach" or pid == "farm" then
		for i = 0, 5 do
			local x = 24 + i * 62 + rng:NextInteger(-8, 8)
			local w, h = rng:NextInteger(26, 36), rng:NextInteger(16, 24)
			house(x, HORIZON - 14, w, h, lit(Color3.fromRGB(150, 72, 60), 0.7), lit(Color3.fromRGB(214, 204, 186), 0.7))
		end
	end

	-- tree line: far (hazy) then near (darker), each tree three clumps lit from the upper left
	local nearTrees = {}
	local function tree(x, baseY, size, col)
		local hi = col:Lerp(WHITE, night and 0.05 or 0.22)
		local lo = col:Lerp(Color3.new(0, 0, 0), 0.3)
		for _, b in { { 0, 0.4, 1, 0.7 }, { 0.12, 0.08, 0.76, 0.68 }, { 0.42, 0.24, 0.62, 0.6 } } do
			local blob = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(x + size * b[1], baseY - size + size * b[2]),
				Size = UDim2.fromOffset(size * b[3], size * b[4]), Parent = scene }))
			grad(blob, { hi, lo }, 60)
		end
	end
	local greens = { Color3.fromRGB(56, 88, 58), Color3.fromRGB(66, 100, 62), Color3.fromRGB(48, 76, 52) }
	local x = -20
	while x < W + 10 do
		local size = rng:NextInteger(26, 40)
		tree(x, HORIZON - 6, size, haze(lit(greens[rng:NextInteger(1, 3)], 0.8), 0.35))
		x += rng:NextInteger(14, 24)
	end
	-- a few birches with pale trunks between the far and near trees (autumn: some yellow crowns)
	if pid ~= "pipe" then
		for k = 1, 4 do
			local bx = rng2:NextInteger(10, W - 20)
			local bh = rng2:NextInteger(30, 44)
			fr({ BackgroundColor3 = lit(Color3.fromRGB(222, 218, 206), 0.7), Position = UDim2.fromOffset(bx, HORIZON - 6 - bh), Size = UDim2.fromOffset(2, bh), Parent = scene })
			local crown = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(bx - 9, HORIZON - 10 - bh), Size = UDim2.fromOffset(20, 26), Parent = scene }))
			local yc = k % 2 == 0 and Color3.fromRGB(196, 168, 70) or Color3.fromRGB(150, 150, 70)
			grad(crown, { lit(yc:Lerp(WHITE, 0.15), 0.8), lit(yc:Lerp(BLACK, 0.3), 0.8) }, 60)
		end
	end
	x = -24
	while x < W + 10 do
		local size = rng:NextInteger(38, 62)
		local blocked = pid == "pipe" and x > 150 and x < 380
		if not blocked then
			local col = lit(greens[rng:NextInteger(1, 3)], 0.82)
			tree(x, HORIZON - 2, size, col)
			table.insert(nearTrees, { x = x, size = size, col = col })
		end
		x += rng:NextInteger(22, 40)
	end
	if pid == "pipe" then
		-- chain-link fence along the plant's bank
		local fc = lit(Color3.fromRGB(150, 156, 160), 0.6)
		local mesh = fr({ BackgroundColor3 = fc, BackgroundTransparency = 0.82, Position = UDim2.fromOffset(142, 214), Size = UDim2.fromOffset(150, 14), Parent = scene })
		fade(mesh, 90, { { 0, 0.3 }, { 1, 0.6 } })
		fr({ BackgroundColor3 = fc, BackgroundTransparency = 0.25, Position = UDim2.fromOffset(142, 213), Size = UDim2.fromOffset(150, 1), Parent = scene })
		for k = 0, 8 do
			fr({ BackgroundColor3 = fc:Lerp(BLACK, 0.2), Position = UDim2.fromOffset(142 + k * 18, 211), Size = UDim2.fromOffset(2, 18), Parent = scene })
		end
	end

	------------------------------------------------------------------ far bank
	local bankTop = pid == "farm" and HORIZON - 26 or HORIZON - 12
	local bank = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(0, bankTop), Size = UDim2.new(1, 0, 0, HORIZON - bankTop + 2), Parent = scene })
	if pid == "beach" then
		grad(bank, { { 0, lit(Color3.fromRGB(230, 214, 170)) }, { 0.7, lit(Color3.fromRGB(206, 188, 144)) }, { 1, lit(Color3.fromRGB(162, 146, 110)) } })
		-- sign and lifebuoy
		local post = fr({ BackgroundColor3 = lit(Color3.fromRGB(110, 80, 52)), Position = UDim2.fromOffset(348, bankTop - 36), Size = UDim2.fromOffset(3, 40), Parent = scene })
		local sign = fr({ BackgroundColor3 = lit(Color3.fromRGB(240, 240, 232)), Position = UDim2.fromOffset(328, bankTop - 44), Size = UDim2.fromOffset(44, 16), Parent = scene })
		UI.stroke(lit(Color3.fromRGB(40, 90, 170)), 1).Parent = sign
		UI.text({ Text = "BEACH", FontFace = F.mono, TextSize = 8, TextColor3 = lit(Color3.fromRGB(40, 90, 170)), TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center, Size = UDim2.fromScale(1, 1), Parent = sign })
		local buoy = round(fr({ BackgroundTransparency = 1, Position = UDim2.fromOffset(26, bankTop - 6), Size = UDim2.fromOffset(16, 16), Parent = scene }))
		UI.stroke(lit(Color3.fromRGB(232, 92, 52)), 4).Parent = buoy
		-- a wooden bench and a lifeguard chair on the sand
		local seat = fr({ BackgroundColor3 = lit(Color3.fromRGB(120, 86, 56)), Position = UDim2.fromOffset(268, bankTop - 4), Size = UDim2.fromOffset(18, 3), Parent = scene })
		for _, lg in { 1, 15 } do fr({ BackgroundColor3 = lit(Color3.fromRGB(80, 58, 40)), Position = UDim2.fromOffset(lg, 3), Size = UDim2.fromOffset(2, 4), Parent = seat }) end
		local chair = fr({ BackgroundColor3 = lit(Color3.fromRGB(230, 226, 214)), Position = UDim2.fromOffset(300, bankTop - 22), Size = UDim2.fromOffset(10, 6), Parent = scene })
		for _, lg in { 0, 8 } do fr({ BackgroundColor3 = lit(Color3.fromRGB(200, 196, 186)), Position = UDim2.fromOffset(lg, 6), Size = UDim2.fromOffset(2, 18), Parent = chair }) end
		-- wet sand darker along the waterline
		local wet = fr({ BackgroundColor3 = lit(Color3.fromRGB(120, 106, 80)), Position = UDim2.fromOffset(0, HORIZON - 3), Size = UDim2.new(1, 0, 0, 4), Parent = scene })
		fade(wet, 90, { { 0, 1 }, { 1, 0.3 } })
	elseif pid == "farm" then
		grad(bank, { lit(Color3.fromRGB(142, 156, 86)), lit(Color3.fromRGB(104, 116, 62)) })
		for i = 0, 20 do
			local row = fr({ BackgroundColor3 = lit(Color3.fromRGB(92, 76, 50)), BackgroundTransparency = 0.45, Position = UDim2.fromOffset(i * 22 - 30, bankTop + 2),
				Size = UDim2.fromOffset(2, 30), Rotation = 52, Parent = scene })
			grad(row, { WHITE, WHITE }, 90, { { 0, 0.6 }, { 1, 0 } })
		end
		-- round hay bales on the field
		for k, hx in { 196, 236, 300 } do
			local bale = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(hx, bankTop + 2 + k), Size = UDim2.fromOffset(12, 9), Parent = scene }))
			grad(bale, { lit(Color3.fromRGB(226, 204, 130)), lit(Color3.fromRGB(150, 126, 70)) }, 20)
		end
	else
		grad(bank, { lit(Color3.fromRGB(98, 128, 74)), lit(Color3.fromRGB(62, 84, 52)) })
	end
	-- grass along the top of the far bank (not on the sand)
	if pid ~= "beach" then
		local gc = lit(pid == "farm" and Color3.fromRGB(150, 164, 90) or Color3.fromRGB(110, 142, 80), 0.8)
		for k = 1, 34 do
			local gx = rng2:NextInteger(0, W)
			if not (pid == "pipe" and gx > 284) then
				fr({ BackgroundColor3 = gc:Lerp(k % 3 == 0 and WHITE or BLACK, 0.15), BackgroundTransparency = 0.2, AnchorPoint = Vector2.new(0.5, 1), Rotation = rng2:NextNumber(-20, 20),
					Position = UDim2.fromOffset(gx, bankTop + 2), Size = UDim2.fromOffset(1, rng2:NextInteger(3, 7)), Parent = scene })
			end
		end
	end
	-- stones at the waterline, lit from above
	for k = 1, 14 do
		local sx = rng2:NextInteger(0, W)
		local sw = rng2:NextInteger(5, 12)
		if not (pid == "pipe" and sx > 276) then
			local st = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(sx, HORIZON - 3 + rng2:NextInteger(0, 3)), Size = UDim2.fromOffset(sw, math.max(3, math.floor(sw * 0.5))), Parent = scene }))
			grad(st, { lit(Color3.fromRGB(176, 170, 156), 0.7), lit(Color3.fromRGB(86, 82, 74), 0.7) }, 80)
		end
	end
	-- far reeds in small clumps at the water's edge
	for k = 1, 3 do
		local rx = pid == "pipe" and rng2:NextInteger(10, 130) or rng2:NextInteger(10, W - 30)
		for j = 1, 5 do
			fr({ BackgroundColor3 = lit(Color3.fromRGB(120, 130, 72), 0.8):Lerp(skyLow, 0.15), AnchorPoint = Vector2.new(0.5, 1), Rotation = rng2:NextNumber(-12, 12),
				Position = UDim2.fromOffset(rx + j * 3, HORIZON + 1), Size = UDim2.fromOffset(1, rng2:NextInteger(9, 17)), Parent = scene })
		end
	end
	-- shoreline glint
	local glint = fr({ BackgroundColor3 = skyLow:Lerp(WHITE, 0.3), BackgroundTransparency = night and 0.6 or 0.35, Position = UDim2.fromOffset(0, HORIZON), Size = UDim2.new(1, 0, 0, 1), Parent = scene })
	grad(glint, { WHITE, WHITE }, 0, { { 0, 0.6 }, { 0.3, 0 }, { 0.7, 0.2 }, { 1, 0.7 } })

	-- a grey heron standing in the shallows (upstream, by day and evening)
	if pid == "up" and not night then
		local hc = lit(Color3.fromRGB(150, 156, 164), 0.6)
		local heron = group({ Position = UDim2.fromOffset(40, HORIZON - 26), Size = UDim2.fromOffset(24, 34), Parent = scene })
		local body = round(fr({ BackgroundColor3 = WHITE, Rotation = -18, Position = UDim2.fromOffset(6, 10), Size = UDim2.fromOffset(14, 7), Parent = heron }))
		grad(body, { hc:Lerp(WHITE, 0.2), hc:Lerp(BLACK, 0.25) })
		fr({ BackgroundColor3 = hc:Lerp(BLACK, 0.4), Rotation = 20, Position = UDim2.fromOffset(15, 13), Size = UDim2.fromOffset(7, 2), Parent = heron }) -- tail
		fr({ BackgroundColor3 = hc:Lerp(WHITE, 0.3), Rotation = 14, Position = UDim2.fromOffset(6, 2), Size = UDim2.fromOffset(2, 10), Parent = heron }) -- neck
		round(fr({ BackgroundColor3 = hc:Lerp(WHITE, 0.35), Position = UDim2.fromOffset(4, 0), Size = UDim2.fromOffset(5, 4), Parent = heron }))
		fr({ BackgroundColor3 = lit(Color3.fromRGB(200, 170, 80), 0.6), Rotation = 8, Position = UDim2.fromOffset(-2, 2), Size = UDim2.fromOffset(6, 1), Parent = heron }) -- beak
		for _, lg in { 11, 14 } do
			fr({ BackgroundColor3 = hc:Lerp(BLACK, 0.5), Position = UDim2.fromOffset(lg, 16), Size = UDim2.fromOffset(1, 11), Parent = heron })
		end
		local hr = fr({ BackgroundColor3 = hc, BackgroundTransparency = 0.6, Position = UDim2.fromOffset(9, 28), Size = UDim2.fromOffset(8, 10), Parent = heron })
		fade(hr, 90, { { 0, 0.3 }, { 1, 1 } })
	end

	------------------------------------------------------------------ water
	local waterColor = o.clean:Lerp(o.murky, math.clamp((o.value - 0.1) / 4.9, 0, 1))
	local murk = math.clamp((o.value - 0.1) / 4.9, 0, 1)
	local surf = skyLow:Lerp(waterColor, 0.5)
	local deep = waterColor:Lerp(Color3.new(0, 0, 0), night and 0.72 or 0.4)
	if night then surf = surf:Lerp(Color3.new(0, 0, 0), 0.4) end
	local water = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(0, HORIZON + 1), Size = UDim2.new(1, 0, 1, -HORIZON - 1), Parent = scene })
	grad(water, { { 0, surf }, { 0.35, surf:Lerp(deep, 0.55) }, { 1, deep } })
	-- the sky mirrored in the surface: pale near the far bank, the higher (bluer) sky closer to you; murky water mirrors less
	local skyRefl = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(0, HORIZON + 1), Size = UDim2.new(1, 0, 1, -HORIZON - 1), Parent = scene })
	local sr = night and 0.95 or 0.66 + murk * 0.3
	grad(skyRefl, { { 0, skyLow }, { 0.5, skyMid }, { 1, skyTop } }, 90, { { 0, sr }, { 0.6, math.min(1, sr + 0.12) }, { 1, 1 } })
	-- reflection of the far shore, breaking up as it fades
	local refl = fr({ BackgroundColor3 = lit(Color3.fromRGB(38, 60, 44), 0.8), Position = UDim2.fromOffset(0, HORIZON + 1), Size = UDim2.new(1, 0, 0, 46), Parent = scene })
	grad(refl, { WHITE, WHITE }, 90, { { 0, 0.25 }, { 1, 1 } })
	-- upside-down crowns of the near trees
	for _, t in nearTrees do
		local rb = round(fr({ BackgroundColor3 = t.col:Lerp(BLACK, 0.35), Position = UDim2.fromOffset(t.x + t.size * 0.08, HORIZON + 1), Size = UDim2.fromOffset(t.size * 0.84, t.size * 0.5), Parent = scene }))
		fade(rb, 90, { { 0, 0.45 }, { 0.6, 0.85 }, { 1, 1 } })
	end
	-- shimmer group: light reflections that waver together
	local shimmer = canvas({ GroupTransparency = 0, Position = UDim2.fromOffset(0, HORIZON + 1), Size = UDim2.fromOffset(W, 130), Parent = scene })
	if pid == "pipe" then
		local prefl = fr({ BackgroundColor3 = lit(Color3.fromRGB(90, 94, 102), 0.66), Position = UDim2.fromOffset(200, HORIZON + 1), Size = UDim2.fromOffset(140, 30), Parent = scene })
		grad(prefl, { WHITE, WHITE }, 90, { { 0, 0.45 }, { 1, 1 } })
		local srefl = fr({ BackgroundColor3 = lit(Color3.fromRGB(90, 94, 102), 0.66), Position = UDim2.fromOffset(344, HORIZON + 1), Size = UDim2.fromOffset(34, 44), Parent = scene })
		grad(srefl, { WHITE, WHITE }, 90, { { 0, 0.55 }, { 1, 1 } })
		if night then
			-- each lit window column leaves a broken golden streak on the water
			for c = 0, 7 do
				if c % 4 ~= 0 then
					local s = fr({ BackgroundColor3 = Color3.fromRGB(255, 200, 120), Position = UDim2.fromOffset(211 + c * 16, 2), Size = UDim2.fromOffset(5, 30), Parent = shimmer })
					grad(s, { WHITE, WHITE }, 90, { { 0, 0.7 }, { 1, 1 } })
					local _ = rng:NextNumber(0.8, 1.4)
					for d = 1, 3 do
						local dash = fr({ BackgroundColor3 = Color3.fromRGB(255, 206, 130), BackgroundTransparency = 0.35 + d * 0.15, AnchorPoint = Vector2.new(0.5, 0),
							Position = UDim2.fromOffset(213 + c * 16 + rng2:NextInteger(-2, 2), 30 + d * 9), Size = UDim2.fromOffset(8 - d, 1), Parent = shimmer })
						fade(dash, 0, FADE_X)
					end
				end
			end
			-- the floodlights and the beacons, smeared by ripples
			for _, rx in { 210, 330 } do
				local fl = fr({ BackgroundColor3 = Color3.fromRGB(255, 230, 180), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(rx, 1), Size = UDim2.fromOffset(6, 40), Parent = shimmer })
				fade(fl, 90, { { 0, 0.55 }, { 1, 1 } })
			end
		end
	end
	if night and pid ~= "pipe" and (pid == "beach" or pid == "farm") then
		-- house windows reflected as short warm dashes
		for k = 1, 6 do
			local d = fr({ BackgroundColor3 = Color3.fromRGB(255, 206, 130), BackgroundTransparency = 0.5, AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromOffset(40 + (k - 1) * 62 + rng2:NextInteger(-6, 6), 3 + rng2:NextInteger(0, 8)), Size = UDim2.fromOffset(5, 1), Parent = shimmer })
			fade(d, 0, FADE_X)
		end
	end
	loop(shimmer, 1.3, { GroupTransparency = 0.45 })
	-- sun / moon path on the water: two interleaved sets of glints that shimmer in turn
	local pathW = 64
	local paths = {}
	for k = 1, 2 do
		paths[k] = group({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(lx, HORIZON), Size = UDim2.fromOffset(pathW, 170), Parent = scene })
	end
	for i = 0, 13 do
		local y = 4 + math.floor((i / 13) ^ 1.4 * 150)
		local w = math.floor((i < 3 and 34 or 52 - i * 2) * rng:NextNumber(0.6, 1.1))
		local jx = rng:NextInteger(-6, 6)
		local d = fr({ BackgroundColor3 = lightCol, BackgroundTransparency = 0.2 + i * 0.045, AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5 + jx / pathW, 0, 0, y), Size = UDim2.new(w / pathW, 0, 0, i > 8 and 2 or 1), Parent = paths[i % 2 + 1] })
		grad(d, { WHITE, WHITE }, 0, FADE_X)
		local _ = rng:NextNumber(0.7, 1.5)
	end
	if not night then
		-- tiny sparkles where the sun catches the ripples
		for k = 1, 10 do
			round(fr({ BackgroundColor3 = WHITE, BackgroundTransparency = 0.1, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(rng2:NextNumber(0.1, 0.9), 0, 0, rng2:NextInteger(6, 120)), Size = UDim2.fromOffset(2, 2), Parent = paths[k % 2 + 1] }))
		end
	end
	loop(paths[1], 1.1, { Size = UDim2.fromOffset(pathW * 0.6, 170) })
	loop(paths[2], 1.5, { Size = UDim2.fromOffset(pathW * 0.6, 170) }, 0.4)
	-- current lines: long, faint streaks moving downstream (to the left)
	local currents = {}
	for k = 1, 2 do
		currents[k] = group({ Position = UDim2.fromOffset(0, HORIZON + 1), Size = UDim2.fromOffset(W, 190), Parent = scene })
	end
	for k = 1, 16 do
		local t = k / 16
		local cy = 6 + math.floor(t ^ 1.3 * 170)
		local cl = fr({ BackgroundColor3 = night and Color3.fromRGB(120, 130, 170) or skyLow:Lerp(WHITE, 0.5), BackgroundTransparency = 0.72 + rng2:NextNumber(0, 0.14),
			Position = UDim2.fromOffset(rng2:NextInteger(-40, W - 40), cy), Size = UDim2.fromOffset(math.floor(50 + t * 130), 1), Rotation = -1.5, Parent = currents[k % 2 + 1] })
		fade(cl, 0, FADE_X)
		if k % 3 == 0 then
			-- the darker trough behind a current line
			local tr = fr({ BackgroundColor3 = deep:Lerp(BLACK, 0.3), BackgroundTransparency = 0.7, Position = cl.Position + UDim2.fromOffset(8, 2), Size = UDim2.fromOffset(math.floor(40 + t * 90), 1),
				Rotation = -1.5, Parent = currents[k % 2 + 1] })
			fade(tr, 0, FADE_X)
		end
	end
	drift(currents[1], 7, { Position = UDim2.fromOffset(-40, HORIZON + 1) })
	loop(currents[2], 5, { Position = UDim2.fromOffset(-24, HORIZON + 2) })
	-- ripples: denser and thinner far away, longer near; three groups drift at their own pace
	local rgroups = {}
	for k = 1, 3 do
		rgroups[k] = group({ Size = UDim2.fromOffset(W, H), Parent = scene })
	end
	for i = 1, 30 do
		local t = i / 30
		local y = HORIZON + 6 + math.floor(t ^ 1.5 * 186)
		local len = math.floor(18 + t * 70 * rng:NextNumber(0.6, 1.2))
		local rp = fr({ BackgroundColor3 = night and Color3.fromRGB(140, 150, 196) or skyLow:Lerp(WHITE, 0.4),
			BackgroundTransparency = 0.45 + rng:NextNumber(0, 0.3), Position = UDim2.fromOffset(rng:NextInteger(-30, W), y),
			Size = UDim2.fromOffset(len, t > 0.7 and 2 or 1), Parent = rgroups[i % 3 + 1] })
		grad(rp, { WHITE, WHITE }, 0, FADE_X)
		local _ = rng:NextNumber(2.2, 4.5)
		local _ = rng:NextInteger(10, 26)
		if t > 0.4 and i % 2 == 0 then
			-- the shaded back of the ripple
			local sh = fr({ BackgroundColor3 = deep:Lerp(BLACK, 0.35), BackgroundTransparency = 0.55, Position = rp.Position + UDim2.fromOffset(4, t > 0.7 and 2 or 1),
				Size = UDim2.fromOffset(math.floor(len * 0.8), 1), Parent = rgroups[i % 3 + 1] })
			fade(sh, 0, FADE_X)
		end
	end
	loop(rgroups[1], 2.6, { Position = UDim2.fromOffset(16, 0) })
	loop(rgroups[2], 3.4, { Position = UDim2.fromOffset(-14, 0) })
	loop(rgroups[3], 4.2, { Position = UDim2.fromOffset(22, 0) })
	-- rings where a fish has just come up (not by the dead water at the pipe at night)
	if not (pid == "pipe" and night) then
		local rx, ry = pid == "up" and 250 or 330, pid == "up" and 272 or 296
		local rings = group({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(rx, ry), Size = UDim2.fromOffset(30, 6), Parent = scene })
		for k = 1, 3 do
			local ring = round(fr({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(k / 3, k / 3), Parent = rings }))
			UI.stroke(night and Color3.fromRGB(150, 160, 200) or skyLow:Lerp(WHITE, 0.5), 1, 0.35 + k * 0.17).Parent = ring
		end
		loop(rings, 2.4, { Size = UDim2.fromOffset(50, 10) })
	end
	-- mist over the water at night and in the morning; drifting slowly in layers
	if night or morning then
		local mc = night and Color3.fromRGB(130, 140, 176) or Color3.fromRGB(236, 238, 240)
		for k, m in { { HORIZON - 14, 30, 0.82, 9 }, { HORIZON - 2, 22, 0.7, 12 }, { HORIZON + 18, 34, 0.9, 15 } } do
			local mist = fr({ BackgroundColor3 = mc, Position = UDim2.fromOffset(-60 - k * 20, m[1]), Size = UDim2.new(1, 120, 0, m[2]), Parent = scene })
			grad(mist, { WHITE, WHITE }, 90, { { 0, 1 }, { 0.5, morning and m[3] - 0.18 or m[3] }, { 1, 1 } })
			loop(mist, m[4], { Position = mist.Position + UDim2.fromOffset(k % 2 == 0 and -30 or 40, 0) })
		end
		-- a few loose wisps
		for k = 1, 3 do
			local wisp = round(fr({ BackgroundColor3 = mc, BackgroundTransparency = morning and 0.72 or 0.86, Position = UDim2.fromOffset(rng2:NextInteger(0, W - 60), HORIZON + rng2:NextInteger(-6, 30)),
				Size = UDim2.fromOffset(rng2:NextInteger(60, 110), 8), Parent = scene }))
			fade(wisp, 0, FADE_X)
		end
	end

	------------------------------------------------------------------ outfall
	-- concrete headwall with a round pipe seen from the front, water pouring into the river
	local function outfall(cx, s, dirty, label)
		local hwH = math.floor(60 * s)
		local topY = HORIZON + 4 - hwH
		local stoneA, stoneB = lit(Color3.fromRGB(150, 146, 136), 0.6), lit(Color3.fromRGB(80, 76, 70), 0.6)
		for k = 1, math.floor(9 * s) + 5 do
			local sw = math.floor(rng:NextInteger(10, 20) * s)
			local st = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(cx - 74 * s + rng:NextInteger(0, math.floor(148 * s)), topY + hwH - 18 * s + rng:NextInteger(0, math.floor(12 * s))),
				Size = UDim2.fromOffset(sw, math.floor(sw * 0.7)), Parent = scene }))
			grad(st, { stoneA, stoneB }, 70)
		end
		-- contact shadow behind the headwall
		local cs = fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.6, Position = UDim2.fromOffset(cx - 60 * s, HORIZON - 2), Size = UDim2.fromOffset(120 * s, 6), Parent = scene })
		fade(cs, 0, FADE_X)
		local hw = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(cx - 52 * s, topY), Size = UDim2.fromOffset(104 * s, hwH), Parent = scene })
		grad(hw, { { 0, lit(Color3.fromRGB(184, 180, 170), 0.58) }, { 1, lit(Color3.fromRGB(110, 106, 98), 0.58) } })
		-- weathering: damp patches and pitting on the concrete
		for k = 1, math.floor(6 * s) + 2 do
			local pw = rng2:NextInteger(6, 16)
			local patch = round(fr({ BackgroundColor3 = lit(Color3.fromRGB(96, 92, 84), 0.58), BackgroundTransparency = rng2:NextNumber(0.75, 0.9),
				Position = UDim2.fromOffset(rng2:NextInteger(0, math.max(1, math.floor(104 * s) - pw)), rng2:NextInteger(0, math.max(1, hwH - 10))), Size = UDim2.fromOffset(pw, math.floor(pw * 0.6)), Parent = hw }))
			patch.Name = "Damp"
		end
		-- lit left edge
		fr({ BackgroundColor3 = WHITE, BackgroundTransparency = night and 0.8 or 0.6, Size = UDim2.new(0, 1, 1, 0), Parent = hw })
		local capping = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(cx - 56 * s, topY - 6 * s), Size = UDim2.fromOffset(112 * s, 7 * s), Parent = scene })
		grad(capping, { lit(Color3.fromRGB(210, 206, 196), 0.58), lit(Color3.fromRGB(150, 146, 138), 0.58) })
		for k = 1, 2 do
			fr({ BackgroundColor3 = lit(Color3.fromRGB(86, 82, 76), 0.58), BackgroundTransparency = 0.55, Position = UDim2.fromOffset(cx - 52 * s + k * 35 * s, topY), Size = UDim2.fromOffset(1, hwH), Parent = scene })
		end
		local R = math.floor(18 * s)
		local cy = topY + math.floor(26 * s)
		if dirty then
			for k = -1, 1 do
				local stain = fr({ BackgroundColor3 = Color3.fromRGB(118, 82, 42), Position = UDim2.fromOffset(cx + k * 10 * s - 3 * s, cy + R - 2), Size = UDim2.fromOffset(6 * s, hwH - 26 * s - R + 4), Parent = scene })
				grad(stain, { WHITE, WHITE }, 90, { { 0, 0.35 }, { 1, 1 } })
			end
		end
		local moss = fr({ BackgroundColor3 = lit(Color3.fromRGB(64, 92, 50), 0.6), Position = UDim2.fromOffset(cx - 52 * s, topY + hwH - 10 * s), Size = UDim2.fromOffset(104 * s, 10 * s), Parent = scene })
		grad(moss, { WHITE, WHITE }, 90, { { 0, 0.9 }, { 1, 0.15 } })
		-- wet, dark band where the river laps the concrete
		local wetLine = fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.55, Position = UDim2.fromOffset(cx - 52 * s, HORIZON - 1), Size = UDim2.fromOffset(104 * s, 3), Parent = scene })
		fade(wetLine, 90, { { 0, 0.8 }, { 1, 0 } })
		if label then
			local plate = fr({ BackgroundColor3 = lit(Color3.fromRGB(226, 222, 206), 0.5), Position = UDim2.fromOffset(cx + 26 * s, topY + 8 * s), Size = UDim2.fromOffset(20 * s, 11 * s), Parent = scene })
			UI.text({ Text = label, FontFace = F.mono, TextSize = math.max(6, math.floor(7 * s)), TextColor3 = lit(Color3.fromRGB(40, 40, 40), 0.5),
				TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center, Size = UDim2.fromScale(1, 1), Parent = plate })
		end
		-- the pipe mouth: outer rim, dark bore, a crescent of water along the bottom
		local rim = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(R * 2 + 8 * s, R * 2 + 8 * s), Parent = scene }))
		grad(rim, { lit(Color3.fromRGB(214, 210, 200), 0.55), lit(Color3.fromRGB(108, 104, 96), 0.55) }, 115)
		local bore = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(R * 2, R * 2), Parent = scene }))
		grad(bore, { Color3.fromRGB(6, 6, 6), Color3.fromRGB(46, 42, 36) })
		local inner = round(fr({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(R * 2 - 6, R * 2 - 6), Parent = scene }))
		UI.stroke(Color3.fromRGB(70, 66, 58), 1, 0.5).Parent = inner
		local flowCol = dirty and Color3.fromRGB(156, 142, 98) or Color3.fromRGB(176, 206, 216)
		local foamCol = dirty and Color3.fromRGB(236, 228, 196) or Color3.fromRGB(236, 246, 250)
		local crescent = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(cx, cy + R - 1),
			Size = UDim2.fromOffset(math.floor(R * 1.5), math.floor((dirty and 9 or 5) * s)), Parent = scene }))
		grad(crescent, { flowCol:Lerp(WHITE, 0.15), flowCol })
		-- falling water
		local fallTop = cy + R - 3
		local streamW = math.floor((dirty and 18 or 8) * s)
		local stream = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0), ClipsDescendants = true, Position = UDim2.fromOffset(cx, fallTop),
			Size = UDim2.fromOffset(streamW, HORIZON + 6 - fallTop), Parent = scene })
		UI.corner(UDim.new(0, 3)).Parent = stream
		grad(stream, { flowCol, flowCol:Lerp(foamCol, 0.5) }, 90, { { 0, 0.05 }, { 1, 0.3 } })
		for k = 0, 2 do
			local streak = fr({ BackgroundColor3 = foamCol, BackgroundTransparency = 0.35, Position = UDim2.new(0, 2 + k * math.max(2, streamW / 3 - 1), 0, -10),
				Size = UDim2.fromOffset(2, 8), Parent = stream })
			drift(streak, 0.5 + k * 0.12, { Position = UDim2.new(0, streak.Position.X.Offset, 1, 4) }, k * 0.15)
		end
		-- splash and foam: all the bubbles breathe together
		local foamGroup = canvas({ GroupTransparency = 0, Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(W, HORIZON + 20), Parent = scene })
		for k = 1, dirty and 9 or 4 do
			local fw = math.floor(rng:NextInteger(5, 12) * s)
			round(fr({ BackgroundColor3 = foamCol, BackgroundTransparency = rng:NextNumber(0.15, 0.45), AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(cx + rng:NextInteger(-14, 14) * s, HORIZON + 5 + rng:NextInteger(-2, 4)), Size = UDim2.fromOffset(fw, math.floor(fw * 0.55)), Parent = foamGroup }))
			local _ = rng:NextNumber(0.5, 1.1)
		end
		-- spray drops just above the splash
		for k = 1, dirty and 6 or 3 do
			round(fr({ BackgroundColor3 = foamCol, BackgroundTransparency = 0.3, Position = UDim2.fromOffset(cx + rng2:NextInteger(-12, 12) * s, HORIZON - rng2:NextInteger(0, 6)),
				Size = UDim2.fromOffset(2, 2), Parent = foamGroup }))
		end
		loop(foamGroup, 0.7, { GroupTransparency = 0.4, Position = UDim2.fromOffset(0, 1) })
		if dirty then
			-- a murky plume spreading downstream (towards the left and towards you), in layers that drift apart
			local plume = UI.new("CanvasGroup", { BackgroundTransparency = 1, GroupTransparency = night and 0.26 or 0.3,
				Position = UDim2.fromOffset(0, HORIZON + 2), Size = UDim2.fromOffset(W, 150), Parent = scene })
			local pc = lit(Color3.fromRGB(170, 156, 108), 0.5)
			local layers = {}
			for k = 1, 3 do layers[k] = group({ Size = UDim2.fromScale(1, 1), Parent = plume }) end
			-- dense milky core right at the pipe
			local core = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx - 10, 8), Size = UDim2.fromOffset(80, 16), Parent = layers[1] }))
			grad(core, { pc:Lerp(WHITE, 0.25), pc }, 0, { { 0, 1 }, { 0.3, 0 }, { 0.8, 0.1 }, { 1, 1 } })
			for k = 1, 11 do
				local w = 50 + k * 18
				local p = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset(cx - 6 - k * 17 + rng2:NextInteger(-4, 4), 8 + k * 9), Size = UDim2.fromOffset(w, 10 + k * 4), Parent = layers[k % 3 + 1] }))
				grad(p, { pc, pc:Lerp(waterColor, 0.4) }, 0, { { 0, 1 }, { 0.3, math.min(0.9, 0.2 + k * 0.06) }, { 0.7, math.min(0.92, 0.25 + k * 0.06) }, { 1, 1 } })
			end
			-- swirling eddies at the plume's edge
			for k = 1, 6 do
				local ew = rng2:NextInteger(12, 26)
				local ed = round(fr({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Rotation = rng2:NextNumber(-10, 10),
					Position = UDim2.fromOffset(cx - 30 - k * 26 + rng2:NextInteger(-8, 8), 14 + k * 13 + rng2:NextInteger(-4, 4)), Size = UDim2.fromOffset(ew, math.floor(ew * 0.35)), Parent = layers[k % 3 + 1] }))
				UI.stroke(foamCol, 1, 0.45).Parent = ed
			end
			-- a line of scum marking where the plume meets the clearer water
			for k = 1, 12 do
				local sx = cx - 10 - k * 19
				local sy = 6 + k * 7 + math.floor(k * k * 0.4)
				local f = round(fr({ BackgroundColor3 = foamCol, BackgroundTransparency = 0.25 + k * 0.04, AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset(sx, sy), Size = UDim2.fromOffset(rng2:NextInteger(6, 14), 2), Rotation = -12, Parent = layers[2] }))
				f.Name = "Scum"
			end
			loop(layers[1], 2.8, { Position = UDim2.fromOffset(-6, 1) })
			loop(layers[2], 3.6, { Position = UDim2.fromOffset(-12, 3) })
			loop(layers[3], 4.6, { Position = UDim2.fromOffset(-16, 4) })
			-- flecks carried away by the current
			local specks = canvas({ GroupTransparency = 0, Size = UDim2.fromScale(1, 1), Parent = plume })
			for k = 1, 12 do
				round(fr({ BackgroundColor3 = foamCol, BackgroundTransparency = 0.2, Position = UDim2.fromOffset(cx - rng:NextInteger(10, 120), rng:NextInteger(4, 70)),
					Size = UDim2.fromOffset(rng:NextInteger(2, 5), 2), Parent = specks }))
				local _ = rng:NextNumber(4, 7)
				local _ = rng:NextNumber(0, 3)
			end
			drift(specks, 6, { Position = UDim2.fromOffset(-40, 12), GroupTransparency = 1 })
		end
		return topY
	end

	if pid == "pipe" then
		local topY = outfall(338, 0.95, night, "ZD-03")
		if night then
			-- security lamp above the outfall, lighting the concrete
			local pole = fr({ BackgroundColor3 = lit(Color3.fromRGB(70, 70, 74), 0.5), Position = UDim2.fromOffset(384, topY - 58), Size = UDim2.fromOffset(3, 58), Parent = scene })
			local head = fr({ BackgroundColor3 = Color3.fromRGB(60, 60, 64), Position = UDim2.fromOffset(370, topY - 60), Size = UDim2.fromOffset(18, 4), Parent = scene })
			round(fr({ BackgroundColor3 = Color3.fromRGB(255, 236, 190), Position = UDim2.fromOffset(372, topY - 56), Size = UDim2.fromOffset(10, 3), Parent = scene }))
			local cone = fr({ BackgroundColor3 = Color3.fromRGB(255, 232, 170), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(372, topY - 54), Size = UDim2.fromOffset(90, 80), Parent = scene })
			grad(cone, { WHITE, WHITE }, 90, { { 0, 0.72 }, { 1, 1 } })
			for i = 8, 1, -1 do
				round(fr({ BackgroundColor3 = Color3.fromRGB(255, 230, 170), BackgroundTransparency = 0.97, AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset(377, topY - 55), Size = UDim2.fromOffset(6 + i * 6, 6 + i * 6), Parent = scene }))
			end
			-- its reflection: a warm column broken by the ripples
			for d = 0, 5 do
				local rr = fr({ BackgroundColor3 = Color3.fromRGB(255, 226, 160), BackgroundTransparency = 0.35 + d * 0.1, AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.fromOffset(376 + rng2:NextInteger(-3, 3) - 0, 8 + d * 12), Size = UDim2.fromOffset(14 - d, 2), Parent = shimmer })
				fade(rr, 0, FADE_X)
			end
			-- moths circling the lamp
			for k = 1, 2 do
				local moths = group({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(377, topY - 52), Size = UDim2.fromOffset(22 + k * 10, 18 + k * 8), Parent = scene })
				for j = 1, 3 do
					local a = (j / 3 + k * 0.17) * math.pi * 2
					round(fr({ BackgroundColor3 = Color3.fromRGB(255, 244, 214), BackgroundTransparency = 0.15, AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5 + math.cos(a) * 0.5, 0.5 + math.sin(a) * 0.5), Size = UDim2.fromOffset(2, 2), Parent = moths }))
				end
				loop(moths, 1.3 + k * 0.5, { Rotation = k == 1 and 60 or -50 })
			end
		end
		-- a dead fish drifting near the outfall
		local fish = fr({ BackgroundTransparency = 1, Position = UDim2.fromOffset(238, HORIZON + 34), Size = UDim2.fromOffset(30, 12), Rotation = -6, Parent = scene })
		local body = round(fr({ BackgroundColor3 = WHITE, Size = UDim2.fromOffset(24, 9), Position = UDim2.fromOffset(6, 1), Parent = fish }))
		grad(body, { lit(Color3.fromRGB(226, 228, 220), 0.55), lit(Color3.fromRGB(150, 156, 150), 0.55) })
		fr({ BackgroundColor3 = lit(Color3.fromRGB(170, 174, 166), 0.55), Rotation = 45, Position = UDim2.fromOffset(0, 2), Size = UDim2.fromOffset(7, 7), Parent = fish })
		round(fr({ BackgroundColor3 = Color3.fromRGB(30, 30, 30), Position = UDim2.fromOffset(25, 3), Size = UDim2.fromOffset(2, 2), Parent = fish }))
		-- wet shine on the belly and a faint ring in the water around it
		local shine = fr({ BackgroundColor3 = WHITE, BackgroundTransparency = 0.45, Position = UDim2.fromOffset(9, 2), Size = UDim2.fromOffset(14, 1), Parent = fish })
		fade(shine, 0, FADE_X)
		local halo = round(fr({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(18, 7), Size = UDim2.fromOffset(40, 10), Parent = fish }))
		UI.stroke(night and Color3.fromRGB(150, 150, 170) or WHITE, 1, 0.75).Parent = halo
		loop(fish, 2.2, { Position = fish.Position + UDim2.fromOffset(-4, 2), Rotation = -2 })
	elseif pid == "farm" then
		outfall(66, 0.45, false, nil)
	elseif pid == "up" then
		-- a few rocks breaking the current, each with a wake; the wakes stream together
		local wakes = group({ Size = UDim2.fromOffset(W, H), Parent = scene })
		for k = 1, 3 do
			local rx, ry = 250 + k * 34, HORIZON + 22 + k * 12
			-- shadow of the rock under water
			local under = round(fr({ BackgroundColor3 = deep:Lerp(BLACK, 0.3), BackgroundTransparency = 0.55, Position = UDim2.fromOffset(rx - 2, ry + 5), Size = UDim2.fromOffset(28 + k * 6, 8 + k * 2), Parent = scene }))
			under.Name = "RockShadow"
			local rock = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(rx, ry), Size = UDim2.fromOffset(22 + k * 6, 10 + k * 3), Parent = scene }))
			grad(rock, { lit(Color3.fromRGB(160, 156, 146), 0.6), lit(Color3.fromRGB(76, 72, 66), 0.6) }, 70)
			-- wet highlight and a cushion of white water on the upstream side
			local wetHi = round(fr({ BackgroundColor3 = WHITE, BackgroundTransparency = 0.55, Position = UDim2.fromOffset(4, 1), Size = UDim2.new(0.5, 0, 0, 2), Parent = rock }))
			wetHi.Name = "Wet"
			local cushion = round(fr({ BackgroundColor3 = WHITE, BackgroundTransparency = 0.4, Position = UDim2.fromOffset(rx + 18 + k * 6, ry + 4), Size = UDim2.fromOffset(8, 4 + k), Parent = scene }))
			cushion.Name = "Cushion"
			local wake = fr({ BackgroundColor3 = WHITE, BackgroundTransparency = 0.4, Position = UDim2.fromOffset(rx - 16, ry + 8 + k), Size = UDim2.fromOffset(20, 1), Parent = wakes })
			grad(wake, { WHITE, WHITE }, 0, FADE_X)
			local wake2 = fr({ BackgroundColor3 = WHITE, BackgroundTransparency = 0.6, Position = UDim2.fromOffset(rx - 30, ry + 11 + k), Size = UDim2.fromOffset(26, 1), Parent = wakes })
			grad(wake2, { WHITE, WHITE }, 0, FADE_X)
		end
		loop(wakes, 1.2, { Position = UDim2.fromOffset(-8, 0) })
	end

	------------------------------------------------------------------ torch (night)
	local torch = UI.new("CanvasGroup", { BackgroundTransparency = 1, GroupTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = scene })
	for i = 14, 1, -1 do
		round(fr({ BackgroundColor3 = Color3.fromRGB(255, 232, 176), BackgroundTransparency = 0.97, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(160, 300), Size = UDim2.fromOffset(40 + i * 18, 34 + i * 15), Parent = torch }))
	end

	------------------------------------------------------------------ sample bottle
	local jar = fr({ BackgroundColor3 = Color3.fromRGB(226, 240, 246), BackgroundTransparency = 0.45, AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, -40, 1, -40), Size = UDim2.fromOffset(130, 170), ZIndex = 3, Parent = scene })
	UI.corner(18).Parent = jar
	grad(jar, { WHITE, WHITE }, 0, { { 0, 0.15 }, { 0.12, 0.7 }, { 0.5, 0.93 }, { 0.88, 0.7 }, { 1, 0.2 } })
	UI.stroke(Color3.fromRGB(240, 248, 252), 1.5, 0.3).Parent = jar
	local neck = fr({ BackgroundColor3 = Color3.fromRGB(226, 240, 246), BackgroundTransparency = 0.45, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 3),
		Size = UDim2.fromOffset(62, 18), ZIndex = 3, Parent = jar })
	UI.corner(4).Parent = neck
	grad(neck, { WHITE, WHITE }, 0, { { 0, 0.2 }, { 0.2, 0.75 }, { 0.8, 0.75 }, { 1, 0.25 } })
	UI.stroke(Color3.fromRGB(240, 248, 252), 1.5, 0.3).Parent = neck
	for k = 0, 1 do
		fr({ BackgroundColor3 = WHITE, BackgroundTransparency = 0.55, Position = UDim2.fromOffset(4, 4 + k * 5), Size = UDim2.new(1, -8, 0, 1), ZIndex = 3, Parent = neck })
	end
	local cap = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -60), Size = UDim2.fromOffset(70, 20), Visible = false, ZIndex = 6, Parent = jar })
	UI.corner(4).Parent = cap
	grad(cap, { Color3.fromRGB(60, 96, 160), Color3.fromRGB(24, 46, 96) })
	for k = 0, 6 do
		fr({ BackgroundColor3 = Color3.fromRGB(16, 32, 70), BackgroundTransparency = 0.3, Position = UDim2.fromOffset(6 + k * 10, 3), Size = UDim2.fromOffset(2, 14), ZIndex = 6, Parent = cap })
	end
	local JAR_INNER = 158
	local jarWater = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -6), BackgroundTransparency = 0.12,
		Size = UDim2.new(1, -12, 0, 0), ZIndex = 3, ClipsDescendants = true, Parent = jar })
	UI.corner(12).Parent = jarWater
	grad(jarWater, { waterColor:Lerp(WHITE, 0.2), waterColor:Lerp(Color3.new(0, 0, 0), 0.25) })
	local meniscus = fr({ BackgroundColor3 = WHITE, BackgroundTransparency = 0.35, Size = UDim2.new(1, 0, 0, 2), ZIndex = 4, Parent = jarWater })
	grad(meniscus, { WHITE, WHITE }, 0, { { 0, 0 }, { 0.5, 0.6 }, { 1, 0 } })
	if o.value > 1.5 then
		for k = 1, 10 do
			round(fr({ BackgroundColor3 = Color3.fromRGB(120, 104, 60), BackgroundTransparency = 0.4, Position = UDim2.new(rng:NextNumber(0.1, 0.9), 0, 1, -rng:NextInteger(6, 100)),
				Size = UDim2.fromOffset(3, 3), ZIndex = 4, Parent = jarWater }))
		end
	end
	for _, lv in { o.fillMin, o.fillMax } do
		fr({ BackgroundColor3 = C.redBright, BackgroundTransparency = 0.25, Position = UDim2.new(0, 8, 1, -6 - math.floor(JAR_INNER * lv)),
			Size = UDim2.new(1, -16, 0, 2), ZIndex = 5, Parent = jar })
	end
	for ml = 100, 400, 100 do
		local y = -6 - math.floor(JAR_INNER * ml / 450)
		fr({ BackgroundColor3 = WHITE, BackgroundTransparency = 0.3, Position = UDim2.new(1, -20, 1, y), Size = UDim2.fromOffset(12, 1), ZIndex = 5, Parent = jar })
		UI.text({ Text = tostring(ml), FontFace = F.mono, TextSize = 9, TextColor3 = WHITE, TextTransparency = 0.25, TextXAlignment = Enum.TextXAlignment.Right,
			Position = UDim2.new(1, -52, 1, y - 6), Size = UDim2.fromOffset(30, 12), ZIndex = 5, Parent = jar })
	end
	local hl = fr({ BackgroundColor3 = WHITE, BackgroundTransparency = 0.35, Position = UDim2.fromOffset(11, 16), Size = UDim2.new(0, 7, 1, -34), ZIndex = 5, Parent = jar })
	grad(hl, { WHITE, WHITE }, 90, { { 0, 1 }, { 0.15, 0.1 }, { 0.8, 0.3 }, { 1, 1 } })
	local hl2 = fr({ BackgroundColor3 = WHITE, BackgroundTransparency = 0.6, Position = UDim2.fromOffset(22, 22), Size = UDim2.new(0, 3, 1, -60), ZIndex = 5, Parent = jar })
	grad(hl2, { WHITE, WHITE }, 90, { { 0, 1 }, { 0.3, 0 }, { 1, 1 } })
	local seal = fr({ BackgroundColor3 = C.red, Visible = false, Position = UDim2.new(0, -6, 0, -4), Size = UDim2.new(1, 12, 0, 10), Rotation = -4, ZIndex = 7, Parent = neck })
	local jarLabel = fr({ BackgroundColor3 = C.manila, Visible = false, Position = UDim2.fromOffset(28, 40), Size = UDim2.fromOffset(76, 44), Rotation = -2, ZIndex = 6, Parent = jar })
	local jarLabelText = UI.text({ Text = "", FontFace = F.handBold, TextSize = 13, TextColor3 = C.blue, TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center, Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = jarLabel })

	------------------------------------------------------------------ near water + foreground
	local NEAR = 336
	local front = fr({ BackgroundColor3 = WHITE, BackgroundTransparency = 0.32, Position = UDim2.fromOffset(0, NEAR), Size = UDim2.new(1, 0, 1, -NEAR), ZIndex = 4, Parent = scene })
	grad(front, { surf:Lerp(deep, 0.5), deep })
	local frontEdge = fr({ BackgroundColor3 = WHITE, BackgroundTransparency = 0.5, Position = UDim2.fromOffset(0, NEAR), Size = UDim2.new(1, 0, 0, 1), ZIndex = 4, Parent = scene })
	grad(frontEdge, { WHITE, WHITE }, 0, { { 0, 1 }, { 0.2, 0.6 }, { 0.42, 0 }, { 0.6, 0 }, { 0.8, 0.6 }, { 1, 1 } })
	for side = -1, 1, 2 do
		-- rings spreading from where the jar is held in the water (one group per side)
		local rs = group({ Size = UDim2.fromOffset(W, H), ZIndex = 4, Parent = scene })
		for k = 0, 2 do
			local r = fr({ BackgroundColor3 = WHITE, BackgroundTransparency = 0.45 + k * 0.15, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(160 + side * (70 + k * 12), NEAR + 2 + k * 5), Size = UDim2.fromOffset(22 - k * 5, 2), ZIndex = 4, Parent = rs })
			grad(r, { WHITE, WHITE }, 0, FADE_X)
		end
		loop(rs, 1.1 + (side + 1) * 0.2, { Position = UDim2.fromOffset(side * 9, 0) })
	end
	-- near-water surface sheen and a few drifting leaves
	local sheen = fr({ BackgroundColor3 = skyMid, BackgroundTransparency = night and 0.9 or 0.8, Position = UDim2.fromOffset(0, NEAR + 1), Size = UDim2.new(1, 0, 0, 30), ZIndex = 4, Parent = scene })
	fade(sheen, 90, { { 0, 0.4 }, { 1, 1 } })
	if not night then
		local leaves = group({ Size = UDim2.fromOffset(W, H), ZIndex = 4, Parent = scene })
		for k = 1, 3 do
			local lf = round(fr({ BackgroundColor3 = lit(k == 2 and Color3.fromRGB(196, 120, 40) or Color3.fromRGB(206, 168, 60), 0.6), BackgroundTransparency = 0.15, Rotation = rng2:NextNumber(-40, 40),
				Position = UDim2.fromOffset(rng2:NextInteger(236, 320), NEAR + rng2:NextInteger(8, 50)), Size = UDim2.fromOffset(7, 4), ZIndex = 4, Parent = leaves }), UDim.new(0.5, 0))
			lf.Name = "Leaf"
		end
		loop(leaves, 6, { Position = UDim2.fromOffset(-14, 3) })
	end

	-- muddy bank corners with stones, grass, reeds and cattails
	for side = 0, 1 do
		local bx = side == 0 and -30 or 330
		local mud = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(bx - 20, 404), Size = UDim2.fromOffset(150, 52), ZIndex = 7, Parent = scene }))
		grad(mud, { lit(Color3.fromRGB(58, 62, 40), 0.8), lit(Color3.fromRGB(28, 26, 18), 0.8) }, 90, { { 0, 0.55 }, { 0.35, 0.05 }, { 1, 0 } })
		-- wet shine where the mud meets the water
		local wetEdge = round(fr({ BackgroundColor3 = night and Color3.fromRGB(120, 130, 170) or skyLow:Lerp(WHITE, 0.3), BackgroundTransparency = 0.6,
			Position = UDim2.fromOffset(bx, 408), Size = UDim2.fromOffset(110, 3), ZIndex = 7, Parent = scene }))
		fade(wetEdge, 0, FADE_X)
		-- stones half sunk in the mud, each with a contact shadow
		for k = 1, 5 do
			local sx = side == 0 and rng2:NextInteger(-6, 70) or rng2:NextInteger(330, 396)
			local sw = rng2:NextInteger(8, 20)
			local sy = rng2:NextInteger(410, 424)
			local shadow = round(fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.55, Position = UDim2.fromOffset(sx - 1, sy + math.floor(sw * 0.35)), Size = UDim2.fromOffset(sw + 4, 4), ZIndex = 7, Parent = scene }))
			shadow.Name = "StoneShadow"
			local st = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(sx, sy), Size = UDim2.fromOffset(sw, math.floor(sw * 0.6)), ZIndex = 7, Parent = scene }))
			grad(st, { lit(Color3.fromRGB(170, 164, 150), 0.75), lit(Color3.fromRGB(70, 66, 58), 0.75) }, 75)
		end
		-- reeds sway in three clumps; each clump frame is twice as tall as the reeds so it pivots at their roots
		local clumps = {}
		for k = 1, 3 do
			clumps[k] = group({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(side == 0 and 30 or 370, 420), Size = UDim2.fromOffset(200, 360), ZIndex = 8, Parent = scene })
		end
		local ox = (side == 0 and 30 or 370) - 100 -- clump frame left edge in scene coordinates
		for k = 1, 14 do
			local px = side == 0 and rng:NextInteger(-8, 66) or rng:NextInteger(334, 408)
			local h = rng:NextInteger(60, 160)
			local base = lit(Color3.fromRGB(rng:NextInteger(54, 82), rng:NextInteger(84, 112), 46), 0.8)
			local blade = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(px - ox, 180),
				Size = UDim2.fromOffset(rng:NextInteger(3, 6), h), Rotation = rng:NextNumber(-14, 14), ZIndex = 8, Parent = clumps[k % 3 + 1] })
			UI.corner(UDim.new(0.5, 0)).Parent = blade
			grad(blade, { base:Lerp(WHITE, 0.12), base:Lerp(Color3.new(0, 0, 0), 0.35) }, 90, { { 0, 0.6 }, { 0.12, 0 }, { 1, 0 } })
			if k % 4 == 0 then
				local head = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(8, 24), ZIndex = 8, Parent = blade })
				UI.corner(UDim.new(0.5, 0)).Parent = head
				grad(head, { lit(Color3.fromRGB(140, 92, 54), 0.8), lit(Color3.fromRGB(80, 50, 30), 0.8) }, 0)
			end
			local _ = rng:NextNumber(2.4, 4.2)
			local _ = rng:NextNumber(3, 7)
			local _ = rng:NextNumber(0, 1)
		end
		-- short grass and dry stalks at the foot of the reeds
		for k = 1, 12 do
			local gx = side == 0 and rng2:NextInteger(-6, 90) or rng2:NextInteger(316, 404)
			local gcol = lit(k % 3 == 0 and Color3.fromRGB(168, 156, 92) or Color3.fromRGB(92, 124, 60), 0.8)
			local g = fr({ BackgroundColor3 = gcol, AnchorPoint = Vector2.new(0.5, 1), Rotation = rng2:NextNumber(-30, 30),
				Position = UDim2.fromOffset(gx - ox, 180 + rng2:NextInteger(0, 6)), Size = UDim2.fromOffset(2, rng2:NextInteger(10, 26)), ZIndex = 8, Parent = clumps[k % 3 + 1] })
			fade(g, 90, { { 0, 0.5 }, { 0.3, 0 }, { 1, 0 } })
		end
		for k = 1, 3 do
			loop(clumps[k], 2.6 + k * 0.6 + side * 0.3, { Rotation = (k % 2 == 0 and -1 or 1) * (2 + k) }, k * 0.3)
		end
	end
	-- midges dancing over the reeds in the evening
	if evening then
		local midges = group({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(350, 300), Size = UDim2.fromOffset(40, 30), ZIndex = 8, Parent = scene })
		for k = 1, 10 do
			round(fr({ BackgroundColor3 = Color3.fromRGB(255, 226, 180), BackgroundTransparency = 0.25, Position = UDim2.fromScale(rng2:NextNumber(0, 1), rng2:NextNumber(0, 1)),
				Size = UDim2.fromOffset(1.5, 1.5), ZIndex = 8, Parent = midges }))
		end
		loop(midges, 1.7, { Rotation = 40, Position = UDim2.fromOffset(344, 292) })
	end

	------------------------------------------------------------------ test strip
	local strip = fr({ BackgroundColor3 = WHITE, Position = UDim2.new(0.5, 74, 0, 40), Size = UDim2.fromOffset(18, 200), ZIndex = 5, Parent = scene })
	UI.corner(3).Parent = strip
	grad(strip, { Color3.fromRGB(255, 255, 255), Color3.fromRGB(222, 224, 226) }, 0)
	UI.stroke(Color3.fromRGB(130, 130, 130), 1, 0.45).Parent = strip
	fr({ BackgroundColor3 = Color3.fromRGB(40, 90, 170), Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 6), ZIndex = 5, Parent = strip })
	UI.text({ Text = "PO4", FontFace = F.mono, TextSize = 8, TextColor3 = Color3.fromRGB(40, 90, 170), TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 10), ZIndex = 5, Parent = strip })
	local pad = fr({ BackgroundColor3 = WHITE, Position = UDim2.new(0, 2, 1, -28), Size = UDim2.new(1, -4, 0, 22), ZIndex = 6, Parent = strip })
	UI.stroke(C.inkFaint, 1, 0.3).Parent = pad
	local patch = fr({ BackgroundColor3 = WHITE, Visible = false, Position = UDim2.fromScale(0.45, 0), Size = UDim2.fromScale(0.55, 0.6), ZIndex = 7, Parent = pad })

	------------------------------------------------------------------ vignette
	for _, v in { { UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 70), 90, false }, { UDim2.new(0, 0, 1, -90), UDim2.new(1, 0, 0, 90), 270, false },
		{ UDim2.new(0, 0, 0, 0), UDim2.new(0, 60, 1, 0), 0, true }, { UDim2.new(1, -60, 0, 0), UDim2.new(0, 60, 1, 0), 180, true } } do
		local vg = fr({ BackgroundColor3 = Color3.new(0, 0, 0), Position = v[1], Size = v[2], ZIndex = 9, Parent = scene })
		grad(vg, { WHITE, WHITE }, v[3], { { 0, night and 0.35 or 0.55 }, { 1, 1 } })
	end

	local api = {
		scene = scene, jar = jar, strip = strip, stripHome = strip.Position, pad = pad, patch = patch, waterColor = waterColor,
	}
	function api.setFill(f)
		jarWater.Size = UDim2.new(1, -12, 0, math.floor(JAR_INNER * math.clamp(f, 0, 1)))
	end
	function api.torchOn()
		TweenService:Create(torch, TweenInfo.new(0.4), { GroupTransparency = 0 }):Play()
	end
	function api.sealJar(labelText)
		cap.Visible = true
		UI.tween(cap, 0.35, { Position = UDim2.new(0.5, 0, 0, -12) }, Enum.EasingStyle.Back)
		task.delay(0.3, function() seal.Visible = true end)
		jarLabelText.Text = labelText
		jarLabel.Visible = true
	end
	return api
end

return RiverScene
