-- Three months later: an illustration (river or forest), the case's meters, what happened
-- to the people and a checklist of what changed in town because of your decisions.
-- (Each outcome matches one UN SDG target; the mapping is documented in the README, not shown in the game.)
local TweenService = game:GetService("TweenService")
local Progress = require(script.Parent.Parent.Systems.Progress)
local Score = require(script.Parent.Parent.Systems.Score)

local Ending = {}

local MURKY = Color3.fromRGB(122, 112, 74)
local CLEAR = Color3.fromRGB(78, 140, 186)

-- Case 01 fallbacks (the case data can give Case.ending.meters / Case.ending.outcomes instead)
local DEFAULT_METERS = {
	{ key = "river", label = "River" }, { key = "justice", label = "Justice" },
	{ key = "safety", label = "Safety" }, { key = "trust", label = "Trust" },
}
-- outcome label, how to reach it, SDG target it represents (internal only)
local OUTCOMES = {
	{ sdg = "6.3", label = "Night discharges stopped", how = "Find where the pollution comes from and send it to the State Environmental Service — and win the vote." },
	{ sdg = "6.3b", label = "Less pollution reaching the sea", how = "Prove the pollution starts at the plant's pipe and stop the permit." },
	{ sdg = "6.6", label = "The river is recovering", how = "Show the river is healthy above the plant, and stop the permit." },
	{ sdg = "3.9", label = "Families kept safe", how = "Warn people clearly not to swim, and send the case to the Health Inspectorate." },
	{ sdg = "12.8", label = "Residents got clear information", how = "Tell residents what you found and what to do — calmly and precisely." },
	{ sdg = "12.6", label = "Greenwashing exposed", how = "Find the empty 'green' promises in the plant's brochure." },
	{ sdg = "16.5", label = "Corruption reported, bribe refused", how = "Follow the money, refuse the bribe and send the conflict of interest to KNAB." },
	{ sdg = "16.6", label = "Rushed permit exposed", how = "Show how fast the permit was approved and who signed the lab summary." },
	{ sdg = "16.3", label = "Nobody accused without evidence", how = "Don't draw links the documents don't prove, and don't leak rumours to the press." },
	{ sdg = "16.10", label = "Whistleblower kept safe", how = "Use Anna's hidden lab sheet — and keep her name out of it." },
	{ sdg = "16.7", label = "The town decided together", how = "Win the room's trust at the hearing and make updates reach everyone." },
}

------------------------------------------------------------------------
-- Illustrations (600 x 110 band). Each returns the colour used for "place" cards.
------------------------------------------------------------------------
local ART = {}

function ART.river(UI, band, m)
	-- Painted river view, sun from the upper left. Water colour, clarity, fish, algae and the
	-- plant's smoke all follow the river meter (0 = murky and dead, 100 = clear and full of life).
	local value = tonumber(m.river) or 50
	local t = math.clamp(value / 100, 0, 1)
	local bad = 1 - t
	local W, H, HZ = 600, 110, 46
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
	local rgb = Color3.fromRGB
	local rng = Random.new(2)
	local function fr(p)
		p.Parent = p.Parent or band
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
	local FADE_X = { { 0, 1 }, { 0.25, 0 }, { 0.75, 0 }, { 1, 1 } }
	local function loop(obj, time, props, delay)
		TweenService:Create(obj, TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, delay or 0), props):Play()
	end
	local function drift(obj, time, props, delay)
		TweenService:Create(obj, TweenInfo.new(time, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, false, delay or 0), props):Play()
	end

	local waterColor = MURKY:Lerp(CLEAR, t)
	band.BackgroundColor3 = rgb(196, 210, 214)

	------------------------------------------------------------ sky
	local skyTop = rgb(150, 150, 136):Lerp(rgb(92, 146, 198), t)
	local skyLow = rgb(218, 204, 164):Lerp(rgb(226, 236, 234), t)
	local sky = box(0, 0, W, HZ + 2, WHITE)
	grad(sky, { { 0, skyTop }, { 0.7, skyTop:Lerp(skyLow, 0.6) }, { 1, skyLow } })
	local sunX, sunY = 66, 16
	local sunCol = rgb(255, 236, 196):Lerp(rgb(255, 248, 226), t)
	for i = 8, 1, -1 do
		round(fr({ BackgroundColor3 = sunCol, BackgroundTransparency = 0.955 - t * 0.015, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(sunX, sunY), Size = UDim2.fromOffset(14 + i * 9, 14 + i * 9) }))
	end
	local disc = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(sunX, sunY), Size = UDim2.fromOffset(16, 16) }))
	grad(disc, { sunCol:Lerp(WHITE, 0.5), sunCol }, 45)
	disc.BackgroundTransparency = bad * 0.35
	-- clouds drifting slowly
	for i, c in { { 150, 4, 1.0 }, { 380, 10, 0.8 }, { 520, 2, 0.7 } } do
		local cg = UI.new("CanvasGroup", { BackgroundTransparency = 1, GroupTransparency = 0.15 + i * 0.08, Position = UDim2.fromOffset(c[1], c[2]),
			Size = UDim2.fromOffset(90 * c[3], 26 * c[3]), Parent = band })
		local top, bottom = WHITE:Lerp(rgb(226, 214, 190), bad * 0.6), rgb(196, 206, 222):Lerp(rgb(170, 160, 140), bad * 0.7)
		for _, b in { { 0, 12, 34, 13 }, { 14, 4, 30, 20 }, { 34, 0, 34, 24 }, { 58, 7, 30, 18 }, { 6, 15, 76, 11 } } do
			local p = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(b[1] * c[3], b[2] * c[3]), Size = UDim2.fromOffset(b[3] * c[3], b[4] * c[3]), Parent = cg }))
			grad(p, { top, bottom })
		end
		if i < 3 then drift(cg, 70 + i * 30, { Position = cg.Position + UDim2.fromOffset(80, 0) }) end
	end
	-- birds when the river is alive
	if t > 0.55 then
		for i = 1, math.floor((t - 0.45) * 8) do
			local bird = fr({ BackgroundTransparency = 1, Position = UDim2.fromOffset(110 + i * 22 + rng:NextInteger(-6, 6), 8 + rng:NextInteger(0, 10)), Size = UDim2.fromOffset(10, 5) })
			fr({ BackgroundColor3 = rgb(60, 66, 76), Position = UDim2.fromOffset(0, 2), Size = UDim2.fromOffset(6, 1.5), Rotation = 24, Parent = bird })
			fr({ BackgroundColor3 = rgb(60, 66, 76), Position = UDim2.fromOffset(4.5, 2), Size = UDim2.fromOffset(6, 1.5), Rotation = -24, Parent = bird })
			if i == 1 then loop(bird, 5, { Position = bird.Position + UDim2.fromOffset(30, -3) }) end
		end
	end

	------------------------------------------------------------ distance
	-- hazy hills, then a dark tree line on the far bank
	for layer = 1, 2 do
		local col = rgb(96, 120, 108):Lerp(skyLow, layer == 1 and 0.6 or 0.38)
		local x = -40
		while x < W + 20 do
			local w = rng:NextInteger(110, 180)
			local h = rng:NextInteger(18, 26) - layer * 3
			local hill = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(x, HZ - 8 - h * 0.5 + layer * 3), Size = UDim2.fromOffset(w, h) }))
			grad(hill, { col:Lerp(WHITE, 0.06), col })
			x += math.floor(w * 0.6)
		end
	end
	-- the plant on the far bank: halls, a silo and two banded chimneys
	local wallA, wallB = rgb(150, 154, 160):Lerp(skyLow, 0.25), rgb(98, 102, 110):Lerp(skyLow, 0.2)
	local hall = box(176, HZ - 18, 64, 16, WHITE)
	grad(hall, { wallA, wallB }, 0)
	box(174, HZ - 20, 68, 3, rgb(176, 178, 182):Lerp(skyLow, 0.2))
	local side = box(150, HZ - 12, 28, 10, WHITE)
	grad(side, { wallA:Lerp(wallB, 0.4), wallB }, 0)
	local silo = round(box(244, HZ - 26, 12, 24, WHITE), UDim.new(0, 4))
	grad(silo, { { 0, wallB }, { 0.4, wallA:Lerp(WHITE, 0.1) }, { 1, wallB } }, 0)
	for c = 0, 6 do
		box(182 + c * 8, HZ - 13, 4, 4, rgb(70, 78, 90):Lerp(skyLow, 0.2))
	end
	for _, ch in { { 212, HZ - 38, 6 }, { 226, HZ - 32, 5 } } do
		local chim = box(ch[1], ch[2], ch[3], HZ - 18 - ch[2], WHITE)
		grad(chim, { { 0, wallB }, { 0.4, wallA }, { 1, wallB } }, 0)
		for k = 0, 1 do box(ch[1], ch[2] + 2 + k * 5, ch[3], 2, rgb(180, 70, 60):Lerp(skyLow, 0.2)) end
		-- smoke: heavy and brown when the river is bad, a thin pale wisp when it is clean
		local smoke = UI.new("CanvasGroup", { BackgroundTransparency = 1, GroupTransparency = 0.25 + t * 0.55,
			Position = UDim2.fromOffset(ch[1] - 4, 0), Size = UDim2.fromOffset(130, ch[2] + 4), Parent = band })
		local sc = rgb(120, 112, 100):Lerp(rgb(232, 232, 228), t)
		for k = 1, 6 do
			local s = (6 + k * 3) * (0.6 + bad * 0.6)
			local p = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(6 + k * k * 2.6, ch[2] - k * 2.2),
				Size = UDim2.fromOffset(s * 1.5, s), Parent = smoke }))
			grad(p, { sc:Lerp(WHITE, 0.15), sc:Lerp(BLACK, 0.12) })
			if k % 2 == 0 then loop(p, 2.6 + k * 0.5, { Position = p.Position + UDim2.fromOffset(5, -2), Size = p.Size + UDim2.fromOffset(4, 2) }) end
		end
	end
	-- a few houses of the town on the far bank
	for i = 0, 5 do
		local hx = 300 + i * 26 + rng:NextInteger(-4, 4)
		local hw, hh = rng:NextInteger(14, 18), rng:NextInteger(8, 11)
		local roof = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 45, Position = UDim2.fromOffset(hx + hw / 2, HZ - 4 - hh),
			Size = UDim2.fromOffset(hw * 0.7, hw * 0.7) })
		grad(roof, { rgb(178, 96, 78):Lerp(skyLow, 0.25), rgb(124, 66, 56):Lerp(skyLow, 0.2) }, 45)
		local wall = box(hx, HZ - 4 - hh, hw, hh, WHITE)
		grad(wall, { rgb(226, 216, 196):Lerp(skyLow, 0.2), rgb(176, 166, 150):Lerp(skyLow, 0.2) }, 0)
		box(hx + hw * 0.35, HZ - 2 - hh * 0.75, 4, 4, rgb(80, 90, 104))
	end
	-- far tree line, lit from the left
	local greens = { rgb(70, 104, 70), rgb(82, 116, 74), rgb(60, 92, 62) }
	local x = -10
	while x < W + 10 do
		local s = rng:NextInteger(12, 20)
		if x < 140 or x > 266 then
			local col = greens[rng:NextInteger(1, 3)]:Lerp(rgb(110, 104, 70), bad * 0.4):Lerp(skyLow, 0.18)
			for _, b in { { 0, 0.35, 1, 0.7 }, { 0.15, 0.05, 0.7, 0.7 } } do
				local blob = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(x + s * b[1], HZ - 2 - s + s * b[2]), Size = UDim2.fromOffset(s * b[3], s * b[4]) }))
				grad(blob, { col:Lerp(WHITE, 0.2), col:Lerp(BLACK, 0.25) }, 60)
			end
		end
		x += rng:NextInteger(9, 15)
	end
	-- far bank: grass and reeds at the waterline
	local bank = box(0, HZ - 4, W, 6, WHITE)
	grad(bank, { rgb(112, 140, 82):Lerp(rgb(130, 120, 80), bad * 0.5), rgb(72, 96, 60) })

	------------------------------------------------------------ water
	local surf = skyLow:Lerp(waterColor, 0.45)
	local deep = waterColor:Lerp(BLACK, 0.35 + bad * 0.1)
	local water = box(0, HZ + 1, W, H - HZ - 1, WHITE)
	grad(water, { { 0, surf }, { 0.35, surf:Lerp(deep, 0.5) }, { 1, deep } })
	-- reflections of the tree line and the plant (sharper when the water is clear)
	local refl = box(0, HZ + 1, W, 14, rgb(46, 70, 50))
	grad(refl, { WHITE, WHITE }, 90, { { 0, 0.3 + bad * 0.35 }, { 1, 1 } })
	local prefl = box(176, HZ + 1, 64, 14, rgb(110, 114, 122))
	grad(prefl, { WHITE, WHITE }, 90, { { 0, 0.4 + bad * 0.4 }, { 1, 1 } })
	for _, ch in { { 212, 6 }, { 226, 5 } } do
		local r = box(ch[1], HZ + 1, ch[2], 24, rgb(120, 124, 130))
		grad(r, { WHITE, WHITE }, 90, { { 0, 0.5 + bad * 0.3 }, { 1, 1 } })
	end
	-- sun glitter on the water below the sun
	for i = 0, 7 do
		local y = HZ + 3 + math.floor((i / 7) ^ 1.3 * 56)
		local w = math.floor((14 + i * 3) * rng:NextNumber(0.7, 1.1))
		local d = fr({ BackgroundColor3 = sunCol, BackgroundTransparency = 0.25 + i * 0.07 + bad * 0.25, AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromOffset(sunX + rng:NextInteger(-4, 4), y), Size = UDim2.fromOffset(w, i > 4 and 2 or 1) })
		grad(d, { WHITE, WHITE }, 0, FADE_X)
		if i % 2 == 0 then loop(d, rng:NextNumber(0.8, 1.5), { Size = UDim2.fromOffset(math.floor(w * 0.5), d.Size.Y.Offset) }) end
	end

	-- under the surface: pebbles and fish, seen only through clear water
	local under = UI.new("CanvasGroup", { BackgroundTransparency = 1, GroupTransparency = 0.25 + bad * 0.7, Position = UDim2.fromOffset(0, HZ + 1),
		Size = UDim2.fromOffset(W, H - HZ - 1), Parent = band })
	for _ = 1, 26 do
		local s = rng:NextInteger(4, 9)
		local p = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(rng:NextInteger(0, W), rng:NextInteger(40, 60)), Size = UDim2.fromOffset(s, math.floor(s * 0.6)), Parent = under }))
		grad(p, { rgb(196, 184, 150), rgb(110, 104, 86) }, 60)
	end
	local fish = math.floor(value / 15)
	for i = 1, fish do
		local fx, fy = 20 + i * 80 + rng:NextInteger(-20, 20), rng:NextInteger(14, 40)
		local f = fr({ BackgroundTransparency = 1, Position = UDim2.fromOffset(fx, fy), Size = UDim2.fromOffset(26, 10), Parent = under })
		fr({ BackgroundColor3 = rgb(150, 160, 156), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(4, 5), Size = UDim2.fromOffset(7, 7), Rotation = 45, Parent = f })
		local body = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(5, 1), Size = UDim2.fromOffset(20, 8), Parent = f }))
		grad(body, { { 0, rgb(96, 110, 104) }, { 0.45, rgb(196, 204, 198) }, { 1, rgb(236, 238, 232) } })
		box(10, 3, 9, 1, rgb(150, 120, 110), 0.4, f) -- side stripe
		round(box(20, 3, 2, 2, rgb(20, 20, 20), 0, f))
		box(12, 0, 5, 2, rgb(120, 130, 126), 0, f) -- dorsal fin
		loop(f, 2.2 + rng:NextNumber() * 1.6, { Position = f.Position + UDim2.fromOffset(rng:NextInteger(14, 30), rng:NextInteger(-3, 3)) }, rng:NextNumber() * 1.5)
	end

	-- murky water: brown plume from the plant, algae scum, foam and litter
	if bad > 0.35 then
		local plume = UI.new("CanvasGroup", { BackgroundTransparency = 1, GroupTransparency = 1 - bad * 0.8, Position = UDim2.fromOffset(0, HZ + 1),
			Size = UDim2.fromOffset(W, 60), Parent = band })
		for k = 1, 6 do
			local p = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(200 + k * 46, 2 + k * 5), Size = UDim2.fromOffset(60 + k * 14, 6 + k * 2), Parent = plume }))
			grad(p, { rgb(150, 130, 84), rgb(116, 104, 70) }, 0, FADE_X)
			if k % 3 == 0 then loop(p, 3 + k * 0.3, { Position = p.Position + UDim2.fromOffset(12, 1) }) end
		end
		for _ = 1, math.floor(bad * 14) do
			local w = rng:NextInteger(10, 34)
			local scum = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(rng:NextInteger(0, W), rng:NextInteger(HZ + 4, H - 8)), Size = UDim2.fromOffset(w, math.max(2, math.floor(w * 0.16))) }))
			grad(scum, { rgb(150, 164, 70), rgb(110, 122, 56) }, 0, FADE_X)
		end
		for _ = 1, math.floor(bad * 8) do
			local w = rng:NextInteger(8, 20)
			local foam = round(fr({ BackgroundColor3 = rgb(232, 226, 196), BackgroundTransparency = rng:NextNumber(0.2, 0.5),
				Position = UDim2.fromOffset(rng:NextInteger(0, W), rng:NextInteger(HZ + 2, HZ + 30)), Size = UDim2.fromOffset(w, 2) }))
			loop(foam, rng:NextNumber(3, 5), { Position = foam.Position + UDim2.fromOffset(10, 0) })
		end
		-- a floating bottle
		local bottle = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(122, HZ + 26), Size = UDim2.fromOffset(14, 5), Rotation = -12 }), UDim.new(0, 2))
		grad(bottle, { rgb(206, 226, 232), rgb(120, 160, 170) })
		box(135, HZ + 24, 4, 3, rgb(40, 110, 180))
		if value < 25 then
			-- a dead fish, belly up near the far bank
			local dead = fr({ BackgroundTransparency = 1, Position = UDim2.fromOffset(268, HZ + 8), Size = UDim2.fromOffset(22, 8), Rotation = 8 })
			local db = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(4, 1), Size = UDim2.fromOffset(17, 6), Parent = dead }))
			grad(db, { rgb(236, 234, 220), rgb(170, 172, 160) })
			fr({ BackgroundColor3 = rgb(180, 182, 170), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(3, 4), Size = UDim2.fromOffset(5, 5), Rotation = 45, Parent = dead })
		end
	end
	-- ripples drifting with the current
	for i = 1, 14 do
		local k = i / 14
		local y = HZ + 4 + math.floor(k ^ 1.4 * 58)
		local len = math.floor(14 + k * 40 * rng:NextNumber(0.6, 1.2))
		local rp = fr({ BackgroundColor3 = skyLow:Lerp(WHITE, 0.4), BackgroundTransparency = 0.45 + rng:NextNumber(0, 0.3) + bad * 0.2,
			Position = UDim2.fromOffset(rng:NextInteger(-20, W), y), Size = UDim2.fromOffset(len, k > 0.7 and 2 or 1) })
		grad(rp, { WHITE, WHITE }, 0, FADE_X)
		if i % 3 == 0 then loop(rp, rng:NextNumber(2.4, 4), { Position = rp.Position + UDim2.fromOffset(rng:NextInteger(10, 22), 0) }) end
	end

	------------------------------------------------------------ near bank (foreground, left)
	local nb = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(-40, H - 22), Size = UDim2.fromOffset(170, 50) }))
	grad(nb, { rgb(94, 112, 64):Lerp(rgb(104, 92, 62), bad * 0.6), rgb(44, 54, 34) }, 75)
	local mud = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(60, H - 14), Size = UDim2.fromOffset(110, 30) }))
	grad(mud, { rgb(120, 104, 74), rgb(66, 56, 40) }, 75)
	-- reeds and cattails (yellowed when the river is bad)
	local reedCol = rgb(70, 100, 50):Lerp(rgb(140, 126, 70), bad * 0.7)
	local function reeds(x0, x1, count, baseY)
		for i = 1, count do
			local rx = x0 + (x1 - x0) * (i / count) + rng:NextInteger(-3, 3)
			local rh = rng:NextInteger(16, 34)
			local r = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(rx, baseY + rng:NextInteger(0, 6)),
				Size = UDim2.fromOffset(2, rh), Rotation = rng:NextInteger(-12, 12) })
			grad(r, { reedCol:Lerp(WHITE, 0.15), reedCol:Lerp(BLACK, 0.4) })
			if i % 4 == 0 then
				round(fr({ BackgroundColor3 = rgb(110, 70, 40), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(1, 3), Size = UDim2.fromOffset(4, 9), Parent = r }), UDim.new(0, 2))
			end
			if i % 7 == 0 then loop(r, rng:NextNumber(2.2, 3.4), { Rotation = r.Rotation + 6 }) end
		end
	end
	reeds(0, 120, 22, H)
	reeds(540, 600, 12, H)
	if value >= 50 then
		-- the old fisherman back on the bank, his line in the water
		local mx, my = 34, H - 20
		box(mx - 1, my - 14, 10, 12, rgb(58, 66, 76)) -- coat
		round(box(mx + 1, my - 21, 7, 7, rgb(214, 176, 140)))
		box(mx, my - 23, 10, 3, rgb(60, 70, 64)) -- cap
		box(mx - 2, my - 3, 14, 4, rgb(48, 52, 58)) -- legs
		fr({ BackgroundColor3 = rgb(70, 52, 36), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(mx + 8, my - 10), Size = UDim2.fromOffset(46, 1.5), Rotation = -26 })
		local line = fr({ BackgroundColor3 = rgb(230, 230, 230), BackgroundTransparency = 0.4, Position = UDim2.fromOffset(mx + 49, my - 30), Size = UDim2.fromOffset(1, 26) })
		loop(line, 2.5, { Rotation = 3 })
		round(box(mx + 47, my - 5, 4, 4, rgb(220, 60, 50)))
	else
		-- a warning sign stuck in the mud
		box(46, H - 40, 3, 30, rgb(96, 74, 50))
		local sign = box(30, H - 52, 36, 16, rgb(242, 238, 226))
		UI.stroke(rgb(170, 36, 36), 1.5).Parent = sign
		UI.text({ Text = "NO SWIMMING", FontFace = UI.F.sansBold, TextSize = 7, TextColor3 = rgb(170, 36, 36), TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center, Size = UDim2.fromScale(1, 1), Parent = sign })
	end

	------------------------------------------------------------ haze and vignette
	if bad > 0.4 then
		local haze = box(0, 0, W, H, rgb(150, 130, 90))
		grad(haze, { WHITE, WHITE }, 90, { { 0, 0.75 + t * 0.4 }, { 0.5, 0.9 }, { 1, 1 } })
	end
	for _, e in { { 0, 0, 60, H, 0, false }, { W - 60, 0, 60, H, 0, true }, { 0, H - 20, W, 20, 90, true } } do
		local v = box(e[1], e[2], e[3], e[4], rgb(10, 14, 12))
		grad(v, { WHITE, WHITE }, e[5], e[6] and { { 0, 1 }, { 1, 0.6 } } or { { 0, 0.6 }, { 1, 1 } })
	end
	return waterColor, "RIVER"
end

-- A painted pine (Scots pine): an orange-brown trunk lit from the left and tiers of needles,
-- light on the upper left and dark on the lower right. burnt = a charred, broken trunk.
local function pine(UI, parent, x, baseY, h, color, burnt)
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
	local function g(obj, a, b, rot)
		UI.new("UIGradient", { Color = ColorSequence.new(a, b), Rotation = rot or 0, Parent = obj })
		return obj
	end
	local tw = math.max(2, math.floor(h * 0.07 + 0.5))
	if burnt then
		local trunkH = math.floor(h * 0.78)
		g(UI.frame({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(x, baseY),
			Size = UDim2.fromOffset(tw + 1, trunkH), Parent = parent }), Color3.fromRGB(78, 66, 58), Color3.fromRGB(14, 10, 8))
		-- the snapped top and a few bare branches
		UI.frame({ BackgroundColor3 = Color3.fromRGB(26, 20, 18), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(x + 1, baseY - trunkH + 3),
			Size = UDim2.fromOffset(tw, 6), Rotation = 26, Parent = parent })
		for _, b in { { 0.4, -1, -26, 0.3 }, { 0.56, 1, 24, 0.24 }, { 0.68, -1, -34, 0.16 } } do
			UI.frame({ BackgroundColor3 = Color3.fromRGB(30, 24, 20), AnchorPoint = Vector2.new(b[2] < 0 and 1 or 0, 0.5),
				Position = UDim2.fromOffset(x, baseY - h * b[1]), Size = UDim2.fromOffset(math.max(3, math.floor(h * b[4])), 1.5), Rotation = b[3], Parent = parent })
		end
		-- ash at the foot
		local ash = UI.frame({ BackgroundColor3 = Color3.fromRGB(60, 56, 52), BackgroundTransparency = 0.3, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x, baseY), Size = UDim2.fromOffset(tw * 5, 4), Parent = parent })
		UI.corner(UDim.new(0.5, 0)).Parent = ash
		return
	end
	-- trunk: grey-brown at the foot, orange higher up
	local trunk = UI.frame({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(x, baseY),
		Size = UDim2.fromOffset(tw, math.floor(h * 0.86)), Parent = parent })
	UI.new("UIGradient", { Rotation = 0, Parent = trunk,
		Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(196, 122, 74)), ColorSequenceKeypoint.new(0.45, Color3.fromRGB(150, 88, 54)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(64, 40, 30)) }) })
	-- tiers of needles, alternating a little left and right
	local hi, lo = color:Lerp(WHITE, 0.22), color:Lerp(BLACK, 0.32)
	local tiers = h >= 40 and 5 or (h >= 22 and 4 or 3)
	for i = 1, tiers do
		local f = (i - 1) / math.max(tiers - 1, 1)
		local tw2 = math.max(4, math.floor(h * (0.6 - f * 0.4)))
		local th = math.max(3, math.floor(h * (0.25 - f * 0.07)))
		local cy = baseY - h * (0.32 + f * 0.55)
		local off = (i % 2 == 0 and 1 or -1) * h * 0.03
		local tier = g(UI.frame({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + off, cy),
			Size = UDim2.fromOffset(tw2, th), Parent = parent }), hi, lo, 35)
		UI.corner(UDim.new(0.45, 0)).Parent = tier
	end
	-- the pointed top
	local top = g(UI.frame({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(x, baseY - h * 0.94),
		Size = UDim2.fromOffset(math.max(2, math.floor(h * 0.08)), math.max(3, math.floor(h * 0.12))), Parent = parent }), hi, lo, 0)
	UI.corner(UDim.new(0.5, 0)).Parent = top
end

-- Case 02: a pine-forest clearing at an old sand quarry. Dumped waste smoulders, smoke and a
-- brown haze hang over charred pines when the air is bad; when it is good the sand is clean,
-- young pines are planted and heather flowers. Meter key: air (0..100). Sun from the upper left.
function ART.forest(UI, band, m)
	local C = UI.C
	local value = tonumber(m.air) or 50
	local t = math.clamp(value / 100, 0, 1)
	local bad = 1 - t
	local W, H, HZ = 600, 110, 50
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
	local rgb = Color3.fromRGB
	local rng = Random.new(5)
	local function fr(p)
		p.Parent = p.Parent or band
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
	local function loop(obj, time, props, delay)
		TweenService:Create(obj, TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, delay or 0), props):Play()
	end
	band.BackgroundColor3 = rgb(176, 164, 146):Lerp(rgb(196, 214, 222), t)

	------------------------------------------------------------ sky and sun
	local skyTop = rgb(146, 126, 104):Lerp(rgb(110, 160, 206), t)
	local skyLow = rgb(214, 186, 144):Lerp(rgb(228, 236, 226), t)
	local sky = box(0, 0, W, HZ + 4, WHITE)
	grad(sky, { { 0, skyTop }, { 0.75, skyTop:Lerp(skyLow, 0.7) }, { 1, skyLow } })
	local sunX, sunY = 92, 18
	local sunCol = rgb(250, 190, 120):Lerp(rgb(255, 246, 220), t)
	for i = 7, 1, -1 do
		round(fr({ BackgroundColor3 = sunCol, BackgroundTransparency = 0.95, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(sunX, sunY), Size = UDim2.fromOffset(14 + i * 9, 14 + i * 9) }))
	end
	local disc = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(sunX, sunY), Size = UDim2.fromOffset(15, 15) }))
	grad(disc, { sunCol:Lerp(WHITE, 0.5), sunCol }, 45)
	-- clouds (clean air) or smog banks (bad air)
	for i, c in { { 170, 5, 1 }, { 420, 2, 0.8 } } do
		local cg = UI.new("CanvasGroup", { BackgroundTransparency = 1, GroupTransparency = 0.2 + i * 0.1, Position = UDim2.fromOffset(c[1], c[2]),
			Size = UDim2.fromOffset(90 * c[3], 24 * c[3]), Parent = band })
		local top, bottom = WHITE:Lerp(rgb(200, 180, 150), bad), rgb(200, 210, 222):Lerp(rgb(150, 130, 110), bad)
		for _, b in { { 0, 11, 34, 12 }, { 14, 3, 30, 19 }, { 34, 0, 34, 22 }, { 58, 6, 30, 17 }, { 6, 14, 76, 10 } } do
			local p = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(b[1] * c[3], b[2] * c[3]), Size = UDim2.fromOffset(b[3] * c[3], b[4] * c[3]), Parent = cg }))
			grad(p, { top, bottom })
		end
		TweenService:Create(cg, TweenInfo.new(80 + i * 30, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Position = cg.Position + UDim2.fromOffset(70, 0) }):Play()
	end

	------------------------------------------------------------ forest in layers (far = paler)
	-- far ridge: slim pine spires in the haze
	local farCol = rgb(120, 140, 130):Lerp(skyLow, 0.5)
	for i = 0, 46 do
		local x = i * 13 + rng:NextInteger(-4, 4)
		local h = rng:NextInteger(12, 22)
		local sp = round(box(x, HZ - 6 - h, rng:NextInteger(5, 8), h + 8, WHITE), UDim.new(0.5, 0))
		grad(sp, { farCol:Lerp(WHITE, 0.08), farCol:Lerp(BLACK, 0.06) }, 0)
	end
	local ridge = box(0, HZ - 10, W, 10, WHITE)
	grad(ridge, { farCol, farCol:Lerp(BLACK, 0.12) })
	-- middle tree line
	local midCol = rgb(70, 96, 76):Lerp(rgb(90, 90, 74), bad * 0.5):Lerp(skyLow, 0.22)
	for i = 0, 24 do
		pine(UI, band, i * 25 + rng:NextInteger(-6, 6), HZ + 2, rng:NextInteger(26, 40), midCol, false)
	end

	------------------------------------------------------------ the clearing
	local ground = rgb(118, 100, 72):Lerp(rgb(126, 150, 90), t)
	local g0 = box(0, HZ, W, H - HZ, WHITE)
	grad(g0, { { 0, ground:Lerp(skyLow, 0.25) }, { 0.5, ground }, { 1, ground:Lerp(BLACK, 0.3) } })
	-- the old sand quarry: a steep sand face on the right with a ragged, grassy top edge,
	-- lit from the left, strata lines, rain gullies and slumped sand at its foot
	local SAND_HI, SAND_MID, SAND_LO = rgb(244, 224, 176), rgb(226, 198, 146), rgb(178, 146, 98)
	local talus = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 40, Position = UDim2.fromOffset(318, HZ + 42), Size = UDim2.fromOffset(60, 60) })
	grad(talus, { SAND_HI, SAND_MID }, 0)
	local face = box(318, HZ + 8, W - 318, H - HZ - 8, WHITE)
	grad(face, { { 0, SAND_HI }, { 0.4, SAND_MID }, { 1, SAND_LO } }, 20)
	local ridgeX = 312
	while ridgeX < W do
		local rw = rng:NextInteger(40, 70)
		local top = HZ + rng:NextInteger(-6, 4)
		local blob = round(box(ridgeX, top, rw, 30, WHITE), UDim.new(0.5, 0))
		grad(blob, { SAND_HI, SAND_MID }, 20)
		-- grass and heather overhanging the edge
		for k = 0, math.floor(rw / 7) do
			local tuft = box(ridgeX + 4 + k * 7 + rng:NextInteger(-2, 2), top - 3 + rng:NextInteger(0, 3), 6, 5, ground:Lerp(BLACK, rng:NextNumber(0, 0.3)))
			round(tuft)
		end
		ridgeX += rw - 12
	end
	for k = 0, 3 do
		for x0 = 326, W - 20, 46 do
			local sl = box(x0, HZ + 18 + k * 11 + ((x0 / 46) % 2) * 1.5, 48, 2, rgb(194, 162, 112), 0.25)
			grad(sl, { WHITE, WHITE }, 0, { { 0, 0.6 }, { 0.5, 0 }, { 1, 0.6 } })
		end
		box(330, HZ + 21 + k * 11, W - 340, 1, rgb(252, 238, 200), 0.55) -- lit ledge
	end
	for _ = 1, 18 do -- rain gullies on the sand face
		local gx = rng:NextInteger(326, 592)
		local gl = box(gx, HZ + rng:NextInteger(8, 24), 1, rng:NextInteger(12, 28), rgb(160, 130, 88), 0.4)
		grad(gl, { WHITE, WHITE }, 90, { { 0, 0.2 }, { 1, 1 } })
	end
	-- slumped sand cones at the foot
	for _, c in { { 360, 26 }, { 470, 34 }, { 560, 28 } } do
		local cone = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 45, Position = UDim2.fromOffset(c[1], H + 4), Size = UDim2.fromOffset(c[2], c[2]) })
		grad(cone, { SAND_HI, SAND_LO }, 0)
	end
	-- tyre tracks running into the clearing
	for k = 0, 1 do
		local tr = box(120, 88 + k * 5, 230, 2, rgb(80, 66, 48), 0.5 - t * 0.35)
		tr.Rotation = -6
		grad(tr, { WHITE, WHITE }, 0, { { 0, 1 }, { 0.2, 0 }, { 0.8, 0 }, { 1, 1 } })
	end

	-- dumped waste (bad air): heaps with plastic scraps, a smouldering core, ash patches
	local patches = math.floor(bad * 6 + 0.5)
	local patchPos = { { 60, 80 }, { 230, 90 }, { 150, 100 }, { 300, 84 }, { 280, 102 }, { 30, 100 } }
	for i = 1, patches do
		local p = patchPos[i]
		local blob = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(p[1], p[2]), Size = UDim2.fromOffset(58 - i * 4, 12) }))
		grad(blob, { rgb(70, 62, 56), rgb(30, 26, 24) }, 0, { { 0, 0.6 }, { 0.3, 0.1 }, { 0.7, 0.1 }, { 1, 0.6 } })
	end
	local heapX, heapY = 196, 92
	if bad > 0.3 then
		for k, hp in { { -26, 2, 40, 16 }, { 0, -4, 50, 22 }, { 26, 3, 36, 14 } } do
			local heap = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(heapX + hp[1], heapY + 8 + hp[2]),
				Size = UDim2.fromOffset(hp[3] * (0.6 + bad * 0.5), hp[4] * (0.6 + bad * 0.5)) }), UDim.new(0.5, 0))
			grad(heap, { rgb(120, 110, 96), rgb(48, 42, 38) }, 30)
			heap.Name = "Heap" .. k
		end
		local scraps = { rgb(60, 120, 190), rgb(236, 236, 230), rgb(200, 60, 50), rgb(230, 190, 60), rgb(90, 150, 90) }
		for _ = 1, math.floor(bad * 26) do
			box(heapX + rng:NextInteger(-36, 34), heapY + rng:NextInteger(-12, 6), rng:NextInteger(2, 5), rng:NextInteger(1, 3), scraps[rng:NextInteger(1, #scraps)], 0.1)
		end
		if bad > 0.5 then
			-- smouldering core with embers
			for i = 4, 1, -1 do
				round(fr({ BackgroundColor3 = rgb(255, 140, 60), BackgroundTransparency = 0.88, AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset(heapX + 2, heapY - 2), Size = UDim2.fromOffset(10 + i * 9, 6 + i * 4) }))
			end
			local core = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(heapX + 2, heapY - 2), Size = UDim2.fromOffset(16, 6) }))
			grad(core, { { 0, rgb(255, 230, 150) }, { 0.5, rgb(255, 140, 50) }, { 1, rgb(170, 40, 20) } }, 0, { { 0, 0.6 }, { 0.5, 0 }, { 1, 0.6 } })
			loop(core, 0.9, { BackgroundTransparency = 0.4 })
			for e = 1, 6 do
				local em = box(heapX + rng:NextInteger(-16, 18), heapY - rng:NextInteger(2, 10), 2, 2, rgb(255, 170, 70))
				if e % 2 == 0 then loop(em, rng:NextNumber(0.6, 1.2), { BackgroundTransparency = 0.9 }, rng:NextNumber() * 0.5) end
			end
		end
	end

	-- pines in the clearing: some are charred when the air is bad
	local burntCount = math.floor(bad * 5 + 0.5)
	local fg = { 22, 96, 150, 262, 318, 560, 590 }
	local green = rgb(58, 98, 64):Lerp(rgb(84, 92, 62), bad * 0.4)
	for i, x in fg do
		local h = rng:NextInteger(54, 72)
		local bx = x
		-- contact shadow
		local sh = round(fr({ BackgroundColor3 = rgb(20, 24, 16), BackgroundTransparency = 0.6, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(bx - 4, 104), Size = UDim2.fromOffset(26, 5) }))
		sh.Name = "Shadow"
		pine(UI, band, bx, 104, h, green, i <= burntCount)
	end

	-- smoke rising from the heap and the patches, drifting right
	if t < 0.55 then
		local puffs = math.clamp(math.floor((0.55 - t) * 14 + 0.5), 1, 7)
		local plume = UI.new("CanvasGroup", { BackgroundTransparency = 1, GroupTransparency = 0.15 + t * 0.6, Position = UDim2.fromOffset(heapX - 40, 0),
			Size = UDim2.fromOffset(260, heapY), Parent = band })
		for i = 1, puffs + 3 do
			local s = 14 + i * 7
			local px, py = 40 + i * 13 + rng:NextInteger(-6, 6), heapY - 10 - i * 11
			local puff = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(px, py), Size = UDim2.fromOffset(s * 1.3, s), Parent = plume }))
			grad(puff, { rgb(150, 146, 140), rgb(92, 88, 84) }, 30)
			puff.BackgroundTransparency = math.min(0.8, i * 0.07)
			if i % 2 == 1 and i <= 7 then loop(puff, 2.4 + i * 0.4, { Position = puff.Position + UDim2.fromOffset(8, -4), Size = puff.Size + UDim2.fromOffset(6, 4) }) end
		end
		for i = 1, puffs do
			local p = patchPos[((i - 1) % math.max(patches, 1)) + 1]
			local s = rng:NextInteger(16, 26)
			local puff = round(fr({ BackgroundColor3 = rgb(130, 126, 120), BackgroundTransparency = 0.45, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(p[1] + rng:NextInteger(-10, 10), p[2] - 12), Size = UDim2.fromOffset(s, s) }))
			TweenService:Create(puff, TweenInfo.new(3 + rng:NextNumber() * 2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, -1, false, rng:NextNumber() * 2), {
				Position = UDim2.fromOffset(p[1] + rng:NextInteger(10, 30), p[2] - 80),
				Size = UDim2.fromOffset(s * 2, s * 2),
				BackgroundTransparency = 1,
			}):Play()
		end
		-- a brown haze over everything
		local haze = box(0, 0, W, H, rgb(130, 104, 76))
		grad(haze, { WHITE, WHITE }, 90, { { 0, 0.45 + t * 0.6 }, { 1, 0.75 + t * 0.4 } })
	else
		-- recovery: young pines with stakes, heather and flowers, a bird
		local saplings = math.floor((t - 0.5) * 12 + 0.5)
		for i = 1, saplings do
			local sx, sy = 112 + i * 30 + rng:NextInteger(-6, 6), 100 + rng:NextInteger(-6, 4)
			box(sx + 4, sy - 16, 1, 16, rgb(170, 140, 100))
			pine(UI, band, sx, sy, rng:NextInteger(16, 24), rgb(92, 148, 86), false)
		end
		for _ = 1, math.floor(t * 22) do
			local col = ({ rgb(176, 120, 170), rgb(236, 226, 120), rgb(240, 240, 236), rgb(160, 104, 150) })[rng:NextInteger(1, 4)]
			round(box(rng:NextInteger(4, 300), rng:NextInteger(64, 106), 3, 3, col))
		end
		local bird = fr({ BackgroundTransparency = 1, Position = UDim2.fromOffset(200, 12), Size = UDim2.fromOffset(16, 8) })
		fr({ BackgroundColor3 = C.inkSoft, Position = UDim2.fromOffset(0, 3), Size = UDim2.fromOffset(9, 2), Rotation = 25, Parent = bird })
		fr({ BackgroundColor3 = C.inkSoft, Position = UDim2.fromOffset(7, 3), Size = UDim2.fromOffset(9, 2), Rotation = -25, Parent = bird })
		UI.tween(bird, 6, { Position = UDim2.fromOffset(420, 6) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	end

	------------------------------------------------------------ foreground: grass and big trunks at the edges
	for i = 0, 40 do
		local gx = i * 15 + rng:NextInteger(-5, 5)
		local gh = rng:NextInteger(6, 12)
		local blade = box(gx, H - gh, 2, gh + 2, WHITE)
		blade.Rotation = rng:NextInteger(-18, 18)
		grad(blade, { ground:Lerp(rgb(150, 170, 90), 0.4), ground:Lerp(BLACK, 0.45) })
	end
	-- big pine trunks at both edges with bark plates, and needles hanging into the picture
	for _, tk in { { -8, 16, 1 }, { W - 10, 18, -1 } } do
		local trunk = box(tk[1], -4, tk[2], H + 8, WHITE)
		grad(trunk, { { 0, rgb(70, 46, 34) }, { 0.35, rgb(168, 104, 64) }, { 1, rgb(40, 26, 20) } }, 0)
		for k = 0, 6 do
			local plate = box(tk[1] + 2 + (k % 3) * 4, 4 + k * 15, 5, 8, rgb(44, 28, 22), 0.45)
			round(plate, UDim.new(0, 2))
		end
		local needleCol = rgb(36, 62, 42):Lerp(rgb(70, 66, 44), bad * 0.5)
		for k = 0, 3 do
			local nx = tk[3] > 0 and (tk[1] + tk[2] - 6 + k * 16) or (tk[1] - 30 - k * 16)
			local clump = round(box(nx, -6 + k * 3 + (k % 2) * 4, 36 - k * 4, 14 - k, WHITE))
			grad(clump, { needleCol:Lerp(WHITE, 0.12), needleCol:Lerp(BLACK, 0.4) }, 35)
		end
	end
	for _, e in { { 0, 0, 50, H, 0, false }, { W - 50, 0, 50, H, 0, true }, { 0, H - 18, W, 18, 90, true } } do
		local v = box(e[1], e[2], e[3], e[4], rgb(12, 12, 8))
		grad(v, { WHITE, WHITE }, e[5], e[6] and { { 0, 1 }, { 1, 0.6 } } or { { 0, 0.6 }, { 1, 1 } })
	end
	return ground, "FOREST"
end

------------------------------------------------------------------------
function Ending.build(app, root)
	local UI = app.UI
	local C, F = UI.C, UI.F
	local case, state = app.case, app.state
	local out = case.outcome(state)
	local m = out.meters or {}
	local E = type(case.ending) == "table" and case.ending or {}
	local isCase01 = case.id == "murky_water"

	-- best ending: Case.ending.best (title), out.ending.best, or Case 01's "Clear Water"
	local bestTitle = E.best or (isCase01 and "Clear Water" or nil)
	local isBest = out.ending.best == true or (bestTitle ~= nil and out.ending.title == bestTitle)
	local good = out.ending.good
	if good == nil then good = isBest end

	-- town outcomes and the case score
	local outcomes = type(E.outcomes) == "table" and E.outcomes or OUTCOMES
	local reachedMap = out.reached or {}
	local reached = 0
	for _, o in outcomes do if reachedMap[o.key or o.sdg] then reached += 1 end end
	local okScore, sc = pcall(Score.compute, state, out, reached, #outcomes)
	if not okScore then sc = nil end

	-- saved progress: this case is solved
	app:finishCase()
	local okRec, newBest = pcall(Progress.recordSolved, case, out, isBest, app.caseModule and app.caseModule.Name, sc)
	newBest = okRec and newBest == true
	-- anonymous statistics (published game only; see ServerScriptService.CommDetServices.AnalyticsLog)
	local okPlays, solvedRec = pcall(Progress.solved, case.id)
	local playNo = okPlays and type(solvedRec) == "table" and tonumber(solvedRec.plays) or 1
	task.spawn(function()
		local remotes = game:GetService("ReplicatedStorage"):FindFirstChild("CommDetRemotes")
		local ev = remotes and remotes:FindFirstChild("CaseFinished")
		if ev then
			pcall(function()
				ev:FireServer({
					caseId = case.id, ending = out.ending.title, falseLinks = state.falseLinks,
					wrongObjections = state.wrongObjections, hintsUsed = state.hintsUsed, decisions = state.decisions, play = playNo,
				})
			end)
		end
	end)

	local _, hs = UI.paper(root, { pos = UDim2.fromOffset(30, 14), size = UDim2.fromOffset(600, 40), rot = -0.5, color = C.paperWhite, age = false })
	local head = UI.text({ Text = UI.upper(E.header or "Three months later") .. ": " .. UI.upper(out.ending.title), FontFace = F.type, TextSize = 18, Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -210, 1, 0), TextYAlignment = Enum.TextYAlignment.Center, TextScaled = true, Parent = hs })
	UI.new("UITextSizeConstraint", { MaxTextSize = 18, MinTextSize = 13, Parent = head })

	-- Illustration
	local band = UI.frame({ BackgroundColor3 = Color3.fromRGB(196, 210, 214), Position = UDim2.fromOffset(30, 64), Size = UDim2.fromOffset(600, 110), ClipsDescendants = true, Parent = root })
	UI.stroke(C.wood, 4).Parent = band
	local draw = ART[E.art or "river"] or ART.river
	local okArt, placeColor, placeName = pcall(draw, UI, band, m)
	if not okArt then
		warn("[CommDet] ending art failed: " .. tostring(placeColor))
		placeColor, placeName = CLEAR, "TOWN"
	end

	local et = UI.text({ Text = out.ending.text, FontFace = F.serifItalic, TextSize = 15, TextColor3 = C.paper, Position = UDim2.fromOffset(30, 180), Size = UDim2.fromOffset(600, 48), TextScaled = true, Parent = root })
	UI.new("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 12, Parent = et })

	-- Meters
	local meterDefs = type(E.meters) == "table" and E.meters or DEFAULT_METERS
	local rowGap = math.min(26, math.floor(104 / math.max(#meterDefs, 1)))
	for i, def in meterDefs do
		local value = math.clamp(tonumber(m[def.key]) or 0, 0, 100)
		local y = 236 + (i - 1) * rowGap
		UI.text({ Text = UI.upper(def.label or def.key), FontFace = F.type, TextSize = 14, TextColor3 = C.paper, Position = UDim2.fromOffset(30, y), Size = UDim2.fromOffset(90, 20), Parent = root })
		local back = UI.frame({ BackgroundColor3 = C.desk, Position = UDim2.fromOffset(122, y + 3), Size = UDim2.fromOffset(440, 14), Parent = root })
		UI.stroke(C.paperShade, 1, 0.4).Parent = back
		local fillC = value >= 60 and Color3.fromRGB(96, 170, 110) or (value >= 35 and C.lamp or C.redBright)
		local fl = UI.frame({ BackgroundColor3 = fillC, Size = UDim2.fromScale(0, 1), Parent = back })
		UI.tween(fl, 0.8, { Size = UDim2.fromScale(value / 100, 1) })
		UI.text({ Text = tostring(value), FontFace = F.type, TextSize = 14, TextColor3 = C.paper, Position = UDim2.fromOffset(574, y), Size = UDim2.fromOffset(50, 20), Parent = root })
	end

	-- People
	local grid = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(30, 346), Size = UDim2.fromOffset(600, 184), Parent = root })
	UI.new("UIGridLayout", { CellSize = UDim2.fromOffset(294, 88), CellPadding = UDim2.fromOffset(12, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
	for i, card in out.cards or {} do
		local cell = UI.frame({ BackgroundTransparency = 1, LayoutOrder = i, Parent = grid })
		local _, s = UI.paper(cell, { size = UDim2.fromScale(1, 1), rot = (i % 2 == 0) and 0.8 or -0.8, color = C.card, age = false })
		local ch = case.characters[card.who]
		if ch then
			UI.polaroid(s, { pos = UDim2.fromOffset(6, 6), size = UDim2.fromOffset(54, 68), rot = -3, look = ch.look, small = ch.small, caption = ch.name, captionSize = 12 })
		else
			local r = UI.frame({ BackgroundColor3 = placeColor, Position = UDim2.fromOffset(7, 10), Size = UDim2.fromOffset(54, 60), Parent = s })
			local rl = UI.text({ Text = UI.upper(card.label or (card.who == "river" and "River") or (card.who and tostring(card.who)) or placeName), FontFace = F.type, TextSize = 12,
				TextColor3 = C.paperWhite, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center, TextScaled = true,
				Size = UDim2.new(1, -4, 1, 0), Position = UDim2.fromOffset(2, 0), Parent = r })
			UI.new("UITextSizeConstraint", { MaxTextSize = 12, MinTextSize = 11, Parent = rl })
		end
		local tl = UI.text({ Text = card.text, FontFace = F.serif, TextSize = 13, TextColor3 = card.good and C.ink or C.red, Position = UDim2.fromOffset(68, 8),
			Size = UDim2.new(1, -78, 1, -16), TextScaled = true, Parent = s })
		UI.new("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 11, Parent = tl })
	end

	-- What changed in town
	local _, sp = UI.paper(root, { pos = UDim2.fromOffset(650, 38), size = UDim2.fromOffset(282, 432), color = C.paper })
	UI.text({ Text = "WHAT CHANGED IN " .. UI.upper(case.town or "Vecupe"), FontFace = F.type, TextSize = 15, Position = UDim2.fromOffset(14, 12), Size = UDim2.new(1, -28, 0, 20), Parent = sp })
	UI.text({ Text = ("%d of %d. Tap a line to see why."):format(reached, #outcomes), FontFace = F.hand, TextSize = 18, TextColor3 = C.blue,
		Position = UDim2.fromOffset(14, 34), Size = UDim2.new(1, -28, 0, 24), Parent = sp })
	local list = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 62), Size = UDim2.new(1, -24, 1, -68), Parent = sp })
	UI.list(nil, 2).Parent = list
	local rowH = math.clamp(math.floor((362 - 2 * (#outcomes - 1)) / math.max(#outcomes, 1)), 26, 40)
	for i, o in outcomes do
		local ok = reachedMap[o.key or o.sdg]
		local row = UI.new("TextButton", { Text = "", BackgroundColor3 = ok and Color3.fromRGB(226, 236, 214) or C.paperWhite, BorderSizePixel = 0, AutoButtonColor = false,
			Size = UDim2.new(1, 0, 0, rowH), LayoutOrder = i, Parent = list })
		UI.text({ Text = ok and "✓" or "x", FontFace = F.handBold, TextSize = 18, TextColor3 = ok and C.green or C.red, Position = UDim2.fromOffset(6, 0),
			Size = UDim2.new(0, 20, 1, 0), TextYAlignment = Enum.TextYAlignment.Center, Parent = row })
		UI.text({ Text = o.label, FontFace = F.serif, TextSize = 14, TextColor3 = ok and C.ink or C.inkFaint, Position = UDim2.fromOffset(30, 0),
			Size = UDim2.new(1, -34, 1, 0), TextYAlignment = Enum.TextYAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		row.Activated:Connect(function()
			app:openModal(function(md, close)
				local h, s = UI.indexCard(md, { pos = UDim2.fromOffset(480, 270), anchor = Vector2.new(0.5, 0.5), size = UDim2.fromOffset(520, 220), rot = -0.6, lineTop = 50, lineGap = 26 })
				UI.pin(h, UDim2.new(0.5, 0, 0, 8))
				UI.text({ Text = UI.upper(o.label), FontFace = F.type, TextSize = 17, TextColor3 = ok and C.green or C.red, Position = UDim2.fromOffset(22, 16), Size = UDim2.new(1, -44, 0, 24), Parent = s })
				local howText = UI.text({ Text = (ok and "You did it: " or "Not this time. How: ") .. (o.how or ""), FontFace = F.hand, TextSize = 18, TextColor3 = C.blue,
					Position = UDim2.fromOffset(22, 54), Size = UDim2.new(1, -44, 0, 100), TextScaled = true, Parent = s })
				UI.new("UITextSizeConstraint", { MaxTextSize = 18, MinTextSize = 13, Parent = howText })
				UI.button(s, "Close", { style = "paper", pos = UDim2.new(1, -20, 1, -14), anchor = Vector2.new(1, 1), size = UDim2.fromOffset(110, 38), textSize = 14, onClick = close })
			end, { closeOnDim = true })
		end)
	end

	-- the ending stamp sits on a paper slip so it reads over the illustration
	local st = UI.stamp(root, out.ending.title, { pos = UDim2.fromOffset(470, 104), rot = -8, size = 26, z = 40, thick = 3,
		color = good and Color3.fromRGB(34, 110, 58) or Color3.fromRGB(170, 28, 32) })
	st.BackgroundColor3 = C.paperWhite
	st.BackgroundTransparency = 1
	local padding = st:FindFirstChildOfClass("UIPadding")
	if padding then
		padding.PaddingTop, padding.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
		padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
	end
	UI.tween(st, 0.18, { BackgroundTransparency = 0.08 })

	--------------------------------------------------------------------
	-- Case score: a pinned slip over the right end of the header; tap it for the breakdown
	--------------------------------------------------------------------
	if sc then
		local best = okPlays and type(solvedRec) == "table" and type(solvedRec.bestRun) == "table" and solvedRec.bestRun or nil
		local gradeCol = (sc.grade == "A" or sc.grade == "B") and C.green or (sc.grade == "C" and Color3.fromRGB(176, 120, 30) or C.red)

		local function openBreakdown()
			app:openModal(function(md, close)
				local h, s = UI.indexCard(md, { pos = UDim2.fromOffset(480, 268), anchor = Vector2.new(0.5, 0.5), size = UDim2.fromOffset(560, 330), rot = -0.5, lineTop = 56, lineGap = 30 })
				UI.pin(h, UDim2.new(0.5, 0, 0, 8))
				UI.text({ Text = ("CASE SCORE: %d / 100, GRADE %s"):format(sc.points, sc.grade), FontFace = F.type, TextSize = 19, TextColor3 = C.ink,
					Position = UDim2.fromOffset(24, 20), Size = UDim2.new(1, -48, 0, 26), Parent = s })
				local notes = Score.notes(sc)
				for i, part in Score.PARTS do
					local y = 58 + (i - 1) * 60
					UI.text({ Text = part.label, FontFace = F.serifBold, TextSize = 17, TextColor3 = C.ink, Position = UDim2.fromOffset(24, y), Size = UDim2.new(1, -150, 0, 24), Parent = s })
					UI.text({ Text = notes[part.key], FontFace = F.hand, TextSize = 20, TextColor3 = C.blue, Position = UDim2.fromOffset(24, y + 23), Size = UDim2.new(1, -150, 0, 28), Parent = s })
					UI.text({ Text = ("%d / %d"):format(sc.parts[part.key] or 0, part.max), FontFace = F.type, TextSize = 20, TextColor3 = C.ink,
						TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -144, 0, y + 6), Size = UDim2.fromOffset(120, 28), Parent = s })
				end
				local bestText
				if newBest then
					bestText = "New personal best for this case!"
				elseif best and (tonumber(best.points) or 0) > sc.points then
					bestText = ("Your best for this case: %d (%s)."):format(tonumber(best.points) or 0, tostring(best.grade or Score.grade(best.points)))
				else
					bestText = "This is your best score for this case."
				end
				UI.text({ Text = bestText, FontFace = F.handBold, TextSize = 21, TextColor3 = newBest and C.green or C.red,
					Position = UDim2.fromOffset(24, 240), Size = UDim2.new(1, -48, 0, 30), Parent = s })
				UI.button(s, "Close", { style = "paper", pos = UDim2.new(1, -20, 1, -14), anchor = Vector2.new(1, 1), size = UDim2.fromOffset(110, 38), textSize = 14, onClick = close })
			end, { closeOnDim = true })
		end

		local slipHolder, slip = UI.paper(root, { pos = UDim2.fromOffset(452, 6), size = UDim2.fromOffset(184, 54), rot = 2, color = C.card, age = false, shadowY = 3 })
		UI.text({ Text = "CASE SCORE", FontFace = F.type, TextSize = 12, TextColor3 = C.inkFaint, Position = UDim2.fromOffset(12, 6), Size = UDim2.fromOffset(110, 14), Parent = slip })
		local num = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 20), Size = UDim2.fromOffset(120, 30), Parent = slip })
		UI.list(Enum.FillDirection.Horizontal, 4, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Bottom).Parent = num
		UI.text({ Text = tostring(sc.points), FontFace = F.type, TextSize = 30, TextColor3 = C.ink, TextWrapped = false, TextYAlignment = Enum.TextYAlignment.Bottom,
			Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 1, Parent = num })
		UI.text({ Text = "/ 100", FontFace = F.type, TextSize = 14, TextColor3 = C.inkSoft, TextWrapped = false, TextYAlignment = Enum.TextYAlignment.Bottom,
			Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, Parent = num })
		UI.text({ Text = "details ›", FontFace = F.hand, TextSize = 16, TextColor3 = C.blue, Position = UDim2.fromOffset(70, 2), Size = UDim2.fromOffset(62, 18),
			TextXAlignment = Enum.TextXAlignment.Right, Parent = slip })
		local ring = UI.frame({ BackgroundTransparency = 1, Position = UDim2.new(1, -48, 0, 7), Size = UDim2.fromOffset(40, 40), Parent = slip })
		UI.corner(UDim.new(0.5, 0)).Parent = ring
		UI.stroke(gradeCol, 2.5, 0.05).Parent = ring
		UI.text({ Text = sc.grade, FontFace = F.type, TextSize = 24, TextColor3 = gradeCol, TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center, Size = UDim2.fromScale(1, 1), Parent = ring })
		if newBest then
			UI.stamp(root, "New best", { pos = UDim2.fromOffset(600, 70), rot = 7, size = 14, z = 50, color = C.green })
		end
		local hit = UI.hit({ ZIndex = 50, Parent = slipHolder })
		hit.MouseEnter:Connect(function() UI.tween(slipHolder, 0.1, { Rotation = 0 }) end)
		hit.MouseLeave:Connect(function() UI.tween(slipHolder, 0.1, { Rotation = 2 }) end)
		hit.Activated:Connect(openBreakdown)
	end

	UI.button(root, "Main menu", { style = "paper", pos = UDim2.fromOffset(650, 480), size = UDim2.fromOffset(136, 46), textSize = 15, onClick = function()
		app:go("Title")
	end })
	UI.button(root, "Case files", { pos = UDim2.fromOffset(796, 480), size = UDim2.fromOffset(136, 46), textSize = 15, onClick = function()
		app:go("CaseSelect")
	end })
end

return Ending
