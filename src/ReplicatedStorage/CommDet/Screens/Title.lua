-- Title screen: rain outside the window, the bureau's name on paper, the case files folder
local Title = {}

function Title.build(app, root)
	local UI = app.UI
	local C, F = UI.C, UI.F
	local alive = true

	-- Window with rain: the town at night through wet glass. The plant's chimney blinks on the
	-- horizon, a street lamp glows by the river, drops bead and run down the panes.
	-- Built only from frames (gradients, glows, CanvasGroups); animated only with TweenService loops.
	local TweenService = game:GetService("TweenService")
	local WW, WH = 420, 460
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
	local rgb = Color3.fromRGB
	local window = UI.frame({
		Name = "Window",
		BackgroundColor3 = rgb(28, 34, 42),
		Position = UDim2.fromOffset(40, 40),
		Size = UDim2.fromOffset(WW, WH),
		ClipsDescendants = true,
		Parent = root,
	})
	local rng = Random.new(3)
	local function fr(p)
		p.Parent = p.Parent or window
		return UI.frame(p)
	end
	local function box(x, y, w, h, col, tr, parent)
		return fr({ BackgroundColor3 = col, BackgroundTransparency = tr or 0, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), Parent = parent })
	end
	local function round(o, r) UI.corner(r or UDim.new(0.5, 0)).Parent = o; return o end
	local function grad(obj, cols, rot, transp)
		local kps = {}
		if typeof(cols[1]) == "Color3" then cols = { { 0, cols[1] }, { 1, cols[2] } } end
		for _, k in cols do table.insert(kps, ColorSequenceKeypoint.new(k[1], k[2])) end
		local g = UI.new("UIGradient", { Color = ColorSequence.new(kps), Rotation = rot or 90, Parent = obj })
		if transp then
			local tk = {}
			for _, k in transp do table.insert(tk, NumberSequenceKeypoint.new(k[1], k[2])) end
			g.Transparency = NumberSequence.new(tk)
		end
		return g
	end
	local function glow(x, y, r, col, rings, tr, parent)
		for i = rings, 1, -1 do
			round(fr({ BackgroundColor3 = col, BackgroundTransparency = tr, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y),
				Size = UDim2.fromOffset(r * i / rings * 2, r * i / rings * 2), Parent = parent }))
		end
	end
	local function loop(obj, t, props, delay)
		TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, delay or 0), props):Play()
	end
	local function run(obj, t, props, delay)
		TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1, false, delay or 0), props):Play()
	end
	local FADE_X = { { 0, 1 }, { 0.3, 0 }, { 0.7, 0 }, { 1, 1 } }
	local HZ = 300 -- skyline base
	local SHORE = 392 -- embankment, then the river

	------------------------------------------------------------ night sky with town glow under low clouds
	local sky = box(0, 0, WW, HZ + 10, WHITE)
	grad(sky, { { 0, rgb(8, 10, 20) }, { 0.55, rgb(26, 30, 46) }, { 0.85, rgb(64, 52, 58) }, { 1, rgb(104, 76, 62) } })
	-- low cloud banks: a dark upper layer and an underside lit by the town
	for i, c in { { -80, 46, 340, 26 }, { 140, 100, 360, 22 }, { -40, 158, 300, 20 }, { 180, 210, 320, 18 } } do
		local cl = fr({ BackgroundTransparency = 1, Position = UDim2.fromOffset(c[1], c[2]), Size = UDim2.fromOffset(c[3], c[4] * 2) })
		local top = round(box(0, 0, c[3], c[4], rgb(30, 32, 44), 0.25, cl))
		grad(top, { WHITE, WHITE }, 0, FADE_X)
		local bump = round(box(c[3] * 0.2, -c[4] * 0.4, c[3] * 0.4, c[4] * 1.1, rgb(30, 32, 44), 0.35, cl))
		grad(bump, { WHITE, WHITE }, 0, FADE_X)
		local under = round(box(c[3] * 0.08, c[4] * 0.62, c[3] * 0.84, c[4] * 0.7, rgb(58, 50, 58):Lerp(rgb(120, 86, 70), i / 4), 0.35, cl))
		grad(under, { WHITE, WHITE }, 0, FADE_X)
		TweenService:Create(cl, TweenInfo.new(60 + i * 20, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Position = cl.Position + UDim2.fromOffset(-90, 0) }):Play()
	end

	------------------------------------------------------------ far hills and the plant on the horizon
	local farCol = rgb(30, 32, 44)
	local x = -40
	while x < WW + 20 do
		local w = rng:NextInteger(140, 220)
		local h = rng:NextInteger(30, 46)
		local hill = round(box(x, HZ - 26 - h * 0.4, w, h, WHITE))
		grad(hill, { farCol:Lerp(rgb(70, 58, 62), 0.3), farCol })
		x += math.floor(w * 0.6)
	end
	-- smoke rising from the chimney, lit orange from below by the plant's lights
	local CHX, CHTOP = 300, 132
	local smoke = UI.new("CanvasGroup", { BackgroundTransparency = 1, GroupTransparency = 0.3, Position = UDim2.fromOffset(CHX - 190, 0),
		Size = UDim2.fromOffset(240, CHTOP + 12), Parent = window })
	for k = 1, 9 do
		local s = 16 + k * 8
		local px, py = 199 - k * 6 - k * k * 1.3 + rng:NextInteger(-4, 4), CHTOP + 2 - k * 12 + k * k * 0.25
		local p = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(px, py), Size = UDim2.fromOffset(s * 1.4, s), Parent = smoke }))
		grad(p, { rgb(64, 66, 78), rgb(122, 94, 78) }, 90)
		p.BackgroundTransparency = math.min(0.88, 0.1 + (k - 1) * 0.09)
		if k % 2 == 0 then loop(p, 3 + k * 0.4, { Position = p.Position + UDim2.fromOffset(-12, -4), Size = p.Size + UDim2.fromOffset(10, 5) }) end
	end
	-- plant halls with a few floodlit windows
	local plantCol = rgb(20, 22, 28)
	box(250, HZ - 56, 110, 46, plantCol)
	box(240, HZ - 40, 140, 30, plantCol)
	local silo = round(box(352, HZ - 78, 22, 70, plantCol), UDim.new(0, 6))
	silo.Name = "Silo"
	for i = 0, 5 do
		local lit = i % 2 == 0
		box(258 + i * 15, HZ - 46, 6, 4, lit and rgb(255, 196, 120) or rgb(40, 42, 50), lit and 0.15 or 0)
	end
	glow(270, HZ - 58, 24, rgb(255, 190, 120), 8, 0.955)
	glow(340, HZ - 44, 20, rgb(220, 230, 255), 8, 0.96)
	-- the chimney: banded, with a blinking red beacon
	local chim = box(CHX, CHTOP, 18, HZ - 40 - CHTOP, WHITE)
	grad(chim, { { 0, rgb(46, 46, 54) }, { 0.35, rgb(28, 28, 34) }, { 1, rgb(12, 12, 16) } }, 0)
	for k = 0, 1 do box(CHX, CHTOP + 8 + k * 14, 18, 5, rgb(90, 34, 34)) end
	local beaconGlow = fr({ BackgroundColor3 = rgb(255, 70, 60), BackgroundTransparency = 0.6, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(CHX + 9, CHTOP - 2), Size = UDim2.fromOffset(16, 16) })
	round(beaconGlow)
	round(box(CHX + 7, CHTOP - 4, 4, 4, rgb(255, 90, 70)))
	loop(beaconGlow, 0.9, { BackgroundTransparency = 1, Size = UDim2.fromOffset(8, 8) })

	------------------------------------------------------------ the town: two rows of houses with lit windows
	local function townRow(baseY, minH, maxH, col, litP, glowWin)
		local hx = -10
		while hx < WW + 10 do
			local w = rng:NextInteger(34, 62)
			local h = rng:NextInteger(minH, maxH)
			if not (baseY < HZ and hx > 228 and hx < 384) then
				-- gabled roof
				local rs = w * 0.72
				local roof = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 45, Position = UDim2.fromOffset(hx + w / 2, baseY - h),
					Size = UDim2.fromOffset(rs, rs) })
				grad(roof, { col:Lerp(rgb(90, 80, 90), 0.25), col }, 45)
				local wall = box(hx, baseY - h, w, h, WHITE)
				grad(wall, { col:Lerp(rgb(70, 60, 64), 0.15), col:Lerp(BLACK, 0.2) }, 0)
				-- a rim of lamp light on the roof edge facing the lamp
				if glowWin then box(hx, baseY - h, w, 1, rgb(120, 96, 80), 0.5) end
				local cols, rows = math.max(1, math.floor((w - 8) / 13)), math.max(1, math.floor((h - 16) / 20))
				for r = 0, rows - 1 do
					for c = 0, cols - 1 do
						if rng:NextNumber() < 0.75 then
							local wx, wy = hx + 6 + c * 13, baseY - h + 8 + r * 20
							local on = rng:NextNumber() < litP
							if on and glowWin then glow(wx + 3.5, wy + 4.5, 12, rgb(255, 200, 120), 3, 0.94) end
							local win = box(wx, wy, 7, 9, on and rgb(255, 206, 130) or rgb(30, 34, 44), 0)
							if on then
								grad(win, { rgb(255, 224, 160), rgb(230, 150, 80) })
								box(3, 0, 1, 9, rgb(60, 44, 30), 0.3, win) -- window bar
								if rng:NextNumber() < 0.12 then loop(win, rng:NextNumber(1.5, 3), { BackgroundTransparency = 0.35 }) end
							else
								grad(win, { rgb(40, 46, 60), rgb(20, 22, 30) })
							end
						end
					end
				end
			end
			hx += w + rng:NextInteger(0, 6)
		end
	end
	townRow(HZ - 10, 50, 90, rgb(24, 26, 36), 0.22, false)
	-- church spire on the left
	local spire = box(46, HZ - 150, 10, 60, rgb(18, 20, 28))
	spire.Name = "Spire"
	local tip = fr({ BackgroundColor3 = rgb(18, 20, 28), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 45, Position = UDim2.fromOffset(51, HZ - 150), Size = UDim2.fromOffset(8, 8) })
	tip.Name = "SpireTip"
	box(50, HZ - 172, 2, 18, rgb(18, 20, 28))
	-- haze between the rows
	local haze = box(0, HZ - 60, WW, 70, rgb(90, 70, 66))
	grad(haze, { WHITE, WHITE }, 90, { { 0, 1 }, { 0.7, 0.75 }, { 1, 0.9 } })
	townRow(SHORE - 4, 70, 130, rgb(14, 15, 20), 0.3, true)

	------------------------------------------------------------ embankment, street lamp and the river
	local street = box(0, SHORE - 6, WW, 12, WHITE)
	grad(street, { rgb(40, 38, 42), rgb(22, 22, 26) })
	-- railing posts
	for i = 0, 20 do box(i * 21, SHORE - 14, 2, 10, rgb(10, 10, 14)) end
	box(0, SHORE - 14, WW, 2, rgb(10, 10, 14))
	-- the river: dark water, reflections of lit windows and of the lamp
	local river = box(0, SHORE + 6, WW, WH - SHORE - 6, WHITE)
	grad(river, { rgb(34, 34, 40), rgb(10, 12, 16) })
	for i = 1, 16 do
		local rx = rng:NextInteger(0, WW)
		local col = i % 4 == 0 and rgb(255, 236, 190) or rgb(255, 190, 110)
		local r = box(rx, SHORE + 8 + rng:NextInteger(0, 6), rng:NextInteger(3, 6), rng:NextInteger(18, 46), col)
		grad(r, { WHITE, WHITE }, 90, { { 0, 0.45 }, { 1, 1 } })
		if i % 3 == 0 then loop(r, rng:NextNumber(0.8, 1.6), { Size = r.Size - UDim2.fromOffset(1, 8), BackgroundTransparency = 0.5 }) end
	end
	-- rain rings on the water
	for i = 1, 6 do
		local ring = round(fr({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(rng:NextInteger(20, WW - 20), rng:NextInteger(SHORE + 16, WH - 10)), Size = UDim2.fromOffset(4, 1.5) }))
		local st = UI.stroke(rgb(170, 170, 180), 1, 0.4)
		st.Parent = ring
		TweenService:Create(ring, TweenInfo.new(1.1 + i * 0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1, false, i * 0.2), { Size = UDim2.fromOffset(22, 6) }):Play()
		TweenService:Create(st, TweenInfo.new(1.1 + i * 0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1, false, i * 0.2), { Transparency = 1 }):Play()
	end
	-- street lamp: post, lamp head, a big soft halo and a cone of light with brighter rain in it
	local LX, LY = 122, SHORE - 118
	glow(LX, LY + 6, 120, rgb(255, 196, 120), 12, 0.978)
	local cone = fr({ BackgroundColor3 = rgb(255, 214, 150), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(LX, LY + 8), Size = UDim2.fromOffset(150, 112) })
	grad(cone, { WHITE, WHITE }, 0, { { 0, 1 }, { 0.5, 0.8 }, { 1, 1 } })
	cone.Name = "LightCone"
	for i = 1, 16 do
		local d = box(LX - 60 + rng:NextInteger(0, 120), LY + 14 + rng:NextInteger(0, 90), 1, rng:NextInteger(8, 16), rgb(255, 230, 190), rng:NextNumber(0.3, 0.6))
		d.Rotation = 12
	end
	local post = box(LX - 2, LY + 4, 4, SHORE - 2 - LY, WHITE)
	grad(post, { rgb(60, 56, 54), rgb(10, 10, 12) }, 0)
	box(LX - 5, SHORE - 8, 10, 4, rgb(16, 16, 18))
	local head = box(LX - 9, LY - 4, 18, 8, rgb(24, 22, 22))
	head.Name = "LampHead"
	local bulb = round(box(LX - 6, LY + 3, 12, 6, rgb(255, 236, 190)))
	grad(bulb, { rgb(255, 250, 230), rgb(255, 200, 120) })
	local flick = round(fr({ BackgroundColor3 = rgb(255, 220, 160), BackgroundTransparency = 0.75, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(LX, LY + 6), Size = UDim2.fromOffset(40, 30) }))
	loop(flick, 2.6, { BackgroundTransparency = 0.85 })
	-- the lamp's light on the wet street and its long reflection on the river
	local pool = round(fr({ BackgroundColor3 = rgb(255, 200, 130), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(LX, SHORE), Size = UDim2.fromOffset(150, 14) }))
	grad(pool, { WHITE, WHITE }, 0, { { 0, 1 }, { 0.5, 0.55 }, { 1, 1 } })
	local lr = box(LX - 5, SHORE + 8, 10, WH - SHORE - 8, rgb(255, 210, 140))
	grad(lr, { WHITE, WHITE }, 90, { { 0, 0.3 }, { 1, 1 } })
	loop(lr, 1.3, { Size = UDim2.fromOffset(6, WH - SHORE - 14), Position = lr.Position + UDim2.fromOffset(2, 0) })

	------------------------------------------------------------ rain falling outside: two sheets (far, near)
	-- Each sheet holds three identical 500 px tiles of streaks and moves one tile along its slant, so it loops seamlessly.
	local SLANT = 12
	local function rainSheet(count, len, tr, col, time)
		local period = 500
		local sheet = fr({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Rotation = SLANT, Size = UDim2.fromOffset(700, period * 3) })
		local streaks = {}
		for _ = 1, count do table.insert(streaks, { rng:NextInteger(0, 700), rng:NextInteger(0, period), rng:NextInteger(len[1], len[2]), rng:NextNumber(tr[1], tr[2]) }) end
		for tile = 0, 2 do
			for _, s in streaks do
				local d = box(s[1], tile * period + s[2], 1, s[3], col, 0, sheet)
				grad(d, { WHITE, WHITE }, 90, { { 0, 1 }, { 1, s[4] } })
			end
		end
		local a = math.rad(SLANT)
		local dx, dy = -math.sin(a) * period, math.cos(a) * period
		sheet.Position = UDim2.fromOffset(WW / 2 - dx / 2, WH / 2 - dy / 2)
		run(sheet, time, { Position = UDim2.fromOffset(WW / 2 + dx / 2, WH / 2 + dy / 2) })
	end
	rainSheet(34, { 10, 18 }, { 0.6, 0.8 }, rgb(150, 164, 186), 1.5)
	rainSheet(16, { 20, 34 }, { 0.35, 0.6 }, rgb(196, 208, 226), 0.85)

	------------------------------------------------------------ the glass: fog, beads, runs and a sheen
	local fog = box(0, WH - 150, WW, 150, rgb(150, 160, 176))
	grad(fog, { WHITE, WHITE }, 90, { { 0, 1 }, { 1, 0.72 } })
	local sheen = fr({ BackgroundColor3 = rgb(200, 210, 230), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(140, 140), Size = UDim2.fromOffset(60, 520), Rotation = 30 })
	grad(sheen, { WHITE, WHITE }, 0, { { 0, 1 }, { 0.5, 0.9 }, { 1, 1 } })
	-- beads of water: dark rim at the top, lit at the bottom (they bend the light), a tiny highlight
	for _ = 1, 60 do
		local s = rng:NextInteger(3, 8)
		local bx, by = rng:NextInteger(4, WW - 8), rng:NextInteger(4, WH - 8)
		local nearLamp = math.abs(bx - LX) < 90 and math.abs(by - LY) < 110
		local bead = round(box(bx, by, s, s * 1.1, WHITE))
		grad(bead, { rgb(20, 24, 34), nearLamp and rgb(255, 214, 160) or rgb(150, 162, 186) }, 90, { { 0, 0.35 }, { 1, 0.15 } })
		if s >= 5 then round(box(bx + 1, by + 1, 2, 2, WHITE, 0.3)) end
	end
	-- drops running down the glass, each with a wet trail
	for i = 1, 6 do
		local rx = 30 + (i - 1) * 66 + rng:NextInteger(-12, 12)
		local holder = fr({ BackgroundTransparency = 1, Position = UDim2.fromOffset(rx, -60), Size = UDim2.fromOffset(6, 60) })
		local trail = box(2, 0, 2, 52, rgb(170, 186, 210), 0, holder)
		grad(trail, { WHITE, WHITE }, 90, { { 0, 1 }, { 1, 0.6 } })
		local drop = round(box(0, 50, 6, 8, WHITE, 0, holder))
		grad(drop, { rgb(40, 46, 60), rgb(200, 210, 228) }, 90, { { 0, 0.3 }, { 1, 0.05 } })
		run(holder, 3.5 + i * 0.6, { Position = UDim2.fromOffset(rx + rng:NextInteger(-4, 4), WH + 10) }, i * 0.9)
	end

	------------------------------------------------------------ window frame: cross bars with a lit edge, inner shadow
	for _, e in { { 0, 0, WW, 16, 90, false }, { 0, 0, 16, WH, 0, false }, { WW - 16, 0, 16, WH, 0, true }, { 0, WH - 16, WW, 16, 90, true } } do
		local v = box(e[1], e[2], e[3], e[4], BLACK)
		grad(v, { WHITE, WHITE }, e[5], e[6] and { { 0, 1 }, { 1, 0.45 } } or { { 0, 0.45 }, { 1, 1 } })
	end
	local vbar = box(WW / 2 - 5, 0, 10, WH, WHITE)
	grad(vbar, { C.woodLight, C.wood:Lerp(BLACK, 0.3) }, 0)
	local hbar = box(0, WH * 0.45 - 5, WW, 10, WHITE)
	grad(hbar, { C.woodLight, C.wood:Lerp(BLACK, 0.3) }, 90)
	box(0, WH * 0.45 - 5, WW, 1, rgb(150, 110, 80), 0.4) -- lamp light catching the top of the bar
	box(0, WH * 0.45 + 5, WW, 3, BLACK, 0.6) -- shadow under the bar
	UI.stroke(C.wood, 10).Parent = window

	-- Name of the bureau
	local holder, sheet = UI.paper(root, { pos = UDim2.fromOffset(500, 60), size = UDim2.fromOffset(410, 210), rot = 1.5, color = C.paper })
	UI.pin(holder, UDim2.new(0.5, 0, 0, 8))
	UI.text({
		Text = "COMM-DET\nCOMMUNITY DETECTIVE",
		FontFace = F.type,
		TextSize = 32,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(16, 34),
		Size = UDim2.new(1, -32, 0, 90),
		Parent = sheet,
	})
	UI.frame({ BackgroundColor3 = C.ink, Position = UDim2.fromOffset(60, 128), Size = UDim2.new(1, -120, 0, 2), Parent = sheet })
	UI.text({
		Text = "We follow the evidence —\nwherever it leads.",
		FontFace = F.serifItalic,
		TextSize = 16,
		TextColor3 = C.inkSoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(16, 140),
		Size = UDim2.new(1, -32, 0, 50),
		Parent = sheet,
	})

	-- Case files folder
	local fHolder, folder = UI.paper(root, { pos = UDim2.fromOffset(530, 300), size = UDim2.fromOffset(360, 170), rot = -2, color = C.manila })
	local tab = UI.frame({ BackgroundColor3 = C.manila, Position = UDim2.fromOffset(18, -18), Size = UDim2.fromOffset(130, 22), Parent = fHolder })
	UI.corner(4).Parent = tab
	UI.text({ Text = "CASE FILES", FontFace = F.type, TextSize = 13, Position = UDim2.fromOffset(10, 3), Size = UDim2.new(1, -10, 1, 0), Parent = tab })
	local head = UI.text({ Text = "VECUPE NEEDS A DETECTIVE", FontFace = F.type, TextSize = 24, Position = UDim2.fromOffset(22, 22), Size = UDim2.new(1, -44, 0, 34), TextScaled = true, Parent = folder })
	UI.new("UITextSizeConstraint", { MaxTextSize = 24, MinTextSize = 16, Parent = head })
	UI.text({ Text = "Someone has to check the facts.", FontFace = F.hand, TextSize = 19, TextColor3 = C.red, Position = UDim2.fromOffset(22, 62), Size = UDim2.new(1, -44, 0, 30), Rotation = -1, Parent = folder })
	UI.stamp(folder, "Urgent", { pos = UDim2.new(1, -70, 1, -38), rot = 9, size = 16, animate = false })
	UI.button(folder, "Open the case files", {
		pos = UDim2.new(0, 22, 1, -60),
		size = UDim2.fromOffset(230, 44),
		onClick = function() app:go("CaseSelect") end,
	})

	-- small debug button, only for the developer (see Screens.Debug)
	local Debug = require(script.Parent.Debug)
	local devConn = Debug.whenDev(function()
		if not alive then return end
		UI.button(root, "debug", { style = "paper", pos = UDim2.fromOffset(16, 511), size = UDim2.fromOffset(70, 28), textSize = 12,
			onClick = function() Debug.open(app) end })
	end)

	return function()
		alive = false
		if devConn then devConn:Disconnect() end
	end
end

return Title
