-- The shared illustrated map of Vecupe (used by every case on the Map screen), drawn like a
-- printed tourist map: paper with folds and grain, relief contours, forests with tree symbols,
-- fields with crop rows, the Dzirnupe with banks, shallows and the estuary towards the Baltic,
-- cased roads, the railway, the town with shaded roofs, the plant, and case landmarks.
-- Built only from GUI frames (gradients, strokes, corners). Light comes from the north-west.
-- Coordinates are inside the 690 x 516 map paper.
-- Z order: 1 terrain, 2 water/roads/buildings, 3 landmarks, 4 labels and paper texture.
-- (Map.lua draws its tint at 5 and markers at 9+.)
local TweenService = game:GetService("TweenService")

local VecupeMap = {}

VecupeMap.WATER = Color3.fromRGB(118, 158, 184)
VecupeMap.LAND = Color3.fromRGB(226, 228, 206)

-- The Dzirnupe, as drawn in Case 01 (used when a case has no riverPath of its own)
VecupeMap.RIVER = {
	Vector2.new(165, -10), Vector2.new(185, 70), Vector2.new(235, 145), Vector2.new(325, 200),
	Vector2.new(430, 218), Vector2.new(520, 262), Vector2.new(600, 300), Vector2.new(700, 318),
}

local MW, MH = 690, 516
local V = Vector2.new
local rgb = Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

local INK_PENCIL = rgb(92, 84, 70)
local SHADOW = rgb(70, 62, 46)
local SAND = rgb(226, 204, 152)
local CONTOUR = rgb(170, 128, 84)
local HEDGE = rgb(98, 124, 76)
local WATER_INK = rgb(60, 96, 128)

------------------------------------------------------------------------
-- small drawing helpers (U = UIKit, set by drawBase / drawLandmarks)
------------------------------------------------------------------------
local U

local function box(parent, x, y, w, h, color, z, t, rot, anchor)
	return U.frame({ BackgroundColor3 = color, BackgroundTransparency = t or 0, Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h), ZIndex = z or 1, Rotation = rot or 0, AnchorPoint = anchor, Parent = parent })
end
local function round(obj, r)
	U.corner(r or UDim.new(0.5, 0)).Parent = obj
	return obj
end
local function grad(obj, cols, rot, transp)
	local seq
	if typeof(cols[1]) == "Color3" then
		seq = ColorSequence.new(cols[1], cols[2])
	else
		local kps = {}
		for _, k in cols do table.insert(kps, ColorSequenceKeypoint.new(k[1], k[2])) end
		seq = ColorSequence.new(kps)
	end
	local g = U.new("UIGradient", { Color = seq, Rotation = rot or 90, Parent = obj })
	if transp then
		local kps = {}
		for _, k in transp do table.insert(kps, NumberSequenceKeypoint.new(k[1], k[2])) end
		g.Transparency = NumberSequence.new(kps)
	end
	return g
end
local function shade(c, k) return c:Lerp(BLACK, k) end
local function tint(c, k) return c:Lerp(WHITE, k) end
-- an ellipse (rounded frame) centred on x, y
local function oval(parent, x, y, w, h, color, z, t)
	return round(box(parent, x - w / 2, y - h / 2, w, h, color, z, t))
end
-- a straight piece between two points; capped = round ends so pieces join smoothly
local function seg(parent, a, b, w, color, z, t, capped)
	local d = b - a
	local len = d.Magnitude + (capped and w or 0)
	local mid = (a + b) / 2
	local f = U.frame({ BackgroundColor3 = color, BackgroundTransparency = t or 0, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(mid.X, mid.Y), Size = UDim2.fromOffset(len, w), Rotation = math.deg(math.atan2(d.Y, d.X)),
		ZIndex = z or 2, Parent = parent })
	if capped then round(f) end
	return f
end
local function polyline(parent, pts, w, color, z, t)
	for i = 1, #pts - 1 do seg(parent, pts[i], pts[i + 1], w, color, z, t, true) end
end
-- Catmull-Rom: a smooth curve through the points, n pieces per span
local function smooth(pts, n)
	local out = {}
	for i = 1, #pts - 1 do
		local p0, p1, p2, p3 = pts[math.max(i - 1, 1)], pts[i], pts[i + 1], pts[math.min(i + 2, #pts)]
		for k = 0, n - 1 do
			local t = k / n
			local t2, t3 = t * t, t * t * t
			table.insert(out, (p1 * 2 + (p2 - p0) * t + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * t2 + (p1 * 3 - p0 - p2 * 3 + p3) * t3) * 0.5)
		end
	end
	table.insert(out, pts[#pts])
	return out
end
-- points every `step` px along a polyline
local function resample(pts, step)
	local out = { pts[1] }
	local carry = 0
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local len = (b - a).Magnitude
		local d = step - carry
		while d <= len do
			table.insert(out, a:Lerp(b, d / len))
			d += step
		end
		carry = len - (d - step)
	end
	return out
end
local function loop(obj, t, props, delay)
	TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, delay or 0), props):Play()
end
local function inEllipses(list, x, y)
	for _, e in list do
		local dx, dy = (x - e[1]) / e[3], (y - e[2]) / e[4]
		if dx * dx + dy * dy <= 1 then return true end
	end
	return false
end
local function hitsRect(list, x, y, w, h)
	for _, r in list do
		if x < r[3] and x + w > r[1] and y < r[4] and y + h > r[2] then return true end
	end
	return false
end

-- a deciduous or pine tree symbol: soft shadow to the south-east, crown lit from the north-west
local function tree(parent, x, y, r, col, z, withShadow)
	if withShadow then oval(parent, x + r * 0.45, y + r * 0.55, r * 2, r * 1.8, SHADOW, z, 0.72) end
	local c = oval(parent, x, y, r * 2, r * 2, WHITE, z)
	grad(c, { tint(col, 0.28), shade(col, 0.22) }, 45)
	return c
end

-- a house seen from above: shadow, then a gabled roof (lit half, ridge, shaded half)
local ROOFS = { rgb(186, 104, 84), rgb(176, 96, 78), rgb(196, 122, 96), rgb(150, 146, 140), rgb(120, 116, 112), rgb(142, 112, 86) }
local function house(parent, x, y, w, h, roof, z)
	box(parent, x + 1.5, y + 2, w, h, SHADOW, z, 0.62)
	local r = box(parent, x, y, w, h, WHITE, z)
	local lit, dark = tint(roof, 0.22), shade(roof, 0.18)
	grad(r, { { 0, lit }, { 0.47, tint(roof, 0.08) }, { 0.53, roof }, { 1, dark } }, w >= h and 90 or 0)
	return r
end

------------------------------------------------------------------------
-- The plant buildings (shared by Case 01's plant location and the "plant" landmark):
-- a sawtooth-roofed hall with a front wall, a silo and a banded chimney with drifting smoke.
------------------------------------------------------------------------
local function plantWorks(map, cx, cy, w, h, z, chim)
	local x0, y0 = cx - w / 2, cy - h / 2
	local wallH = math.floor(h * 0.26)
	local roofH = h - wallH
	-- cast shadow on the ground
	box(map, x0 + 5, y0 + 6, w, h, SHADOW, z, 0.6)
	-- front (south) wall with a row of windows and a loading door
	local wall = box(map, x0, y0 + roofH, w, wallH, WHITE, z)
	grad(wall, { rgb(150, 152, 156), rgb(104, 106, 112) }, 0)
	for i = 0, 5 do
		box(map, x0 + 5 + i * (w - 10) / 6, y0 + roofH + 2, 5, 3, rgb(54, 62, 74), z)
	end
	box(map, x0 + w * 0.62, y0 + roofH + 1, 9, wallH - 1, rgb(70, 72, 78), z)
	-- sawtooth roof: each bay a lit slope and a dark glazed slope
	for i = 0, 2 do
		local bay = box(map, x0 + i * w / 3, y0, w / 3 + 0.5, roofH, WHITE, z)
		grad(bay, { { 0, rgb(186, 188, 190) }, { 0.6, rgb(150, 152, 156) }, { 0.64, rgb(82, 92, 108) }, { 1, rgb(60, 68, 82) } }, 0)
	end
	local edge = box(map, x0, y0, w, h, WHITE, z, 1)
	U.stroke(rgb(52, 52, 56), 1, 0.35).Parent = edge
	for i = 0, 1 do
		box(map, x0 + 8 + i * 30, y0 + 4, 5, 4, rgb(210, 210, 206), z)
	end
	-- silo at the west end
	local silo = oval(map, x0 - 2, y0 + roofH * 0.45, 16, 16, WHITE, z)
	grad(silo, { rgb(228, 228, 224), rgb(130, 132, 136) }, 45)
	oval(map, x0 - 2, y0 + roofH * 0.45, 5, 5, rgb(110, 112, 116), z)
	-- chimney: banded cylinder standing on the roof, its shadow falling south-east
	local chX, chTop, chW, chBase = chim.x, chim.top, chim.w, chim.base
	seg(map, V(chX + chW / 2, chBase), V(chX + chW / 2 + 22, chBase + 14), chW - 2, SHADOW, z, 0.6)
	local ch = box(map, chX, chTop, chW, chBase - chTop, WHITE, z)
	grad(ch, { { 0, rgb(112, 112, 116) }, { 0.38, rgb(200, 198, 194) }, { 1, rgb(84, 84, 90) } }, 0)
	for k = 0, 1 do
		local band = box(map, chX, chTop + 3 + k * 7, chW, 3, WHITE, z)
		grad(band, { { 0, rgb(150, 50, 44) }, { 0.38, rgb(214, 86, 70) }, { 1, rgb(120, 40, 36) } }, 0)
	end
	oval(map, chX + chW / 2, chTop, chW, 4, rgb(46, 46, 50), z)
	-- smoke plume drifting east, thinning as it goes
	local smoke = U.new("CanvasGroup", { BackgroundTransparency = 1, GroupTransparency = 0.35, Position = UDim2.fromOffset(chX - 6, chTop - 40),
		Size = UDim2.fromOffset(90, 44), ZIndex = z, Parent = map })
	for k = 1, 5 do
		local p = oval(smoke, 10 + k * 13, 36 - k * 6, 10 + k * 5, 8 + k * 3, WHITE, 1)
		grad(p, { rgb(214, 212, 206), rgb(160, 158, 156) }, 45)
		p.BackgroundTransparency = (k - 1) * 0.12
		if k % 2 == 1 then loop(p, 3 + k * 0.6, { Position = p.Position + UDim2.fromOffset(5, -3), Size = p.Size + UDim2.fromOffset(4, 2) }) end
	end
end

------------------------------------------------------------------------
-- Base map. Returns nothing; draws into `map` (the map sheet).
------------------------------------------------------------------------
function VecupeMap.drawBase(UI, map, case)
	U = UI
	local F = UI.F
	local rng = Random.new(8)

	-- which landmarks this case draws (their ground stays clear)
	local lmKinds = {}
	if type(case.landmarks) == "table" then
		for _, lm in case.landmarks do
			if type(lm) == "table" and type(lm.kind) == "string" then lmKinds[lm.kind] = lm end
		end
	end
	local clearZones = {} -- ellipses with no trees
	local reserved = {} -- rects with no houses: { x1, y1, x2, y2 }
	if lmKinds.quarry then
		local q = lmKinds.quarry
		table.insert(clearZones, { q.x, q.y, (q.w or 96) / 2 + 16, (q.h or 64) / 2 + 14 })
	end
	if lmKinds.school then
		local s = lmKinds.school
		table.insert(clearZones, { s.x, s.y + 8, 52, 40 })
		table.insert(reserved, { s.x - 50, s.y - 36, s.x + 50, s.y + 44 })
	end
	if lmKinds.yard then
		local y = lmKinds.yard
		table.insert(clearZones, { y.x, y.y, (y.w or 90) / 2 + 10, (y.h or 56) / 2 + 10 })
		table.insert(reserved, { y.x - (y.w or 90) / 2 - 6, y.y - (y.h or 56) / 2 - 6, y.x + (y.w or 90) / 2 + 6, y.y + (y.h or 56) / 2 + 6 })
	end

	------------------------------------------------------------ paper and terrain (z 1)
	-- printed-paper tone: slightly warmer at the bottom right
	local tone = box(map, 0, 0, MW, MH, WHITE, 1)
	grad(tone, { rgb(240, 238, 214), rgb(214, 210, 182) }, 35, { { 0, 0.75 }, { 1, 0.55 } })

	-- relief: hills with contour lines (west and north-east)
	local function hill(cx, cy, rx, ry, rings, seed)
		local hr = Random.new(seed)
		local ph = { hr:NextNumber(0, 6.28), hr:NextNumber(0, 6.28), hr:NextNumber(0, 6.28) }
		local s = oval(map, cx + 4, cy + 3, rx * 2.1, ry * 2.1, WHITE, 1)
		grad(s, { rgb(250, 244, 214), rgb(176, 160, 120) }, 45, { { 0, 0.6 }, { 0.45, 0.92 }, { 1, 0.62 } })
		for k = 0, rings - 1 do
			local f = k / rings
			local sc = 1 - f * 0.84
			local ccx, ccy = cx + f * 12, cy + f * 8
			local ring = {}
			local N = 18
			for i = 0, N do
				local a = (i % N) / N * math.pi * 2
				local wob = 1 + 0.13 * math.sin(2 * a + ph[1]) + 0.07 * math.sin(3 * a + ph[2] + k * 0.5) + 0.04 * math.sin(5 * a + ph[3])
				table.insert(ring, V(ccx + math.cos(a) * rx * sc * wob, ccy + math.sin(a) * ry * sc * wob))
			end
			polyline(map, ring, k % 3 == 0 and 1.4 or 0.9, CONTOUR, 1, k % 3 == 0 and 0.42 or 0.6)
		end
	end
	hill(80, 110, 80, 60, 5, 11)
	hill(640, 56, 64, 42, 3, 5)

	-- floodplain meadow along the river
	local pts = case.riverPath or VecupeMap.RIVER
	local river = smooth(pts, 4)
	polyline(map, river, 70, rgb(208, 222, 176), 1)
	-- meadows
	for _, m in { { 170, 230, 120, 70 }, { 40, 260, 90, 60 }, { 300, 20, 120, 40 }, { 420, 300, 90, 50 } } do
		local g = oval(map, m[1], m[2], m[3], m[4], rgb(206, 220, 172), 1)
		grad(g, { WHITE, WHITE }, 0, { { 0, 1 }, { 0.3, 0.35 }, { 0.7, 0.35 }, { 1, 1 } })
	end
	-- marsh by the hut: little reed tufts
	for _ = 1, 10 do
		local x, y = rng:NextInteger(18, 150), rng:NextInteger(244, 292)
		box(map, x, y, 6, 1, rgb(92, 130, 140), 1, 0.35)
		box(map, x + 2, y - 3, 1, 3, HEDGE, 1, 0.3)
	end

	-- fields with crop rows and hedges
	local FIELD = {
		wheat = { rgb(238, 224, 160), rgb(220, 196, 128), rgb(196, 170, 104) },
		rape = { rgb(240, 232, 130), rgb(222, 208, 92), rgb(186, 172, 70) },
		green = { rgb(196, 214, 150), rgb(170, 194, 124), rgb(140, 166, 98) },
		plough = { rgb(214, 190, 150), rgb(188, 160, 120), rgb(156, 126, 92) },
		hay = { rgb(222, 226, 176), rgb(200, 206, 148), rgb(170, 178, 120) },
	}
	local function field(cx, cy, w, h, rot, kind)
		local K = FIELD[kind]
		local f = U.frame({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy),
			Size = UDim2.fromOffset(w, h), Rotation = rot, ZIndex = 1, Parent = map })
		grad(f, { K[1], K[2] }, 45)
		UI.stroke(HEDGE, 1.5, 0.45).Parent = f
		local n = math.max(2, math.floor(h / 7))
		for i = 1, n do
			box(f, 2, math.floor(i * h / (n + 1)), w - 4, 1, K[3], 1, 0.4)
		end
	end
	field(440, 150, 62, 56, -4, "wheat")
	field(446, 196, 70, 22, 5, "green")
	field(550, 150, 60, 56, 3, "rape")
	field(548, 205, 54, 36, 7, "plough")
	field(622, 150, 62, 54, -3, "green")
	field(676, 172, 44, 92, 0, "wheat")
	field(646, 236, 72, 38, 10, "hay")
	field(340, 22, 92, 36, 2, "wheat")
	field(432, 66, 54, 70, 2, "green")
	field(264, 230, 52, 46, 4, "plough")
	field(330, 240, 50, 34, 2, "wheat")
	field(424, 270, 42, 50, -3, "hay")
	field(198, 254, 50, 34, -6, "green")

	-- the brook past the fisherman's hut, joining the river
	local brook = smooth({ V(-10, 268), V(40, 262), V(96, 254), V(150, 230), V(198, 196), V(236, 152) }, 3)
	polyline(map, brook, 7, rgb(176, 190, 156), 1)
	polyline(map, brook, 4, rgb(140, 176, 198), 1)

	-- forests: a soft green area, then tree symbols lit from the north-west
	local function forest(areas, n, rMin, rMax, cols, baseCol, shadowEvery)
		for _, e in areas do
			local b = oval(map, e[1], e[2], e[3] * 2 + 10, e[4] * 2 + 10, WHITE, 1)
			grad(b, { tint(baseCol, 0.1), baseCol }, 45)
		end
		local placed = 0
		local tries = 0
		while placed < n and tries < n * 6 do
			tries += 1
			local e = areas[rng:NextInteger(1, #areas)]
			local x = e[1] + rng:NextNumber(-e[3], e[3])
			local y = e[2] + rng:NextNumber(-e[4], e[4])
			if inEllipses(areas, x, y) and not inEllipses(clearZones, x, y) and x > -6 and x < MW + 6 and y > -6 and y < MH + 6 then
				placed += 1
				tree(map, x, y, rng:NextNumber(rMin, rMax), cols[rng:NextInteger(1, #cols)], 1, placed % shadowEvery == 0)
			end
		end
	end
	local leafy = { rgb(118, 156, 96), rgb(104, 144, 88), rgb(132, 164, 100), rgb(96, 134, 84) }
	local piney = { rgb(80, 122, 94), rgb(70, 110, 86), rgb(92, 132, 98) }
	forest({ { 560, 40, 100, 46 }, { 640, 76, 60, 40 }, { 498, 34, 42, 32 }, { 620, 14, 90, 26 } }, 70, 4.5, 8, leafy, rgb(184, 206, 150), 2)
	forest({ { 56, 196, 56, 18 }, { 120, 184, 34, 16 } }, 20, 4, 6.5, leafy, rgb(186, 206, 152), 2)
	forest({ { 80, 420, 110, 86 }, { 60, 326, 70, 34 }, { 176, 486, 56, 36 }, { 24, 500, 60, 30 }, { 170, 384, 42, 36 } }, 120, 3.5, 6, piney, rgb(172, 196, 150), 3)
	-- trees along the river and the brook
	for i = 2, #river - 1, 2 do
		local a, b = river[i], river[i + 1]
		local t = (b - a).Unit
		local nrm = V(-t.Y, t.X)
		for _, side in { -1, 1 } do
			if rng:NextNumber() < 0.45 then
				local p = a + nrm * side * rng:NextNumber(23, 30)
				if not inEllipses(clearZones, p.X, p.Y) and p.X < 560 then tree(map, p.X, p.Y, rng:NextNumber(3.5, 5.5), leafy[rng:NextInteger(1, 4)], 1, true) end
			end
		end
	end
	for i = 2, #brook - 1, 3 do
		local p = brook[i] + V(rng:NextInteger(-3, 3), -7)
		tree(map, p.X, p.Y, rng:NextNumber(3.5, 5), leafy[rng:NextInteger(1, 4)], 1, true)
	end

	-- faint map grid on top of the terrain
	for i = 1, 14 do box(map, i * 48, 0, 1, MH, UI.C.inkFaint, 1, 0.9) end
	for i = 1, 10 do box(map, 0, i * 48, MW, 1, UI.C.inkFaint, 1, 0.9) end

	------------------------------------------------------------ water (z 2)
	local water = VecupeMap.WATER
	polyline(map, river, 32, rgb(196, 186, 146), 2) -- muddy banks
	polyline(map, river, 27, rgb(176, 206, 216), 2) -- shallows
	polyline(map, river, 18, water, 2)
	polyline(map, river, 8, rgb(100, 142, 176), 2) -- deep channel
	-- sandbars on the inner bends and reeds on the banks
	for _, i in { 5, 11, 17, 23 } do
		local a, b = river[i], river[i + 1]
		if a and b then
			local t = (b - a).Unit
			local nrm = V(-t.Y, t.X) * (i % 2 == 0 and 1 or -1)
			local p = a + nrm * 11
			local bar = box(map, p.X, p.Y, 16, 5, SAND, 2, 0.1, math.deg(math.atan2(t.Y, t.X)), Vector2.new(0.5, 0.5))
			round(bar)
		end
	end
	for i = 1, #river - 1 do
		local a, b = river[i], river[i + 1]
		local t = (b - a).Unit
		local nrm = V(-t.Y, t.X)
		for _, side in { -1, 1 } do
			if rng:NextNumber() < 0.5 then
				local p = a:Lerp(b, rng:NextNumber()) + nrm * side * 14
				for k = -1, 1 do
					box(map, p.X + k * 2, p.Y - 3, 1, 4, rgb(96, 128, 74), 2, 0.25, k * 18)
				end
			end
		end
	end
	-- current lines on the water
	for i = 2, #river - 2, 2 do
		local a, b = river[i], river[i + 1]
		local t = (b - a).Unit
		local nrm = V(-t.Y, t.X)
		local off = nrm * rng:NextNumber(-4, 4)
		local d = seg(map, a + off + t * 2, a + off + t * rng:NextNumber(9, 15), 1.5, rgb(214, 232, 240), 2, 0.35, true)
		if i % 6 == 2 then loop(d, rng:NextNumber(2.5, 4), { Position = d.Position + UDim2.fromOffset(math.floor(t.X * 6), math.floor(t.Y * 6)), BackgroundTransparency = 0.8 }) end
	end
	-- the estuary opening towards the Baltic
	local mouth = pts[#pts]
	oval(map, mouth.X + 6, mouth.Y, 90, 74, rgb(196, 186, 146), 2)
	oval(map, mouth.X + 6, mouth.Y, 82, 66, rgb(176, 206, 216), 2)
	oval(map, mouth.X + 10, mouth.Y, 60, 46, water, 2)
	local sea = box(map, MW - 34, mouth.Y - 48, 34, 96, rgb(92, 134, 170), 2)
	grad(sea, { WHITE, WHITE }, 0, { { 0, 1 }, { 1, 0.2 } })
	for k = 0, 3 do
		local wv = box(map, MW - 26 + (k % 2) * 8, mouth.Y - 30 + k * 16, 10, 1.5, rgb(226, 238, 244), 2, 0.3)
		if k % 2 == 0 then loop(wv, 2.6 + k * 0.4, { Position = wv.Position + UDim2.fromOffset(-4, 0), BackgroundTransparency = 0.8 }) end
	end
	-- the town beach on the south bank: sand, dunes, a jetty, parasols
	local beachA, beachB = V(560, 311), V(690, 336)
	seg(map, beachA, beachB, 22, rgb(234, 216, 168), 2, 0, true)
	seg(map, beachA + V(4, 9), beachB + V(0, 9), 8, rgb(206, 208, 160), 2, 0.2, true)
	for k = 1, 14 do
		local p = beachA:Lerp(beachB, rng:NextNumber(0.1, 0.95)) + V(0, rng:NextNumber(-6, 2))
		box(map, p.X, p.Y, 3, 1, rgb(196, 170, 120), 2, 0.3) -- footprints and ripples in the sand
	end
	for k = 0, 4 do
		local p = beachA:Lerp(beachB, 0.15 + k * 0.17) + V(rng:NextInteger(-4, 4), rng:NextInteger(-3, 3))
		local para = oval(map, p.X, p.Y, 6, 6, WHITE, 2)
		local col = ({ rgb(206, 70, 60), rgb(60, 110, 170), rgb(232, 180, 60) })[k % 3 + 1]
		grad(para, { tint(col, 0.3), shade(col, 0.15) }, 45)
	end
	-- wooden jetty reaching into the river, with its shadow
	box(map, 641, 300, 3, 20, SHADOW, 2, 0.6)
	local jetty = box(map, 638, 298, 4, 22, WHITE, 2)
	grad(jetty, { rgb(176, 140, 96), rgb(128, 96, 62) }, 0)
	box(map, 634, 298, 12, 3, rgb(150, 116, 76), 2)

	------------------------------------------------------------ railway (z 2)
	local rail = smooth({ V(-10, 322), V(120, 334), V(240, 356), V(340, 370), V(500, 376), V(700, 380) }, 3)
	polyline(map, rail, 5, rgb(58, 54, 50), 2)
	local rp = resample(rail, 9)
	for i = 1, #rp - 1, 2 do
		seg(map, rp[i], rp[i + 1], 2, rgb(244, 240, 228), 2)
	end

	------------------------------------------------------------ roads (z 2)
	local MAIN_CASE, MAIN_FILL = rgb(128, 104, 82), rgb(250, 222, 150)
	local MINOR_CASE, MINOR_FILL = rgb(146, 132, 116), rgb(252, 250, 242)
	local mainRoads = {
		smooth({ V(-10, 486), V(130, 478), V(230, 470), V(330, 450), V(362, 440), V(700, 440) }, 3),
		smooth({ V(500, 530), V(500, 440), V(501, 402), V(503, 330), V(506, 256), V(508, 200), V(508, 112), V(512, -10) }, 2),
	}
	local minorRoads = {
		{ V(508, 112), V(450, 110), V(392, 104) },
		{ V(360, 402), V(700, 402) }, { V(350, 482), V(700, 482) },
		{ V(450, 378), V(450, 530) }, { V(600, 340), V(600, 530) }, { V(660, 402), V(660, 530) },
		smooth({ V(382, 402), V(384, 350), V(370, 324) }, 3),
		smooth({ V(332, 452), V(320, 410), V(300, 380) }, 3),
	}
	local tracks = {
		smooth({ V(60, 482), V(30, 420), V(36, 352), V(70, 290), V(96, 250) }, 3),
		smooth({ V(204, 472), V(170, 432), V(136, 412) }, 3),
		smooth({ V(508, 186), V(556, 212), V(590, 222) }, 3),
	}
	for _, r in tracks do polyline(map, r, 2, rgb(150, 116, 80), 2, 0.25) end
	for _, r in minorRoads do polyline(map, r, 6, MINOR_CASE, 2) end
	for _, r in mainRoads do polyline(map, r, 8, MAIN_CASE, 2) end
	for _, r in minorRoads do polyline(map, r, 4, MINOR_FILL, 2) end
	for _, r in mainRoads do polyline(map, r, 5.5, MAIN_FILL, 2) end
	-- bridge where the north road crosses the river
	local bridge = box(map, 506, 257, 14, 46, WHITE, 2, 0, 3, Vector2.new(0.5, 0.5))
	grad(bridge, { rgb(242, 236, 216), rgb(200, 192, 172) }, 0)
	UI.stroke(rgb(64, 58, 52), 1.5, 0.1).Parent = bridge
	box(bridge, 3, 0, 8, 46, MAIN_FILL, 2)
	box(map, 516, 242, 3, 34, SHADOW, 2, 0.6, 3)

	------------------------------------------------------------ town (z 2)
	local BLOCK_GARDEN, BLOCK_CORE = rgb(214, 222, 184), rgb(222, 214, 196)
	local blocks = {
		{ 356, 384, 446, 398, 0 }, { 454, 384, 496, 398, 0 }, { 504, 384, 596, 398, 1 }, { 604, 384, 690, 398, 0 },
		{ 360, 406, 446, 436, 1 }, { 454, 406, 496, 436, 1 }, { 504, 406, 596, 436, 2 }, { 604, 406, 656, 436, 1 }, { 664, 406, 690, 436, 0 },
		{ 350, 444, 446, 478, 1 }, { 454, 444, 496, 478, 1 }, { 504, 444, 596, 478, 1 }, { 604, 444, 656, 478, 1 }, { 664, 444, 690, 478, 0 },
		{ 350, 486, 446, 516, 0 }, { 454, 486, 496, 516, 0 }, { 504, 486, 596, 516, 0 }, { 604, 486, 656, 516, 0 }, { 664, 486, 690, 516, 0 },
		{ 444, 300, 496, 366, 0 }, { 510, 300, 556, 368, 0 }, { 606, 346, 690, 372, 0 },
		{ 300, 384, 346, 436, 0 }, { 290, 456, 346, 516, 0 },
	}
	if not lmKinds.school then
		table.insert(blocks, { 206, 386, 290, 446, 0 })
	end
	-- special buildings keep their ground
	table.insert(reserved, { 380, 404, 446, 438 }) -- town hall and square
	table.insert(reserved, { 454, 410, 496, 432 }) -- church
	table.insert(reserved, { 540, 384, 580, 399 }) -- water lab
	table.insert(reserved, { 512, 408, 590, 436 }) -- park
	table.insert(reserved, { 612, 446, 648, 466 }) -- bureau office
	table.insert(reserved, { 454, 352, 496, 372 }) -- station
	for _, b in blocks do
		local x1, y1, x2, y2, core = b[1], b[2], b[3], b[4], b[5]
		if not hitsRect(reserved, x1 + 6, y1 + 6, x2 - x1 - 12, y2 - y1 - 12) or core > 0 then
			local base = box(map, x1, y1, x2 - x1, y2 - y1, core > 0 and BLOCK_CORE or BLOCK_GARDEN, 2)
			UI.stroke(rgb(176, 168, 146), 1, 0.55).Parent = base
		end
		-- houses along the street edges (top and bottom rows)
		local rows = (y2 - y1) > 22 and { true, false } or { true }
		for _, top in rows do
			local x = x1 + rng:NextInteger(2, 5)
			while x < x2 - 8 do
				local w = rng:NextInteger(core > 0 and 11 or 8, core > 0 and 18 or 13)
				local h = rng:NextInteger(7, core > 0 and 11 or 9)
				w = math.min(w, x2 - 2 - x)
				local y = top and y1 + 2 or y2 - 2 - h
				if w >= 6 and rng:NextNumber() < (core > 0 and 0.92 or 0.72) and not hitsRect(reserved, x, y, w, h) then
					house(map, x, y, w, h, ROOFS[rng:NextInteger(1, #ROOFS)], 2)
				end
				x += w + rng:NextInteger(core > 0 and 1 or 3, core > 0 and 3 or 7)
			end
		end
	end
	-- town hall with its square and clock tower
	local sq = box(map, 380, 424, 64, 13, rgb(232, 226, 212), 2)
	UI.stroke(rgb(176, 168, 146), 1, 0.4).Parent = sq
	for k = 0, 3 do tree(map, 386 + k * 17, 431, 3, rgb(110, 150, 92), 2, true) end
	house(map, 392, 406, 36, 16, rgb(120, 150, 138), 2)
	box(map, 406, 401, 8, 8, SHADOW, 2, 0.5)
	local tower = box(map, 404, 399, 8, 8, WHITE, 2)
	grad(tower, { rgb(160, 186, 176), rgb(96, 122, 112) }, 45)
	-- church: nave, tower and spire
	house(map, 464, 414, 26, 11, rgb(170, 88, 72), 2)
	box(map, 459, 416, 7, 7, SHADOW, 2, 0.5)
	local spire = box(map, 457, 414, 7, 7, WHITE, 2, 0, 45)
	grad(spire, { rgb(120, 140, 130), rgb(60, 76, 70) }, 45)
	-- water lab: flat roof with plant units
	box(map, 544, 388, 34, 12, SHADOW, 2, 0.6)
	local lab = box(map, 542, 386, 34, 12, WHITE, 2)
	grad(lab, { rgb(236, 236, 232), rgb(186, 188, 190) }, 45)
	UI.stroke(rgb(120, 120, 124), 1, 0.5).Parent = lab
	box(lab, 4, 3, 6, 5, rgb(150, 154, 160), 2)
	box(lab, 24, 4, 5, 4, rgb(150, 154, 160), 2)
	-- town park with paths, a pond and trees
	local park = box(map, 512, 408, 78, 26, rgb(196, 216, 160), 2)
	UI.stroke(HEDGE, 1, 0.5).Parent = park
	box(park, 0, 12, 78, 2, rgb(238, 230, 204), 2)
	box(park, 38, 0, 2, 26, rgb(238, 230, 204), 2)
	oval(park, 58, 19, 14, 7, rgb(150, 186, 206), 2)
	for k = 1, 9 do
		local px, py = rng:NextInteger(4, 74), rng:NextInteger(3, 23)
		if math.abs(py - 13) > 3 and math.abs(px - 39) > 3 then tree(park, px, py, rng:NextNumber(2.8, 4), leafy[rng:NextInteger(1, 4)], 2, true) end
	end
	-- the bureau's building
	house(map, 614, 448, 30, 13, rgb(140, 110, 90), 2)
	-- railway station with its platform
	box(map, 456, 371, 40, 2, rgb(200, 196, 188), 2)
	house(map, 464, 360, 20, 9, rgb(170, 96, 80), 2)
	-- street trees on the main street
	for x = 372, 680, 26 do
		if x < 446 or x > 520 then tree(map, x + rng:NextInteger(-3, 3), 446, 2.6, rgb(100, 144, 86), 2, false) end
	end

	------------------------------------------------------------ plant grounds (z 2)
	local yardG = box(map, 250, 44, 144, 80, WHITE, 2)
	grad(yardG, { rgb(222, 220, 210), rgb(194, 190, 180) }, 45)
	UI.stroke(rgb(84, 80, 74), 1.2, 0.25).Parent = yardG
	-- settling pond
	local pond = box(yardG, 6, 8, 20, 50, WHITE, 2)
	grad(pond, { rgb(150, 160, 118), rgb(112, 124, 90) }, 45)
	UI.stroke(rgb(150, 146, 136), 2, 0).Parent = pond
	-- storage tanks
	for _, tk in { { 120, 18 }, { 132, 40 }, { 116, 60 } } do
		oval(yardG, tk[1] + 3, tk[2] + 4, 20, 20, SHADOW, 2, 0.55)
		local t = oval(yardG, tk[1], tk[2], 20, 20, WHITE, 2)
		grad(t, { rgb(246, 246, 242), rgb(150, 154, 158) }, 45)
		local r = oval(yardG, tk[1], tk[2], 12, 12, WHITE, 2, 1)
		UI.stroke(rgb(130, 132, 136), 1, 0.4).Parent = r
	end
	-- parked cars and lorries
	for k = 0, 4 do
		box(yardG, 92 + k * 9, 70, 5, 8, ({ rgb(170, 60, 50), rgb(60, 90, 140), rgb(220, 220, 214), rgb(70, 74, 80) })[k % 4 + 1], 2)
	end
	box(yardG, 34, 70, 26, 7, rgb(96, 120, 90), 2)
	box(yardG, 60, 70, 7, 7, rgb(220, 220, 214), 2)
	-- a strip of trees along the west fence
	for k = 0, 5 do tree(map, 244, 50 + k * 13, 4, leafy[k % 4 + 1], 2, true) end

	-- allotment gardens when the sorting yard is not on this case's map
	if not lmKinds.yard then
		for gx = 0, 5 do
			for gy = 0, 3 do
				local col = ((gx + gy) % 3 == 0) and rgb(198, 176, 132) or ((gx + gy) % 3 == 1 and rgb(176, 202, 140) or rgb(196, 214, 158))
				local plot = box(map, 308 + gx * 15, 274 + gy * 12, 13, 10, col, 2)
				UI.stroke(HEDGE, 1, 0.6).Parent = plot
				if (gx * 3 + gy) % 4 == 0 then house(map, 308 + gx * 15 + 8, 274 + gy * 12 + 1, 4, 4, rgb(150, 120, 90), 2) end
			end
		end
	end

	-- farmstead between the fields
	house(map, 578, 214, 18, 9, rgb(150, 110, 84), 2)
	house(map, 598, 222, 10, 8, rgb(186, 104, 84), 2)
	house(map, 584, 228, 8, 6, rgb(130, 126, 120), 2)
	for k = 0, 2 do tree(map, 574 + k * 14, 238, 4, leafy[k + 1], 2, true) end
	-- the fisherman's hut by the brook
	house(map, 88, 236, 10, 7, rgb(130, 100, 76), 2)
	box(map, 98, 246, 2, 9, rgb(132, 100, 66), 2)

	------------------------------------------------------------ compass and scale (z 2)
	local rose = oval(map, 30, 34, 38, 38, rgb(244, 240, 226), 2, 0.15)
	UI.stroke(INK_PENCIL, 1, 0.35).Parent = rose
	local inner = oval(map, 30, 34, 26, 26, WHITE, 2, 1)
	UI.stroke(INK_PENCIL, 1, 0.6).Parent = inner
	box(map, 14, 33.5, 32, 1, INK_PENCIL, 2, 0.4)
	local needleN = box(map, 28.5, 18, 3, 16, WHITE, 2)
	grad(needleN, { rgb(196, 56, 50), rgb(140, 36, 34) }, 0)
	box(map, 28.5, 34, 3, 16, rgb(70, 62, 54), 2)
	UI.text({ Text = "N", FontFace = F.serifBold, TextSize = 12, TextColor3 = rgb(140, 36, 34), TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(22, 54), Size = UDim2.fromOffset(16, 14), ZIndex = 2, Parent = map })
	local scale = box(map, 10, 494, 116, 18, rgb(244, 240, 226), 2, 0.15)
	UI.stroke(INK_PENCIL, 1, 0.5).Parent = scale
	for k = 0, 3 do
		box(scale, 8 + k * 18, 4, 18, 4, k % 2 == 0 and rgb(60, 54, 48) or rgb(250, 248, 240), 2)
	end
	local bar = box(scale, 8, 4, 72, 4, WHITE, 2, 1)
	UI.stroke(rgb(60, 54, 48), 1, 0.2).Parent = bar
	UI.text({ Text = "500 m", FontFace = F.serif, TextSize = 10, TextColor3 = INK_PENCIL, TextWrapped = false,
		Position = UDim2.fromOffset(84, 1), Size = UDim2.fromOffset(30, 12), ZIndex = 2, Parent = scale })

	------------------------------------------------------------ names (z 4)
	UI.text({ Text = "farm", FontFace = F.hand, TextSize = 14, TextColor3 = UI.C.inkSoft, TextWrapped = false,
		Position = UDim2.fromOffset(582, 194), Size = UDim2.fromOffset(40, 16), ZIndex = 4, Parent = map })
	UI.text({ Text = UI.upper(case.town or "Vecupe"), FontFace = F.type, TextSize = 20, TextColor3 = UI.C.inkSoft, TextTransparency = 0.15,
		TextStrokeColor3 = rgb(240, 236, 220), TextStrokeTransparency = 0.4, TextWrapped = false,
		Position = UDim2.fromOffset(370, 470), Size = UDim2.fromOffset(160, 26), ZIndex = 4, Parent = map })
	UI.text({ Text = (case.river or "Dzirnupe") .. " river", FontFace = F.handBold, TextSize = 16, TextColor3 = WATER_INK, TextWrapped = false,
		TextStrokeColor3 = rgb(240, 236, 220), TextStrokeTransparency = 0.5, TextXAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(626, 287), Size = UDim2.fromOffset(120, 20), Rotation = 12, ZIndex = 4, Parent = map })
	UI.text({ Text = "to the Baltic Sea →", FontFace = F.hand, TextSize = 13, TextColor3 = WATER_INK, TextWrapped = false,
		Position = UDim2.fromOffset(566, 326), Size = UDim2.fromOffset(130, 16), Rotation = 10, ZIndex = 4, Parent = map })

	------------------------------------------------------------ Case 01's plant (drawn over Map.lua's flat block)
	local plantLoc, pipeP
	for _, l in case.locations or {} do if l.id == "plant" then plantLoc = l end end
	for _, sp in case.samplePoints or {} do if sp.id == "pipe" then pipeP = sp end end
	if plantLoc and pipeP then
		-- covers Map.lua's 74 x 38 block at (x, y - 4) and its chimney at (x + 18, y - 50)
		plantWorks(map, plantLoc.x, plantLoc.y - 4, 76, 40, 4, { x = plantLoc.x + 17, top = plantLoc.y - 56, w = 12, base = plantLoc.y - 22 })
	end

	------------------------------------------------------------ paper texture (z 4): folds, grain, worn edges
	for _, f in { { 345, true }, { 258, false } } do
		local a = box(map, f[2] and f[1] - 3 or 0, f[2] and 0 or f[1] - 3, f[2] and 6 or MW, f[2] and MH or 6, WHITE, 4)
		grad(a, { { 0, rgb(120, 110, 90) }, { 0.5, rgb(120, 110, 90) }, { 0.51, WHITE }, { 1, WHITE } }, f[2] and 0 or 90,
			{ { 0, 1 }, { 0.45, 0.82 }, { 0.55, 0.7 }, { 1, 1 } })
	end
	for _ = 1, 90 do
		local s = rng:NextNumber() < 0.15 and 2 or 1
		box(map, rng:NextInteger(0, MW), rng:NextInteger(0, MH), s, s, rng:NextNumber() < 0.5 and rgb(120, 104, 80) or WHITE, 4, rng:NextNumber(0.6, 0.85))
	end
	for _, st in { { 140, 120, 70, 50 }, { 590, 470, 90, 60 } } do
		local stain = oval(map, st[1], st[2], st[3], st[4], rgb(190, 166, 116), 4)
		grad(stain, { WHITE, WHITE }, 0, { { 0, 1 }, { 0.5, 0.9 }, { 1, 1 } })
	end
	for _, e in { { 0, 0, MW, 18, 90, false }, { 0, MH - 18, MW, 18, 90, true }, { 0, 0, 18, MH, 0, false }, { MW - 18, 0, 18, MH, 0, true } } do
		local edge = box(map, e[1], e[2], e[3], e[4], rgb(170, 150, 110), 4)
		grad(edge, { WHITE, WHITE }, e[5], e[6] and { { 0, 1 }, { 1, 0.6 } } or { { 0, 0.6 }, { 1, 1 } })
	end
end

------------------------------------------------------------------------
-- Landmarks: { kind = "quarry" | "yard" | "school" | "plant" | "label", x, y, label?, w?, h?, rot? }
-- Drawn below the place markers (ZIndex 3-4).
------------------------------------------------------------------------
local function handLabel(map, lm, text, dy, size)
	if not text or text == "" then return end
	U.text({ Text = text, FontFace = U.F.hand, TextSize = size or 14, TextColor3 = U.C.inkSoft, TextWrapped = false,
		TextStrokeColor3 = rgb(240, 236, 220), TextStrokeTransparency = 0.5,
		TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(lm.x, lm.y + dy), Size = UDim2.fromOffset(160, 18), Rotation = lm.rot or -2, ZIndex = 4, Parent = map })
end

local DRAW = {}

-- old sand quarry: a terraced pit stepping down to a small pond, hachures on the steep walls,
-- a sandy track in from the north-east, pines around the rim
function DRAW.quarry(map, lm)
	local w, h = lm.w or 96, lm.h or 64
	local x, y = lm.x, lm.y
	local rng = Random.new(math.floor(x * 7 + y))
	-- heath clearing around the pit
	local heath = oval(map, x, y, w + 44, h + 36, rgb(222, 214, 172), 3)
	grad(heath, { WHITE, WHITE }, 0, { { 0, 0.6 }, { 0.2, 0.1 }, { 0.8, 0.1 }, { 1, 0.6 } })
	-- terraces: each level smaller, darker and a little further south-east
	local levels = { rgb(232, 212, 162), rgb(220, 194, 140), rgb(204, 174, 120), rgb(184, 152, 102) }
	for k, col in levels do
		local f = (k - 1) / #levels
		local lw, lh = w * (1 - f * 0.78), h * (1 - f * 0.74)
		local cx, cy = x + f * 10, y + f * 8
		-- shadowed north-west wall under each step
		local wallS = oval(map, cx - 1.5, cy - 1.5, lw, lh, shade(col, 0.28), 3)
		wallS.BackgroundTransparency = 0.2
		local step = oval(map, cx + 1, cy + 1.5, lw - 2, lh - 3, WHITE, 3)
		grad(step, { tint(col, 0.12), shade(col, 0.06) }, 45)
		U.stroke(INK_PENCIL, 1, 0.55 + f * 0.2).Parent = step
		-- hachures on the north-west side of the step
		if k < #levels then
			for a = 0, 5 do
				local ang = math.rad(195 + a * 16)
				local px, py = cx + math.cos(ang) * (lw / 2 - 3), cy + math.sin(ang) * (lh / 2 - 3)
				box(map, px, py, 6, 1, INK_PENCIL, 3, 0.45, math.deg(ang), Vector2.new(0.5, 0.5))
			end
		end
	end
	-- pond at the bottom
	local pond = oval(map, x + 12, y + 10, 22, 11, WHITE, 3)
	grad(pond, { rgb(150, 190, 206), rgb(96, 140, 168) }, 45)
	box(map, x + 6, y + 8, 8, 1, WHITE, 3, 0.4)
	-- sandy track winding in from the north-east
	local track = smooth({ V(x + w / 2 + 26, y - h / 2 - 6), V(x + w / 2 - 4, y - h / 2 + 10), V(x + 14, y - 2) }, 3)
	polyline(map, track, 4, rgb(214, 190, 140), 3, 0.1)
	polyline(map, track, 1, rgb(160, 130, 90), 3, 0.5)
	-- pines on the rim, lit from the north-west
	for i = 1, 14 do
		local a = rng:NextNumber(0, math.pi * 2)
		local rr = rng:NextNumber(1.02, 1.18)
		tree(map, x + math.cos(a) * (w / 2 + 12) * rr, y + math.sin(a) * (h / 2 + 10) * rr, rng:NextNumber(4, 6.5),
			({ rgb(80, 122, 94), rgb(70, 110, 86), rgb(92, 132, 98) })[rng:NextInteger(1, 3)], 3, true)
	end
	handLabel(map, lm, lm.label, h / 2 + 8)
end

-- yard: a fenced gravel lot with two sheds, rows of bales, containers and a lorry at the gate
function DRAW.yard(map, lm)
	local w, h = lm.w or 90, lm.h or 56
	box(map, lm.x + 3, lm.y + 4, w, h, SHADOW, 3, 0.7, lm.rot or -2, Vector2.new(0.5, 0.5))
	local lot = U.frame({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(lm.x, lm.y), Size = UDim2.fromOffset(w, h), Rotation = lm.rot or -2, ZIndex = 3, Parent = map })
	grad(lot, { rgb(214, 208, 192), rgb(184, 178, 164) }, 45)
	U.stroke(INK_PENCIL, 1.5, 0.3).Parent = lot
	-- fence posts
	for i = 0, math.floor(w / 8) do
		box(lot, i * 8, -2, 1.5, 4, INK_PENCIL, 3)
		box(lot, i * 8, h - 2, 1.5, 4, INK_PENCIL, 3)
	end
	-- two long sheds with corrugated roofs along the north side
	for s = 0, 1 do
		local sx, sw = 4 + s * (w * 0.5), w * 0.44
		box(lot, sx + 2, 6, sw, 15, SHADOW, 3, 0.55)
		local shed = box(lot, sx, 4, sw, 15, WHITE, 3)
		grad(shed, { rgb(170, 176, 180), rgb(118, 124, 130) }, 90)
		for k = 1, math.floor(sw / 4) do
			box(shed, k * 4, 0, 1, 15, rgb(96, 100, 106), 3, 0.55)
		end
		box(shed, sw * 0.3, 7, sw * 0.25, 2, rgb(150, 90, 60), 3, 0.4) -- rust streak
	end
	-- rows of bales: plastic (blue/white), cardboard (brown), mixed (green)
	local baleCols = { rgb(92, 130, 176), rgb(226, 228, 230), rgb(170, 140, 98), rgb(108, 140, 96) }
	local rng = Random.new(math.floor(lm.x + lm.y * 3))
	for r = 0, 1 do
		for c = 0, 6 do
			local bx, by = 6 + c * 8, 26 + r * 9
			if bx < w * 0.62 then
				local col = baleCols[rng:NextInteger(1, #baleCols)]
				local b = box(lot, bx, by, 7, 7, WHITE, 3)
				grad(b, { tint(col, 0.2), shade(col, 0.2) }, 45)
			end
		end
	end
	-- containers by the east fence
	for k = 0, 1 do
		local ct = box(lot, w - 24, 24 + k * 9, 20, 7, WHITE, 3)
		local col = k == 0 and rgb(170, 80, 52) or rgb(64, 110, 92)
		grad(ct, { tint(col, 0.15), shade(col, 0.2) }, 90)
	end
	-- lorry at the gate
	box(lot, w * 0.55, h - 10, 18, 6, rgb(76, 120, 82), 3)
	box(lot, w * 0.55 + 18, h - 10, 5, 6, rgb(226, 224, 216), 3)
	handLabel(map, lm, lm.label, h / 2 + 8)
end

-- school: an L-shaped building in oblique view with rows of windows and a flag, an asphalt
-- yard, a sports field with a running track, and trees
function DRAW.school(map, lm)
	local w = lm.w or 70
	local x, y = lm.x, lm.y
	-- asphalt yard
	local yard = box(map, x - w / 2 - 8, y - 2, w + 16, 14, WHITE, 3)
	grad(yard, { rgb(196, 194, 188), rgb(170, 168, 164) }, 90)
	-- sports field with a running track
	local track = oval(map, x, y + 25, w + 8, 26, rgb(186, 110, 88), 3)
	U.stroke(rgb(240, 236, 226), 1, 0.3).Parent = track
	local pitch = oval(map, x, y + 25, w - 8, 16, WHITE, 3)
	grad(pitch, { rgb(156, 196, 124), rgb(120, 166, 96) }, 45)
	box(map, x, y + 18, 1, 14, WHITE, 3, 0.3)
	local circle = oval(map, x, y + 25, 6, 6, WHITE, 3, 1)
	U.stroke(WHITE, 1, 0.3).Parent = circle
	-- main building: roof face + front wall with windows
	local bx, by, bh = x - w / 2, y - 22, 22
	box(map, bx + 4, by - 4, w, bh, SHADOW, 3, 0.6)
	local roof = box(map, bx, by - 7, w, 10, WHITE, 3)
	grad(roof, { { 0, rgb(178, 104, 86) }, { 0.5, rgb(160, 90, 74) }, { 0.52, rgb(128, 72, 60) }, { 1, rgb(110, 62, 52) } }, 90)
	local front = box(map, bx, by + 3, w, bh - 3, WHITE, 3)
	grad(front, { rgb(226, 206, 170), rgb(196, 174, 140) }, 0)
	U.stroke(INK_PENCIL, 1, 0.45).Parent = front
	for r = 0, 1 do
		for i = 0, 6 do
			box(front, 4 + i * (w - 8) / 7, 3 + r * 8, 5, 5, rgb(120, 146, 168), 3)
		end
	end
	box(front, w / 2 - 4, bh - 11, 8, 8, rgb(110, 76, 56), 3)
	-- wing to the west
	local wing = box(map, bx - 10, by - 2, 12, bh + 2, WHITE, 3)
	grad(wing, { rgb(170, 96, 80), rgb(120, 66, 56) }, 0)
	-- flag
	box(map, bx + w - 6, by - 26, 1.5, 22, INK_PENCIL, 3)
	box(map, bx + w - 4.5, by - 26, 10, 6, rgb(158, 38, 48), 3)
	box(map, bx + w - 4.5, by - 24, 10, 1.5, WHITE, 3)
	-- trees around the yard
	for i, p in { { -w / 2 - 18, 6 }, { w / 2 + 16, 2 }, { w / 2 + 14, 20 }, { -w / 2 - 14, 26 }, { w / 2 + 22, 32 } } do
		tree(map, x + p[1], y + p[2], 5 - (i % 2), rgb(104, 144, 88), 3, true)
	end
	handLabel(map, lm, lm.label, 38)
end

-- plant: the hall, silo, chimney and smoke (the fenced grounds are part of the base map)
function DRAW.plant(map, lm)
	local w, h = lm.w or 70, lm.h or 34
	plantWorks(map, lm.x, lm.y, w, h, 3, { x = lm.x + w / 2 - 18, top = lm.y - h / 2 - 40, w = 11, base = lm.y - h / 2 + 6 })
	handLabel(map, lm, lm.label, h / 2 + 6)
end

-- label: just a handwritten note on the map
function DRAW.label(map, lm)
	U.text({ Text = lm.label or "", FontFace = U.F.handBold, TextSize = lm.size or 15, TextColor3 = U.C.inkSoft, TextWrapped = false,
		TextStrokeColor3 = rgb(240, 236, 220), TextStrokeTransparency = 0.5,
		TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(lm.x, lm.y), Size = UDim2.fromOffset(200, 20), Rotation = lm.rot or -3, ZIndex = 4, Parent = map })
end

function VecupeMap.drawLandmarks(UI, map, landmarks)
	U = UI
	if type(landmarks) ~= "table" then return end
	for _, lm in landmarks do
		if type(lm) == "table" and type(lm.x) == "number" and type(lm.y) == "number" then
			local fn = DRAW[lm.kind] or DRAW.label
			local ok, err = pcall(fn, map, lm)
			if not ok then warn("[CommDet] landmark failed: " .. tostring(err)) end
		end
	end
end

return VecupeMap
