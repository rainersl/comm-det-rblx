-- Town hall hearing (finale): object to false statements with clues, keep the room's trust,
-- read your statement to residents, then the council votes.
-- (README: SDG 16.7 participatory decisions, 16.3 fair and evidence-based, 12.8 informing people.)
local Audio = require(script.Parent.Parent.Systems.Audio)

local Hearing = {}

local function qualityTrust(q)
	return ({ clear = 5, vague = -2, panic = -8, accusation = -10, exclusive = -4, wrong = -10 })[q] or 0
end

function Hearing.build(app, root)
	local UI = app.UI
	local C, F = UI.C, UI.F
	local case, state = app.case, app.state
	local H = case.hearing
	local d = state.decisions
	local trust = H.start
	local alive = true

	--------------------------------------------------------------------
	-- Hall
	--------------------------------------------------------------------
	local hall = UI.frame({ BackgroundColor3 = Color3.fromRGB(40, 28, 20), Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(936, 516), ClipsDescendants = true, Parent = root })
	UI.stroke(C.wood, 4).Parent = hall
	-- Council chamber, painted from frames: morning light from two tall windows, wood panelling,
	-- the Latvian flag and the town crest, the councillors behind a long desk, residents in the front rows.
	local heads = {}
	do
		local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
		local rgb = Color3.fromRGB
		local rng = Random.new(114)
		local function fr(p) p.Parent = p.Parent or hall; return UI.frame(p) end
		local function round(o, r) UI.corner(r or UDim.new(0.5, 0)).Parent = o; return o end
		local function grad(o, cols, rot, transp)
			local kps = {}
			if typeof(cols[1]) == "Color3" then
				kps = { ColorSequenceKeypoint.new(0, cols[1]), ColorSequenceKeypoint.new(1, cols[2]) }
			else
				for _, k in cols do table.insert(kps, ColorSequenceKeypoint.new(k[1], k[2])) end
			end
			local g = UI.new("UIGradient", { Color = ColorSequence.new(kps), Rotation = rot or 90, Parent = o })
			if transp then
				local tk = {}
				for _, k in transp do table.insert(tk, NumberSequenceKeypoint.new(k[1], k[2])) end
				g.Transparency = NumberSequence.new(tk)
			end
			return g
		end
		local function fade(o, rot, transp) return grad(o, { WHITE, WHITE }, rot, transp) end

		-- floor: dark red carpet, lighter near the dais, darkest at the front rows
		local floor = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(0, 96), Size = UDim2.new(1, 0, 1, -96) })
		grad(floor, { { 0, rgb(70, 34, 30) }, { 0.35, rgb(52, 26, 24) }, { 1, rgb(24, 14, 12) } })
		for k = 0, 11 do
			-- faint carpet runners in perspective
			local ln = fr({ BackgroundColor3 = rgb(90, 50, 40), BackgroundTransparency = 0.85, AnchorPoint = Vector2.new(0.5, 0), Rotation = (k - 5.5) * 7,
				Position = UDim2.fromOffset(468 + (k - 5.5) * 50, 96), Size = UDim2.fromOffset(2, 520) })
			fade(ln, 90, { { 0, 0.3 }, { 1, 1 } })
		end

		-- back wall: plaster frieze, then wood panelling
		local wall = fr({ BackgroundColor3 = WHITE, Size = UDim2.new(1, 0, 0, 100) })
		grad(wall, { { 0, rgb(150, 124, 96) }, { 0.22, rgb(132, 104, 78) }, { 0.24, rgb(96, 62, 38) }, { 1, rgb(70, 44, 28) } })
		fr({ BackgroundColor3 = rgb(190, 166, 130), BackgroundTransparency = 0.3, Position = UDim2.fromOffset(0, 2), Size = UDim2.new(1, 0, 0, 2) }) -- cornice
		fr({ BackgroundColor3 = rgb(60, 38, 24), Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 3) }) -- dado rail
		fr({ BackgroundColor3 = rgb(170, 130, 90), BackgroundTransparency = 0.5, Position = UDim2.fromOffset(0, 21), Size = UDim2.new(1, 0, 0, 1) })
		for k = 0, 12 do
			local px = 4 + k * 74
			-- raised panel: lit top/left edge, shadowed bottom/right edge, grain lines
			local panel = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(px, 30), Size = UDim2.fromOffset(64, 62) })
			grad(panel, { rgb(116, 76, 46), rgb(82, 52, 32) }, 60)
			fr({ BackgroundColor3 = rgb(170, 122, 80), BackgroundTransparency = 0.45, Size = UDim2.new(1, 0, 0, 1), Parent = panel })
			fr({ BackgroundColor3 = rgb(170, 122, 80), BackgroundTransparency = 0.6, Size = UDim2.new(0, 1, 1, 0), Parent = panel })
			fr({ BackgroundColor3 = rgb(34, 20, 12), BackgroundTransparency = 0.4, Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), Parent = panel })
			for g = 1, 3 do
				fr({ BackgroundColor3 = rgb(60, 36, 20), BackgroundTransparency = 0.82, Position = UDim2.fromOffset(rng:NextInteger(6, 56), 4), Size = UDim2.fromOffset(1, 54), Parent = panel })
			end
		end
		-- warm light pooled on the wall behind the chair
		for k = 6, 1, -1 do
			round(fr({ BackgroundColor3 = rgb(255, 214, 160), BackgroundTransparency = 0.965, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(470, 34),
				Size = UDim2.fromOffset(120 + k * 70, 40 + k * 16) }))
		end

		-- tall windows at both ends, bright morning sky, with light falling into the room
		for _, wx in { 8, 878 } do
			for k = 4, 1, -1 do
				fr({ BackgroundColor3 = rgb(230, 236, 240), BackgroundTransparency = 0.95, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(wx + 25, 50),
					Size = UDim2.fromOffset(50 + k * 14, 94 + k * 10) })
			end
			local frame = fr({ BackgroundColor3 = rgb(54, 34, 22), Position = UDim2.fromOffset(wx - 3, 2), Size = UDim2.fromOffset(56, 100) })
			frame.Name = "WindowFrame"
			local glass = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(wx, 5), Size = UDim2.fromOffset(50, 94) })
			grad(glass, { { 0, rgb(176, 202, 222) }, { 0.6, rgb(214, 226, 230) }, { 1, rgb(238, 236, 224) } })
			-- a bare tree and the roofs of Vecupe outside
			local roofs = fr({ BackgroundColor3 = rgb(150, 160, 166), BackgroundTransparency = 0.3, Position = UDim2.fromOffset(0, 70), Size = UDim2.new(1, 0, 0, 24), Parent = glass })
			roofs.Name = "Town"
			fr({ BackgroundColor3 = rgb(120, 128, 130), BackgroundTransparency = 0.35, Rotation = wx < 100 and 8 or -8, Position = UDim2.fromOffset(wx < 100 and 30 or 14, 30), Size = UDim2.fromOffset(2, 50), Parent = glass })
			for b = 1, 3 do
				fr({ BackgroundColor3 = rgb(120, 128, 130), BackgroundTransparency = 0.45, Rotation = (b - 2) * 40, AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.fromOffset(wx < 100 and 32 or 16, 40 + b * 6), Size = UDim2.fromOffset(1, 16), Parent = glass })
			end
			-- glazing bars
			fr({ BackgroundColor3 = rgb(60, 40, 26), Position = UDim2.fromOffset(24, 0), Size = UDim2.new(0, 2, 1, 0), Parent = glass })
			for r = 1, 3 do
				fr({ BackgroundColor3 = rgb(60, 40, 26), Position = UDim2.fromOffset(0, r * 23), Size = UDim2.new(1, 0, 0, 2), Parent = glass })
			end
			fr({ BackgroundColor3 = rgb(96, 64, 40), Position = UDim2.fromOffset(wx - 6, 98), Size = UDim2.fromOffset(62, 5) }) -- sill
			-- sunlight slanting onto the carpet
			local beam = fr({ BackgroundColor3 = rgb(255, 236, 200), AnchorPoint = Vector2.new(0.5, 0), Rotation = wx < 100 and -24 or 24,
				Position = UDim2.fromOffset(wx < 100 and wx + 70 or wx - 20, 60), Size = UDim2.fromOffset(60, 330) })
			fade(beam, 90, { { 0, 0.88 }, { 1, 1 } })
		end

		-- the Latvian flag on a pole (carmine, white, carmine; hanging in folds)
		local pole = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(84, 6), Size = UDim2.fromOffset(3, 96) })
		grad(pole, { rgb(200, 170, 110), rgb(110, 84, 48) }, 0)
		round(fr({ BackgroundColor3 = rgb(214, 182, 110), Position = UDim2.fromOffset(81, 2), Size = UDim2.fromOffset(9, 9) }))
		local CARMINE = rgb(158, 48, 57)
		local flag = fr({ BackgroundTransparency = 1, Position = UDim2.fromOffset(88, 10), Size = UDim2.fromOffset(26, 58) })
		for k, st in { { 0, 10, CARMINE }, { 10, 6, rgb(240, 236, 228) }, { 16, 10, CARMINE } } do
			local strip = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(st[1], 0), Size = UDim2.fromOffset(st[2], 58 - k * 2), Parent = flag })
			grad(strip, { st[3]:Lerp(WHITE, 0.08), st[3]:Lerp(BLACK, 0.35) }, 0)
		end
		for f = 1, 3 do
			-- soft shadows of the folds
			local fold = fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.75, Position = UDim2.fromOffset(f * 7, 0), Size = UDim2.fromOffset(2, 54), Parent = flag })
			fade(fold, 0, { { 0, 1 }, { 0.5, 0 }, { 1, 1 } })
		end

		-- the town crest of Vecupe on the right wall: a blue shield, a silver river and a golden mill wheel
		local crest = fr({ BackgroundTransparency = 1, Position = UDim2.fromOffset(842, 36), Size = UDim2.fromOffset(34, 44) })
		UI.new("UIScale", { Scale = 0.85, Parent = crest }) -- below the sound switches in the top-right corner
		local shieldTop = fr({ BackgroundColor3 = WHITE, Size = UDim2.fromOffset(34, 26), Parent = crest })
		local shieldTip = fr({ BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 45, Position = UDim2.fromOffset(17, 26), Size = UDim2.fromOffset(24, 24), Parent = crest })
		for _, part in { shieldTip, shieldTop } do grad(part, { rgb(52, 92, 160), rgb(24, 48, 96) }, 70) end
		for w = 0, 2 do
			fr({ BackgroundColor3 = rgb(226, 230, 236), Rotation = (w % 2 == 0) and 18 or -18, Position = UDim2.fromOffset(2 + w * 10, 26 + (w % 2) * 2), Size = UDim2.fromOffset(12, 3), Parent = crest })
		end
		local wheel = round(fr({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(17, 13), Size = UDim2.fromOffset(16, 16), Parent = crest }))
		UI.stroke(rgb(222, 184, 80), 2).Parent = wheel
		for sp = 0, 3 do
			fr({ BackgroundColor3 = rgb(222, 184, 80), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = sp * 45, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 1), Parent = wheel })
		end
		local rim = fr({ BackgroundTransparency = 1, Size = UDim2.fromOffset(34, 26), Parent = crest })
		UI.stroke(rgb(206, 170, 90), 1, 0.2).Parent = rim
		round(fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.8, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(853, 58), Size = UDim2.fromOffset(30, 4) }))

		-- councillors: high-backed chairs, then the people (head + shoulders; the vote recolours these)
		local suits = { rgb(34, 38, 52), rgb(46, 44, 46), rgb(52, 40, 34), rgb(30, 34, 40), rgb(40, 46, 56), rgb(56, 52, 50), rgb(32, 36, 44), rgb(48, 38, 44), rgb(38, 42, 38) }
		local hairs = { "short", "grey", "long", "bald", "short", "bun", "grey", "long", "short" }
		-- fair Northern European skin tones and Latvian hair colours (blond, dark blond, brown, grey)
		local skins = { rgb(240, 206, 180), rgb(232, 196, 170), rgb(244, 214, 192), rgb(228, 188, 160), rgb(238, 202, 176), rgb(242, 210, 186), rgb(230, 194, 166), rgb(246, 218, 196), rgb(234, 198, 172) }
		local hairCols = { rgb(150, 116, 72), rgb(176, 172, 166), rgb(196, 160, 104), nil, rgb(106, 74, 46), rgb(132, 96, 60), rgb(162, 158, 152), rgb(214, 182, 126), rgb(88, 62, 42) }
		for i = 1, 9 do
			local hx = 150 + (i - 1) * 74
			local tall = i == 5
			local chair = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(hx - 12, tall and 4 or 12), Size = UDim2.fromOffset(54, tall and 60 or 52) })
			UI.corner(UDim.new(0, 8)).Parent = chair
			grad(chair, { rgb(96, 40, 34), rgb(46, 20, 18) }, 60)
			for b = 0, 2 do
				round(fr({ BackgroundColor3 = rgb(200, 160, 90), BackgroundTransparency = 0.4, Position = UDim2.fromOffset(6 + b * 19, 4), Size = UDim2.fromOffset(3, 3), Parent = chair }))
			end
			if hairs[i] == "long" or hairs[i] == "bun" then
				-- hair behind the head
				local bun = hairs[i] == "bun"
				local back = fr({ BackgroundColor3 = hairCols[i] or rgb(120, 90, 60), Position = UDim2.fromOffset(bun and hx + 8 or hx - 3, bun and 10 or 16), Size = UDim2.fromOffset(bun and 14 or 36, bun and 12 or 34) })
				UI.corner(UDim.new(0.45, 0)).Parent = back
			end
			local body = fr({ BackgroundColor3 = suits[i], Position = UDim2.fromOffset(hx - 10, 44), Size = UDim2.fromOffset(50, 26) })
			UI.corner(UDim.new(0.4, 0)).Parent = body
			grad(body, { WHITE, rgb(150, 150, 150) }, 30) -- light from the left window
			-- shirt, collar and tie (or a scarf), lapels
			local shirt = fr({ BackgroundColor3 = rgb(226, 226, 220), AnchorPoint = Vector2.new(0.5, 0), Rotation = 45, Position = UDim2.fromScale(0.5, -0.12), Size = UDim2.fromOffset(10, 10), Parent = body })
			shirt.Name = "Collar"
			if i % 3 ~= 2 then
				fr({ BackgroundColor3 = i % 2 == 0 and rgb(120, 40, 44) or rgb(40, 60, 110), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 3), Size = UDim2.fromOffset(4, 14), Parent = body })
			end
			for side = -1, 1, 2 do
				fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.6, AnchorPoint = Vector2.new(0.5, 0), Rotation = side * -20, Position = UDim2.new(0.5, side * 7, 0, 2), Size = UDim2.fromOffset(1, 14), Parent = body })
			end
			if tall then
				-- the chair's chain of office
				local chain = round(fr({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -4), Size = UDim2.fromOffset(26, 22), Parent = body }))
				UI.stroke(rgb(226, 188, 90), 2, 0.1).Parent = chain
			end
			local head = fr({ BackgroundColor3 = skins[i], Position = UDim2.fromOffset(hx, 18), Size = UDim2.fromOffset(30, 30) })
			UI.corner(UDim.new(0.5, 0)).Parent = head
			grad(head, { WHITE, rgb(205, 196, 190) }, 20) -- faces lit from the side by the window
			-- ear and the window's rim light on the cheek
			local rimL = fr({ BackgroundColor3 = rgb(255, 226, 190), BackgroundTransparency = 0.82, Position = UDim2.fromOffset(2, 10), Size = UDim2.fromOffset(2, 10), Parent = head })
			UI.corner(UDim.new(0.5, 0)).Parent = rimL
			-- simple eyes and a hint of a mouth, so the faces read as people
			for ex = 0, 1 do
				UI.corner(UDim.new(0.5, 0)).Parent = fr({ BackgroundColor3 = rgb(58, 48, 44), Position = UDim2.fromOffset(9 + ex * 9, 16), Size = UDim2.fromOffset(3, 3), Parent = head })
			end
			fr({ BackgroundColor3 = rgb(170, 110, 100), BackgroundTransparency = 0.3, Position = UDim2.fromOffset(12, 23), Size = UDim2.fromOffset(7, 1), Parent = head })
			local hc = hairs[i] ~= "bald" and hairCols[i] or nil
			if hc then
				local hair = fr({ BackgroundColor3 = hc, Size = UDim2.new(1, 0, 0, hairs[i] == "grey" and 11 or 13), Parent = head })
				UI.corner(UDim.new(0.5, 0)).Parent = hair
			else
				local shine = round(fr({ BackgroundColor3 = WHITE, BackgroundTransparency = 0.75, Position = UDim2.fromOffset(8, 3), Size = UDim2.fromOffset(10, 4), Parent = head }))
				shine.Name = "Shine"
			end
			if i == 2 or i == 7 or i == 8 then
				-- glasses catching the light
				for gx = 0, 1 do
					local lens = round(fr({ BackgroundTransparency = 1, Position = UDim2.fromOffset(6 + gx * 10, 14), Size = UDim2.fromOffset(8, 6), Parent = head }))
					UI.stroke(rgb(200, 196, 186), 1, 0.35).Parent = lens
				end
			end
			heads[i] = { head = head, body = body }
		end

		-- the long council desk: lit top edge, panelled front, nameplates, microphones, papers
		local deskShadow = fr({ BackgroundColor3 = BLACK, BackgroundTransparency = 0.45, Position = UDim2.fromOffset(110, 98), Size = UDim2.fromOffset(720, 12) })
		fade(deskShadow, 90, { { 0, 0 }, { 1, 1 } })
		local top = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(114, 56), Size = UDim2.fromOffset(712, 9) })
		grad(top, { { 0, rgb(176, 124, 78) }, { 0.15, rgb(150, 102, 62) }, { 1, rgb(92, 60, 36) } })
		fr({ BackgroundColor3 = rgb(230, 190, 140), BackgroundTransparency = 0.4, Position = UDim2.fromOffset(114, 56), Size = UDim2.fromOffset(712, 1) })
		local front = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(120, 64), Size = UDim2.fromOffset(700, 36) })
		grad(front, { { 0, rgb(104, 66, 40) }, { 0.5, rgb(84, 54, 34) }, { 1, rgb(58, 36, 22) } }, 20)
		for k = 0, 9 do
			-- front panels
			local p = fr({ BackgroundTransparency = 1, Position = UDim2.fromOffset(6 + k * 69.4, 4), Size = UDim2.fromOffset(62, 28), Parent = front })
			UI.stroke(rgb(40, 24, 14), 1, 0.55).Parent = p
		end
		-- inset strip behind the title so it stays readable
		local plaque = fr({ BackgroundColor3 = rgb(46, 28, 18), BackgroundTransparency = 0.15, Position = UDim2.fromOffset(170, 69), Size = UDim2.fromOffset(600, 22) })
		UI.stroke(rgb(190, 150, 90), 1, 0.55).Parent = plaque
		fr({ BackgroundColor3 = rgb(120, 80, 50), Position = UDim2.fromOffset(114, 96), Size = UDim2.fromOffset(712, 4) }) -- plinth
		for i = 1, 9 do
			local hx = 150 + (i - 1) * 74
			-- papers
			local paperSheet = fr({ BackgroundColor3 = rgb(232, 226, 210), Rotation = rng:NextNumber(-8, 8), Position = UDim2.fromOffset(hx - 10 + rng:NextInteger(0, 8), 56), Size = UDim2.fromOffset(14, 5) })
			paperSheet.Name = "Papers"
			-- microphone on a thin gooseneck
			local stem = fr({ BackgroundColor3 = rgb(40, 40, 44), AnchorPoint = Vector2.new(0.5, 1), Rotation = -22, Position = UDim2.fromOffset(hx + 30, 58), Size = UDim2.fromOffset(2, 16) })
			stem.Name = "Mic"
			round(fr({ BackgroundColor3 = rgb(24, 24, 26), Position = UDim2.fromOffset(hx + 22, 40), Size = UDim2.fromOffset(5, 5) }))
			round(fr({ BackgroundColor3 = rgb(220, 60, 50), Position = UDim2.fromOffset(hx + 30, 56), Size = UDim2.fromOffset(2, 2) }))
			-- nameplate facing the room
			local plate = fr({ BackgroundColor3 = WHITE, Position = UDim2.fromOffset(hx - 2, 51), Size = UDim2.fromOffset(34, 7) })
			grad(plate, { rgb(236, 228, 206), rgb(190, 176, 146) })
			fr({ BackgroundColor3 = rgb(50, 40, 30), BackgroundTransparency = 0.25, Position = UDim2.fromOffset(5, 3), Size = UDim2.fromOffset(24, 1), Parent = plate })
			if i % 4 == 1 then
				-- a water glass
				local glassW = fr({ BackgroundColor3 = rgb(200, 220, 230), BackgroundTransparency = 0.45, Position = UDim2.fromOffset(hx + 38, 49), Size = UDim2.fromOffset(4, 7) })
				glassW.Name = "Glass"
			end
		end

		-- residents in the front rows, seen from behind (darker foreground, rim-lit by the windows)
		for row = 0, 1 do
			local y = 486 + row * 22
			local x = -16 + row * 22
			while x < 950 do
				local hr = rng:NextInteger(12, 16)
				local sh = fr({ BackgroundColor3 = rgb(30 - row * 6, 22 - row * 4, 20 - row * 4), Position = UDim2.fromOffset(x - 6, y + hr), Size = UDim2.fromOffset(hr * 2 + 14, 40) })
				UI.corner(UDim.new(0.4, 0)).Parent = sh
				local hd = round(fr({ BackgroundColor3 = rgb(36 - row * 6, 26 - row * 4, 22 - row * 4), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(hr * 2, hr * 2 + 2) }))
				local rimHd = fr({ BackgroundColor3 = rgb(210, 170, 130), BackgroundTransparency = 0.7, Size = UDim2.new(1, 0, 0, 4), Parent = hd })
				UI.corner(UDim.new(0.5, 0)).Parent = rimHd
				x += hr * 2 + rng:NextInteger(14, 30)
			end
		end
		-- a soft dark edge at the bottom and corners
		local vb = fr({ BackgroundColor3 = BLACK, Position = UDim2.new(0, 0, 1, -90), Size = UDim2.new(1, 0, 0, 90) })
		fade(vb, 270, { { 0, 0.6 }, { 1, 1 } })
	end
	UI.text({ Text = H.header or "VECUPE TOWN COUNCIL: PERMIT #114", FontFace = F.type, TextSize = 13, TextColor3 = C.paper, TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center, Position = UDim2.fromOffset(120, 64), Size = UDim2.fromOffset(700, 28), Parent = hall })

	-- speaker
	local speakerSlot = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(30, 118), Size = UDim2.fromOffset(180, 230), Parent = root })
	local function setSpeaker(who)
		speakerSlot:ClearAllChildren()
		local ch = case.characters[who]
		local look = ch and ch.look or { "hood" }
		local name = ch and ch.name or "You"
		UI.polaroid(speakerSlot, { pos = UDim2.fromOffset(4, 4), size = UDim2.fromOffset(170, 208), rot = -3, look = look, caption = name, captionSize = 18 })
	end

	-- statement paper
	local _, paper = UI.paper(root, { pos = UDim2.fromOffset(226, 116), size = UDim2.fromOffset(500, 190), color = C.paper })
	local who = UI.text({ FontFace = F.type, TextSize = 14, TextColor3 = C.red, Position = UDim2.fromOffset(20, 14), Size = UDim2.new(1, -40, 0, 18), Parent = paper })
	local say = UI.text({ FontFace = F.serif, TextSize = 21, Position = UDim2.fromOffset(20, 40), Size = UDim2.new(1, -40, 1, -70), LineHeight = 1.1, TextScaled = true, Parent = paper })
	UI.new("UITextSizeConstraint", { MaxTextSize = 21, MinTextSize = 12, Parent = say })
	local counter = UI.text({ FontFace = F.mono, TextSize = 12, TextColor3 = C.inkFaint, Position = UDim2.new(0, 20, 1, -24), Size = UDim2.new(1, -40, 0, 16),
		TextXAlignment = Enum.TextXAlignment.Right, Parent = paper })

	-- trust meter
	local meter = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(756, 112), Size = UDim2.fromOffset(170, 360), Parent = root })
	UI.text({ Text = "ROOM'S TRUST", FontFace = F.type, TextSize = 14, TextColor3 = C.paper, Size = UDim2.new(1, 0, 0, 18), TextXAlignment = Enum.TextXAlignment.Center, Parent = meter })
	local barBack = UI.frame({ BackgroundColor3 = C.desk, Position = UDim2.fromOffset(60, 26), Size = UDim2.fromOffset(50, 280), Parent = meter })
	UI.stroke(C.paperShade, 2).Parent = barBack
	local fill = UI.frame({ BackgroundColor3 = C.lamp, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, trust / 100), Parent = barBack })
	local need = UI.frame({ BackgroundColor3 = C.redBright, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -12, 1 - H.needed / 100, 0), Size = UDim2.new(1, 24, 0, 3), ZIndex = 3, Parent = barBack })
	UI.text({ Text = "majority", FontFace = F.handBold, TextSize = 13, TextColor3 = C.redBright, Position = UDim2.new(1, 8, 0, -10), Size = UDim2.fromOffset(60, 18), Parent = need })
	local trustNum = UI.text({ Text = tostring(trust), FontFace = F.type, TextSize = 28, TextColor3 = C.paper, Position = UDim2.fromOffset(0, 312), Size = UDim2.new(1, 0, 0, 32),
		TextXAlignment = Enum.TextXAlignment.Center, Parent = meter })

	local function changeTrust(delta)
		trust = math.clamp(trust + delta, 0, 100)
		UI.tween(fill, 0.5, { Size = UDim2.fromScale(1, trust / 100) })
		trustNum.Text = tostring(trust)
		local pop = UI.text({ Text = (delta >= 0 and "+" or "") .. delta, FontFace = F.handBold, TextSize = 30, TextColor3 = delta >= 0 and C.lamp or C.redBright,
			Position = UDim2.fromOffset(116, 140), Size = UDim2.fromOffset(60, 34), Parent = meter })
		UI.tween(pop, 1.2, { Position = UDim2.fromOffset(116, 100), TextTransparency = 1 })
		task.delay(1.3, function() pop:Destroy() end)
	end

	-- controls + feedback
	local controls = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(226, 318), Size = UDim2.fromOffset(500, 50), Parent = root })
	local feedback = UI.text({ FontFace = F.hand, TextSize = 20, TextColor3 = C.paper, Position = UDim2.fromOffset(226, 376), Size = UDim2.fromOffset(500, 90), Parent = root })

	local choice = Instance.new("BindableEvent")
	local function clearControls() controls:ClearAllChildren() end
	local function waitFor(buttons)
		clearControls()
		UI.list(Enum.FillDirection.Horizontal, 12).Parent = controls
		for i, b in buttons do
			local _, api = UI.button(controls, b.text, { style = b.style or "ink", order = i, textSize = 15, size = UDim2.fromOffset(b.w or 240, 46),
				onClick = function() choice:Fire(b.id) end })
			if b.red then api.instance.BackgroundColor3 = C.red end
		end
		return choice.Event:Wait()
	end

	local function speak(whoId, text, n, total)
		for _, ch in paper:GetChildren() do
			if ch.Name == "Stamp" then ch:Destroy() end
		end
		setSpeaker(whoId)
		local ch = case.characters[whoId]
		who.Text = UI.upper(ch and ch.full or "You, the detective")
		say.Text = "\u{201C}" .. text .. "\u{201D}"
		counter.Text = n and ("statement %d of %d"):format(n, total) or ""
		feedback.Text = ""
		local tw = UI.typewrite(say, 70)
		while alive and not tw.done do task.wait() end
	end

	-- The clue picker shows the statement being challenged. Cancel returns nil (no penalty).
	local function pickClue(st)
		local picked = Instance.new("BindableEvent")
		app:openModal(function(m, close)
			UI.text({ Text = "Which clue proves this wrong?", FontFace = F.type, TextSize = 22, TextColor3 = C.paper, Position = UDim2.fromOffset(60, 24), Size = UDim2.fromOffset(700, 30), Parent = m })
			local speaker = case.characters[st.who]
			UI.text({ Text = UI.upper(speaker and speaker.full or ""), FontFace = F.type, TextSize = 13, TextColor3 = C.paperShade,
				Position = UDim2.fromOffset(60, 62), Size = UDim2.fromOffset(840, 16), Parent = m })
			local quote = UI.text({ Text = "\u{201C}" .. st.text .. "\u{201D}", FontFace = F.serifItalic, TextSize = 19, TextColor3 = C.paper, LineHeight = 1.05,
				Position = UDim2.fromOffset(60, 82), Size = UDim2.fromOffset(840, 50), TextScaled = true, Parent = m })
			UI.new("UITextSizeConstraint", { MaxTextSize = 19, MinTextSize = 13, Parent = quote })
			local grid = UI.new("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(50, 142), Size = UDim2.fromOffset(860, 326),
				CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 5, Parent = m })
			UI.new("UIGridLayout", { CellSize = UDim2.fromOffset(200, 74), CellPadding = UDim2.fromOffset(12, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
			UI.pad(6).Parent = grid
			for i, id in state.foundOrder do
				local clue = case.clues[id]
				local cell = UI.frame({ BackgroundTransparency = 1, LayoutOrder = i, Parent = grid })
				local h, s = UI.indexCard(cell, { size = UDim2.fromOffset(200, 74), rot = (i % 3 - 1) * 1.2, lineTop = 30, lineGap = 20 })
				local t = UI.text({ Text = clue.title, FontFace = F.handBold, TextSize = 18, TextColor3 = clue.kind == "fact" and C.blue or C.red,
					Position = UDim2.fromOffset(8, 4), Size = UDim2.new(1, -16, 1, -8), TextYAlignment = Enum.TextYAlignment.Center, TextScaled = true, Parent = s })
				UI.new("UITextSizeConstraint", { MaxTextSize = 18, MinTextSize = 12, Parent = t })
				local hit = UI.hit({ ZIndex = 10, Parent = h })
				hit.MouseEnter:Connect(function() UI.tween(h, 0.1, { Rotation = 0, Position = UDim2.fromOffset(0, -3) }) end)
				hit.MouseLeave:Connect(function() UI.tween(h, 0.1, { Rotation = (i % 3 - 1) * 1.2, Position = UDim2.fromOffset(0, 0) }) end)
				hit.Activated:Connect(function() close() picked:Fire(id) end)
			end
			UI.button(m, "Cancel", { style = "paper", pos = UDim2.fromOffset(50, 480), size = UDim2.fromOffset(150, 40), onClick = function() close() picked:Fire(nil) end })
		end, { dim = 0.15 })
		return picked.Event:Wait()
	end

	--------------------------------------------------------------------
	-- Statement to residents (text blocks)
	--------------------------------------------------------------------
	local function noticeStep()
		setSpeaker("you")
		who.Text = "YOUR STATEMENT TO THE RESIDENTS"
		say.Text = ""
		counter.Text = ""
		feedback.Text = H.noticeIntro or "Half of the room are pensioners, parents and fishermen. Build a statement they can act on."
		clearControls()
		local N = case.notice
		local sel = state.notice
		local preview = UI.text({ FontFace = F.serif, TextSize = 15, Position = UDim2.fromOffset(20, 40), Size = UDim2.new(1, -40, 1, -70), TextScaled = true, Parent = paper })
		UI.new("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 12, Parent = preview })
		local function compose()
			local parts = {}
			for _, slot in N.slots do
				local o = sel[slot.id] and slot.options[sel[slot.id]]
				table.insert(parts, o and o.text or "____")
			end
			preview.Text = table.concat(parts, " ")
		end
		compose()

		local strips = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(30, 354), Size = UDim2.fromOffset(696, 132), Parent = root })
		UI.new("UIGridLayout", { CellSize = UDim2.fromOffset(344, 60), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = strips })
		feedback.Position = UDim2.fromOffset(226, 316)
		feedback.Size = UDim2.fromOffset(500, 34)
		feedback.TextSize = 15

		local done = Instance.new("BindableEvent")
		local readBtn
		local function allSet()
			for _, slot in N.slots do if not sel[slot.id] then return false end end
			return true
		end
		local function buildStrips()
			for _, c in strips:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
			for si, slot in N.slots do
				local o = sel[slot.id] and slot.options[sel[slot.id]]
				local b = UI.new("TextButton", { Text = "", BackgroundColor3 = o and C.paperWhite or C.paper, BorderSizePixel = 0, AutoButtonColor = false, LayoutOrder = si, Parent = strips })
				UI.stroke(C.ink, 1, 0.5).Parent = b
				UI.text({ Text = UI.upper(slot.label), FontFace = F.type, TextSize = 12, TextColor3 = C.inkSoft, Position = UDim2.fromOffset(10, 3), Size = UDim2.new(1, -20, 0, 15), Parent = b })
				local v = UI.text({ Text = o and o.text or "tap to choose…", FontFace = o and F.serif or F.hand, TextSize = 14, TextColor3 = o and C.ink or C.inkFaint,
					Position = UDim2.fromOffset(10, 19), Size = UDim2.new(1, -20, 1, -21), TextScaled = true, Parent = b })
				UI.new("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 12, Parent = v })
				b.Activated:Connect(function()
					app:openModal(function(m, close)
						UI.text({ Text = UI.upper(slot.label), FontFace = F.type, TextSize = 22, TextColor3 = C.paper, Position = UDim2.fromOffset(120, 50), Size = UDim2.fromOffset(720, 30), Parent = m })
						local col = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(120, 100), Size = UDim2.fromOffset(720, 340), Parent = m })
						UI.list(nil, 12).Parent = col
						for oi, opt in slot.options do
							local unlocked = state:isOptionUnlocked(opt)
							local cell = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 60), LayoutOrder = oi, Parent = col })
							local h, s = UI.paper(cell, { size = UDim2.fromScale(1, 1), rot = (oi % 2 == 0) and 0.6 or -0.6, color = unlocked and C.paper or C.paperShade, age = false })
							local t = UI.text({ Text = unlocked and opt.text or "██████  You need evidence you haven't found.", FontFace = unlocked and F.serif or F.type,
								TextSize = 17, TextColor3 = unlocked and C.ink or C.inkFaint, Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -36, 1, 0),
								TextYAlignment = Enum.TextYAlignment.Center, TextScaled = true, Parent = s })
							UI.new("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 12, Parent = t })
							if unlocked then
								local hit = UI.hit({ ZIndex = 10, Parent = h })
								hit.Activated:Connect(function()
									sel[slot.id] = oi
									close()
									compose()
									buildStrips()
								end)
							end
						end
						UI.button(m, "Cancel", { style = "paper", pos = UDim2.fromOffset(120, 470), size = UDim2.fromOffset(140, 40), onClick = close })
					end, { closeOnDim = true, dim = 0.2 })
				end)
			end
			if readBtn then readBtn.setEnabled(allSet()) end
		end
		local _, api = UI.button(root, "Read it out", { pos = UDim2.fromOffset(756, 478), size = UDim2.fromOffset(180, 46), textSize = 15, onClick = function()
			if allSet() then done:Fire() end
		end })
		readBtn = api
		buildStrips()
		done.Event:Wait()
		api.instance:Destroy()
		strips:Destroy()
		preview:Destroy()
		feedback.Position = UDim2.fromOffset(226, 376)
		feedback.Size = UDim2.fromOffset(500, 90)
		feedback.TextSize = 18

		local total, notes = 0, {}
		for _, slot in N.slots do
			local o = slot.options[sel[slot.id]]
			state.noticeQuality[slot.id] = o.q
			total += qualityTrust(o.q)
			if o.why and o.q ~= "clear" then table.insert(notes, o.why) end
		end
		local text = {}
		for _, slot in N.slots do table.insert(text, slot.options[sel[slot.id]].text) end
		speak("you", table.concat(text, " "))
		changeTrust(total)
		feedback.Text = #notes == 0 and "Clear, calm and useful. People nod; someone writes it down." or notes[1]
		waitFor({ { id = "next", text = "The council votes →" } })
	end

	--------------------------------------------------------------------
	-- Sequence
	--------------------------------------------------------------------
	local queue = {}
	if d.bribe == "accepted" then table.insert(queue, { event = H.events.accepted }) end
	for i, st in H.statements do
		table.insert(queue, { statement = st })
		if i == 1 and d.journalist == "published" and H.events.published then table.insert(queue, { event = H.events.published }) end
		if st.who == (H.savedAfter or "arturs") and d.bribe == "saved" and H.events.saved then table.insert(queue, { event = H.events.saved }) end
	end

	task.spawn(function()
		task.wait(0.6)
		local nStatements = #H.statements
		local sIndex = 0
		for _, item in queue do
			if not alive then return end
			if item.event then
				local ev = item.event
				speak(ev.who, ev.text)
				changeTrust(ev.trust)
				feedback.Text = ev.trust >= 0 and "The room goes quiet. Then murmurs — on your side." or "The room turns against you."
				waitFor({ { id = "next", text = "Continue" } })
			else
				local st = item.statement
				sIndex += 1
				speak(st.who, st.text, sIndex, nStatements)
				-- Objecting opens the clue picker; Cancel brings the two choices back, with no penalty.
				local pick, id
				repeat
					pick = waitFor({
						{ id = "object", text = "Objection! Present a clue", red = true, w = 260 },
						{ id = "pass", text = "Let it pass", style = "paper", w = 200 },
					})
					if pick == "object" then
						clearControls()
						id = pickClue(st)
						if not alive then return end
						if not id then pick = nil end
					end
				until pick
				clearControls()
				if pick == "object" then
					if st.truthful then
						-- the statement is true, so no clue can disprove it
						state.wrongObjections = (state.wrongObjections or 0) + 1
						changeTrust(-10)
						UI.stamp(paper, "Overruled", { pos = UDim2.new(1, -80, 1, -30), rot = 8, size = 18, z = 40, color = C.inkSoft })
						feedback.Text = st.lose
					elseif table.find(st.counters, id) then
						changeTrust(12)
						Audio.play("gavel")
						UI.stamp(paper, "Sustained", { pos = UDim2.new(1, -80, 1, -30), rot = -8, size = 18, z = 40 })
						feedback.Text = st.win
					else
						state.wrongObjections = (state.wrongObjections or 0) + 1
						changeTrust(-5)
						UI.stamp(paper, "Overruled", { pos = UDim2.new(1, -80, 1, -30), rot = 8, size = 18, z = 40, color = C.inkSoft })
						feedback.Text = "That clue doesn't disprove it. The lawyer smiles."
					end
				else
					if st.truthful then
						changeTrust(4)
						feedback.Text = "Fair. You don't fight facts — and the room respects that."
					else
						changeTrust(-5)
						feedback.Text = "The room nods along with the lawyer."
					end
				end
				waitFor({ { id = "next", text = "Next" } })
			end
		end
		if not alive then return end

		if case.notice and case.notice.slots then
			noticeStep()
		end
		if not alive then return end

		-- Vote
		clearControls()
		state.hearingTrust = trust
		local stopped = trust >= H.needed and d.bribe ~= "accepted"
		local against = stopped and (trust >= 80 and 6 or 5) or (trust < 30 and 2 or 4)
		local voteSpeaker = H.voteSpeaker or "arturs"
		setSpeaker(case.characters[voteSpeaker] and voteSpeaker or "you")
		who.Text = "THE VOTE"
		say.Text = H.voteQuestion or "Extend the discharge permit of the Zaļā Druva fertiliser plant for ten years?"
		counter.Text = ""
		feedback.Text = ""
		task.wait(1)
		local order = { 5, 4, 6, 3, 7, 2, 8, 1, 9 }
		for k, idx in order do
			if not alive then return end
			local no = k <= against
			local color = no and Color3.fromRGB(96, 170, 110) or C.redBright
			-- the vote shows on the jacket (faces keep their natural colour)
			UI.tween(heads[idx].body, 0.3, { BackgroundColor3 = color })
			task.wait(0.35)
		end
		feedback.Text = ("%d against, %d for."):format(against, 9 - against)
		Audio.play("verdict")
		local labels = type(H.outcomeLabels) == "table" and H.outcomeLabels or {}
		UI.stamp(paper, stopped and (labels.stopped or "Permit frozen") or (labels.passed or "Permit extended"), { pos = UDim2.fromScale(0.5, 0.62), rot = -7, size = 30, z = 40,
			color = stopped and C.green or C.redBright })
		task.wait(0.8)
		waitFor({ { id = "next", text = "Three months later →", w = 280 } })
		app:go("Ending")
	end)

	return function()
		alive = false
	end
end

return Hearing
