-- Follow the money: connect people and companies, but only with links the documents prove.
-- Hands-on: press a card, drag the red thread to another card and let go (mouse or finger).
-- Tapping two cards one after the other still works as a fallback.
-- (README: SDG 16.5 corruption and bribery, 16.6 transparent institutions, 16.3 no unproven accusations.)
local UserInputService = game:GetService("UserInputService")
local Audio = require(script.Parent.Parent.Systems.Audio)

local MoneyTrail = {}

local CARD_W, CARD_H = 150, 46
local DRAG_START = 10 -- stage px the pointer must move before a press becomes a drag
local SNAP_MARGIN = 10 -- extra forgiveness around a card when you let go

function MoneyTrail.build(app, root)
	local UI = app.UI
	local C, F = UI.C, UI.F
	local case, state = app.case, app.state
	local data = case.money
	local conns = {}
	local alive = true

	local _, hs = UI.paper(root, { pos = UDim2.fromOffset(24, 14), size = UDim2.fromOffset(600, 44), rot = -0.5, color = C.paperWhite, age = false })
	UI.text({ Text = "FOLLOW THE MONEY: PUBLIC RECORDS", FontFace = F.type, TextSize = 19, Position = UDim2.fromOffset(16, 0),
		Size = UDim2.new(1, -32, 1, 0), TextYAlignment = Enum.TextYAlignment.Center, Parent = hs })

	--------------------------------------------------------------------
	-- Documents (left)
	--------------------------------------------------------------------
	local tabs = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(24, 64), Size = UDim2.fromOffset(340, 36), Parent = root })
	local _, doc = UI.paper(root, { pos = UDim2.fromOffset(24, 100), size = UDim2.fromOffset(340, 330), color = C.paperWhite, age = false })
	local docBody = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 14), Size = UDim2.new(1, -32, 1, -28), Parent = doc })
	UI.list(nil, 4).Parent = docBody

	local function showDoc(i)
		for _, c in docBody:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
		local d = data.docs[i]
		UI.text({ Text = UI.upper(d.title), FontFace = F.type, TextSize = 16, Size = UDim2.new(1, 0, 0, 24), LayoutOrder = 0, Parent = docBody })
		if d.requiresEvidence and not state.revealed[d.requiresEvidence] then
			UI.text({ Text = "You don't have this document yet. Request public records at the town hall.", FontFace = F.hand, TextSize = 17,
				TextColor3 = C.red, Size = UDim2.new(1, 0, 0, 60), LayoutOrder = 1, Parent = docBody })
		else
			for j, line in d.lines do
				local isNote = string.sub(line, 1, 1) == "("
				UI.text({ Text = line, FontFace = isNote and F.hand or F.mono, TextSize = isNote and 15 or 13, TextColor3 = isNote and C.blue or C.ink,
					Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = j, Parent = docBody })
			end
		end
		for _, t in tabs:GetChildren() do
			if t:IsA("TextButton") then
				t.BackgroundColor3 = t.LayoutOrder == i and C.manila or C.manilaDark
			end
		end
	end
	UI.list(Enum.FillDirection.Horizontal, 3).Parent = tabs
	for i, d in data.docs do
		local t = UI.new("TextButton", { Text = d.title, FontFace = F.type, TextSize = 12, TextWrapped = true, TextColor3 = C.ink,
			BackgroundColor3 = C.manilaDark, BorderSizePixel = 0, AutoButtonColor = false, Size = UDim2.fromOffset(82, 36), LayoutOrder = i, Parent = tabs })
		UI.corner(4).Parent = t
		UI.pad(0, 2).Parent = t
		t.Activated:Connect(function()
			Audio.play("paper", { minGap = 0.2, volume = 0.6, pitch = 1.05 })
			showDoc(i)
		end)
	end

	local help = UI.text({ Text = "Drag a red thread from one card to another (or tap two cards), then choose how they are connected. Only connect what a document proves: a wrong link is an unfair accusation.",
		FontFace = F.hand, TextSize = 15, TextColor3 = C.paperShade, TextScaled = true, Position = UDim2.fromOffset(24, 438), Size = UDim2.fromOffset(340, 92), Parent = root })
	UI.new("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 12, Parent = help })

	--------------------------------------------------------------------
	-- Board (right)
	--------------------------------------------------------------------
	local _, woodSheet = UI.paper(root, { pos = UDim2.fromOffset(380, 70), size = UDim2.fromOffset(560, 410), color = C.wood, age = false })
	local board = UI.frame({ BackgroundColor3 = C.cork, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -16), Parent = woodSheet })
	local threads = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = board })

	local nodes, centers, pinPos, pins, rects = {}, {}, {}, {}, {}
	local selected
	local required = 0
	for _, l in data.links do if not l.extra then required += 1 end end

	local progress = UI.text({ FontFace = F.type, TextSize = 15, TextColor3 = C.paper, Position = UDim2.fromOffset(380, 488), Size = UDim2.fromOffset(320, 20), Parent = root })

	local function linkKey(l) return l.a .. "|" .. l.b .. "|" .. l.rel end

	local function drawLink(l, animate)
		local a, b = centers[l.a], centers[l.b]
		UI.thread(threads, a, b, { animate = animate, z = 2, width = 3 })
		local mid = (a + b) / 2
		UI.text({ Text = l.rel, FontFace = F.handBold, TextSize = 13, TextColor3 = C.paperWhite, BackgroundColor3 = C.red, BackgroundTransparency = 0.1,
			TextWrapped = false, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(mid.X, mid.Y), ZIndex = 4, Parent = threads })
	end

	local function countLinks()
		local n = 0
		for _, l in data.links do
			if not l.extra and state.links[linkKey(l)] then n += 1 end
		end
		return n
	end

	local function updateProgress()
		local n = countLinks()
		progress.Text = ("Proven links: %d of %d. Unfair links: %d"):format(n, required, state.falseLinks)
		if n >= required and not state:has("c_conflict") then
			state:find("c_conflict")
			UI.stamp(board, "Conflict of interest", { pos = UDim2.fromScale(0.5, 0.52), rot = -8, size = 26, z = 30 })
			app:toast("Councillor Lapsa voted for the permit while the plant paid his brother's company €18,000.", C.red)
		end
	end

	local function mark(id, name, on, color, thick, transp)
		local n = nodes[id]
		if not n then return end
		local s = n:FindFirstChild(name)
		if s then s:Destroy() end
		if on then
			local st = UI.stroke(color or C.redBright, thick or 3, transp or 0)
			st.Name = name
			st.Parent = n
		end
	end
	local function select(id, on) mark(id, "Sel", on) end
	local function hover(id, on) mark(id, "Hover", on, C.redBright, 2, 0.35) end

	local function popPin(id)
		if pins[id] then UI.pop(pins[id], 1.6, 0.25) end
	end

	local function tryLink(a, b, rel, fromDrag)
		for _, l in data.links do
			local match = l.rel == rel and ((l.a == a and l.b == b) or (l.a == b and l.b == a))
			if match then
				if state.links[linkKey(l)] then
					app:toast("You already proved that link.")
					return
				end
				if l.source == "Council minutes" and not state.revealed.E4 then
					app:toast("You need the council minutes to prove that. Request them at the town hall.")
					return
				end
				state.links[linkKey(l)] = true
				-- a dragged thread is already lying there, so it only needs to stay
				drawLink(l, not fromDrag)
				Audio.play("thread", { pitch = 1.15 })
				popPin(a)
				popPin(b)
				app:toast("Proven by: " .. l.source .. (l.extra and " (true, but not part of this case)" or ""), C.green)
				updateProgress()
				return
			end
		end
		state.falseLinks += 1
		app:toast("Unsupported claim — no document shows that. Fairness goes down.", C.red)
		UI.shake(nodes[a], 5)
		UI.shake(nodes[b], 5)
		updateProgress()
	end

	-- liveLine (optional): the dragged thread; it is removed when the card closes
	local function askRelation(a, b, liveLine)
		local la, lb
		for _, n in data.nodes do
			if n.id == a then la = n.label end
			if n.id == b then lb = n.label end
		end
		local fromDrag = liveLine ~= nil
		app:openModal(function(m, close)
			local h, s = UI.indexCard(m, { pos = UDim2.fromOffset(480, 270), anchor = Vector2.new(0.5, 0.5), size = UDim2.fromOffset(480, 312), rot = -0.6, lineTop = 50, lineGap = 26 })
			UI.pin(h, UDim2.new(0.5, 0, 0, 8))
			UI.text({ Text = "HOW ARE THEY CONNECTED?", FontFace = F.type, TextSize = 18, Position = UDim2.fromOffset(20, 16), Size = UDim2.new(1, -40, 0, 24), Parent = s })
			local pair = UI.text({ Text = la .. "  …  " .. lb, FontFace = F.handBold, TextSize = 18, TextColor3 = C.blue, TextScaled = true,
				Position = UDim2.fromOffset(20, 52), Size = UDim2.new(1, -40, 0, 26), Parent = s })
			UI.new("UITextSizeConstraint", { MaxTextSize = 18, MinTextSize = 13, Parent = pair })
			local col = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 90), Size = UDim2.new(1, -40, 0, 206), Parent = s })
			UI.list(nil, 6).Parent = col
			for i, rel in data.relations do
				local rb = UI.button(col, la .. "  " .. rel .. "  " .. lb, { style = "paper", font = F.serif, textSize = 14, order = i, size = UDim2.new(1, 0, 0, 36),
					alignX = Enum.TextXAlignment.Left, padY = 2, onClick = function()
						close()
						tryLink(a, b, rel, fromDrag)
					end })
				rb.FontFace = F.serif
				rb.TextScaled = true
				UI.new("UITextSizeConstraint", { MaxTextSize = 14, MinTextSize = 12, Parent = rb })
			end
			UI.button(col, "Cancel", { style = "paper", textSize = 14, order = 9, size = UDim2.fromOffset(110, 36), onClick = close })
		end, { closeOnDim = true, dim = 0.2, onClose = function()
			if liveLine and liveLine.Parent then liveLine:Destroy() end
		end })
	end

	-- tap fallback: first tap selects, second tap on another card asks for the relation
	local lastDragEnd = 0
	local dragging = false
	local function tapCard(id)
		if dragging or os.clock() - lastDragEnd < 0.3 then return end
		if selected == id then
			select(id, false)
			selected = nil
		elseif selected then
			local a = selected
			select(a, false)
			selected = nil
			popPin(id)
			Audio.play("pin", { pitch = 1.1 })
			askRelation(a, id)
		else
			selected = id
			select(id, true)
			popPin(id)
			Audio.play("pin")
		end
	end

	for _, n in data.nodes do
		local x, y = 8 + n.x * 1.13, 14 + n.y * 0.86
		local isCompany = string.find(n.label, "SIA") or string.find(n.label, "AS ")
		local isPermit = n.id == "permit"
		local b = UI.new("TextButton", {
			Name = n.id, Text = n.label, FontFace = F.type, TextSize = 14, TextWrapped = true, TextColor3 = C.ink,
			BackgroundColor3 = isPermit and Color3.fromRGB(236, 214, 140) or (isCompany and C.manila or C.paperWhite),
			BorderSizePixel = 0, AutoButtonColor = false, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(CARD_W, CARD_H),
			Rotation = ((#n.id % 3) - 1) * 1.5, ZIndex = 3, Parent = board,
		})
		-- room at the top for the pin, so it never covers the name
		UI.new("UIPadding", { PaddingTop = UDim.new(0, 11), PaddingBottom = UDim.new(0, 1), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), Parent = b })
		nodes[n.id] = b
		centers[n.id] = Vector2.new(x + CARD_W / 2, y + CARD_H / 2)
		pinPos[n.id] = Vector2.new(x + CARD_W / 2, y + 2)
		rects[n.id] = { x = x, y = y }
		pins[n.id] = UI.pin(board, UDim2.fromOffset(x + CARD_W / 2, y + 2), C.red, 5)
		b.Activated:Connect(function() tapCard(n.id) end)
	end

	--------------------------------------------------------------------
	-- Drag a thread (mouse and touch)
	--------------------------------------------------------------------
	local drag -- { from, input, start, line, tip, over }

	local function cardAt(p)
		local best, bestD
		for id, r in rects do
			if p.X >= r.x - SNAP_MARGIN and p.X <= r.x + CARD_W + SNAP_MARGIN and p.Y >= r.y - SNAP_MARGIN and p.Y <= r.y + CARD_H + SNAP_MARGIN then
				local d = (centers[id] - p).Magnitude
				if not bestD or d < bestD then best, bestD = id, d end
			end
		end
		return best
	end

	local function sameInput(input)
		if not drag then return false end
		if drag.input.UserInputType == Enum.UserInputType.Touch then
			if input == drag.input then
				drag.matched = true
				return true
			end
			-- until the same touch object is seen again, accept any touch (one finger drags)
			return not drag.matched and input.UserInputType == Enum.UserInputType.Touch
		end
		return input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.MouseButton1
	end

	local function endDrag()
		if not drag then return end
		if drag.over then hover(drag.over, false) end
		select(drag.from, false)
		if drag.tip then drag.tip:Destroy() end
		drag = nil
		dragging = false
	end

	local function startDrag(id, input)
		if app.modal then return end
		drag = { from = id, input = input, start = UI.toLocal(board, UI.pointer(input)) }
	end

	local function moveDrag(input)
		local p = UI.toLocal(board, UI.pointer(input))
		if not drag.line then
			if (p - drag.start).Magnitude < DRAG_START then return end
			-- the press became a drag: clear any tap selection and lift a thread off the pin
			dragging = true
			if selected then select(selected, false); selected = nil end
			select(drag.from, true)
			popPin(drag.from)
			Audio.play("pin")
			drag.line = UI.thread(threads, pinPos[drag.from], p, { z = 4, width = 3 })
			drag.line.Parent = board
			drag.tip = UI.pin(board, UDim2.fromOffset(p.X, p.Y), C.redBright, 6)
		end
		local target = cardAt(p)
		if target == drag.from then target = nil end
		local endPoint = target and pinPos[target] or p
		UI.placeThread(drag.line, pinPos[drag.from], endPoint, 3)
		drag.tip.Position = UDim2.fromOffset(endPoint.X, endPoint.Y)
		if target ~= drag.over then
			if drag.over then hover(drag.over, false) end
			if target then
				hover(target, true)
				Audio.play("click", { volume = 0.6, pitch = 1.3 })
			end
			drag.over = target
		end
	end

	local function releaseDrag(input)
		local d = drag
		if not d.line then
			-- just a tap: Activated handles it
			drag = nil
			return
		end
		lastDragEnd = os.clock()
		local p = UI.toLocal(board, UI.pointer(input))
		local target = cardAt(p)
		if target == d.from then target = nil end
		local line = d.line
		d.line = nil
		endDrag()
		if target then
			-- snap: the thread pulls tight onto the other pin
			UI.placeThread(line, pinPos[d.from], pinPos[target], 3)
			line.ZIndex = 2
			line.Parent = threads
			popPin(target)
			Audio.play("thread", { pitch = 1.2 })
			UI.pop(line, 1.08, 0.15)
			askRelation(d.from, target, line)
		else
			-- dropped on nothing: the thread springs back to its pin
			local from = pinPos[d.from]
			UI.tween(line, 0.18, { Size = UDim2.fromOffset(0, 3), Position = UDim2.fromOffset(from.X, from.Y) }).Completed:Connect(function()
				line:Destroy()
			end)
		end
	end

	for id, b in nodes do
		b.InputBegan:Connect(function(input)
			if not alive or drag then return end
			if UI.isPress(input) and input.UserInputState == Enum.UserInputState.Begin then
				startDrag(id, input)
			end
		end)
	end
	table.insert(conns, UserInputService.InputChanged:Connect(function(input)
		if not alive or not drag then return end
		local t = input.UserInputType
		if t ~= Enum.UserInputType.MouseMovement and t ~= Enum.UserInputType.Touch then return end
		if not sameInput(input) then return end
		moveDrag(input)
	end))
	table.insert(conns, UserInputService.InputEnded:Connect(function(input)
		if not alive or not drag then return end
		if not UI.isPress(input) or not sameInput(input) then return end
		releaseDrag(input)
	end))
	-- a modal (e.g. a phone message) or losing focus cancels a drag in progress
	table.insert(conns, UserInputService.WindowFocusReleased:Connect(function()
		if drag and drag.line then drag.line:Destroy() end
		endDrag()
	end))

	for _, l in data.links do
		if state.links[linkKey(l)] then drawLink(l, false) end
	end
	showDoc(1)
	updateProgress()
	if state:has("c_conflict") then
		UI.stamp(board, "Conflict of interest", { pos = UDim2.fromScale(0.5, 0.52), rot = -8, size = 26, z = 30, animate = false })
	end

	UI.button(root, "Back to the map", { pos = UDim2.fromOffset(710, 488), size = UDim2.fromOffset(230, 40), textSize = 15, onClick = function() app:go("Map") end })

	return function()
		alive = false
		for _, c in conns do c:Disconnect() end
		table.clear(conns)
		drag = nil
	end
end

return MoneyTrail
