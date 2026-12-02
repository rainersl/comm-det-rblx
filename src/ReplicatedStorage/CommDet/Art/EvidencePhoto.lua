-- Evidence photos (Jānis's pictures, Case 01) drawn from GUI frames only, like real camera shots:
-- hard on-camera flash that falls off into the dark, film grain, a soft vignette and an orange
-- date-back timestamp in the corner (only when the photo data gives a time).
--   EvidencePhoto.draw(UI, parent, ph) -> CanvasGroup (fills parent; parent is the 226x226 photo area)
--   ph.plume = night shot of the cloudy discharge at the outflow pipe
--   ph.fish  = dead fish on the muddy bank among the reeds
--   ph.time  = optional "02:14"; otherwise the time at the start of the caption is used, if there is one
local EvidencePhoto = {}

local S = 226 -- photo size in stage px

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local rgb = Color3.fromRGB

local function photoTime(ph)
	if type(ph.time) == "string" and ph.time ~= "" then return ph.time end
	local cap = ph.caption
	local s = type(cap) == "table" and cap[1] or cap
	if type(s) ~= "string" then return nil end
	local h, m = string.match(s, "^%s*(%d%d?)[:%.](%d%d)")
	if h then return ("%02d:%02d"):format(tonumber(h) or 0, tonumber(m) or 0) end
	return nil
end

function EvidencePhoto.draw(UI, parent, ph)
	local F = UI.F
	-- a CanvasGroup clips its content even inside the rotated polaroid (ClipsDescendants does not)
	local photo = UI.new("CanvasGroup", { Name = "EvidencePhoto", BackgroundColor3 = BLACK, BackgroundTransparency = 0, BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1), Parent = parent })

	local function fr(p)
		p.Parent = p.Parent or photo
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
	local function fade(obj, rot, transp) return grad(obj, { WHITE, WHITE }, rot, transp) end
	local FADE_X = { { 0, 1 }, { 0.25, 0 }, { 0.75, 0 }, { 1, 1 } }
	-- soft round light/shadow made of stacked ellipses (a radial falloff)
	local function glow(cx, cy, w, h, col, steps, t, parent2)
		for i = steps, 1, -1 do
			round(fr({ BackgroundColor3 = col, BackgroundTransparency = t, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy),
				Size = UDim2.fromOffset(math.floor(w * i / steps), math.floor(h * i / steps)), Parent = parent2 }))
		end
	end
	-- film grain: tiny light and dark specks, the same every time
	local function grain(seed, n, strength)
		local r = Random.new(seed)
		for k = 1, n do
			local light = k % 2 == 0
			local sz = r:NextInteger(1, 2)
			fr({ BackgroundColor3 = light and rgb(230, 226, 214) or BLACK, BackgroundTransparency = r:NextNumber(strength, math.min(0.97, strength + 0.2)),
				Position = UDim2.fromOffset(r:NextInteger(0, S - 1), r:NextInteger(0, S - 1)), Size = UDim2.fromOffset(sz, sz), ZIndex = 8 })
		end
		-- a couple of dust hairs on the print
		for k = 1, 2 do
			fr({ BackgroundColor3 = rgb(240, 236, 226), BackgroundTransparency = 0.6, Rotation = r:NextNumber(-60, 60),
				Position = UDim2.fromOffset(r:NextInteger(20, S - 40), r:NextInteger(20, S - 30)), Size = UDim2.fromOffset(r:NextInteger(8, 16), 1), ZIndex = 8 })
		end
	end
	-- lens vignette: four soft dark edges
	local function vignette(strength)
		for _, v in { { UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 60), 90 }, { UDim2.new(0, 0, 1, -60), UDim2.new(1, 0, 0, 60), 270 },
			{ UDim2.new(0, 0, 0, 0), UDim2.new(0, 60, 1, 0), 0 }, { UDim2.new(1, -60, 0, 0), UDim2.new(0, 60, 1, 0), 180 } } do
			local vg = fr({ BackgroundColor3 = BLACK, Position = v[1], Size = v[2], ZIndex = 7 })
			fade(vg, v[3], { { 0, strength }, { 1, 1 } })
		end
	end
	local function timestamp(t)
		if not t then return end
		local col = rgb(255, 146, 46)
		UI.text({ Text = t, FontFace = F.mono, TextSize = 14, TextColor3 = col, TextTransparency = 0.05,
			TextStrokeColor3 = rgb(255, 110, 20), TextStrokeTransparency = 0.8, TextXAlignment = Enum.TextXAlignment.Right,
			TextYAlignment = Enum.TextYAlignment.Center, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -7),
			Size = UDim2.fromOffset(60, 16), ZIndex = 10, Parent = photo })
	end

	------------------------------------------------------------------ night: discharge at the pipe
	local function plumeShot()
		local r = Random.new(214)
		-- night sky: almost black, a little lighter low down where the town glows
		local sky = fr({ BackgroundColor3 = WHITE, Size = UDim2.new(1, 0, 0, 90) })
		grad(sky, { { 0, rgb(4, 5, 10) }, { 0.7, rgb(14, 16, 26) }, { 1, rgb(34, 32, 40) } })
		-- the moon behind thin cloud, small and blown out
		glow(186, 26, 50, 50, rgb(200, 204, 214), 6, 0.95)
		round(fr({ BackgroundColor3 = rgb(236, 236, 226), Position = UDim2.fromOffset(180, 20), Size = UDim2.fromOffset(12, 12) }))
		local veil = fr({ BackgroundColor3 = rgb(60, 62, 76), BackgroundTransparency = 0.55, Position = UDim2.fromOffset(120, 22), Size = UDim2.fromOffset(110, 12) })
		fade(veil, 0, FADE_X)
		for k = 1, 6 do
			round(fr({ BackgroundColor3 = rgb(200, 204, 230), BackgroundTransparency = r:NextNumber(0.3, 0.7), Position = UDim2.fromOffset(r:NextInteger(4, 150), r:NextInteger(4, 40)),
				Size = UDim2.fromOffset(1, 1) }))
		end
		-- far bank: black trees, the plant fence and a distant light
		local x = -10
		while x < S do
			local s = r:NextInteger(20, 34)
			round(fr({ BackgroundColor3 = rgb(6, 7, 9), Position = UDim2.fromOffset(x, 62 - s * 0.6), Size = UDim2.fromOffset(s, s) }))
			x += r:NextInteger(12, 20)
		end
		fr({ BackgroundColor3 = rgb(6, 7, 9), Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 0, 40) })
		glow(204, 66, 18, 12, rgb(255, 200, 120), 3, 0.9)
		round(fr({ BackgroundColor3 = rgb(255, 222, 160), Position = UDim2.fromOffset(202, 64), Size = UDim2.fromOffset(4, 3) }))

		-- dark river under the flash
		local water = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(0, 112), Size = UDim2.new(1, 0, 1, -112) })
		grad(water, { { 0, rgb(14, 16, 18) }, { 0.5, rgb(26, 28, 28) }, { 1, rgb(40, 40, 36) } })

		-- concrete headwall, hit hard by the flash: blown out in the middle, falling off to the sides
		local wall = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(14, 56), Size = UDim2.fromOffset(140, 62) })
		grad(wall, { { 0, rgb(70, 70, 66) }, { 0.35, rgb(176, 174, 166) }, { 0.55, rgb(198, 196, 188) }, { 1, rgb(60, 60, 56) } }, 0)
		local cap = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(10, 50), Size = UDim2.fromOffset(148, 8) })
		grad(cap, { { 0, rgb(80, 80, 76) }, { 0.45, rgb(222, 220, 212) }, { 1, rgb(70, 70, 66) } }, 0)
		-- hard flash shadow under the capping and down one side
		fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.5, Position = UDim2.fromOffset(14, 58), Size = UDim2.fromOffset(140, 3) })
		local side = fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.4, Position = UDim2.fromOffset(150, 56), Size = UDim2.fromOffset(10, 62) })
		fade(side, 0, { { 0, 0 }, { 1, 1 } })
		-- stains, cracks and wet moss at the waterline
		for k = 1, 7 do
			local w = r:NextInteger(6, 18)
			round(fr({ BackgroundColor3 = rgb(70, 62, 50), BackgroundTransparency = r:NextNumber(0.6, 0.85), Position = UDim2.fromOffset(r:NextInteger(18, 136), r:NextInteger(60, 104)),
				Size = UDim2.fromOffset(w, math.floor(w * 0.6)) }))
		end
		fr({ BackgroundColor3 = rgb(40, 40, 38), BackgroundTransparency = 0.5, Rotation = 64, Position = UDim2.fromOffset(120, 70), Size = UDim2.fromOffset(14, 1) })
		fr({ BackgroundColor3 = rgb(40, 40, 38), BackgroundTransparency = 0.5, Rotation = -30, Position = UDim2.fromOffset(126, 80), Size = UDim2.fromOffset(10, 1) })
		local moss = fr({ BackgroundColor3 = rgb(54, 70, 40), Position = UDim2.fromOffset(14, 104), Size = UDim2.fromOffset(140, 14) })
		fade(moss, 90, { { 0, 1 }, { 1, 0.2 } })
		-- brown streaks below the pipe mouth
		for k = -1, 1 do
			local st = fr({ BackgroundColor3 = rgb(120, 84, 44), Position = UDim2.fromOffset(74 + k * 9, 96), Size = UDim2.fromOffset(5, 20) })
			fade(st, 90, { { 0, 0.3 }, { 1, 1 } })
		end
		-- the pipe mouth
		local cx, cy, R = 78, 80, 17
		local rim = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(R * 2 + 8, R * 2 + 8) }))
		grad(rim, { rgb(236, 234, 226), rgb(110, 108, 100) }, 115)
		local bore = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(R * 2, R * 2) }))
		grad(bore, { rgb(2, 2, 2), rgb(30, 28, 24) })
		-- the discharge: grey, milky water gushing out (blurred by the slow shutter)
		local flow = rgb(196, 194, 180)
		local lip = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(cx, cy + R), Size = UDim2.fromOffset(26, 10) }))
		grad(lip, { rgb(226, 224, 212), flow })
		local fall = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(cx, cy + R - 4), Size = UDim2.fromOffset(26, 120 - (cy + R - 4)) })
		UI.corner(8).Parent = fall
		grad(fall, { rgb(226, 224, 212), rgb(176, 174, 160) }, 0, { { 0, 0.7 }, { 0.2, 0.05 }, { 0.8, 0.05 }, { 1, 0.7 } })
		for k = 0, 3 do
			local streak = fr({ BackgroundColor3 = WHITE, BackgroundTransparency = 0.5, Position = UDim2.fromOffset(cx - 9 + k * 6, cy + R - 2), Size = UDim2.fromOffset(1, 22) })
			fade(streak, 90, { { 0, 0.2 }, { 1, 1 } })
		end

		-- the plume: a soft cloud of grey water spreading from the outlet towards the camera,
		-- built from many faint overlapping blobs so it has no hard edges
		local plume = UI.new("CanvasGroup", { BackgroundTransparency = 1, GroupTransparency = 0.2, Position = UDim2.fromOffset(0, 108), Size = UDim2.fromOffset(S, S - 108), Parent = photo })
		local pc = rgb(180, 176, 154)
		for k = 1, 22 do
			local t = k / 22
			local w = math.floor(40 + t * 150 + r:NextInteger(-12, 12))
			local h = math.floor(14 + t * 30)
			local px = cx + 6 + t * 64 + r:NextNumber(-1, 1) * (10 + t * 36)
			local py = 4 + (t ^ 0.85) * 100 + r:NextInteger(-3, 3)
			local p = round(fr({ BackgroundColor3 = WHITE, BackgroundTransparency = 0.5 + t * 0.2 + r:NextNumber(0, 0.12), AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(px, py), Size = UDim2.fromOffset(w, h), Parent = plume }))
			grad(p, { pc:Lerp(WHITE, 0.2), pc:Lerp(rgb(90, 90, 82), 0.2 + t * 0.2) }, 0, { { 0, 1 }, { 0.3, 0.15 }, { 0.7, 0.2 }, { 1, 1 } })
		end
		-- darker gaps of clear river between the billows
		for k = 1, 7 do
			local w = r:NextInteger(14, 36)
			local gap = round(fr({ BackgroundColor3 = rgb(18, 20, 20), BackgroundTransparency = r:NextNumber(0.72, 0.86), AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(cx + 10 + r:NextInteger(-30, 90), r:NextInteger(30, 110)), Size = UDim2.fromOffset(w + 10, math.floor(w * 0.22)), Parent = plume }))
			fade(gap, 0, FADE_X)
			gap.Name = "Gap"
		end
		-- the flash catches the tops of the billows
		for k = 1, 12 do
			local w = r:NextInteger(8, 22)
			local t = k / 12
			local hl = round(fr({ BackgroundColor3 = rgb(232, 230, 220), BackgroundTransparency = r:NextNumber(0.4, 0.7), AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(cx + t * 60 + r:NextInteger(-30, 30) * t, 4 + t * 80 + r:NextInteger(-4, 4)), Size = UDim2.fromOffset(w, 2), Parent = plume }))
			fade(hl, 0, FADE_X)
		end
		-- slow swirls where the plume curls into the river
		for k = 1, 3 do
			local w = r:NextInteger(18, 34)
			local e = round(fr({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Rotation = r:NextNumber(-12, 12),
				Position = UDim2.fromOffset(cx + 24 + k * 22, 30 + k * 18), Size = UDim2.fromOffset(w, math.floor(w * 0.35)), Parent = plume }))
			UI.stroke(rgb(220, 218, 206), 1, 0.7).Parent = e
		end
		-- churned foam at the foot of the falling water
		for k = 1, 10 do
			local w = r:NextInteger(5, 12)
			round(fr({ BackgroundColor3 = rgb(240, 238, 228), BackgroundTransparency = r:NextNumber(0.05, 0.4), AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(cx + r:NextInteger(-18, 18), r:NextInteger(2, 12)), Size = UDim2.fromOffset(w, math.floor(w * 0.55)), Parent = plume }))
		end

		-- flash on the water: a hot spot in front of the camera, then dark
		glow(118, 196, 150, 60, rgb(170, 176, 180), 6, 0.93)
		for k = 1, 9 do
			local y = 150 + k * 8
			local rp = fr({ BackgroundColor3 = rgb(230, 232, 236), BackgroundTransparency = 0.35 + k * 0.05, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(118 + r:NextInteger(-24, 24), y), Size = UDim2.fromOffset(r:NextInteger(14, 40), 1) })
			fade(rp, 0, FADE_X)
		end
		-- a few specks of scum floating close to the lens, lit hard
		for k = 1, 6 do
			round(fr({ BackgroundColor3 = rgb(236, 232, 214), BackgroundTransparency = 0.2, Position = UDim2.fromOffset(r:NextInteger(90, 200), r:NextInteger(150, 214)),
				Size = UDim2.fromOffset(r:NextInteger(2, 5), 2) }))
		end
		-- the bow of Jānis's boat in the corner, very close and burnt out by the flash
		local bow = fr({ BackgroundColor3 = WHITE, Rotation = -24, Position = UDim2.fromOffset(-30, 196), Size = UDim2.fromOffset(90, 50) })
		UI.corner(10).Parent = bow
		grad(bow, { rgb(130, 46, 36), rgb(40, 14, 10) }, 70)
		local gun = fr({ BackgroundColor3 = rgb(220, 210, 196), Rotation = -24, Position = UDim2.fromOffset(-30, 193), Size = UDim2.fromOffset(92, 3) })
		fade(gun, 0, { { 0, 0.2 }, { 1, 0.8 } })

		-- flash falloff: the corners sink into black
		for _, c in { { 0, 0 }, { S, 0 }, { 0, S }, { S, S } } do
			glow(c[1], c[2], 220, 200, BLACK, 5, 0.86)
		end
		vignette(0.15)
		grain(214, 150, 0.72)
	end

	------------------------------------------------------------------ morning: dead fish on the bank
	local function fishShot()
		local r = Random.new(730)
		-- the river at the top of the frame, dull grey in the early light
		local water = fr({ BackgroundColor3 = WHITE, Size = UDim2.new(1, 0, 0, 72) })
		grad(water, { { 0, rgb(92, 102, 104) }, { 1, rgb(122, 128, 120) } })
		for k = 1, 10 do
			local rp = fr({ BackgroundColor3 = rgb(196, 204, 206), BackgroundTransparency = r:NextNumber(0.5, 0.8), Position = UDim2.fromOffset(r:NextInteger(-20, S - 20), r:NextInteger(4, 58)),
				Size = UDim2.fromOffset(r:NextInteger(20, 70), 1) })
			fade(rp, 0, FADE_X)
		end
		-- a fish floating belly-up further out
		local floater = round(fr({ BackgroundColor3 = WHITE, Rotation = 8, Position = UDim2.fromOffset(150, 26), Size = UDim2.fromOffset(22, 6) }))
		grad(floater, { rgb(236, 236, 228), rgb(160, 164, 158) })
		-- a brown line of scum and foam along the waterline
		for k = 0, 11 do
			local fw = r:NextInteger(16, 30)
			round(fr({ BackgroundColor3 = rgb(206, 196, 160), BackgroundTransparency = r:NextNumber(0.2, 0.5), Position = UDim2.fromOffset(k * 20 - 8, 62 + r:NextInteger(-3, 4)),
				Size = UDim2.fromOffset(fw, 5) }))
		end

		-- wet mud, lit by the flash in the middle
		local mud = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, 0, 1, -66) })
		grad(mud, { { 0, rgb(92, 82, 62) }, { 0.5, rgb(110, 98, 74) }, { 1, rgb(70, 60, 44) } })
		local edge = fr({ BackgroundColor3 = rgb(60, 54, 42), Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, 0, 0, 10) })
		fade(edge, 90, { { 0, 0.2 }, { 1, 1 } })
		-- puddles reflecting the pale sky
		for k = 1, 5 do
			local w = r:NextInteger(26, 56)
			local pd = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(r:NextInteger(0, S - w), r:NextInteger(84, 206)), Size = UDim2.fromOffset(w, math.floor(w * 0.22)) }))
			grad(pd, { rgb(150, 156, 156), rgb(90, 90, 80) }, 90, { { 0, 0.55 }, { 0.5, 0.7 }, { 1, 0.9 } })
		end
		-- pebbles and small stones with hard flash shadows
		for k = 1, 18 do
			local w = r:NextInteger(3, 9)
			local px, py = r:NextInteger(0, S - 10), r:NextInteger(80, 220)
			round(fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.6, Position = UDim2.fromOffset(px + 1, py + 2), Size = UDim2.fromOffset(w, math.max(2, math.floor(w * 0.6))) }))
			local st = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(px, py), Size = UDim2.fromOffset(w, math.max(2, math.floor(w * 0.6))) }))
			grad(st, { rgb(190, 184, 170), rgb(96, 90, 80) }, 70)
		end
		-- a boot print in the mud
		for k = 0, 1 do
			local bp = round(fr({ BackgroundColor3 = rgb(54, 46, 34), BackgroundTransparency = 0.45, Rotation = -16, Position = UDim2.fromOffset(176 + k * 16, 178 - k * 26), Size = UDim2.fromOffset(12, 26) }), UDim.new(0.4, 0))
			for j = 0, 3 do
				fr({ BackgroundColor3 = rgb(40, 34, 26), BackgroundTransparency = 0.4, Position = UDim2.fromOffset(2, 4 + j * 5), Size = UDim2.fromOffset(8, 1), Parent = bp })
			end
		end

		-- reeds: broken and flattened stems lying on the mud, standing reeds at the sides
		for k = 1, 10 do
			local lr = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Rotation = r:NextNumber(-30, 30),
				Position = UDim2.fromOffset(r:NextInteger(10, S - 10), r:NextInteger(86, 216)), Size = UDim2.fromOffset(r:NextInteger(40, 90), 2) })
			grad(lr, { rgb(170, 150, 96), rgb(110, 98, 60) }, 0)
		end
		local function reed(x, h, rot, col)
			local b = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 1), Rotation = rot, Position = UDim2.fromOffset(x, S + 6), Size = UDim2.fromOffset(r:NextInteger(3, 5), h), ZIndex = 4 })
			UI.corner(UDim.new(0.5, 0)).Parent = b
			grad(b, { col:Lerp(WHITE, 0.2), col:Lerp(BLACK, 0.4) }, 0)
			return b
		end
		for k = 1, 9 do
			reed(r:NextInteger(-4, 26), r:NextInteger(120, 230), r:NextNumber(-6, 16), k % 3 == 0 and rgb(150, 138, 84) or rgb(84, 110, 60))
		end
		for k = 1, 7 do
			reed(r:NextInteger(202, 232), r:NextInteger(110, 210), r:NextNumber(-16, 4), k % 3 == 0 and rgb(150, 138, 84) or rgb(78, 104, 56))
		end
		-- a cattail head leaning in
		local head = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 12, Position = UDim2.fromOffset(30, 40), Size = UDim2.fromOffset(7, 22), ZIndex = 4 })
		UI.corner(UDim.new(0.5, 0)).Parent = head
		grad(head, { rgb(140, 92, 54), rgb(60, 36, 22) }, 0)

		-- the dead fish: dark backs, silver bellies catching the flash, cloudy eyes, red gills
		local fishes = {
			{ 52, 120, 56, -18, true }, { 112, 110, 48, 12, false }, { 150, 150, 60, -8, true }, { 78, 168, 44, 26, false },
			{ 128, 196, 50, -30, true }, { 182, 96, 36, 40, false }, { 40, 210, 40, 4, true }, { 100, 140, 30, -50, false }, { 190, 200, 34, 18, false },
		}
		for i, f in fishes do
			local len, h = f[3], math.max(8, math.floor(f[3] * 0.28))
			local onSide = f[5]
			local holder = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Rotation = f[4], Position = UDim2.fromOffset(f[1], f[2]),
				Size = UDim2.fromOffset(len + 14, h + 10), ZIndex = 3, Parent = photo })
			local y0 = 4
			local function bodyGrad(obj)
				if onSide then
					-- lying on its side: dark olive back, silver flank, white belly
					grad(obj, { { 0, rgb(46, 58, 50) }, { 0.3, rgb(104, 116, 106) }, { 0.55, rgb(196, 200, 194) }, { 0.8, rgb(240, 240, 234) }, { 1, rgb(196, 198, 192) } })
				else
					-- belly up: pale, with the grey back showing only along one edge
					grad(obj, { { 0, rgb(226, 228, 222) }, { 0.45, rgb(246, 246, 240) }, { 0.85, rgb(170, 174, 168) }, { 1, rgb(96, 104, 98) } })
				end
			end
			-- hard flash shadow, offset down-right
			round(fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.5, Position = UDim2.fromOffset(4, y0 + 3), Size = UDim2.fromOffset(len, h), ZIndex = 3, Parent = holder }))
			-- forked tail fin
			for side = -1, 1, 2 do
				local fin = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0, 0.5), Rotation = side * 32, Position = UDim2.fromOffset(len - 4, y0 + h / 2 + side * 1),
					Size = UDim2.fromOffset(math.floor(h * 0.95), math.max(2, math.floor(h * 0.4))), ZIndex = 3, Parent = holder })
				UI.corner(UDim.new(0.5, 0)).Parent = fin
				grad(fin, { rgb(150, 150, 140), rgb(84, 86, 80) }, 0)
			end
			-- tapering tail end, then the main body
			local tailEnd = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(math.floor(len * 0.5), y0 + h / 2),
				Size = UDim2.fromOffset(math.floor(len * 0.5), math.floor(h * 0.55)), ZIndex = 3, Parent = holder }))
			bodyGrad(tailEnd)
			local body = round(fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(0, y0), Size = UDim2.fromOffset(math.floor(len * 0.8), h), ZIndex = 3, Parent = holder }))
			bodyGrad(body)
			-- darker head and the red gill slit behind it
			local headShade = round(fr({ BackgroundColor3 = rgb(70, 74, 66), BackgroundTransparency = 0.62, Position = UDim2.fromOffset(0, y0), Size = UDim2.fromOffset(math.floor(len * 0.26), h), ZIndex = 3, Parent = holder }))
			headShade.Name = "Head"
			local gill = round(fr({ BackgroundColor3 = rgb(168, 46, 44), BackgroundTransparency = 0.35, Position = UDim2.fromOffset(math.floor(len * 0.23), y0 + math.floor(h * 0.18)),
				Size = UDim2.fromOffset(2, math.floor(h * 0.64)), ZIndex = 3, Parent = holder }))
			gill.Name = "Gill"
			-- pectoral fin
			local pec = round(fr({ BackgroundColor3 = rgb(190, 176, 150), BackgroundTransparency = 0.25, Rotation = 24, Position = UDim2.fromOffset(math.floor(len * 0.28), y0 + math.floor(h * 0.55)),
				Size = UDim2.fromOffset(math.floor(len * 0.14), 3), ZIndex = 3, Parent = holder }))
			pec.Name = "Fin"
			if onSide then
				local dorsal = fr({ BackgroundColor3 = rgb(56, 64, 56), Rotation = -14, Position = UDim2.fromOffset(math.floor(len * 0.38), y0 - 2), Size = UDim2.fromOffset(math.floor(len * 0.24), 3), ZIndex = 3, Parent = holder })
				UI.corner(UDim.new(0.5, 0)).Parent = dorsal
				-- the lateral line
				local lat = fr({ BackgroundColor3 = rgb(60, 66, 60), BackgroundTransparency = 0.55, Position = UDim2.fromOffset(math.floor(len * 0.26), y0 + math.floor(h * 0.42)), Size = UDim2.fromOffset(math.floor(len * 0.62), 1), ZIndex = 3, Parent = holder })
				fade(lat, 0, { { 0, 0 }, { 1, 1 } })
			end
			-- specular flash highlight on the wet belly, and a few scale glints
			local hi = fr({ BackgroundColor3 = WHITE, BackgroundTransparency = 0.1, Position = UDim2.fromOffset(math.floor(len * 0.22), y0 + math.floor(h * (onSide and 0.68 or 0.35))),
				Size = UDim2.fromOffset(math.floor(len * 0.5), 1), ZIndex = 3, Parent = holder })
			fade(hi, 0, FADE_X)
			for g = 1, 3 do
				fr({ BackgroundColor3 = WHITE, BackgroundTransparency = 0.35, Position = UDim2.fromOffset(math.floor(len * (0.32 + g * 0.11)), y0 + math.floor(h * 0.5) + (g % 2)),
					Size = UDim2.fromOffset(1, 1), ZIndex = 3, Parent = holder })
			end
			-- cloudy eye
			local eye = round(fr({ BackgroundColor3 = rgb(222, 216, 194), Position = UDim2.fromOffset(math.floor(len * 0.08), y0 + math.floor(h * 0.24)), Size = UDim2.fromOffset(4, 4), ZIndex = 3, Parent = holder }))
			round(fr({ BackgroundColor3 = rgb(40, 40, 36), BackgroundTransparency = 0.35, Position = UDim2.fromOffset(1, 1), Size = UDim2.fromOffset(2, 2), ZIndex = 3, Parent = eye }))
			-- mud smeared on the lower side
			local smear = fr({ BackgroundColor3 = rgb(80, 66, 46), BackgroundTransparency = 0.45, Position = UDim2.fromOffset(math.floor(len * 0.4), y0 + h - 3), Size = UDim2.fromOffset(math.floor(len * 0.38), 3), ZIndex = 3, Parent = holder })
			fade(smear, 0, FADE_X)
			if i % 3 == 1 then
				-- a fly on the body
				round(fr({ BackgroundColor3 = rgb(16, 16, 16), Position = UDim2.fromOffset(math.floor(len * 0.55), y0 + math.floor(h * 0.25)), Size = UDim2.fromOffset(2, 2), ZIndex = 3, Parent = holder }))
			end
		end

		-- dark wet blotches in the mud
		for k = 1, 8 do
			local w = r:NextInteger(16, 40)
			local b = round(fr({ BackgroundColor3 = rgb(50, 42, 30), BackgroundTransparency = r:NextNumber(0.7, 0.85), Position = UDim2.fromOffset(r:NextInteger(-10, S - 20), r:NextInteger(80, 216)),
				Size = UDim2.fromOffset(w, math.floor(w * 0.4)), ZIndex = 2 }))
			b.Name = "Wet"
		end
		-- grey morning light with a weak flash: brighter centre, darker edges
		glow(S / 2, 140, 260, 200, rgb(255, 250, 236), 5, 0.965)
		vignette(0.35)
		-- cool cast of a cheap print
		local cast = fr({ BackgroundColor3 = rgb(110, 130, 140), BackgroundTransparency = 0.88, Size = UDim2.fromScale(1, 1), ZIndex = 7 })
		cast.Name = "ColourCast"
		grain(730, 110, 0.78)
	end

	------------------------------------------------------------------ anything else: a plain, dim shot of the river
	local function genericShot()
		local sky = fr({ BackgroundColor3 = WHITE, Size = UDim2.new(1, 0, 0.5, 0) })
		grad(sky, { rgb(120, 130, 140), rgb(176, 180, 178) })
		local bank = fr({ BackgroundColor3 = rgb(56, 70, 52), Position = UDim2.new(0, 0, 0.42, 0), Size = UDim2.new(1, 0, 0, 22) })
		bank.Name = "Bank"
		local water = fr({ BackgroundColor3 = WHITE, Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.new(1, 0, 0.5, 0) })
		grad(water, { rgb(110, 120, 120), rgb(50, 56, 56) })
		vignette(0.3)
		grain(5, 90, 0.78)
	end

	if ph.plume then
		plumeShot()
	elseif ph.fish then
		fishShot()
	else
		genericShot()
	end
	timestamp(photoTime(ph))
	-- a faint sheen on the glossy print
	local gloss = fr({ BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, Rotation = 0, Size = UDim2.fromScale(1, 1), ZIndex = 10 })
	fade(gloss, 35, { { 0, 0.4 }, { 0.3, 1 }, { 1, 1 } })
	return photo
end

return EvidencePhoto
