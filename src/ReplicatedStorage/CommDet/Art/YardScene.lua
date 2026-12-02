-- Bale yard scene for Case 02's tracker (Screens/Tracker, "hide" part).
-- Built only from GUI frames, in the same painted style as Art.RiverScene:
-- layered gradients, soft glows and CanvasGroups. No image assets.
--
-- Light: the sun (or the low evening sun, or the moon) is up on the left. At dusk and at night
-- the floodlight on the mast and the open shed door light the yard; at night the guard's torch too.
--
-- YardScene.build(UI, parent, { night = bool, slot = "Evening", bays = Case.tracker.bays })
-- returns an api: scene, hits[bayId] (tap areas), select(bayId), setPlayer(t), setWatch(state),
-- caught(), showTag(text), setLed(on)
local TweenService = game:GetService("TweenService")

local YardScene = {}

local W, H = 400, 430
local GROUND = 232

-- where each bay's stack stands, which bale gets the tracker, and how you sneak up to it
local LAYOUT = {
	cardboard = { x = 28, target = 3, path = { Vector2.new(30, 394), Vector2.new(112, 388), Vector2.new(150, 352) } },
	plastic = { x = 240, target = 1, path = { Vector2.new(30, 394), Vector2.new(196, 392), Vector2.new(250, 352) } },
}
local BALE_W, BALE_H = 44, 30

function YardScene.build(UI, parent, o)
	local C, F = UI.C, UI.F
	local night = o.night == true
	local evening = o.slot == "Evening"
	local afternoon = o.slot == "Afternoon"
	local dusk = night or evening -- the yard lamps are on
	local rng = Random.new(night and 23 or (evening and 19 or 17))
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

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
	local FADE_X = { { 0, 1 }, { 0.25, 0 }, { 0.75, 0 }, { 1, 1 } } -- soft ends
	local SOFT = { { 0, 1 }, { 0.3, 0.25 }, { 0.5, 0 }, { 0.7, 0.25 }, { 1, 1 } } -- soft both sides, solid middle
	local function loop(obj, t, props, delay)
		TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, delay or 0), props):Play()
	end
	local function drift(obj, t, props)
		TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, false, 0), props):Play()
	end
	local NIGHT, DUSK = Color3.fromRGB(10, 14, 30), Color3.fromRGB(96, 54, 72)
	local function lit(c, k)
		k = k or 0.72
		if night then return c:Lerp(NIGHT, k) end
		if evening then return c:Lerp(DUSK, k * 0.4) end
		return c
	end
	-- a straight bar from one point to another (cracks, ruts, wires, mesh)
	local function bar(p, x1, y1, x2, y2, th, col, tr, z)
		local dx, dy = x2 - x1, y2 - y1
		return fr({ BackgroundColor3 = col, BackgroundTransparency = tr or 0, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2), Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), th),
			Rotation = math.deg(math.atan2(dy, dx)), ZIndex = z or 1, Parent = p })
	end
	local function glow(p, x, y, col, n, step, tr, z, flat)
		for i = n, 1, -1 do
			round(fr({ BackgroundColor3 = col, BackgroundTransparency = tr, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y),
				Size = UDim2.fromOffset(i * step, i * step * (flat or 1)), ZIndex = z or 1, Parent = p }))
		end
	end

	-- light colours: rim light on the lit (left) edges, the floodlight, the warm shed lamps
	local RIM = night and Color3.fromRGB(255, 226, 170) or (evening and Color3.fromRGB(255, 186, 118) or Color3.fromRGB(255, 250, 236))
	local RIM_T = night and 0.5 or (evening and 0.35 or 0.55)
	local FLOOD = Color3.fromRGB(222, 232, 255) -- cool LED floodlight, unlike the guard's warm torch
	local WARM = Color3.fromRGB(255, 200, 120)

	local scene = fr({ Name = "YardScene", BackgroundColor3 = BLACK, Position = UDim2.fromOffset(30, 76), Size = UDim2.fromOffset(W, H), ClipsDescendants = true, Parent = parent })
	UI.stroke(C.wood, 6).Parent = scene

	------------------------------------------------------------------ sky
	local skyTop, skyMid, skyLow
	if night then
		skyTop, skyMid, skyLow = Color3.fromRGB(4, 6, 16), Color3.fromRGB(14, 20, 44), Color3.fromRGB(44, 50, 82)
	elseif evening then
		skyTop, skyMid, skyLow = Color3.fromRGB(40, 46, 96), Color3.fromRGB(160, 108, 128), Color3.fromRGB(250, 178, 112)
	elseif afternoon then
		skyTop, skyMid, skyLow = Color3.fromRGB(86, 128, 178), Color3.fromRGB(152, 184, 212), Color3.fromRGB(226, 230, 222)
	else
		skyTop, skyMid, skyLow = Color3.fromRGB(104, 136, 170), Color3.fromRGB(164, 184, 200), Color3.fromRGB(226, 226, 216)
	end
	local function haze(c, a) return c:Lerp(skyLow, a) end
	local sky = fr({ BackgroundColor3 = WHITE, Size = UDim2.new(1, 0, 0, GROUND + 4), Parent = scene })
	grad(sky, { { 0, skyTop }, { 0.6, skyMid }, { 1, skyLow } })

	if night then
		for i = 1, 40 do
			local big = i % 9 == 0
			local sz = big and 3 or rng:NextInteger(1, 2)
			local st = (sz > 1 and round or function(f) return f end)(fr({ BackgroundColor3 = Color3.fromRGB(232, 234, 255), BackgroundTransparency = rng:NextNumber(0.1, 0.65),
				Position = UDim2.fromOffset(rng:NextInteger(2, W - 2), rng:NextInteger(2, 130)), Size = UDim2.fromOffset(sz, sz), Parent = scene }))
			if big then
				round(fr({ BackgroundColor3 = Color3.fromRGB(200, 210, 255), BackgroundTransparency = 0.93, AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(9, 9), Parent = st }))
			end
			if i % 5 == 0 then loop(st, rng:NextNumber(1.2, 2.6), { BackgroundTransparency = 0.92 }) end
		end
	end

	-- sun or moon with a soft glow
	local lx, ly, lightCol = 70, 52, Color3.fromRGB(255, 246, 226)
	if night then lx, ly, lightCol = 56, 46, Color3.fromRGB(226, 230, 214)
	elseif evening then lx, ly, lightCol = 104, 70, Color3.fromRGB(255, 188, 118)
	elseif afternoon then lx, ly, lightCol = 118, 34, Color3.fromRGB(255, 250, 236) end
	glow(scene, lx, ly, lightCol, 10, night and 10 or (evening and 18 or 16), night and 0.982 or 0.97, 1)
	if evening then
		-- the low sun warms the whole horizon
		local band = fr({ BackgroundColor3 = Color3.fromRGB(255, 170, 100), Position = UDim2.fromOffset(0, 120), Size = UDim2.fromOffset(W, 116), Parent = scene })
		grad(band, { WHITE, WHITE }, 90, { { 0, 1 }, { 1, 0.6 } })
	end
	local disc = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(lx, ly),
		Size = UDim2.fromOffset(night and 28 or 36, night and 28 or 36), Parent = scene }))
	if night then
		grad(disc, { Color3.fromRGB(248, 246, 232), Color3.fromRGB(198, 196, 182) }, 45)
		for _, c in { { 6, 7, 7 }, { 16, 14, 5 }, { 10, 18, 4 }, { 18, 6, 3 } } do
			round(fr({ BackgroundColor3 = Color3.fromRGB(176, 174, 160), BackgroundTransparency = 0.55, Position = UDim2.fromOffset(c[1], c[2]), Size = UDim2.fromOffset(c[3], c[3]), Parent = disc }))
		end
	else
		grad(disc, { lightCol:Lerp(WHITE, 0.5), lightCol }, 45)
	end

	-- clouds (a March sky is never empty), lit from below at dusk
	local function cloud(x, y, s, alpha)
		local top, bottom
		if night then top, bottom = Color3.fromRGB(50, 56, 84), Color3.fromRGB(22, 26, 46)
		elseif evening then top, bottom = Color3.fromRGB(255, 224, 204), Color3.fromRGB(176, 120, 140)
		else top, bottom = Color3.fromRGB(248, 248, 244), Color3.fromRGB(176, 186, 200) end
		local cg = UI.new("CanvasGroup", { BackgroundTransparency = 1, GroupTransparency = alpha, Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(150 * s, 56 * s), Parent = scene })
		for _, b in { { 0, 24, 54, 28 }, { 20, 10, 52, 40 }, { 50, 0, 60, 50 }, { 92, 12, 50, 38 }, { 10, 30, 124, 24 } } do
			local p = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(b[1] * s, b[2] * s), Size = UDim2.fromOffset(b[3] * s, b[4] * s), Parent = cg }))
			grad(p, { top, bottom })
		end
		drift(cg, 110 + rng:NextInteger(0, 50), { Position = cg.Position + UDim2.fromOffset(110, 0) })
	end
	if night then
		cloud(120, 30, 1.0, 0.55); cloud(-30, 96, 0.8, 0.6)
	else
		cloud(110, 18, 1.1, 0.1); cloud(-40, 84, 0.8, 0.18); cloud(240, 50, 0.7, 0.2)
	end

	------------------------------------------------------------------ forest behind the fence
	-- far ridge of forest: soft, hazy and low in contrast
	local far = haze(lit(Color3.fromRGB(64, 92, 76), 0.7), 0.6)
	local x = -30
	while x < 200 do
		local w = rng:NextInteger(40, 70)
		local h = rng:NextInteger(40, 64)
		local blob = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(x, GROUND - h + 10), Size = UDim2.fromOffset(w, h), Parent = scene }), UDim.new(0.45, 0))
		grad(blob, { far:Lerp(WHITE, 0.05), far })
		x += math.floor(w * 0.6)
	end
	local function pine(px, baseY, h, col, tiers)
		local lo = col:Lerp(BLACK, 0.32)
		fr({ BackgroundColor3 = lo, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(px, baseY), Size = UDim2.fromOffset(3, math.floor(h * 0.3)), Parent = scene })
		local tierH = math.floor(h * (tiers == 4 and 0.3 or 0.36))
		local widths = tiers == 4 and { 0.56, 0.42, 0.28, 0.14 } or { 0.54, 0.36, 0.18 }
		for i, w in widths do
			local tier = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromOffset(px, baseY - math.floor(h * 0.16) - (i - 1) * (tierH - 5)), Size = UDim2.fromOffset(math.floor(h * w), tierH), Parent = scene })
			UI.corner(UDim.new(0.45, 0)).Parent = tier
			-- lit from the left, darker underneath
			grad(tier, { { 0, col:Lerp(RIM, night and 0.04 or 0.14) }, { 0.45, col }, { 1, lo } }, 20)
		end
	end
	for layer = 1, 2 do
		local col = lit(Color3.fromRGB(50, 82, 60), 0.7):Lerp(skyLow, layer == 1 and 0.38 or 0.12)
		x = layer == 1 and -4 or -12
		while x < 200 do
			pine(x, GROUND + 2, rng:NextInteger(66, 92) + layer * 16, col, layer == 1 and 3 or 4)
			x += rng:NextInteger(layer == 1 and 18 or 20, layer == 1 and 26 or 30)
		end
	end
	-- mist lying in the forest
	local mist = fr({ BackgroundColor3 = skyLow, Position = UDim2.fromOffset(-20, GROUND - 40), Size = UDim2.fromOffset(240, 44), Parent = scene })
	grad(mist, { WHITE, WHITE }, 90, { { 0, 1 }, { 0.6, night and 0.75 or 0.6 }, { 1, night and 0.6 or 0.45 } })

	------------------------------------------------------------------ shed with the green logo
	local SX, SY = 176, 96
	local wallA, wallB = lit(Color3.fromRGB(176, 182, 176), 0.66), lit(Color3.fromRGB(104, 112, 110), 0.66)
	local shed = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(SX, SY), Size = UDim2.fromOffset(230, GROUND - 92), Parent = scene })
	grad(shed, { wallA, wallB }, 0)
	-- corrugated ribs: a highlight on the lit side of each rib, a shadow on the far side
	for i = 0, 32 do
		local rx = 2 + i * 7
		fr({ BackgroundColor3 = RIM, BackgroundTransparency = night and 0.86 or 0.7, Position = UDim2.fromOffset(rx, 0), Size = UDim2.new(0, 1, 1, 0), Parent = shed })
		fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.8, Position = UDim2.fromOffset(rx + 3, 0), Size = UDim2.new(0, 2, 1, 0), Parent = shed })
	end
	-- the overlap of the two rows of sheets
	fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.6, Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 1), Parent = shed })
	fr({ BackgroundColor3 = WHITE, BackgroundTransparency = 0.8, Position = UDim2.fromOffset(0, 63), Size = UDim2.new(1, 0, 0, 1), Parent = shed })
	-- rust running down from the roof and the sheet overlap
	local RUST = lit(Color3.fromRGB(150, 74, 32), 0.6)
	for _ = 1, 16 do
		local fromSeam = rng:NextNumber() < 0.4
		local s = fr({ BackgroundColor3 = RUST, Position = UDim2.fromOffset(rng:NextInteger(0, 226), fromSeam and 63 or 0),
			Size = UDim2.fromOffset(rng:NextInteger(1, 4), rng:NextInteger(14, fromSeam and 40 or 66)), Parent = shed })
		grad(s, { WHITE, WHITE }, 90, { { 0, rng:NextNumber(0.05, 0.3) }, { 1, 1 } })
	end
	for _ = 1, 6 do
		local px = rng:NextInteger(0, 220)
		local patch = round(fr({ BackgroundColor3 = RUST, BackgroundTransparency = 0.45, Position = UDim2.fromOffset(px, rng:NextNumber() < 0.5 and 60 or 0),
			Size = UDim2.fromOffset(rng:NextInteger(4, 10), rng:NextInteger(3, 5)), Parent = shed }))
		patch.BackgroundTransparency = rng:NextNumber(0.35, 0.6)
	end
	-- dirt and splash along the bottom of the wall
	local grime = fr({ BackgroundColor3 = lit(Color3.fromRGB(70, 56, 40), 0.7), Position = UDim2.new(0, 0, 1, -40), Size = UDim2.new(1, 0, 0, 40), Parent = shed })
	grad(grime, { WHITE, WHITE }, 90, { { 0, 1 }, { 0.6, 0.6 }, { 1, 0.25 } })

	-- roof seen from below: pitched roof sheets, the eave and a rain gutter
	local roofTop = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(172, 74), Size = UDim2.fromOffset(234, 12), Parent = scene })
	grad(roofTop, { lit(Color3.fromRGB(126, 132, 132), 0.66), lit(Color3.fromRGB(86, 92, 94), 0.66) })
	for i = 0, 28 do
		fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.72, Position = UDim2.fromOffset(i * 8, 0), Size = UDim2.new(0, 2, 1, 0), Parent = roofTop })
	end
	local roof = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(168, 84), Size = UDim2.fromOffset(240, 10), Parent = scene })
	grad(roof, { lit(Color3.fromRGB(100, 108, 108), 0.66), lit(Color3.fromRGB(56, 62, 64), 0.66) })
	fr({ BackgroundColor3 = RIM, BackgroundTransparency = RIM_T, Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 1), Parent = roof })
	local gutter = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(166, 93), Size = UDim2.fromOffset(242, 5), Parent = scene })
	UI.corner(2).Parent = gutter
	grad(gutter, { lit(Color3.fromRGB(170, 174, 172), 0.6), lit(Color3.fromRGB(84, 88, 90), 0.6) })
	-- eave shadow on the wall
	local eave = fr({ BackgroundColor3 = BLACK, Position = UDim2.fromOffset(SX, SY + 2), Size = UDim2.fromOffset(230, 14), Parent = scene })
	grad(eave, { WHITE, WHITE }, 90, { { 0, 0.45 }, { 1, 1 } })
	-- downpipe
	local pipe = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(180, 96), Size = UDim2.fromOffset(5, GROUND - 98), Parent = scene })
	grad(pipe, { { 0, lit(Color3.fromRGB(150, 154, 152), 0.6) }, { 0.35, lit(Color3.fromRGB(196, 200, 198), 0.6) }, { 1, lit(Color3.fromRGB(80, 84, 86), 0.6) } }, 0)
	for _, by in { 112, 160, 206 } do
		fr({ BackgroundColor3 = lit(Color3.fromRGB(60, 62, 64), 0.5), Position = UDim2.fromOffset(178, by), Size = UDim2.fromOffset(9, 2), Parent = scene })
	end
	fr({ BackgroundColor3 = lit(Color3.fromRGB(120, 124, 124), 0.6), Position = UDim2.fromOffset(180, GROUND - 4), Size = UDim2.fromOffset(9, 4), Parent = scene })

	-- the company's home-made eco-label, on a painted board bolted to the wall
	local GREEN = lit(Color3.fromRGB(58, 140, 78), 0.5)
	local panel = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(186, 101), Size = UDim2.fromOffset(110, 96), Parent = scene })
	UI.corner(2).Parent = panel
	grad(panel, { lit(Color3.fromRGB(236, 238, 230), 0.6), lit(Color3.fromRGB(196, 200, 190), 0.6) }, 20)
	UI.stroke(lit(Color3.fromRGB(70, 76, 74), 0.5), 1, 0.4).Parent = panel
	for _, b in { { 3, 3 }, { 104, 3 }, { 3, 90 }, { 104, 90 } } do
		round(fr({ BackgroundColor3 = lit(Color3.fromRGB(90, 92, 92), 0.5), Position = UDim2.fromOffset(b[1], b[2]), Size = UDim2.fromOffset(3, 3), Parent = panel }))
	end
	for _, rx in { 5, 74, 105 } do
		local run = fr({ BackgroundColor3 = RUST, Position = UDim2.fromOffset(rx, 6), Size = UDim2.fromOffset(1, rng:NextInteger(10, 30)), Parent = panel })
		grad(run, { WHITE, WHITE }, 90, { { 0, 0.4 }, { 1, 1 } })
	end
	local fade = fr({ BackgroundColor3 = lit(Color3.fromRGB(150, 140, 110), 0.6), Position = UDim2.new(0, 0, 1, -26), Size = UDim2.new(1, 0, 0, 26), Parent = panel })
	grad(fade, { WHITE, WHITE }, 90, { { 0, 1 }, { 1, 0.65 } })
	UI.text({ Text = "EKO APRITE", FontFace = F.sansBold, TextSize = 15, TextColor3 = GREEN, TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(186, 104), Size = UDim2.fromOffset(110, 18), Parent = scene })
	local ring = round(fr({ BackgroundColor3 = lit(Color3.fromRGB(236, 240, 232), 0.55), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(240, 160), Size = UDim2.fromOffset(60, 60), Parent = scene }))
	UI.stroke(GREEN, 5).Parent = ring
	UI.text({ Text = "100", FontFace = F.sansBold, TextSize = 20, TextColor3 = GREEN, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center,
		Size = UDim2.new(1, 0, 1, -8), Parent = ring })
	UI.text({ Text = "recycled", FontFace = F.sansBold, TextSize = 12, TextColor3 = GREEN, TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.new(0, -10, 1, -24), Size = UDim2.new(1, 20, 0, 14), Parent = ring })
	-- fire-hose box beside the door
	local hose = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(298, 176), Size = UDim2.fromOffset(10, 16), Parent = scene })
	grad(hose, { lit(Color3.fromRGB(206, 56, 44), 0.6), lit(Color3.fromRGB(130, 30, 26), 0.6) })
	fr({ BackgroundColor3 = lit(Color3.fromRGB(236, 230, 220), 0.6), Position = UDim2.fromOffset(2, 3), Size = UDim2.fromOffset(6, 4), Parent = hose })

	-- the big doorway: dark inside by day, warm lamplight inside from dusk
	local DX, DY, DW = 312, 132, 66
	local inside = fr({ BackgroundColor3 = WHITE, ClipsDescendants = true, Position = UDim2.fromOffset(DX, DY), Size = UDim2.fromOffset(DW, GROUND - DY), Parent = scene })
	if dusk then
		local k = night and 0 or 0.25
		grad(inside, { { 0, Color3.fromRGB(110, 74, 40):Lerp(BLACK, k) }, { 0.35, Color3.fromRGB(196, 140, 78):Lerp(BLACK, k) }, { 1, Color3.fromRGB(232, 186, 118):Lerp(BLACK, k) } })
		glow(inside, DW / 2, 12, Color3.fromRGB(255, 222, 160), 4, 16, 0.85)
		round(fr({ BackgroundColor3 = Color3.fromRGB(255, 246, 214), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(DW / 2, 12), Size = UDim2.fromOffset(8, 4), Parent = inside }))
	else
		grad(inside, { { 0, Color3.fromRGB(16, 16, 16) }, { 0.6, Color3.fromRGB(34, 32, 28) }, { 1, Color3.fromRGB(62, 58, 50) } })
		fr({ BackgroundColor3 = Color3.fromRGB(70, 70, 66), Position = UDim2.fromOffset(DW / 2 - 6, 10), Size = UDim2.fromOffset(12, 3), Parent = inside })
	end
	fr({ BackgroundColor3 = dusk and Color3.fromRGB(80, 60, 40) or Color3.fromRGB(10, 10, 10), Position = UDim2.fromOffset(DW / 2 - 0.5, 0), Size = UDim2.fromOffset(1, 10), Parent = inside })
	-- bales stored inside, dark against the light
	for _, b in { { 4, 60, 26, 20 }, { 6, 42, 22, 18 }, { 40, 64, 30, 18 }, { 44, 48, 22, 16 } } do
		local ib = fr({ BackgroundColor3 = dusk and Color3.fromRGB(70, 48, 30) or Color3.fromRGB(28, 26, 24), Position = UDim2.fromOffset(b[1], b[2]), Size = UDim2.fromOffset(b[3], b[4]), Parent = inside })
		grad(ib, { WHITE, WHITE }, 90, { { 0, 0.15 }, { 1, 0 } })
		fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.6, Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(0, 1, 1, 0), Parent = ib })
	end
	-- the jamb throws a shadow into the doorway
	local jambShade = fr({ BackgroundColor3 = BLACK, Size = UDim2.new(0, 18, 1, 0), Parent = inside })
	grad(jambShade, { WHITE, WHITE }, 0, { { 0, 0.4 }, { 1, 1 } })
	local steel = lit(Color3.fromRGB(96, 100, 102), 0.6)
	fr({ BackgroundColor3 = steel, Position = UDim2.fromOffset(DX - 4, DY - 6), Size = UDim2.fromOffset(DW + 8, 6), Parent = scene })
	for _, jx in { DX - 4, DX + DW } do
		local jamb = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(jx, DY - 2), Size = UDim2.fromOffset(4, GROUND - DY + 2), Parent = scene })
		grad(jamb, { steel:Lerp(WHITE, 0.18), steel:Lerp(BLACK, 0.3) }, 0)
	end
	-- the sliding door, pushed open to the right, on its rail
	fr({ BackgroundColor3 = lit(Color3.fromRGB(60, 62, 64), 0.5), Position = UDim2.fromOffset(300, DY - 10), Size = UDim2.fromOffset(110, 3), Parent = scene })
	local slide = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(DX + DW + 4, DY - 7), Size = UDim2.fromOffset(40, GROUND - DY + 7), Parent = scene })
	grad(slide, { lit(Color3.fromRGB(128, 134, 132), 0.64), lit(Color3.fromRGB(84, 90, 90), 0.64) }, 0)
	for i = 0, 7 do
		fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.75, Position = UDim2.fromOffset(2 + i * 5, 0), Size = UDim2.new(0, 2, 1, 0), Parent = slide })
	end
	fr({ BackgroundColor3 = lit(Color3.fromRGB(40, 42, 44), 0.4), Position = UDim2.fromOffset(4, 44), Size = UDim2.fromOffset(2, 18), Parent = slide })
	local slideRust = fr({ BackgroundColor3 = RUST, Position = UDim2.new(0, 0, 1, -18), Size = UDim2.new(1, 0, 0, 18), Parent = slide })
	grad(slideRust, { WHITE, WHITE }, 90, { { 0, 1 }, { 1, 0.4 } })
	-- bulkhead lamp over the door
	local bulk = round(fr({ BackgroundColor3 = dusk and Color3.fromRGB(255, 232, 180) or lit(Color3.fromRGB(200, 204, 196), 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(DX + DW / 2, DY - 14), Size = UDim2.fromOffset(14, 8), Parent = scene }))
	UI.stroke(lit(Color3.fromRGB(50, 52, 54), 0.4), 1.5).Parent = bulk
	if dusk then
		glow(scene, DX + DW / 2, DY - 14, WARM, 5, 16, night and 0.92 or 0.94)
		local wash = fr({ BackgroundColor3 = WARM, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(DX + DW / 2, DY - 12), Size = UDim2.fromOffset(110, 30), Parent = scene })
		grad(wash, { WHITE, WHITE }, 90, { { 0, night and 0.7 or 0.82 }, { 1, 1 } })
	end

	------------------------------------------------------------------ fence and floodlight
	local fenceCol = lit(Color3.fromRGB(150, 156, 160), 0.62)
	local postCol = lit(Color3.fromRGB(84, 88, 92), 0.6)
	-- chain-link mesh: two sets of thin diagonal wires inside a CanvasGroup (it clips them)
	local mesh = UI.new("CanvasGroup", { BackgroundTransparency = 1, ClipsDescendants = true, GroupTransparency = night and 0.45 or 0.35,
		Position = UDim2.fromOffset(0, 196), Size = UDim2.fromOffset(178, GROUND - 196), Parent = scene })
	for i = -4, 18 do
		local mx = i * 10
		bar(mesh, mx, 0, mx + 36, 36, 1, fenceCol, 0.35)
		bar(mesh, mx + 36, 0, mx, 36, 1, fenceCol, 0.35)
	end
	for k = 0, 1 do
		fr({ BackgroundColor3 = postCol, Position = UDim2.fromOffset(0, 196 + k * 34), Size = UDim2.fromOffset(178, 2), Parent = scene })
	end
	for i = 0, 5 do
		local post = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(4 + i * 34, 186), Size = UDim2.fromOffset(3, GROUND - 184), Parent = scene })
		grad(post, { postCol:Lerp(RIM, 0.25), postCol:Lerp(BLACK, 0.3) }, 0)
		-- outrigger arm for the barbed wire
		bar(scene, 5 + i * 34, 188, 10 + i * 34, 182, 2, postCol)
	end
	-- barbed wire on top
	for k = 0, 1 do
		fr({ BackgroundColor3 = postCol, BackgroundTransparency = 0.2, Position = UDim2.fromOffset(0, 184 + k * 4), Size = UDim2.fromOffset(178, 1), Parent = scene })
	end
	for i = 0, 12 do
		fr({ BackgroundColor3 = postCol, Position = UDim2.fromOffset(3 + i * 14, 183 + (i % 2) * 4), Size = UDim2.fromOffset(2, 3), Rotation = 45, Parent = scene })
	end

	local MAST_X = 162
	local mast = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(MAST_X - 2, 30), Size = UDim2.fromOffset(5, GROUND - 26), Parent = scene })
	grad(mast, { { 0, lit(Color3.fromRGB(150, 154, 160), 0.55) }, { 0.4, lit(Color3.fromRGB(110, 114, 120), 0.55) }, { 1, lit(Color3.fromRGB(56, 60, 66), 0.55) } }, 0)
	fr({ BackgroundColor3 = lit(Color3.fromRGB(150, 146, 138), 0.66), Position = UDim2.fromOffset(MAST_X - 7, GROUND - 2), Size = UDim2.fromOffset(15, 6), Parent = scene })
	fr({ BackgroundColor3 = lit(Color3.fromRGB(70, 74, 80), 0.5), Position = UDim2.fromOffset(MAST_X - 12, 30), Size = UDim2.fromOffset(26, 3), Parent = scene })
	-- a cable box on the mast
	local box = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(MAST_X - 5, 150), Size = UDim2.fromOffset(10, 14), Parent = scene })
	grad(box, { lit(Color3.fromRGB(170, 174, 170), 0.6), lit(Color3.fromRGB(110, 114, 112), 0.6) }, 0)
	local lamps = {}
	for _, lxo in { -7, 8 } do
		local lamp = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(MAST_X + lxo, 36), Size = UDim2.fromOffset(14, 8), Rotation = 14, Parent = scene })
		UI.corner(2).Parent = lamp
		grad(lamp, { lit(Color3.fromRGB(96, 100, 106), 0.4), lit(Color3.fromRGB(40, 42, 48), 0.4) })
		local lens = fr({ BackgroundColor3 = dusk and Color3.fromRGB(255, 248, 214) or lit(Color3.fromRGB(190, 196, 200), 0.5), Position = UDim2.new(0, 2, 1, -2), Size = UDim2.new(1, -4, 0, 3), Parent = lamp })
		table.insert(lamps, lens)
	end
	local lampGlow = UI.new("CanvasGroup", { BackgroundTransparency = 1, GroupTransparency = night and 0 or (evening and 0.45 or 1), Size = UDim2.fromScale(1, 1), Parent = scene })
	if dusk then
		glow(lampGlow, MAST_X + 1, 40, FLOOD, 8, 24, 0.94)
		glow(lampGlow, MAST_X + 1, 40, WHITE, 3, 8, 0.6)
		loop(lampGlow, 2.6, { GroupTransparency = (night and 0 or 0.45) + 0.08 })
	end

	------------------------------------------------------------------ ground
	local ground = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(0, GROUND), Size = UDim2.new(1, 0, 1, -GROUND), Parent = scene })
	grad(ground, { { 0, lit(Color3.fromRGB(154, 152, 144), 0.74) }, { 0.35, lit(Color3.fromRGB(122, 120, 112), 0.76) }, { 1, lit(Color3.fromRGB(70, 68, 62), 0.82) } })
	-- the far edge of the yard fades into the air
	local airy = fr({ BackgroundColor3 = skyLow, Position = UDim2.fromOffset(0, GROUND), Size = UDim2.new(1, 0, 0, 26), Parent = scene })
	grad(airy, { WHITE, WHITE }, 90, { { 0, night and 0.7 or 0.55 }, { 1, 1 } })
	-- concrete slabs: joints converge on a point beyond the shed
	local JOINT = lit(Color3.fromRGB(46, 44, 40), 0.6)
	local VX, VY = 210, 120
	for _, xb in { -330, -150, 30, 210, 390, 570, 750 } do
		local xg = VX + (xb - VX) * (GROUND - VY) / (H - VY)
		local j = bar(scene, xg, GROUND, xb, H, 1, JOINT, 0.55)
		grad(j, { WHITE, WHITE }, 0, { { 0, 0.6 }, { 1, 0 } })
	end
	for i, jy in { 246, 264, 290, 326, 374 } do
		fr({ BackgroundColor3 = JOINT, BackgroundTransparency = 0.7 - i * 0.04, Position = UDim2.fromOffset(0, jy), Size = UDim2.new(1, 0, 0, i > 3 and 2 or 1), Parent = scene })
		fr({ BackgroundColor3 = WHITE, BackgroundTransparency = 0.88, Position = UDim2.fromOffset(0, jy + (i > 3 and 2 or 1)), Size = UDim2.new(1, 0, 0, 1), Parent = scene })
	end
	-- cracks
	for _ = 1, 5 do
		local cx, cy = rng:NextInteger(10, 390), rng:NextInteger(256, 420)
		for _ = 1, 3 do
			local nx, ny = cx + rng:NextInteger(-16, 16), cy + rng:NextInteger(3, 10)
			bar(scene, cx, cy, nx, ny, 1, JOINT, 0.45)
			cx, cy = nx, ny
		end
	end
	-- wet, darker patches of concrete
	for _, p in { { 60, 300, 140, 40 }, { 230, 270, 160, 26 }, { 140, 410, 220, 50 }, { 340, 340, 120, 40 } } do
		local wp = round(fr({ BackgroundColor3 = lit(Color3.fromRGB(40, 40, 40), 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(p[1], p[2]), Size = UDim2.fromOffset(p[3], p[4]), Parent = scene }))
		grad(wp, { WHITE, WHITE }, 0, { { 0, 1 }, { 0.3, 0.78 }, { 0.7, 0.78 }, { 1, 1 } })
	end
	-- gravel: fine and pale far away, coarse and darker in front
	local stones = { Color3.fromRGB(200, 196, 186), Color3.fromRGB(110, 104, 96), Color3.fromRGB(150, 130, 108), Color3.fromRGB(70, 68, 66) }
	for _ = 1, 84 do
		local t = rng:NextNumber() ^ 0.7
		local y = GROUND + 3 + math.floor(t * (H - GROUND - 6))
		local s = t > 0.6 and rng:NextInteger(2, 4) or (t > 0.25 and rng:NextInteger(1, 3) or 1)
		fr({ BackgroundColor3 = lit(stones[rng:NextInteger(1, #stones)], 0.7), BackgroundTransparency = rng:NextNumber(0.3, 0.7),
			Position = UDim2.fromOffset(rng:NextInteger(0, W), y), Size = UDim2.fromOffset(s + 1, s), Parent = scene })
	end
	for _ = 1, 16 do
		local px, py = rng:NextInteger(0, W), rng:NextInteger(370, H)
		local s = rng:NextInteger(4, 7)
		local peb = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(px, py), Size = UDim2.fromOffset(s + 2, s), Parent = scene }))
		grad(peb, { lit(Color3.fromRGB(176, 170, 160), 0.72), lit(Color3.fromRGB(70, 66, 60), 0.72) }, 70)
	end
	-- dry March grass at the foot of the fence and the wall
	for _ = 1, 22 do
		local gx = rng:NextNumber() < 0.6 and rng:NextInteger(0, 176) or rng:NextInteger(190, 306)
		local gh = rng:NextInteger(4, 10)
		fr({ BackgroundColor3 = lit(Color3.fromRGB(rng:NextInteger(130, 160), rng:NextInteger(130, 150), 80), 0.7), AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromOffset(gx, GROUND + 3), Size = UDim2.fromOffset(1, gh), Rotation = rng:NextInteger(-20, 20), Parent = scene })
	end
	-- tyre ruts to the shed door, holding water
	for _, r in { { 334, 252 }, { 358, 352 } } do
		local rut = bar(scene, r[1], GROUND, r[2], H, 9, lit(Color3.fromRGB(42, 40, 36), 0.6), 0.2)
		grad(rut, { WHITE, WHITE }, 0, { { 0, 0.85 }, { 0.4, 0.5 }, { 1, 0.3 } })
		local wet = bar(scene, r[1] + 1, GROUND + 6, r[2] + 1, H, 2, night and Color3.fromRGB(150, 150, 170) or skyMid:Lerp(WHITE, 0.3), 0.3)
		grad(wet, { WHITE, WHITE }, 0, { { 0, 1 }, { 0.3, 0.6 }, { 0.5, 1 }, { 0.65, 0.5 }, { 0.8, 1 }, { 0.9, 0.6 }, { 1, 1 } })
	end
	-- forklift wheel marks curving away from the piles
	for k = 0, 1 do
		local m = bar(scene, 150, 300 + k * 10, 300, 306 + k * 8, 5, lit(Color3.fromRGB(42, 40, 36), 0.6), 0.55)
		grad(m, { WHITE, WHITE }, 0, FADE_X)
	end
	-- oil stains with a rainbow sheen
	for _, s in { { 216, 312, 30, 8 }, { 350, 270, 26, 7 }, { 124, 352, 22, 6 } } do
		local st = round(fr({ BackgroundColor3 = Color3.fromRGB(16, 14, 14), BackgroundTransparency = 0.45, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(s[1], s[2]), Size = UDim2.fromOffset(s[3], s[4]), Parent = scene }))
		local sheen = round(fr({ BackgroundColor3 = WHITE, BackgroundTransparency = night and 0.85 or 0.7, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.55, 0.5), Size = UDim2.fromScale(0.55, 0.5), Parent = st }))
		grad(sheen, { { 0, Color3.fromRGB(150, 90, 200) }, { 0.5, Color3.fromRGB(70, 190, 180) }, { 1, Color3.fromRGB(220, 190, 80) } }, 0)
	end
	-- wet stain where the downpipe empties
	local spill = round(fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.6, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(186, GROUND), Size = UDim2.fromOffset(30, 10), Parent = scene }))
	grad(spill, { WHITE, WHITE }, 0, FADE_X)

	-- puddles: they mirror the sky (pale far edge, deeper colour near), and the lights after dark
	local function puddle(px, py, pw, ph, reflect)
		local farC = night and Color3.fromRGB(46, 52, 84) or skyLow:Lerp(skyMid, 0.25)
		local nearC = night and Color3.fromRGB(8, 10, 24) or skyTop:Lerp(skyMid, 0.3)
		local rim = round(fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.7, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(px, py), Size = UDim2.fromOffset(pw + 16, ph + 6), Parent = scene }))
		grad(rim, { WHITE, WHITE }, 0, { { 0, 1 }, { 0.2, 0.3 }, { 0.8, 0.3 }, { 1, 1 } })
		-- three soft-ended lobes give an uneven outline
		local pd
		for li, lobe in { { 0, 0, 1, 1 }, { -0.24, 0.22, 0.5, 0.8 }, { 0.26, -0.2, 0.46, 0.75 } } do
			local pool = round(fr({ BackgroundColor3 = farC, BackgroundTransparency = night and 0.05 or 0.15, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(px + lobe[1] * pw, py + lobe[2] * ph), Size = UDim2.fromOffset(lobe[3] * pw, lobe[4] * ph), Parent = scene }))
			grad(pool, { WHITE, WHITE }, 0, { { 0, 1 }, { 0.18, 0.1 }, { 0.82, 0.1 }, { 1, 1 } })
			if li == 1 then pd = pool end
		end
		-- the near half mirrors the higher, deeper sky
		local deep = round(fr({ BackgroundColor3 = nearC, Position = UDim2.fromScale(0.12, 0.35), Size = UDim2.fromScale(0.76, 0.65), Parent = pd }))
		grad(deep, { WHITE, WHITE }, 90, { { 0, 1 }, { 1, 0.15 } })
		if reflect then
			-- a light (or the dark doorway) above the puddle shows as a long streak
			local st = round(fr({ BackgroundColor3 = reflect[2], BackgroundTransparency = reflect[3], AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0, reflect[1] - px + pw / 2, 0, 1),
				Size = UDim2.new(0, reflect[4], 1, -2), Parent = pd }), UDim.new(0, 3))
			grad(st, { WHITE, WHITE }, 90, { { 0, 0 }, { 1, 0.85 } })
		end
		local shine = fr({ BackgroundColor3 = night and FLOOD or WHITE, BackgroundTransparency = 0.4, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.42, 0.3), Size = UDim2.new(0.4, 0, 0, 1), Parent = pd })
		grad(shine, { WHITE, WHITE }, 0, FADE_X)
		loop(shine, rng:NextNumber(1.6, 2.8), { Size = UDim2.new(0.22, 0, 0, 1) })
		return pd
	end
	puddle(86, 368, 100, 12, nil)
	puddle(316, 394, 124, 14, dusk and { 345, WARM, night and 0.4 or 0.6, 16 } or { 345, Color3.fromRGB(30, 30, 30), 0.65, 18 })
	puddle(206, 318, 56, 7, night and { 196, FLOOD, 0.25, 10 } or nil)
	puddle(352, 252, 52, 6, dusk and { 345, WARM, 0.2, 40 } or { 345, Color3.fromRGB(26, 26, 26), 0.45, 40 })
	-- one slow ripple ring in the big puddle
	local ripple = round(fr({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(296, 394), Size = UDim2.fromOffset(6, 2), Parent = scene }))
	local rippleStroke = UI.stroke(night and FLOOD or WHITE, 1, 0.4)
	rippleStroke.Parent = ripple
	drift(ripple, 3.2, { Size = UDim2.fromOffset(40, 8) })
	TweenService:Create(rippleStroke, TweenInfo.new(3.2, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Transparency = 1 }):Play()

	-- scraps that fell off the bales
	for _, s in { { 92, 340, 8, 5, 18, Color3.fromRGB(176, 136, 90) }, { 140, 362, 6, 4, -30, Color3.fromRGB(196, 160, 110) }, { 236, 346, 10, 4, 20, Color3.fromRGB(110, 170, 210) },
		{ 380, 344, 3, 3, 0, Color3.fromRGB(214, 74, 66) }, { 262, 360, 3, 3, 0, Color3.fromRGB(70, 130, 190) }, { 220, 378, 18, 1, -8, Color3.fromRGB(40, 100, 170) } } do
		local sc = fr({ BackgroundColor3 = lit(s[6], 0.62), Position = UDim2.fromOffset(s[1], s[2]), Size = UDim2.fromOffset(s[3], s[4]), Rotation = s[5], Parent = scene })
		UI.corner(1).Parent = sc
	end

	------------------------------------------------------------------ dusk and night lighting on the ground
	if dusk then
		-- light falling out of the doorway onto the wet concrete
		local spillA = night and 0.86 or 0.9
		for k = 1, 4 do
			local sp = fr({ BackgroundColor3 = WARM, BackgroundTransparency = spillA, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(DX + DW / 2 + k * 2, GROUND),
				Size = UDim2.fromOffset(DW + k * 30, k * 20), ZIndex = 2, Parent = scene })
			UI.corner(UDim.new(0, 6 + k * 3)).Parent = sp
			grad(sp, { WHITE, WHITE }, 90, { { 0, 0 }, { 1, 1 } })
		end
	end
	if night then
		-- floodlight: a cone of light through the damp air and a pool on the ground
		local CONE_L, CONE_ROT = 300, 74
		local cone = UI.new("CanvasGroup", { BackgroundTransparency = 1, GroupTransparency = 0.3, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(MAST_X + 1, 40),
			Size = UDim2.fromOffset(CONE_L * 2, 240), Rotation = CONE_ROT, ZIndex = 2, Parent = scene })
		local SL = 14
		for i = 0, SL - 1 do
			local d = i * CONE_L / SL
			local sl = fr({ BackgroundColor3 = FLOOD, BackgroundTransparency = 0.6 + 0.36 * (i / SL), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.5, d, 0.5, 0),
				Size = UDim2.fromOffset(CONE_L / SL + 1, 10 + d * 0.72), Parent = cone })
			grad(sl, { WHITE, WHITE }, 90, SOFT)
		end
		glow(scene, 236, 326, FLOOD, 7, 44, 0.93, 2, 0.28)
		-- the wet concrete catches the light
		for _ = 1, 6 do
			local gx, gy = rng:NextInteger(150, 330), rng:NextInteger(300, 350)
			local gl = fr({ BackgroundColor3 = FLOOD, BackgroundTransparency = 0.5, Position = UDim2.fromOffset(gx, gy), Size = UDim2.fromOffset(rng:NextInteger(6, 18), 1), ZIndex = 2, Parent = scene })
			grad(gl, { WHITE, WHITE }, 0, FADE_X)
		end
		-- moths round the lamp
		for k = 1, 3 do
			local moth = round(fr({ BackgroundColor3 = FLOOD, BackgroundTransparency = 0.2, Position = UDim2.fromOffset(MAST_X - 10 + k * 6, 46 + k * 5), Size = UDim2.fromOffset(2, 2), ZIndex = 2, Parent = scene }))
			loop(moth, 0.7 + k * 0.23, { Position = moth.Position + UDim2.fromOffset(k % 2 == 0 and 9 or -8, -6 + k * 2) })
		end
	elseif evening then
		glow(scene, 236, 326, FLOOD, 6, 30, 0.97, 2, 0.28)
	end

	------------------------------------------------------------------ the two bays
	local hits, stacks, targets = {}, {}, {}
	local plasticCols = { Color3.fromRGB(70, 130, 190), Color3.fromRGB(214, 74, 66), Color3.fromRGB(236, 206, 84), Color3.fromRGB(240, 240, 236), Color3.fromRGB(80, 164, 110), Color3.fromRGB(226, 140, 60) }
	local bottleCols = { Color3.fromRGB(196, 222, 232), Color3.fromRGB(120, 180, 140), Color3.fromRGB(90, 140, 200), Color3.fromRGB(240, 240, 232), Color3.fromRGB(150, 98, 56), Color3.fromRGB(220, 230, 236) }
	local cardCols = { Color3.fromRGB(188, 146, 96), Color3.fromRGB(160, 120, 76), Color3.fromRGB(214, 204, 184), Color3.fromRGB(140, 130, 120), Color3.fromRGB(200, 160, 110) }
	local BK = night and 0.66 or nil -- the bales stand in the floodlight

	local function bale(stack, bx, by, kind, seed, topRow)
		local r = Random.new(seed)
		local b = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(bx, by), Size = UDim2.fromOffset(BALE_W - 2, BALE_H - 2), ClipsDescendants = true, Parent = stack })
		UI.corner(3).Parent = b
		if kind == "cardboard" then
			local base = lit(Color3.fromRGB(r:NextInteger(168, 190), r:NextInteger(128, 146), r:NextInteger(82, 96)), BK)
			grad(b, { base:Lerp(WHITE, 0.1), base:Lerp(BLACK, 0.28) }, 70)
			-- the flattened boxes: layers of kraft, grey board and printed white card
			local y = 1
			while y < BALE_H - 3 do
				local lh = r:NextInteger(2, 4)
				local segX = r:NextInteger(-4, 18)
				fr({ BackgroundColor3 = lit(cardCols[r:NextInteger(1, #cardCols)], BK), BackgroundTransparency = r:NextNumber(0.15, 0.5),
					Position = UDim2.fromOffset(segX, y), Size = UDim2.fromOffset(r:NextInteger(16, 40), lh), Parent = b })
				if lh > 2 then
					fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.7, Position = UDim2.fromOffset(0, y + lh), Size = UDim2.new(1, 0, 0, 1), Parent = b })
				end
				y += lh + 1
			end
			-- bits of print on the boxes and a strip of tape
			for _ = 1, 2 do
				fr({ BackgroundColor3 = lit(plasticCols[r:NextInteger(1, 3)], BK), BackgroundTransparency = 0.35, Position = UDim2.fromOffset(r:NextInteger(2, 34), r:NextInteger(3, 22)),
					Size = UDim2.fromOffset(r:NextInteger(3, 6), 2), Parent = b })
			end
			fr({ BackgroundColor3 = lit(Color3.fromRGB(214, 180, 120), BK), BackgroundTransparency = 0.25, Position = UDim2.fromOffset(r:NextInteger(0, 20), r:NextInteger(4, 20)),
				Size = UDim2.fromOffset(r:NextInteger(10, 18), 2), Parent = b })
		else
			local base = lit(Color3.fromRGB(128, 140, 150), BK)
			grad(b, { base:Lerp(WHITE, 0.12), base:Lerp(BLACK, 0.3) }, 70)
			-- loose film and bags
			for _ = 1, 2 do
				local c = lit(plasticCols[r:NextInteger(1, #plasticCols)], BK)
				local film = fr({ BackgroundColor3 = c, BackgroundTransparency = 0.35, Position = UDim2.fromOffset(r:NextInteger(-4, BALE_W - 12), r:NextInteger(-2, BALE_H - 8)),
					Size = UDim2.fromOffset(r:NextInteger(8, 16), r:NextInteger(5, 9)), Rotation = r:NextInteger(-20, 20), Parent = b })
				UI.corner(2).Parent = film
			end
			-- squashed bottles with caps and labels
			for k = 1, 6 do
				local c = lit(bottleCols[r:NextInteger(1, #bottleCols)], BK)
				local bl = fr({ BackgroundColor3 = c, BackgroundTransparency = 0.08, Position = UDim2.fromOffset(r:NextInteger(-4, BALE_W - 12), r:NextInteger(-2, BALE_H - 6)),
					Size = UDim2.fromOffset(r:NextInteger(10, 15), r:NextInteger(4, 6)), Rotation = r:NextInteger(-35, 35), Parent = b })
				UI.corner(UDim.new(0.5, 0)).Parent = bl
				fr({ BackgroundColor3 = lit(plasticCols[r:NextInteger(1, #plasticCols)], BK), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, -1, 0.5, 0), Size = UDim2.fromOffset(2, 3), Parent = bl })
				if k % 3 == 0 then
					fr({ BackgroundColor3 = lit(plasticCols[r:NextInteger(1, #plasticCols)], BK), Position = UDim2.fromScale(0.3, 0), Size = UDim2.fromScale(0.35, 1), Parent = bl })
				end
			end
			-- stretch wrap: a glossy band across the bale
			local wrap = fr({ BackgroundColor3 = night and FLOOD or WHITE, Size = UDim2.fromScale(1, 1), Parent = b })
			local wk = night and 0.08 or 0
			grad(wrap, { WHITE, WHITE }, 35, { { 0, 0.88 + wk }, { 0.3, 0.8 + wk }, { 0.42, 0.58 + wk }, { 0.5, 0.82 + wk }, { 0.62, 0.72 + wk }, { 0.7, 0.9 + wk }, { 1, 0.86 + wk } })
		end
		-- strapping, with a glint where it bends over the top
		local strapCol = kind == "cardboard" and lit(Color3.fromRGB(70, 72, 76), 0.4) or lit(Color3.fromRGB(26, 40, 70), 0.4)
		for _, sx in { 0.3, 0.7 } do
			fr({ BackgroundColor3 = strapCol, BackgroundTransparency = 0.15, Position = UDim2.new(sx, 0, 0, 0), Size = UDim2.new(0, 2, 1, 0), Parent = b })
			fr({ BackgroundColor3 = RIM, BackgroundTransparency = 0.55, Position = UDim2.new(sx, 0, 0, 0), Size = UDim2.fromOffset(1, 4), Parent = b })
		end
		-- light on the top edge, shadow pressed in at the bottom
		fr({ BackgroundColor3 = RIM, BackgroundTransparency = topRow and RIM_T - 0.1 or RIM_T + 0.2, Size = UDim2.new(1, 0, 0, topRow and 2 or 1), Parent = b })
		local shade = fr({ BackgroundColor3 = BLACK, Position = UDim2.new(0, 0, 1, -7), Size = UDim2.new(1, 0, 0, 7), Parent = b })
		grad(shade, { WHITE, WHITE }, 90, { { 0, 1 }, { 1, 0.45 } })
		return b
	end

	for bi, bay in o.bays or {} do
		local lay = LAYOUT[bay.id]
		if lay then
			local stack = fr({ Name = "Bay_" .. bay.id, BackgroundTransparency = 1, Position = UDim2.fromOffset(lay.x, 246), Size = UDim2.fromOffset(BALE_W * 3, BALE_H * 3), ZIndex = 3, Parent = scene })
			-- shadow under the stack: thrown to the right by the sun, long at dusk, straight down under the floodlight
			local shOff, shW = night and 0 or (evening and 26 or 10), evening and 46 or 16
			local sh = round(fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.5, Position = UDim2.new(0, -8 + shOff, 1, -8), Size = UDim2.new(1, shW, 0, 16), Parent = stack }))
			grad(sh, { WHITE, WHITE }, 0, { { 0, 1 }, { 0.15, 0 }, { 0.8, 0 }, { 1, 1 } })
			local kind = bay.id == "cardboard" and "cardboard" or "plastic"
			local n = 0
			for row = 0, 2 do
				local count = row == 0 and 2 or 3
				for col = 0, count - 1 do
					n += 1
					local bx = col * BALE_W + (row == 0 and (bi % 2 == 1 and 0 or BALE_W) or 0)
					local topRow = row == 0 or (row == 1 and (bi % 2 == 1 and col == 2 or col == 0))
					local b = bale(stack, bx, row * BALE_H, kind, bi * 100 + n, topRow)
					if row == 2 and col + 1 == lay.target then targets[bay.id] = b end
				end
			end
			-- sign board on two posts
			local board = fr({ BackgroundColor3 = lit(Color3.fromRGB(240, 238, 228), 0.5), Position = UDim2.fromOffset(lay.x + 16, 198), Size = UDim2.fromOffset(100, 36), ZIndex = 3, Parent = scene })
			grad(board, { WHITE, Color3.fromRGB(206, 204, 196) }, 70)
			UI.stroke(lit(Color3.fromRGB(50, 50, 54), 0.4), 1.5).Parent = board
			for _, bp in { { 3, 3 }, { 94, 3 }, { 3, 30 }, { 94, 30 } } do
				round(fr({ BackgroundColor3 = lit(Color3.fromRGB(110, 110, 110), 0.4), Position = UDim2.fromOffset(bp[1], bp[2]), Size = UDim2.fromOffset(3, 3), ZIndex = 3, Parent = board }))
			end
			local drip = fr({ BackgroundColor3 = RUST, Position = UDim2.fromOffset(95, 6), Size = UDim2.fromOffset(1, 18), ZIndex = 3, Parent = board })
			grad(drip, { WHITE, WHITE }, 90, { { 0, 0.3 }, { 1, 1 } })
			UI.text({ Text = UI.upper(bay.name), FontFace = F.type, TextSize = 14, TextColor3 = lit(C.ink, 0.2), TextXAlignment = Enum.TextXAlignment.Center,
				Position = UDim2.fromOffset(0, 2), Size = UDim2.new(1, 0, 0, 16), ZIndex = 3, Parent = board })
			UI.text({ Text = UI.upper((string.gsub(bay.material, ",.*", ""))), FontFace = F.sansBold, TextSize = 12, TextColor3 = lit(kind == "cardboard" and Color3.fromRGB(128, 84, 40) or Color3.fromRGB(40, 90, 150), 0.2),
				TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 14), ZIndex = 3, Parent = board })
			for _, px in { 22, 106 } do
				local post = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(lay.x + px, 234), Size = UDim2.fromOffset(3, 14), ZIndex = 2, Parent = scene })
				grad(post, { postCol:Lerp(RIM, 0.2), postCol:Lerp(BLACK, 0.3) }, 0)
			end
			-- selection outline + tap area (the whole stack and its sign)
			local outline = fr({ BackgroundTransparency = 1, Position = UDim2.fromOffset(lay.x - 6, 192), Size = UDim2.fromOffset(BALE_W * 3 + 12, 150), Visible = false, ZIndex = 6, Parent = scene })
			UI.corner(6).Parent = outline
			UI.stroke(C.lamp, 2.5, 0.1).Parent = outline
			local hit = UI.hit({ Name = "Pick_" .. bay.id, Position = UDim2.fromOffset(lay.x - 6, 192), Size = UDim2.fromOffset(BALE_W * 3 + 12, 150), ZIndex = 12, Parent = scene })
			hits[bay.id] = hit
			stacks[bay.id] = { stack = stack, outline = outline, layout = lay }
		end
	end

	------------------------------------------------------------------ forklift and the watchman
	local fk = fr({ BackgroundTransparency = 1, Position = UDim2.fromOffset(170, 252), Size = UDim2.fromOffset(60, 56), ZIndex = 3, Parent = scene })
	local DARK = lit(Color3.fromRGB(46, 46, 50), 0.4)
	local fkShadow = round(fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.45, Position = UDim2.fromOffset(-10, 49), Size = UDim2.fromOffset(76, 8), ZIndex = 3, Parent = fk }))
	grad(fkShadow, { WHITE, WHITE }, 0, FADE_X)
	-- mast rails, chain and carriage
	for _, mx in { 5, 10 } do
		local rail = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(mx, 0), Size = UDim2.fromOffset(3, 48), ZIndex = 3, Parent = fk })
		grad(rail, { DARK:Lerp(RIM, 0.25), DARK:Lerp(BLACK, 0.3) }, 0)
	end
	for _, cy in { 6, 24 } do fr({ BackgroundColor3 = DARK, Position = UDim2.fromOffset(5, cy), Size = UDim2.fromOffset(8, 2), ZIndex = 3, Parent = fk }) end
	fr({ BackgroundColor3 = lit(Color3.fromRGB(120, 120, 120), 0.4), BackgroundTransparency = 0.3, Position = UDim2.fromOffset(9, 2), Size = UDim2.fromOffset(1, 40), ZIndex = 3, Parent = fk })
	local carriage = fr({ BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 30), Size = UDim2.fromOffset(6, 14), ZIndex = 3, Parent = fk })
	UI.stroke(DARK, 1.5).Parent = carriage
	local fork = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(-10, 44), Size = UDim2.fromOffset(22, 3), ZIndex = 3, Parent = fk })
	grad(fork, { DARK:Lerp(RIM, 0.3), DARK })
	-- overhead guard
	for _, gx in { 22, 47 } do
		fr({ BackgroundColor3 = DARK, Position = UDim2.fromOffset(gx, 4), Size = UDim2.fromOffset(2, 24), ZIndex = 3, Parent = fk })
	end
	fr({ BackgroundColor3 = DARK, Position = UDim2.fromOffset(20, 2), Size = UDim2.fromOffset(31, 3), ZIndex = 3, Parent = fk })
	fr({ BackgroundColor3 = RIM, BackgroundTransparency = RIM_T, Position = UDim2.fromOffset(20, 2), Size = UDim2.fromOffset(31, 1), ZIndex = 3, Parent = fk })
	-- seat and steering wheel
	local seat = fr({ BackgroundColor3 = lit(Color3.fromRGB(30, 30, 32), 0.3), Position = UDim2.fromOffset(36, 14), Size = UDim2.fromOffset(7, 13), ZIndex = 3, Parent = fk })
	UI.corner(2).Parent = seat
	bar(fk, 26, 26, 30, 16, 2, DARK, 0, 3)
	bar(fk, 26, 15, 33, 17, 2, DARK, 0, 3)
	-- body and counterweight
	local ORANGE = lit(Color3.fromRGB(236, 154, 44), 0.6)
	local body = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(14, 26), Size = UDim2.fromOffset(40, 20), ZIndex = 3, Parent = fk })
	UI.corner(4).Parent = body
	grad(body, { { 0, ORANGE:Lerp(RIM, 0.25) }, { 0.45, ORANGE }, { 1, ORANGE:Lerp(BLACK, 0.35) } })
	local cw = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(44, 22), Size = UDim2.fromOffset(14, 24), ZIndex = 3, Parent = fk })
	UI.corner(6).Parent = cw
	grad(cw, { ORANGE:Lerp(BLACK, 0.1), ORANGE:Lerp(BLACK, 0.45) }, 20)
	fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.6, Position = UDim2.fromOffset(16, 34), Size = UDim2.fromOffset(28, 1), ZIndex = 3, Parent = fk })
	fr({ BackgroundColor3 = RIM, BackgroundTransparency = RIM_T, Position = UDim2.fromOffset(17, 26), Size = UDim2.fromOffset(34, 1), ZIndex = 3, Parent = fk })
	-- headlight on the front post
	local head = round(fr({ BackgroundColor3 = dusk and Color3.fromRGB(255, 246, 210) or lit(Color3.fromRGB(220, 220, 210), 0.4), Position = UDim2.fromOffset(17, 9), Size = UDim2.fromOffset(4, 4), ZIndex = 3, Parent = fk }))
	if night then glow(fk, 19, 11, FLOOD, 2, 8, 0.8, 3) end
	-- wheels: tyres, hubs and a glint
	for _, wh in { { 15, 37, 15 }, { 42, 40, 12 } } do
		local tyre = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(wh[1], wh[2]), Size = UDim2.fromOffset(wh[3], wh[3]), ZIndex = 3, Parent = fk }))
		grad(tyre, { lit(Color3.fromRGB(56, 56, 58), 0.3), lit(Color3.fromRGB(14, 14, 16), 0.3) }, 60)
		round(fr({ BackgroundColor3 = lit(Color3.fromRGB(150, 150, 146), 0.4), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.42, 0.42), ZIndex = 3, Parent = tyre }))
	end
	-- warning beacon on the roof, turning at night
	local beacon = round(fr({ BackgroundColor3 = lit(Color3.fromRGB(255, 150, 40), 0.3), Position = UDim2.fromOffset(44, -2), Size = UDim2.fromOffset(5, 4), ZIndex = 3, Parent = fk }), UDim.new(0.4, 0))
	if dusk then
		local bg = round(fr({ BackgroundColor3 = Color3.fromRGB(255, 160, 50), BackgroundTransparency = 0.55, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(14, 14), ZIndex = 3, Parent = beacon }))
		loop(bg, 0.6, { BackgroundTransparency = 1 })
	end
	local _head = head

	-- watchman: a small figure with a torch. The beam shows where he is looking.
	local WX, WY = 214, 262
	local man = fr({ BackgroundTransparency = 1, Position = UDim2.fromOffset(WX - 10, WY - 12), Size = UDim2.fromOffset(20, 50), ZIndex = 4, Parent = scene })
	local manShadow = round(fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.45, Position = UDim2.fromOffset(-4, 45), Size = UDim2.fromOffset(28, 6), ZIndex = 4, Parent = man }))
	grad(manShadow, { WHITE, WHITE }, 0, FADE_X)
	local TROUSER = lit(Color3.fromRGB(40, 44, 54), 0.5)
	for _, lgx in { 5, 11 } do
		local leg = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(lgx, 33), Size = UDim2.fromOffset(4, 14), ZIndex = 4, Parent = man })
		grad(leg, { TROUSER:Lerp(RIM, 0.12), TROUSER:Lerp(BLACK, 0.3) }, 0)
		fr({ BackgroundColor3 = lit(Color3.fromRGB(20, 20, 22), 0.3), Position = UDim2.fromOffset(lgx - 1, 46), Size = UDim2.fromOffset(6, 3), ZIndex = 4, Parent = man })
	end
	local VEST = lit(Color3.fromRGB(226, 206, 60), 0.5)
	local STRIPE = lit(Color3.fromRGB(236, 236, 230), night and 0.25 or 0.4)
	for _, ax in { 1, 15 } do
		local arm = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(ax, 15), Size = UDim2.fromOffset(4, 15), ZIndex = 4, Parent = man })
		UI.corner(2).Parent = arm
		grad(arm, { VEST:Lerp(BLACK, 0.12), VEST:Lerp(BLACK, 0.4) }, 0)
		fr({ BackgroundColor3 = STRIPE, Position = UDim2.fromOffset(0, 9), Size = UDim2.new(1, 0, 0, 2), ZIndex = 4, Parent = arm })
	end
	local mBody = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(4, 14), Size = UDim2.fromOffset(12, 22), ZIndex = 4, Parent = man })
	UI.corner(4).Parent = mBody
	grad(mBody, { { 0, VEST:Lerp(RIM, 0.2) }, { 0.5, VEST }, { 1, VEST:Lerp(BLACK, 0.3) } }, 0)
	fr({ BackgroundColor3 = STRIPE, Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 3), ZIndex = 4, Parent = mBody }) -- reflective stripes
	fr({ BackgroundColor3 = STRIPE, Position = UDim2.fromOffset(0, 15), Size = UDim2.new(1, 0, 0, 2), ZIndex = 4, Parent = mBody })
	fr({ BackgroundColor3 = lit(Color3.fromRGB(150, 140, 40), 0.5), Position = UDim2.fromOffset(5, 0), Size = UDim2.new(0, 1, 1, 0), ZIndex = 4, Parent = mBody }) -- zip
	fr({ BackgroundColor3 = lit(Color3.fromRGB(30, 30, 34), 0.3), Position = UDim2.fromOffset(8, 2), Size = UDim2.fromOffset(2, 5), ZIndex = 4, Parent = mBody }) -- radio
	fr({ BackgroundColor3 = lit(Color3.fromRGB(30, 30, 34), 0.3), Position = UDim2.fromOffset(9, -3), Size = UDim2.fromOffset(1, 5), ZIndex = 4, Parent = mBody })
	-- the torch, held at chest height
	local torch = fr({ BackgroundColor3 = lit(Color3.fromRGB(30, 30, 34), 0.3), Position = UDim2.fromOffset(8, 21), Size = UDim2.fromOffset(6, 3), ZIndex = 4, Parent = man })
	UI.corner(1).Parent = torch
	if night then
		round(fr({ BackgroundColor3 = Color3.fromRGB(255, 248, 214), Position = UDim2.new(1, -2, 0, 0), Size = UDim2.fromOffset(3, 3), ZIndex = 4, Parent = torch }))
	end
	local mHead = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(4, 2), Size = UDim2.fromOffset(12, 12), ZIndex = 4, Parent = man }))
	grad(mHead, { lit(Color3.fromRGB(240, 208, 182), 0.5), lit(Color3.fromRGB(206, 168, 142), 0.5) }, 0)
	local helmet = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(-1, -2), Size = UDim2.new(1, 2, 0, 7), ZIndex = 4, Parent = mHead })
	UI.corner(4).Parent = helmet
	grad(helmet, { lit(Color3.fromRGB(250, 250, 246), 0.4), lit(Color3.fromRGB(196, 198, 196), 0.4) }, 30)
	local brim = fr({ BackgroundColor3 = lit(Color3.fromRGB(240, 240, 236), 0.4), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, -2, 0, 4), Size = UDim2.fromOffset(6, 2), ZIndex = 4, Parent = mHead })
	-- his eye: on the side he faces (it turns with the brim)
	local eye = fr({ BackgroundColor3 = lit(Color3.fromRGB(30, 24, 22), 0.2), Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(2, 2), ZIndex = 4, Parent = mHead })
	-- a little floodlight on his helmet and shoulder
	if night then
		fr({ BackgroundColor3 = FLOOD, BackgroundTransparency = 0.4, Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 1), ZIndex = 4, Parent = helmet })
	end

	-- At night he carries a torch (warm beam). In daylight a torch makes no sense, so his line of
	-- sight is shown as a stealth-game vision cone that turns amber -> orange -> red as he looks your way.
	local SIGHT = { away = Color3.fromRGB(240, 196, 70), turning = Color3.fromRGB(240, 130, 40), watching = Color3.fromRGB(226, 44, 40) }
	local SIGHT_T = night and { away = 0.25, turning = 0.2, watching = 0.05 } or { away = 0.62, turning = 0.5, watching = 0.35 }
	local beamCol = night and Color3.fromRGB(255, 236, 170) or SIGHT.away
	local cones = {}
	-- Rotation turns a frame round its centre, so the beam is the right half of a pivot
	-- frame centred on the torch: turning the pivot swings the beam round the watchman.
	local BEAM = 180
	local beam = UI.new("CanvasGroup", { Name = "Beam", BackgroundTransparency = 1, GroupTransparency = SIGHT_T.away, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(WX, WY + 10), Size = UDim2.fromOffset(BEAM * 2, 64), Rotation = -28, ZIndex = 5, Parent = scene })
	for i = 1, 5 do
		local cone = fr({ BackgroundColor3 = beamCol, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(i / 10, 0, 0.16 + i * 0.16, 0), Parent = beam })
		table.insert(cones, cone)
		UI.corner(UDim.new(0.5, 0)).Parent = cone
		grad(cone, { WHITE, WHITE }, 0, { { 0, 0.55 }, { 1, 1 } })
	end
	local AWAY, WATCH = -28, 148
	local watchState = "away"
	-- "?" while he turns, "!" when he looks your way
	local mark = UI.text({ Name = "Mark", Text = "", FontFace = F.handBold, TextSize = 32, TextColor3 = SIGHT.watching, TextStrokeTransparency = 0.2,
		TextStrokeColor3 = Color3.fromRGB(20, 18, 16), TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(WX + 2, WY - 12), Size = UDim2.fromOffset(32, 34), ZIndex = 9, Parent = scene })
	local function tint(state, time)
		if night then return end
		for _, c in cones do UI.tween(c, time, { BackgroundColor3 = SIGHT[state] }) end
	end

	------------------------------------------------------------------ you
	-- a figure in a dark hooded coat, a little rim light on the side facing the lamps
	local you = fr({ Name = "You", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(30, 394), Size = UDim2.fromOffset(22, 40), ZIndex = 7, Parent = scene })
	local SIL = C.silhouette
	local COAT = SIL:Lerp(Color3.fromRGB(60, 66, 84), night and 0.35 or 0.5)
	local EDGE = night and Color3.fromRGB(170, 180, 214) or (evening and Color3.fromRGB(255, 186, 130) or Color3.fromRGB(180, 188, 210))
	local yShadow = round(fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.4, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.fromOffset(28, 6), ZIndex = 7, Parent = you }))
	grad(yShadow, { WHITE, WHITE }, 0, FADE_X)
	local yBody = fr({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(18, 26), ZIndex = 7, Parent = you })
	for _, lg in { { 0.14, 0.34 }, { 0.54, 0.34 } } do
		local leg = fr({ BackgroundColor3 = SIL, Position = UDim2.fromScale(lg[1], 0.55), Size = UDim2.fromScale(lg[2], 0.45), ZIndex = 7, Parent = yBody })
		UI.corner(2).Parent = leg
	end
	local coat = fr({ BackgroundColor3 = WHITE, Size = UDim2.fromScale(1, 0.68), ZIndex = 7, Parent = yBody })
	UI.corner(UDim.new(0.35, 0)).Parent = coat
	grad(coat, { COAT, SIL }, 0)
	UI.stroke(EDGE, 1, night and 0.6 or 0.8).Parent = coat
	-- the bag on your back, and an arm reaching forward
	local bag = fr({ BackgroundColor3 = SIL:Lerp(Color3.fromRGB(70, 60, 50), 0.4), Position = UDim2.fromScale(-0.16, 0.08), Size = UDim2.fromScale(0.36, 0.46), ZIndex = 7, Parent = yBody })
	UI.corner(3).Parent = bag
	local yArm = fr({ BackgroundColor3 = COAT, Position = UDim2.fromScale(0.62, 0.12), Size = UDim2.fromScale(0.26, 0.5), Rotation = -18, ZIndex = 7, Parent = yBody })
	UI.corner(UDim.new(0.5, 0)).Parent = yArm
	local rimC = fr({ BackgroundColor3 = EDGE, BackgroundTransparency = night and 0.35 or 0.55, Position = UDim2.fromScale(0.08, 0.06), Size = UDim2.new(0.8, 0, 0, 1), ZIndex = 7, Parent = yBody })
	grad(rimC, { WHITE, WHITE }, 0, FADE_X)
	local yHead = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24), Size = UDim2.fromOffset(15, 16), ZIndex = 7, Parent = you }), UDim.new(0.45, 0))
	grad(yHead, { COAT, SIL }, 0)
	-- the face inside the hood, turned towards the piles
	local face = round(fr({ BackgroundColor3 = SIL:Lerp(Color3.fromRGB(120, 100, 90), night and 0.3 or 0.45), Position = UDim2.fromOffset(8, 5), Size = UDim2.fromOffset(6, 8), ZIndex = 7, Parent = yHead }), UDim.new(0.4, 0))
	UI.stroke(EDGE, 1, night and 0.6 or 0.8).Parent = yHead
	local _face = face

	------------------------------------------------------------------ props in front: crates you hide behind, a drum
	local WOOD = { lit(Color3.fromRGB(140, 104, 64), 0.8), lit(Color3.fromRGB(122, 88, 54), 0.8), lit(Color3.fromRGB(150, 112, 70), 0.8), lit(Color3.fromRGB(112, 82, 50), 0.8) }
	local GRAIN = lit(Color3.fromRGB(60, 40, 24), 0.7)
	for ci, c in { { -8, 372, 62, 60 }, { 40, 396, 46, 40 } } do
		local cr = Random.new(500 + ci)
		local shadow = round(fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.4, Position = UDim2.fromOffset(c[1] - 4, c[2] + c[4] - 6), Size = UDim2.fromOffset(c[3] + 16, 10), ZIndex = 8, Parent = scene }))
		grad(shadow, { WHITE, WHITE }, 0, FADE_X)
		local crate = fr({ BackgroundColor3 = WHITE, ClipsDescendants = true, Position = UDim2.fromOffset(c[1], c[2]), Size = UDim2.fromOffset(c[3], c[4]), ZIndex = 8, Parent = scene })
		grad(crate, { lit(Color3.fromRGB(128, 96, 60), 0.8), lit(Color3.fromRGB(72, 52, 32), 0.82) })
		UI.stroke(lit(Color3.fromRGB(46, 34, 22), 0.6), 2).Parent = crate
		-- planks, each a slightly different board, with grain and the odd knot
		local planks = 4
		local ph = c[4] / planks
		for k = 0, planks - 1 do
			local plank = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(0, math.floor(k * ph)), Size = UDim2.new(1, 0, 0, math.ceil(ph) - 2), ZIndex = 8, Parent = crate })
			local wc = WOOD[cr:NextInteger(1, #WOOD)]
			grad(plank, { { 0, wc:Lerp(RIM, 0.12) }, { 0.6, wc }, { 1, wc:Lerp(BLACK, 0.3) } }, 0)
			for _ = 1, 3 do
				local gy = cr:NextInteger(2, math.max(3, math.floor(ph) - 4))
				fr({ BackgroundColor3 = GRAIN, BackgroundTransparency = cr:NextNumber(0.55, 0.8), Position = UDim2.fromOffset(cr:NextInteger(-10, 20), gy),
					Size = UDim2.fromOffset(cr:NextInteger(24, 50), 1), Rotation = cr:NextNumber(-2, 2), ZIndex = 8, Parent = plank })
			end
			if cr:NextNumber() < 0.5 then
				local knot = round(fr({ BackgroundTransparency = 1, Position = UDim2.fromOffset(cr:NextInteger(6, c[3] - 14), cr:NextInteger(2, math.max(3, math.floor(ph) - 8))), Size = UDim2.fromOffset(6, 4), ZIndex = 8, Parent = plank }))
				UI.stroke(GRAIN, 1, 0.4).Parent = knot
			end
		end
		-- corner battens with nails, and a diagonal brace
		bar(crate, 6, c[4] - 4, c[3] - 6, 4, 6, lit(Color3.fromRGB(132, 98, 62), 0.8), 0, 8)
		for _, bx in { 0, c[3] - 7 } do
			local bat = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(bx, 0), Size = UDim2.new(0, 7, 1, 0), ZIndex = 8, Parent = crate })
			grad(bat, { lit(Color3.fromRGB(150, 114, 72), 0.8), lit(Color3.fromRGB(96, 70, 42), 0.8) }, 0)
			for _, ny in { 4, c[4] - 7 } do
				round(fr({ BackgroundColor3 = lit(Color3.fromRGB(40, 36, 34), 0.5), Position = UDim2.fromOffset(2, ny), Size = UDim2.fromOffset(2, 2), ZIndex = 8, Parent = bat }))
			end
		end
		fr({ BackgroundColor3 = RIM, BackgroundTransparency = RIM_T + 0.1, Size = UDim2.new(1, 0, 0, 2), ZIndex = 8, Parent = crate })
	end
	-- a blue plastic drum at the right edge
	local drum = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(360, 366), Size = UDim2.fromOffset(46, 66), ZIndex = 8, Parent = scene })
	UI.corner(8).Parent = drum
	local BLUE = lit(Color3.fromRGB(40, 92, 170), 0.8)
	grad(drum, { { 0, BLUE:Lerp(BLACK, 0.2) }, { 0.28, BLUE:Lerp(RIM, 0.25) }, { 0.6, BLUE }, { 1, BLUE:Lerp(BLACK, 0.55) } }, 0)
	for _, ry in { 18, 44 } do
		fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.6, Position = UDim2.fromOffset(0, ry), Size = UDim2.new(1, 0, 0, 2), ZIndex = 8, Parent = drum })
		fr({ BackgroundColor3 = WHITE, BackgroundTransparency = 0.82, Position = UDim2.fromOffset(0, ry + 2), Size = UDim2.new(1, 0, 0, 1), ZIndex = 8, Parent = drum })
	end
	local lid = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(0, -4), Size = UDim2.new(1, 0, 0, 9), ZIndex = 8, Parent = drum }))
	grad(lid, { BLUE:Lerp(RIM, 0.35), BLUE:Lerp(BLACK, 0.1) })
	round(fr({ BackgroundColor3 = BLUE:Lerp(BLACK, 0.4), Position = UDim2.fromOffset(8, -2), Size = UDim2.fromOffset(6, 3), ZIndex = 8, Parent = drum }))
	local label = fr({ BackgroundColor3 = lit(Color3.fromRGB(236, 232, 222), 0.75), Position = UDim2.fromOffset(10, 24), Size = UDim2.fromOffset(16, 14), ZIndex = 8, Parent = drum })
	fr({ BackgroundColor3 = lit(Color3.fromRGB(226, 120, 40), 0.7), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(7, 7), Rotation = 45, ZIndex = 8, Parent = label })
	local drumShadow = round(fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.4, Position = UDim2.fromOffset(350, 424), Size = UDim2.fromOffset(60, 10), ZIndex = 7, Parent = scene }))
	grad(drumShadow, { WHITE, WHITE }, 0, FADE_X)

	------------------------------------------------------------------ tag, LED, alarm flash, vignette
	local tag = fr({ Name = "Tag", BackgroundColor3 = Color3.fromRGB(246, 242, 228), Visible = false, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(84, 24), Rotation = -5, ZIndex = 10, Parent = scene })
	UI.corner(3).Parent = tag
	UI.stroke(C.ink, 1.5, 0.2).Parent = tag
	local tagHole = round(fr({ BackgroundColor3 = C.inkSoft, Position = UDim2.fromOffset(4, 9), Size = UDim2.fromOffset(6, 6), ZIndex = 10, Parent = tag }))
	local tagText = UI.text({ Text = "", FontFace = F.mono, TextSize = 15, TextColor3 = C.ink, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center,
		Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -12, 1, 0), ZIndex = 10, Parent = tag })
	local _hole = tagHole
	local led = round(fr({ Name = "Led", BackgroundColor3 = Color3.fromRGB(110, 255, 140), Visible = false, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(6, 6), ZIndex = 10, Parent = scene }))
	local ledGlow = round(fr({ BackgroundColor3 = Color3.fromRGB(110, 255, 140), BackgroundTransparency = 0.7, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(18, 18), ZIndex = 10, Parent = led }))
	loop(ledGlow, 0.7, { BackgroundTransparency = 1 })

	local flash = fr({ BackgroundColor3 = night and Color3.fromRGB(255, 236, 170) or Color3.fromRGB(226, 44, 40), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 11, Parent = scene })

	for _, v in { { UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 70), 90 }, { UDim2.new(0, 0, 1, -90), UDim2.new(1, 0, 0, 90), 270 },
		{ UDim2.new(0, 0, 0, 0), UDim2.new(0, 60, 1, 0), 0 }, { UDim2.new(1, -60, 0, 0), UDim2.new(0, 60, 1, 0), 180 } } do
		local vg = fr({ BackgroundColor3 = BLACK, Position = v[1], Size = v[2], ZIndex = 9, Parent = scene })
		grad(vg, { WHITE, WHITE }, v[3], { { 0, night and 0.35 or 0.6 }, { 1, 1 } })
	end

	------------------------------------------------------------------ api
	local api = { scene = scene, hits = hits }
	local selected

	local function targetPoint()
		local s = selected and stacks[selected]
		if not s then return Vector2.new(200, 330) end
		local lay = s.layout
		return Vector2.new(lay.x + (lay.target - 0.5) * BALE_W, 246 + BALE_H * 2.5)
	end

	-- choose a bay: outline it, dim the other one a little
	function api.select(bayId)
		selected = bayId
		for id, s in stacks do
			s.outline.Visible = id == bayId
		end
	end

	-- 0 = behind the crates, 1 = crouching at the bale
	function api.setPlayer(t)
		local s = selected and stacks[selected]
		local path = s and s.layout.path or LAYOUT.plastic.path
		t = math.clamp(t, 0, 1)
		local a, b, k
		if t < 0.6 then
			a, b, k = path[1], path[2], t / 0.6
		else
			a, b, k = path[2], path[3], (t - 0.6) / 0.4
		end
		local p = a:Lerp(b, k)
		you.Position = UDim2.fromOffset(p.X, p.Y)
		-- crouch lower as you reach the stack (the head stays on the shoulders)
		local bodyH = t > 0.92 and 18 or 26
		yBody.Size = UDim2.fromOffset(18, bodyH)
		yHead.Position = UDim2.new(0.5, 0, 1, 2 - bodyH)
		yArm.Rotation = t > 0.92 and -60 or -18
		you.ZIndex = 7
	end

	-- "away" | "turning" | "watching"
	function api.setWatch(state)
		if state == watchState then return end
		watchState = state
		tint(state, state == "watching" and 0.25 or 0.45)
		if state == "away" then
			mark.Text = ""
			UI.tween(beam, 0.45, { Rotation = AWAY, GroupTransparency = SIGHT_T.away })
			brim.AnchorPoint = Vector2.new(0, 0.5)
			brim.Position = UDim2.new(1, -2, 0, 4)
			eye.Position = UDim2.fromOffset(8, 6)
		elseif state == "turning" then
			mark.Text = "?"
			mark.TextColor3 = SIGHT.turning
			UI.tween(beam, 0.55, { Rotation = 60, GroupTransparency = SIGHT_T.turning }, Enum.EasingStyle.Sine)
		else
			mark.Text = "!"
			mark.TextColor3 = SIGHT.watching
			UI.tween(beam, 0.25, { Rotation = WATCH, GroupTransparency = SIGHT_T.watching })
			brim.AnchorPoint = Vector2.new(1, 0.5)
			brim.Position = UDim2.new(0, 2, 0, 4)
			eye.Position = UDim2.fromOffset(2, 6)
		end
	end

	-- spotted: a flash of torchlight and a shake
	function api.caught()
		flash.BackgroundTransparency = night and 0.45 or 0.6
		UI.tween(flash, 0.5, { BackgroundTransparency = 1 })
		UI.shake(you, 5)
	end

	-- the paper tag on the bale you are working on
	function api.showTag(text)
		local p = targetPoint()
		tagText.Text = text or ""
		tag.Position = UDim2.fromOffset(math.clamp(p.X + 6, 46, W - 46), p.Y + 18)
		tag.Visible = text ~= nil and text ~= ""
	end

	-- the tracker's green light, deep in the bale
	function api.setLed(on)
		local p = targetPoint()
		led.Position = UDim2.fromOffset(p.X, p.Y)
		led.Visible = on == true
	end

	api.setPlayer(0)
	return api
end

return YardScene
