-- Tracker screen map for Case 02 (Screens/Tracker, "trace" part): a dark GPS tracker display
-- with a detailed sketch map: terrain shading and contour lines, fields, a textured pine forest,
-- the river with its banks, cased roads, the railway, buildings, labelled places, a compass,
-- a scale bar and a signal/battery header, plus the live truck dot, its trail and pins.
-- Built only from GUI frames. Data comes from Case.tracker.map (nodes, roads, rail, river, forest).
-- Every gameplay coordinate (nodes, trail, dot, pins, ring) is the map data's own, unchanged.
--
-- RouteMap.build(UI, parent, { map = Case.tracker.map, pos = UDim2, night = bool })
-- returns an api: frame, point(nodeId), setTrail(samples), showTrail(t), setTruck(pos, mode),
-- addPin(pos, text, color), clearPins(), ring(pos)
-- RouteMap.at(route, map, t) -> Vector2, moving, signal   (pure helper, also used by the screen)
-- The screen puts its own status strip at (8, 8, 340 x 22, ZIndex 10) on map.frame; this map keeps
-- that corner free and puts its header on the right.
local TweenService = game:GetService("TweenService")

local RouteMap = {}

RouteMap.W, RouteMap.H = 560, 330

local rgb = Color3.fromRGB
local SCREEN = rgb(14, 22, 36)
local LINE = rgb(200, 218, 238)
local LABEL = rgb(214, 226, 240)
local FOREST = rgb(40, 92, 74)
local WATER = rgb(58, 116, 178)
local SAND = rgb(214, 190, 130)
local SIGNAL = rgb(110, 255, 140)
local HALO = rgb(6, 10, 18)

-- Where the tracker is at minute t of a route. Returns position, moving?, has signal?
function RouteMap.at(route, map, t)
	local pts = route.points
	local nodes = map.nodes
	local function pos(id)
		local n = nodes[id]
		return Vector2.new(n.x, n.y)
	end
	local signal = not (route.lost and t >= route.lost)
	if t <= pts[1].t then return pos(pts[1].at), false, signal end
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		if t <= b.t then
			if a.at == b.at then return pos(a.at), false, signal end
			local k = (t - a.t) / math.max(b.t - a.t, 0.001)
			return pos(a.at):Lerp(pos(b.at), k), true, signal
		end
	end
	return pos(pts[#pts].at), false, signal
end

function RouteMap.build(UI, parent, o)
	local C, F = UI.C, UI.F
	local map = o.map
	local W, H = RouteMap.W, RouteMap.H
	local rng = Random.new(31)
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
	local function point(id)
		local n = map.nodes[id]
		return n and Vector2.new(n.x, n.y) or Vector2.new(W / 2, H / 2)
	end
	-- map label with a dark halo so it reads over roads and forest
	local function label(text, x, y, w, alignRight, color, size, font, z)
		return UI.text({ Text = text, FontFace = font or F.mono, TextSize = size or 12, TextColor3 = color or LABEL, TextTransparency = 0.05,
			TextStrokeColor3 = HALO, TextStrokeTransparency = 0.35,
			TextXAlignment = alignRight and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w or 140, 16), ZIndex = z or 6, Parent = nil })
	end

	-- device: dark bezel, glassy screen
	local frame = fr({ Name = "RouteMap", BackgroundColor3 = WHITE, Position = o.pos or UDim2.fromOffset(30, 70), Size = UDim2.fromOffset(W, H), ClipsDescendants = true, Parent = parent })
	UI.corner(6).Parent = frame
	UI.stroke(rgb(12, 14, 18), 6).Parent = frame
	grad(frame, { { 0, rgb(20, 32, 50) }, { 0.55, SCREEN }, { 1, rgb(10, 16, 28) } }, 60)

	-- segment helper (a rotated bar from a to b)
	local function seg(a, b, width, color, z, transp)
		local t = UI.thread(frame, a, b, { width = width, color = color, z = z })
		t.BackgroundTransparency = transp or 0
		return t
	end
	local function dot(p, d, color, z, transp)
		return round(fr({ BackgroundColor3 = color, BackgroundTransparency = transp or 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(p.X, p.Y),
			Size = UDim2.fromOffset(d, d), ZIndex = z, Parent = frame }))
	end
	local function distToSeg(p, a, b)
		local ab, ap = b - a, p - a
		local k = math.clamp((ap.X * ab.X + ap.Y * ab.Y) / math.max(ab.X * ab.X + ab.Y * ab.Y, 0.001), 0, 1)
		return (p - (a + ab * k)).Magnitude
	end

	------------------------------------------------------------------ terrain
	-- soft relief: higher ground lighter, low ground darker
	for _, b in { { 470, 90, 260, 120, 0.9, rgb(46, 62, 84) }, { 240, 80, 220, 90, 0.92, rgb(40, 56, 76) }, { 120, 250, 280, 170, 0.9, rgb(8, 14, 22) },
		{ 520, 270, 200, 120, 0.93, rgb(44, 54, 72) }, { 300, 160, 200, 80, 0.94, rgb(36, 50, 70) } } do
		for i = 3, 1, -1 do
			round(fr({ BackgroundColor3 = b[6], BackgroundTransparency = b[5] + (3 - i) * 0.0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(b[1], b[2]),
				Size = UDim2.fromOffset(math.floor(b[3] * i / 3), math.floor(b[4] * i / 3)), ZIndex = 1, Parent = frame }))
		end
	end
	-- contour lines: a gentle rise in the north-east, the hollow of the quarry in the south-west
	local function contour(x, y, w, h, rot, transp)
		local c = round(fr({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), Rotation = rot, ZIndex = 1, Parent = frame }))
		UI.stroke(rgb(150, 170, 196), 1, transp).Parent = c
	end
	for i = 0, 3 do
		contour(482, 92, 90 + i * 46, 40 + i * 24, -8, 0.82 + i * 0.03)
	end
	for i = 0, 2 do
		contour(250, 74, 70 + i * 50, 26 + i * 18, 4, 0.86 + i * 0.03)
	end
	local qn = map.nodes.quarry
	if qn then
		for i = 1, 3 do
			contour(qn.x - 6, qn.y, 64 + i * 22, 44 + i * 16, -6, 0.8 + i * 0.04)
		end
	end
	-- fields: a patchwork of strips with plough lines, north of the railway and east of the forest turn
	local function field(x, y, w, h, rot, col, lines)
		local f = fr({ BackgroundColor3 = col, BackgroundTransparency = 0.78, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
			Rotation = rot, ZIndex = 1, Parent = frame })
		UI.stroke(col, 1, 0.6).Parent = f
		for i = 1, lines do
			fr({ BackgroundColor3 = col, BackgroundTransparency = 0.82, Position = UDim2.new(0, 0, i / (lines + 1), 0), Size = UDim2.new(1, 0, 0, 1), ZIndex = 1, Parent = f })
		end
	end
	local fieldA, fieldB = rgb(120, 140, 96), rgb(150, 136, 92)
	field(196, 80, 52, 34, -3, fieldA, 4)
	field(254, 86, 56, 30, -2, fieldB, 3)
	field(310, 82, 40, 36, -4, fieldA, 5)
	field(214, 106, 60, 14, -3, fieldB, 1)
	field(440, 164, 48, 34, 2, fieldB, 4)
	field(498, 170, 56, 32, 2, fieldA, 3)
	field(470, 78, 64, 30, -5, fieldA, 4)
	field(530, 84, 40, 30, -4, fieldB, 3)

	------------------------------------------------------------------ grid
	for i = 1, 27 do
		local major = i % 4 == 0
		fr({ BackgroundColor3 = LINE, BackgroundTransparency = major and 0.93 or 0.97, Position = UDim2.fromOffset(i * 20, 0), Size = UDim2.new(0, 1, 1, 0), ZIndex = 1, Parent = frame })
	end
	for i = 1, 16 do
		local major = i % 4 == 0
		fr({ BackgroundColor3 = LINE, BackgroundTransparency = major and 0.93 or 0.97, Position = UDim2.fromOffset(0, i * 20), Size = UDim2.new(1, 0, 0, 1), ZIndex = 1, Parent = frame })
	end

	------------------------------------------------------------------ river with banks
	local river = map.river or {}
	if #river > 1 then
		local layers = {
			{ 34, rgb(36, 70, 72), 0.65 },  -- wet meadow
			{ 22, rgb(70, 92, 88), 0.25 },  -- banks
			{ 15, WATER, 0 },               -- water
		}
		for _, l in layers do
			for i = 1, #river - 1 do
				local s = seg(river[i], river[i + 1], l[1], WHITE, 2, l[3])
				if l[2] == WATER then
					-- deeper in the middle, lighter at the edges
					grad(s, { { 0, rgb(90, 150, 204) }, { 0.3, WATER }, { 0.7, rgb(36, 86, 148) }, { 1, rgb(80, 140, 196) } }, 90)
				else
					grad(s, { l[2], l[2] })
				end
			end
			for i = 2, #river - 1 do
				dot(river[i], l[1], l[2] == WATER and rgb(52, 108, 170) or l[2], 2, l[3])
			end
		end
		-- current: light dashes along the water
		for i = 1, #river - 1 do
			local a, b = river[i], river[i + 1]
			local n = math.floor((b - a).Magnitude / 26)
			for k = 0, n - 1 do
				local t0 = (k + rng:NextNumber(0.1, 0.4)) / n
				local off = Vector2.new(0, rng:NextInteger(-3, 3))
				local d = seg(a:Lerp(b, t0) + off, a:Lerp(b, t0 + 0.35 / n) + off, 1, rgb(170, 210, 240), 2, 0.55)
				grad(d, { WHITE, WHITE }, 0, { { 0, 1 }, { 0.5, 0 }, { 1, 1 } })
			end
		end
		-- reeds along the banks
		for _ = 1, 40 do
			local i = rng:NextInteger(1, #river - 1)
			local p = river[i]:Lerp(river[i + 1], rng:NextNumber())
			local side = rng:NextNumber() < 0.5 and -1 or 1
			fr({ BackgroundColor3 = rgb(110, 150, 120), BackgroundTransparency = 0.45, AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromOffset(p.X + rng:NextInteger(-3, 3), p.Y + side * rng:NextInteger(9, 13)), Size = UDim2.fromOffset(1, rng:NextInteger(2, 4)), ZIndex = 2, Parent = frame })
		end
		label("Dzirnupe", 236, 34, 90, false, rgb(140, 190, 236), 14, F.hand).Parent = frame
	end

	------------------------------------------------------------------ forest
	-- keep clearings around places and along the roads
	local clear = {}
	for _, road in map.roads or {} do
		for i = 1, #road.path - 1 do
			table.insert(clear, { point(road.path[i]), point(road.path[i + 1]), road.track and 6 or 8 })
		end
	end
	local function blocked(p)
		for _, n in map.nodes do
			local r = (n.kind == "quarry" and 38) or (n.kind == "school" and 26) or 0
			if r > 0 and (p - Vector2.new(n.x, n.y)).Magnitude < r then return true end
		end
		for _, c in clear do
			if distToSeg(p, c[1], c[2]) < c[3] then return true end
		end
		return false
	end
	for _, box in map.forest or {} do
		local x1, y1, x2, y2 = box[1], box[2], box[3], box[4]
		-- the canopy mass: soft blobs that give the forest an organic edge
		local area = math.max(1, (x2 - x1) * (y2 - y1))
		for _ = 1, math.floor(area / 700) do
			local sz = rng:NextInteger(26, 44)
			local r = sz / 2
			round(fr({ BackgroundColor3 = rgb(24, 64, 54), BackgroundTransparency = rng:NextNumber(0.55, 0.72), AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(rng:NextInteger(math.floor(x1 + r * 0.6), math.floor(x2 - r * 0.6)), rng:NextInteger(math.floor(y1 + r * 0.6), math.floor(y2 - r * 0.6))), Size = UDim2.fromOffset(sz, sz), ZIndex = 2, Parent = frame }))
		end
		-- single crowns: lit from the upper left, with a tiny shadow
		for _ = 1, math.floor(area / 150) do
			local p = Vector2.new(rng:NextInteger(x1 + 2, x2 - 2), rng:NextInteger(y1 + 2, y2 - 2))
			-- thinner towards the edge of the forest
			local edge = math.min(p.X - x1, x2 - p.X, p.Y - y1, y2 - p.Y)
			if not blocked(p) and (edge > 12 or rng:NextNumber() < edge / 14) then
				local s = rng:NextInteger(5, 9)
				local cr = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(p.X, p.Y), Size = UDim2.fromOffset(s, s), ZIndex = 2, Parent = frame }))
				local tone = rng:NextNumber(0, 0.35)
				grad(cr, { FOREST:Lerp(rgb(110, 170, 130), 0.35 + tone * 0.3), FOREST:Lerp(BLACK, 0.35 + tone) }, 45)
			end
		end
	end
	if map.forest and map.forest[1] then
		local fl = label("pine forest", 30, 176, 100, false, rgb(140, 206, 170), 14, F.hand)
		fl.Rotation = -6
		fl.Parent = frame
	end

	------------------------------------------------------------------ railway: casing, light rail, dark dashes
	if map.rail then
		local a, b = map.rail[1], map.rail[2]
		seg(a, b, 6, HALO, 3, 0.2)
		seg(a, b, 3, rgb(176, 186, 204), 3, 0)
		local d = b - a
		local n = math.floor(d.Magnitude / 10)
		for i = 0, n - 1 do
			seg(a:Lerp(b, i / n), a:Lerp(b, (i + 0.5) / n), 3, rgb(40, 48, 64), 3, 0)
		end
		-- a small end-of-line fade on the left
		local fade = fr({ BackgroundColor3 = SCREEN, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(a.X - 2, a.Y), Size = UDim2.fromOffset(26, 10), ZIndex = 3, Parent = frame })
		grad(fade, { WHITE, WHITE }, 0, { { 0, 0 }, { 1, 1 } })
	end

	------------------------------------------------------------------ town streets and buildings (under the main roads)
	local town, school = map.nodes.town, map.nodes.school
	local minor = rgb(120, 136, 160)
	if town then
		local t = Vector2.new(town.x, town.y)
		local streets = {
			{ t + Vector2.new(-80, -10), t + Vector2.new(170, 8) }, { t + Vector2.new(0, 0), t + Vector2.new(14, 60) }, { t + Vector2.new(70, -30), t + Vector2.new(80, 60) },
			{ t + Vector2.new(-50, 22), t + Vector2.new(-60, 60) }, { t + Vector2.new(-80, 26), t + Vector2.new(170, 34) }, { t + Vector2.new(120, -40), t + Vector2.new(126, 60) },
		}
		for _, s2 in streets do
			seg(s2[1], s2[2], 5, HALO, 3, 0.3)
			seg(s2[1], s2[2], 2, minor, 3, 0.25)
		end
		-- every street the houses line up along: the town's own and the mapped roads near the centre
		local fronts = table.clone(streets)
		for _, road in map.roads or {} do
			if not road.track then
				for i = 1, #road.path - 1 do
					local a, b = point(road.path[i]), point(road.path[i + 1])
					if (a - t).Magnitude < 100 or (b - t).Magnitude < 100 then table.insert(fronts, { a, b }) end
				end
			end
		end
		local function nearAny(p, r)
			for _, f in fronts do
				if distToSeg(p, f[1], f[2]) < r then return true end
			end
			return false
		end
		local placed = {}
		local labelBox = { t.X + 2, t.Y + 2, t.X + 96, t.Y + 26 }
		for _, f in fronts do
			local a, b = f[1], f[2]
			local d = b - a
			local len = d.Magnitude
			local dir = d / math.max(len, 0.001)
			local nrm = Vector2.new(-dir.Y, dir.X)
			local ang = math.deg(math.atan2(dir.Y, dir.X))
			for k = 6, len - 6, 11 do
				for _, side in { -1, 1 } do
					local p = a + dir * k + nrm * side * 8
					local inTown = (p - t).Magnitude < 150 and p.Y > t.Y - 50
					local onLabel = p.X > labelBox[1] and p.X < labelBox[3] and p.Y > labelBox[2] and p.Y < labelBox[4]
					local free = true
					for _, q in placed do
						if (q - p).Magnitude < 8 then free = false break end
					end
					if inTown and free and not onLabel and not nearAny(p, 5) and p.X > 0 and p.X < W and p.Y < H and rng:NextNumber() < 0.8 then
						table.insert(placed, p)
						local bw, bh = rng:NextInteger(7, 10), rng:NextInteger(5, 7)
						local hb = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(p.X, p.Y), Size = UDim2.fromOffset(bw, bh),
							Rotation = ang + rng:NextInteger(-3, 3), ZIndex = 2, Parent = frame })
						grad(hb, { rgb(130, 142, 164), rgb(80, 90, 112) }, 45 - ang)
					end
				end
			end
		end
		-- a church and a small park, as landmarks
		local ch = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(t.X + 98, t.Y + 20), Size = UDim2.fromOffset(16, 9), ZIndex = 2, Parent = frame })
		grad(ch, { rgb(170, 176, 196), rgb(110, 116, 136) }, 45)
		fr({ BackgroundColor3 = rgb(170, 176, 196), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(-1, 4), Size = UDim2.fromOffset(6, 6), ZIndex = 2, Parent = ch })
		round(fr({ BackgroundColor3 = rgb(50, 110, 80), BackgroundTransparency = 0.45, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(t.X + 40, t.Y + 46),
			Size = UDim2.fromOffset(30, 18), ZIndex = 2, Parent = frame }), UDim.new(0, 4))
		for k = 1, 4 do
			dot(Vector2.new(t.X + 30 + k * 5, t.Y + 42 + (k % 2) * 7), 4, rgb(70, 140, 100), 2, 0.1)
		end
	end
	if school then
		local sp = Vector2.new(school.x, school.y)
		-- the road on to the south
		seg(sp + Vector2.new(-2, 4), sp + Vector2.new(-14, 50), 5, HALO, 3, 0.3)
		seg(sp + Vector2.new(-2, 4), sp + Vector2.new(-14, 50), 2, minor, 3, 0.25)
		-- sports ground with a running track
		local pitch = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(sp.X + 60, sp.Y + 20), Size = UDim2.fromOffset(34, 18), ZIndex = 2, Parent = frame }))
		grad(pitch, { rgb(72, 140, 90), rgb(50, 110, 72) })
		UI.stroke(rgb(190, 110, 90), 2, 0.25).Parent = pitch
		fr({ BackgroundColor3 = rgb(220, 240, 220), BackgroundTransparency = 0.6, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 1, 0.7, 0), ZIndex = 2, Parent = pitch })
	end

	------------------------------------------------------------------ roads: dark casing under a coloured fill
	local function style(road)
		if road.track then return nil end
		if road.name == "" then return 3, minor:Lerp(LINE, 0.25) end
		if string.find(string.lower(road.name), "rudzava") then return 6, rgb(232, 182, 96) end
		return 5, rgb(196, 208, 226)
	end
	for _, road in map.roads or {} do
		local width = style(road)
		for i = 1, #road.path - 1 do
			local a, b = point(road.path[i]), point(road.path[i + 1])
			if road.track then
				seg(a, b, 6, rgb(64, 54, 40), 3, 0.45)
			else
				seg(a, b, width + 4, HALO, 3, 0.1)
			end
		end
		for _, id in road.path do
			local p = point(id)
			if road.track then dot(p, 6, rgb(64, 54, 40), 3, 0.45) else dot(p, width + 4, HALO, 3, 0.1) end
		end
		-- the main road runs on off the map
		if width == 6 then
			local last, prev = point(road.path[#road.path]), point(road.path[#road.path - 1])
			local d = (last - prev).Unit
			seg(last, last + d * 40, width + 4, HALO, 3, 0.1)
		end
	end
	for _, road in map.roads or {} do
		local width, col = style(road)
		for i = 1, #road.path - 1 do
			local a, b = point(road.path[i]), point(road.path[i + 1])
			if road.track then
				-- sand track: dashes
				local d = b - a
				local n = math.max(1, math.floor(d.Magnitude / 10))
				for k = 0, n - 1 do
					seg(a:Lerp(b, k / n), a:Lerp(b, (k + 0.6) / n), 2, SAND, 4, 0.15)
				end
			else
				local s = seg(a, b, width, WHITE, 4, 0)
				grad(s, { col:Lerp(WHITE, 0.15), col:Lerp(BLACK, 0.12) }, 90)
			end
		end
		if not road.track then
			for i = 2, #road.path do
				dot(point(road.path[i]), width, col:Lerp(BLACK, 0.04), 4)
			end
			dot(point(road.path[1]), width, col, 4)
		end
		if width == 6 then
			local last, prev = point(road.path[#road.path]), point(road.path[#road.path - 1])
			local d = (last - prev).Unit
			local s = seg(last, last + d * 40, width, WHITE, 4, 0)
			grad(s, { col:Lerp(WHITE, 0.15), col:Lerp(BLACK, 0.12) }, 90)
			-- centre line of the main road
			for i = 1, #road.path - 1 do
				local a, b = point(road.path[i]), point(road.path[i + 1])
				local n = math.max(1, math.floor((b - a).Magnitude / 12))
				for k = 0, n - 1 do
					seg(a:Lerp(b, (k + 0.2) / n), a:Lerp(b, (k + 0.6) / n), 1, rgb(120, 84, 30), 4, 0.35)
				end
			end
		end
		if road.name and road.name ~= "" and #road.path >= 2 then
			local a, b = point(road.path[1]), point(road.path[2])
			local mid = (a + b) / 2
			local vertical = math.abs(b.X - a.X) < math.abs(b.Y - a.Y)
			local lb = label(road.name, vertical and (mid.X + 8) or (mid.X - 40), vertical and (mid.Y - 8) or (road.track and (mid.Y + 8) or (mid.Y - 20)), 110, false,
				road.track and rgb(226, 204, 150) or rgb(176, 192, 216), 13, F.hand)
			lb.Parent = frame
		end
	end

	------------------------------------------------------------------ places
	for id, n in map.nodes do
		local p = Vector2.new(n.x, n.y)
		if n.kind == "yard" then
			-- a fenced yard with sheds and stacked bales, west of the street
			local yard = fr({ BackgroundColor3 = rgb(44, 54, 70), BackgroundTransparency = 0.25, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(p.X - 28, p.Y - 2),
				Size = UDim2.fromOffset(42, 30), ZIndex = 4, Parent = frame })
			UI.stroke(rgb(150, 170, 196), 1, 0.35).Parent = yard
			local shed = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(22, 12), ZIndex = 4, Parent = yard })
			grad(shed, { rgb(150, 164, 180), rgb(100, 112, 130) }, 45)
			for k = 0, 3 do
				fr({ BackgroundColor3 = rgb(70, 80, 96), BackgroundTransparency = 0.4, Position = UDim2.fromOffset(2 + k * 5, 1), Size = UDim2.new(0, 1, 1, -2), ZIndex = 4, Parent = shed })
			end
			local shed2 = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(28, 3), Size = UDim2.fromOffset(11, 9), ZIndex = 4, Parent = yard })
			grad(shed2, { rgb(140, 152, 170), rgb(92, 102, 120) }, 45)
			local bales = { rgb(88, 170, 110), rgb(90, 140, 200), rgb(210, 190, 90), rgb(200, 90, 80) }
			for k = 0, 5 do
				fr({ BackgroundColor3 = bales[k % 4 + 1], BackgroundTransparency = 0.15, Position = UDim2.fromOffset(4 + k * 5, 19), Size = UDim2.fromOffset(4, 4 + (k % 2) * 2), ZIndex = 4, Parent = yard })
			end
			-- the gate onto the street
			fr({ BackgroundColor3 = rgb(230, 200, 90), Position = UDim2.new(1, -1, 0.5, -4), Size = UDim2.fromOffset(2, 8), ZIndex = 4, Parent = yard })
			label(n.label, p.X + 10, p.Y - 16, 120).Parent = frame
		elseif n.kind == "crossing" then
			-- crossing sign: a white X on a dark disc
			local disc = dot(Vector2.new(p.X + 14, p.Y - 10), 16, HALO, 5, 0.2)
			UI.stroke(rgb(230, 80, 70), 1.5, 0.15).Parent = disc
			for _, r in { 45, -45 } do
				fr({ BackgroundColor3 = rgb(236, 236, 230), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(p.X + 14, p.Y - 10), Size = UDim2.fromOffset(11, 2), Rotation = r, ZIndex = 5, Parent = frame })
			end
			label(n.label, p.X + 26, p.Y - 18, 130).Parent = frame
		elseif n.kind == "quarry" then
			-- sand pit: rim, two terraces, the floor, and quarry hachures pointing in
			local rim = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(p.X - 6, p.Y), Size = UDim2.fromOffset(60, 40), ZIndex = 4, Parent = frame }))
			grad(rim, { SAND:Lerp(WHITE, 0.1), SAND:Lerp(BLACK, 0.25) }, 60)
			local t1 = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.fromScale(0.74, 0.7), ZIndex = 4, Parent = rim }))
			grad(t1, { rgb(188, 160, 104), rgb(150, 124, 80) }, 60)
			local t2 = round(fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.56), Size = UDim2.fromScale(0.68, 0.64), ZIndex = 4, Parent = t1 }))
			grad(t2, { rgb(150, 122, 80), rgb(112, 92, 62) }, 60)
			for k = 0, 17 do
				local ang = k / 18 * math.pi * 2
				local rp = Vector2.new(p.X - 6 + math.cos(ang) * 31, p.Y + math.sin(ang) * 21)
				fr({ BackgroundColor3 = rgb(236, 214, 160), BackgroundTransparency = 0.25, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(rp.X, rp.Y),
					Size = UDim2.fromOffset(5, 1), Rotation = math.deg(ang), ZIndex = 4, Parent = frame })
			end
			local lb = label(n.label, p.X - 66, p.Y + 22, 130, false, SAND)
			lb.Parent = frame
		elseif n.kind == "school" then
			-- L-shaped building, roof lit from the upper left, a flag
			local b = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(p.X, p.Y), Size = UDim2.fromOffset(30, 14), ZIndex = 5, Parent = frame })
			grad(b, { rgb(222, 150, 124), rgb(160, 96, 80) }, 45)
			UI.stroke(HALO, 1, 0.3).Parent = b
			local wing = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(-8, 6), Size = UDim2.fromOffset(10, 12), ZIndex = 5, Parent = b })
			grad(wing, { rgb(206, 138, 114), rgb(150, 90, 76) }, 45)
			fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.6, Position = UDim2.fromOffset(1, 14), Size = UDim2.new(1, 0, 0, 2), ZIndex = 5, Parent = b })
			fr({ BackgroundColor3 = LINE, Position = UDim2.fromOffset(24, -12), Size = UDim2.fromOffset(1, 12), ZIndex = 5, Parent = b })
			fr({ BackgroundColor3 = C.redBright, Position = UDim2.fromOffset(25, -12), Size = UDim2.fromOffset(8, 5), ZIndex = 5, Parent = b })
			label(n.label, p.X - 20, p.Y + 10, 80).Parent = frame
		elseif n.kind == "town" then
			local lb = label(n.label, p.X + 6, p.Y + 6, 120, false, LINE, 15, F.type)
			lb.TextTransparency = 0.25
			lb.Parent = frame
		elseif n.kind == "exit" then
			-- off-map arrow on a dark tab
			local tab = fr({ BackgroundColor3 = HALO, BackgroundTransparency = 0.25, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(p.X + 6, p.Y), Size = UDim2.fromOffset(22, 18),
				ZIndex = 5, Parent = frame })
			UI.corner(4).Parent = tab
			UI.stroke(rgb(232, 182, 96), 1, 0.3).Parent = tab
			UI.text({ Text = "→", FontFace = F.sansBold, TextSize = 16, TextWrapped = false, TextColor3 = rgb(240, 200, 120), TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center,
				Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = tab })
			local lb = label(n.label, p.X - 150, p.Y + 12, 164, true)
			lb.Size = UDim2.fromOffset(164, 44)
			lb.Parent = frame
		end
		local _ = id
	end

	------------------------------------------------------------------ screen: header, compass, scale, glass
	local HUD_Z = 6
	-- header (right): GPS fix, signal bars, battery
	local head = fr({ BackgroundColor3 = rgb(8, 14, 24), BackgroundTransparency = 0.25, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(W - 8, 8), Size = UDim2.fromOffset(176, 22),
		ZIndex = HUD_Z, Parent = frame })
	UI.corner(4).Parent = head
	local fix = dot(Vector2.new(W - 174, 19), 6, SIGNAL, HUD_Z)
	TweenService:Create(fix, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.7 }):Play()
	UI.text({ Text = "GPS", FontFace = F.mono, TextSize = 12, TextColor3 = rgb(196, 230, 204), TextYAlignment = Enum.TextYAlignment.Center,
		Position = UDim2.fromOffset(W - 166, 8), Size = UDim2.fromOffset(30, 22), ZIndex = HUD_Z, Parent = frame })
	for k = 1, 4 do
		local bh = 3 + k * 3
		fr({ BackgroundColor3 = k <= 3 and rgb(196, 230, 204) or rgb(80, 96, 110), Position = UDim2.fromOffset(W - 132 + k * 5, 26 - bh), Size = UDim2.fromOffset(3, bh), ZIndex = HUD_Z, Parent = frame })
	end
	UI.text({ Text = "LTE", FontFace = F.mono, TextSize = 12, TextColor3 = rgb(150, 176, 196), TextYAlignment = Enum.TextYAlignment.Center,
		Position = UDim2.fromOffset(W - 102, 8), Size = UDim2.fromOffset(28, 22), ZIndex = HUD_Z, Parent = frame })
	local bat = fr({ BackgroundTransparency = 1, Position = UDim2.fromOffset(W - 70, 13), Size = UDim2.fromOffset(22, 11), ZIndex = HUD_Z, Parent = frame })
	UI.corner(2).Parent = bat
	UI.stroke(rgb(196, 230, 204), 1, 0.1).Parent = bat
	fr({ BackgroundColor3 = rgb(110, 220, 140), Position = UDim2.fromOffset(2, 2), Size = UDim2.fromOffset(13, 7), ZIndex = HUD_Z, Parent = bat })
	fr({ BackgroundColor3 = rgb(196, 230, 204), Position = UDim2.new(1, 1, 0.5, -2), Size = UDim2.fromOffset(2, 4), ZIndex = HUD_Z, Parent = bat })
	UI.text({ Text = "76%", FontFace = F.mono, TextSize = 12, TextColor3 = rgb(196, 230, 204), TextYAlignment = Enum.TextYAlignment.Center,
		Position = UDim2.fromOffset(W - 44, 8), Size = UDim2.fromOffset(36, 22), ZIndex = HUD_Z, Parent = frame })

	-- compass rose (top right, under the header)
	local cc = Vector2.new(W - 30, 62)
	local rose = dot(cc, 38, HALO, HUD_Z, 0.25)
	UI.stroke(rgb(150, 170, 196), 1, 0.4).Parent = rose
	for k = 0, 3 do
		local ang = k * math.pi / 2
		fr({ BackgroundColor3 = rgb(150, 170, 196), BackgroundTransparency = 0.3, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(cc.X + math.sin(ang) * 15, cc.Y - math.cos(ang) * 15), Size = UDim2.fromOffset(1, 4), Rotation = math.deg(ang), ZIndex = HUD_Z, Parent = frame })
	end
	local needle = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cc.X, cc.Y), Size = UDim2.fromOffset(4, 24), ZIndex = HUD_Z, Parent = frame })
	UI.corner(2).Parent = needle
	grad(needle, { { 0, rgb(236, 80, 70) }, { 0.5, rgb(236, 80, 70) }, { 0.501, rgb(220, 226, 236) }, { 1, rgb(220, 226, 236) } }, 90)
	dot(cc, 4, HALO, HUD_Z)
	UI.text({ Text = "N", FontFace = F.type, TextSize = 12, TextColor3 = LINE, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center,
		Position = UDim2.fromOffset(cc.X - 10, cc.Y - 34), Size = UDim2.fromOffset(20, 14), TextStrokeColor3 = HALO, TextStrokeTransparency = 0.3, ZIndex = HUD_Z, Parent = frame })

	-- scale bar (bottom left): quarry to school is about 600 m
	local sb = fr({ BackgroundColor3 = rgb(8, 14, 24), BackgroundTransparency = 0.3, Position = UDim2.fromOffset(8, H - 28), Size = UDim2.fromOffset(196, 20), ZIndex = HUD_Z, Parent = frame })
	UI.corner(4).Parent = sb
	local SCALE = 126 -- px for 500 m
	for k = 0, 3 do
		fr({ BackgroundColor3 = k % 2 == 0 and rgb(220, 228, 238) or rgb(40, 50, 66), Position = UDim2.fromOffset(16 + k * SCALE / 4, H - 16), Size = UDim2.fromOffset(SCALE / 4, 4), ZIndex = HUD_Z, Parent = frame })
	end
	local sbo = fr({ BackgroundTransparency = 1, Position = UDim2.fromOffset(16, H - 16), Size = UDim2.fromOffset(SCALE, 4), ZIndex = HUD_Z, Parent = frame })
	UI.stroke(rgb(220, 228, 238), 1, 0.3).Parent = sbo
	UI.text({ Text = "0", FontFace = F.mono, TextSize = 11, TextColor3 = rgb(200, 214, 230), Position = UDim2.fromOffset(13, H - 29), Size = UDim2.fromOffset(20, 12), ZIndex = HUD_Z, Parent = frame })
	UI.text({ Text = "500 m", FontFace = F.mono, TextSize = 11, TextColor3 = rgb(200, 214, 230), TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.fromOffset(16 + SCALE - 40, H - 29), Size = UDim2.fromOffset(52, 12), ZIndex = HUD_Z, Parent = frame })
	UI.text({ Text = "±8 m", FontFace = F.mono, TextSize = 11, TextColor3 = rgb(150, 176, 196), TextYAlignment = Enum.TextYAlignment.Center,
		Position = UDim2.fromOffset(16 + SCALE + 18, H - 28), Size = UDim2.fromOffset(40, 20), ZIndex = HUD_Z, Parent = frame })

	-- glass: a faint diagonal sheen, fine scanlines and a vignette
	local sheen = fr({ BackgroundColor3 = WHITE, Size = UDim2.fromScale(1, 1), ZIndex = HUD_Z, Parent = frame })
	grad(sheen, { WHITE, WHITE }, 35, { { 0, 0.93 }, { 0.3, 0.975 }, { 0.31, 1 }, { 1, 1 } })
	for i = 0, math.floor(H / 3) do
		fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.93, Position = UDim2.fromOffset(0, i * 3), Size = UDim2.new(1, 0, 0, 1), ZIndex = HUD_Z, Parent = frame })
	end
	for _, v in { { UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 40), 90 }, { UDim2.new(0, 0, 1, -50), UDim2.new(1, 0, 0, 50), 270 },
		{ UDim2.new(0, 0, 0, 0), UDim2.new(0, 50, 1, 0), 0 }, { UDim2.new(1, -50, 0, 0), UDim2.new(0, 50, 1, 0), 180 } } do
		local vg = fr({ BackgroundColor3 = BLACK, Position = v[1], Size = v[2], ZIndex = HUD_Z, Parent = frame })
		grad(vg, { WHITE, WHITE }, v[3], { { 0, 0.62 }, { 1, 1 } })
	end

	------------------------------------------------------------------ live layers
	local trailLayer = fr({ Name = "Trail", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 7, Parent = frame })
	local pinLayer = fr({ Name = "Pins", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 9, Parent = frame })

	local truck = round(fr({ Name = "Truck", BackgroundColor3 = SIGNAL, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(12, 12), ZIndex = 8, Parent = frame }))
	UI.stroke(rgb(10, 30, 16), 2).Parent = truck
	-- soft glow around the live dot (recoloured with it)
	local halo = {}
	for i, s in { 46, 32, 22 } do
		halo[i] = round(fr({ BackgroundColor3 = SIGNAL, BackgroundTransparency = 0.94 - i * 0.04, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(s, s), ZIndex = 7, Parent = truck }))
	end
	local pulse = round(fr({ BackgroundColor3 = SIGNAL, BackgroundTransparency = 0.6, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(14, 14), ZIndex = 7, Parent = truck }))
	TweenService:Create(pulse, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, -1, false, 0), { Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1 }):Play()
	-- a white glint on the dot
	round(fr({ BackgroundColor3 = WHITE, BackgroundTransparency = 0.3, Position = UDim2.fromOffset(2, 2), Size = UDim2.fromOffset(4, 4), ZIndex = 8, Parent = truck }))

	local api = { frame = frame, point = point }
	local dots, shown = {}, 0

	-- samples = { { t = minute, pos = Vector2 }, ... } in time order
	function api.setTrail(samples)
		trailLayer:ClearAllChildren()
		dots, shown = {}, 0
		for i, s in samples do
			local d = round(fr({ BackgroundColor3 = SIGNAL, BackgroundTransparency = 0.15, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(s.pos.X, s.pos.Y),
				Size = UDim2.fromOffset(5, 5), Visible = false, ZIndex = 7, Parent = trailLayer }))
			round(fr({ BackgroundColor3 = SIGNAL, BackgroundTransparency = 0.82, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(11, 11), ZIndex = 7, Parent = d }))
			dots[i] = { t = s.t, dot = d }
		end
	end

	-- show the trail up to minute t (only the dots that change are touched)
	function api.showTrail(t)
		while shown < #dots and dots[shown + 1].t <= t do
			shown += 1
			dots[shown].dot.Visible = true
		end
		while shown > 0 and dots[shown].t > t do
			dots[shown].dot.Visible = false
			shown -= 1
		end
	end

	-- mode: "moving" | "still" | "lost"
	function api.setTruck(pos, mode)
		truck.Position = UDim2.fromOffset(pos.X, pos.Y)
		if mode == "lost" then
			truck.BackgroundColor3 = rgb(150, 150, 150)
			pulse.Visible = false
			for _, h in halo do h.Visible = false end
		else
			truck.BackgroundColor3 = mode == "moving" and SIGNAL or rgb(255, 220, 120)
			pulse.BackgroundColor3 = truck.BackgroundColor3
			pulse.Visible = true
			for _, h in halo do
				h.BackgroundColor3 = truck.BackgroundColor3
				h.Visible = true
			end
		end
	end

	function api.addPin(pos, text, color)
		UI.pin(pinLayer, UDim2.fromOffset(pos.X, pos.Y - 8), color or C.redBright, 9)
		local right = pos.X < 300 -- tags point away from the busy middle of the map
		local tag = UI.text({ Text = text, FontFace = F.handBold, TextSize = 14, TextColor3 = C.ink, BackgroundColor3 = C.card, BackgroundTransparency = 0.05, TextWrapped = false,
			AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), AnchorPoint = Vector2.new(right and 0 or 1, 1),
			Position = UDim2.fromOffset(pos.X + (right and 10 or -10), pos.Y - 12), Rotation = -2, ZIndex = 9, Parent = pinLayer })
		UI.pad(2, 6).Parent = tag
		if UI.pop then UI.pop(tag, 1.3) end
		return tag
	end

	function api.clearPins()
		pinLayer:ClearAllChildren()
	end

	-- a slow red ring around a place (the end of the journey)
	function api.ring(pos)
		local r = round(fr({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(pos.X, pos.Y), Size = UDim2.fromOffset(30, 30), ZIndex = 8, Parent = pinLayer }))
		local st = UI.stroke(C.redBright, 2, 0.1)
		st.Parent = r
		TweenService:Create(r, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, -1, false, 0), { Size = UDim2.fromOffset(84, 84) }):Play()
		TweenService:Create(st, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, -1, false, 0), { Transparency = 1 }):Play()
		return r
	end

	return api
end

return RouteMap
