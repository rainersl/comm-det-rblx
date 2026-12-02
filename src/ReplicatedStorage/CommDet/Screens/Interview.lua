-- Interview: polaroid on the left, transcript on the right, questions below.
-- A claim can be disproved by presenting the right clue from the notebook.
-- When the server's TextGenerator is available, the player can also type a free question
-- (labelled AI). If it matches a written topic, that written topic plays instead.
local AIBridge = require(script.Parent.Parent.Systems.AIBridge)
local Partner = require(script.Parent.Partner)

local Interview = {}

local FALLBACKS = {
	"%s doesn't answer that.",
	"%s shrugs and says nothing.",
	"%s looks away. No answer.",
}

-- Layouts: without and with the free-question row
local LAYOUT = {
	plain = { paperH = 330, actionsY = 368, actionsH = 150 },
	ai = { paperH = 294, actionsY = 328, actionsH = 134 },
}

function Interview.build(app, root, args)
	local UI = app.UI
	local C, F = UI.C, UI.F
	local case, state = app.case, app.state
	local wid = args.witness
	local ch = case.characters[wid]
	local data = case.witnesses[wid]
	state.visited[wid] = true
	state.asked[wid] = state.asked[wid] or {}
	state.transcripts[wid] = state.transcripts[wid] or {}
	state.aiAsked = state.aiAsked or {}
	local transcript = state.transcripts[wid]
	local alive = true
	local conns = {}

	local pol = UI.polaroid(root, { pos = UDim2.fromOffset(34, 40), size = UDim2.fromOffset(210, 256), rot = -3, look = ch.look, small = ch.small, caption = ch.full, captionSize = 18 })
	UI.tape(pol, UDim2.new(0.5, 0, 0, 0), -2, 80)
	local _, info = UI.paper(root, { pos = UDim2.fromOffset(34, 316), size = UDim2.fromOffset(210, 80), rot = 1, color = C.paperWhite, age = false })
	UI.text({ Text = UI.upper(ch.role), FontFace = F.type, TextSize = 13, Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 1, -20), Parent = info })

	UI.button(root, "← Back to the map", { style = "paper", pos = UDim2.fromOffset(34, 470), size = UDim2.fromOffset(210, 42),
		onClick = function() app:go("Map") end })

	-- Transcript
	local paperHolder, paper = UI.paper(root, { pos = UDim2.fromOffset(276, 24), size = UDim2.fromOffset(660, LAYOUT.plain.paperH), rot = 0, color = C.paper })
	UI.text({ Text = "TRANSCRIPT, WITNESS: " .. UI.upper(ch.full), FontFace = F.type, TextSize = 16, Position = UDim2.fromOffset(24, 16), Size = UDim2.new(1, -48, 0, 20), Parent = paper })
	UI.frame({ BackgroundColor3 = C.ink, Position = UDim2.fromOffset(24, 40), Size = UDim2.new(1, -48, 0, 1), Parent = paper })
	local scroll = UI.new("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(24, 48), Size = UDim2.new(1, -36, 1, -60),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = C.inkFaint,
		ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 3, Parent = paper,
	})
	UI.list(nil, 8).Parent = scroll
	UI.pad(0, 12, 8, 0).Parent = scroll

	local order = 0
	local typing
	local function scrollDown()
		task.defer(function()
			scroll.CanvasPosition = Vector2.new(0, math.max(0, scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteWindowSize.Y))
		end)
	end

	-- who: "you", "them", "narr", "ai" (AI reply, marked AI next to the name) or "ainote" (the one-time AI footnote)
	local function addLine(who, text, animate, record)
		order += 1
		local entry
		if record ~= false then
			entry = { who = who, text = text }
			table.insert(transcript, entry)
		end
		local row = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = scroll })
		local label
		if who == "narr" then
			label = UI.text({ Text = text, FontFace = F.serifItalic, TextSize = 15, TextColor3 = C.inkFaint, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = row })
		elseif who == "ainote" then
			-- a quiet footnote in the transcript, shown once
			label = UI.text({ Text = text, FontFace = F.serifItalic, TextSize = 12, TextColor3 = C.inkFaint,
				Position = UDim2.fromOffset(122, 0), Size = UDim2.new(1, -122, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = row })
		else
			local name = who == "you" and "DETECTIVE" or UI.upper(ch.name)
			if who == "ai" then
				Partner.aiName(UI, row, name, C.red)
			else
				UI.text({ Text = name, FontFace = F.type, TextSize = 12, TextColor3 = who == "you" and C.blue or C.red, Size = UDim2.fromOffset(120, 22), Parent = row })
			end
			label = UI.text({ Text = text, FontFace = who == "you" and F.serifItalic or F.serif, TextSize = 16, TextColor3 = who == "you" and C.inkSoft or C.ink,
				Position = UDim2.fromOffset(122, 0), Size = UDim2.new(1, -122, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LineHeight = 1.1, Parent = row })
		end
		if animate then typing = UI.typewrite(label, 70) end
		scrollDown()
		return label, entry, row
	end

	local function playLines(lines, done)
		task.spawn(function()
			for _, l in lines do
				if type(l) == "table" then
					addLine(l.who == "narr" and "narr" or "them", l.text, true)
				else
					addLine("them", l, true)
				end
				while typing and not typing.done do task.wait() end
				task.wait(0.25)
			end
			if done then done() end
		end)
	end

	-- Questions
	local actions = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(276, LAYOUT.plain.actionsY), Size = UDim2.fromOffset(660, LAYOUT.plain.actionsH), Parent = root })
	local layout = UI.list(Enum.FillDirection.Horizontal, 10)
	layout.Wraps = true
	layout.Parent = actions

	local busy = false
	local refreshActions
	local updateAskRow = function() end

	local function reward(topicOrClaim)
		if topicOrClaim.gives and state:find(topicOrClaim.gives) then
			local clue = case.clues[topicOrClaim.gives]
			app:toast("New clue: " .. clue.title, clue.kind == "fact" and C.blue or C.red)
		end
		if topicOrClaim.reveal and state:reveal(topicOrClaim.reveal) then
			for _, ev in case.evidence do
				if ev.id == topicOrClaim.reveal then
					app:toast("New evidence: " .. ev.label .. ". It's on your case board.", C.red)
				end
			end
		end
	end

	local function presentEvidence(ti, topic)
		local claim = topic.claim
		app:openModal(function(m, close)
			UI.text({ Text = "Which clue disproves this?", FontFace = F.type, TextSize = 22, TextColor3 = C.paper, Position = UDim2.fromOffset(60, 24), Size = UDim2.fromOffset(700, 30), Parent = m })
			UI.text({ Text = UI.upper(ch.full), FontFace = F.type, TextSize = 13, TextColor3 = C.paperShade, Position = UDim2.fromOffset(60, 62), Size = UDim2.fromOffset(840, 16), Parent = m })
			local quote = UI.text({ Text = "\u{201C}" .. claim.text .. "\u{201D}", FontFace = F.serifItalic, TextSize = 19, TextColor3 = C.paper, LineHeight = 1.05,
				Position = UDim2.fromOffset(60, 82), Size = UDim2.fromOffset(840, 50), TextScaled = true, Parent = m })
			UI.new("UITextSizeConstraint", { MaxTextSize = 19, MinTextSize = 13, Parent = quote })
			local grid = UI.new("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(50, 142), Size = UDim2.fromOffset(860, 326),
				CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 5, Parent = m })
			UI.new("UIGridLayout", { CellSize = UDim2.fromOffset(200, 74), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
			UI.pad(6).Parent = grid
			if #state.foundOrder == 0 then
				UI.text({ Text = "You have no clues yet. Examine the evidence first.", FontFace = F.hand, TextSize = 19, TextColor3 = C.paper, Size = UDim2.fromOffset(600, 40), Parent = grid })
			end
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
				hit.Activated:Connect(function()
					close()
					busy = true
					refreshActions()
					addLine("you", "Look at this: " .. clue.title, false)
					if table.find(claim.accepts, id) then
						state.resolved[wid .. ti] = true
						local st = UI.stamp(root, "Contradiction!", { pos = UDim2.fromOffset(600, 190), rot = -9, size = 32, z = 60 })
						task.delay(1.6, function() if st.Parent then st:Destroy() end end)
						playLines(claim.success, function()
							reward(claim)
							busy = false
							refreshActions()
						end)
					else
						state.claimFails += 1
						playLines({ claim.fail }, function()
							busy = false
							refreshActions()
						end)
					end
				end)
			end
			UI.button(m, "Cancel", { style = "paper", pos = UDim2.fromOffset(50, 476), size = UDim2.fromOffset(150, 42), onClick = close })
		end, { closeOnDim = true, dim = 0.15 })
	end

	local function available(topic)
		if not topic.requires then return true end
		return state:hasAny(topic.requires)
	end

	-- skipAsk: the player's own typed words already stand in the transcript as the question
	local function ask(ti, topic, skipAsk)
		if busy then return end
		busy = true
		state.asked[wid][ti] = true
		refreshActions()
		if not skipAsk then addLine("you", topic.ask, false) end
		task.wait(0.2)
		if topic.claim then
			playLines({ topic.claim.text }, function()
				busy = false
				refreshActions()
				if not state.tutorial.claim then
					state.tutorial.claim = true
					app:toast("That's a claim. If a clue in your notebook disproves it — object!", C.red)
				end
			end)
		else
			playLines(topic.lines, function()
				reward(topic)
				busy = false
				refreshActions()
			end)
		end
	end

	refreshActions = function()
		for _, c in actions:GetChildren() do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		local n = 0
		for ti, topic in data.topics do
			if available(topic) then
				n += 1
				local asked = state.asked[wid][ti]
				local claimOpen = topic.claim and asked and not state.resolved[wid .. ti]
				if claimOpen then
					local _, api = UI.button(actions, "Object — present a clue", { style = "ink", order = n, textSize = 14, padY = 9, padX = 14,
						onClick = function() if not busy then presentEvidence(ti, topic) end end })
					api.instance.BackgroundColor3 = C.red
					if busy then api.setEnabled(false) end
				elseif not asked then
					local _, api = UI.button(actions, topic.ask, { style = "tag", order = n, textSize = 15, padY = 9, padX = 18,
						onClick = function() task.spawn(ask, ti, topic) end })
					api.instance.FontFace = F.serif
					if busy then api.setEnabled(false) end
				end
			end
		end
		if #actions:GetChildren() <= 1 then
			UI.text({ Text = "No more questions for now. Some may open up when you find new clues.", FontFace = F.hand, TextSize = 17, TextColor3 = C.paperShade,
				Size = UDim2.fromOffset(600, 30), Parent = actions })
		end
		updateAskRow()
	end

	------------------------------------------------------------------------
	-- Free questions (AI). Built only when the server says AI is available.
	------------------------------------------------------------------------
	local askRow
	local aiPending = false

	local function questionsLeft()
		return math.max(0, AIBridge.WITNESS_QUESTIONS - (state.aiAsked[wid] or 0))
	end

	-- topic indices the player could still tap right now
	local function openTopics()
		local list = {}
		for ti, topic in data.topics do
			if available(topic) and not state.asked[wid][ti] then
				table.insert(list, ti)
			end
		end
		return list
	end

	local function addThinking()
		order += 1
		local row = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24), LayoutOrder = order, Parent = scroll })
		local lbl = UI.text({ Text = ch.name .. " is thinking", FontFace = F.serifItalic, TextSize = 15, TextColor3 = C.inkFaint,
			Position = UDim2.fromOffset(122, 0), Size = UDim2.new(1, -122, 1, 0), Parent = row })
		task.spawn(function()
			local dots = 0
			while row.Parent do
				dots = dots % 3 + 1
				lbl.Text = ch.name .. " is thinking" .. string.rep(".", dots)
				task.wait(0.4)
			end
		end)
		scrollDown()
		return row
	end

	local function buildAskRow()
		if askRow then return end
		askRow = UI.frame({ Name = "AskRow", BackgroundTransparency = 1, Position = UDim2.fromOffset(276, 470), Size = UDim2.fromOffset(660, 44), Parent = root })
		local box = UI.new("TextBox", {
			Name = "Question", Text = "", PlaceholderText = "Ask " .. ch.name .. " your own question", ClearTextOnFocus = false,
			FontFace = F.serifItalic, TextSize = 15, TextScaled = true, TextWrapped = true, TextColor3 = C.ink, PlaceholderColor3 = C.inkFaint,
			TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, ClipsDescendants = true,
			BackgroundColor3 = C.paperWhite, BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(438, 44), Parent = askRow,
		})
		UI.new("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 12, Parent = box })
		UI.pad(2, 40, 2, 10).Parent = box
		UI.stroke(C.ink, 1.5).Parent = box
		local boxTag = Partner.boxTag(box)
		local sendBtn, sendApi
		local counter = UI.text({ FontFace = F.hand, TextSize = 17, TextColor3 = C.paperShade, TextYAlignment = Enum.TextYAlignment.Center,
			Position = UDim2.fromOffset(548, 0), Size = UDim2.fromOffset(112, 44), Parent = askRow })

		table.insert(conns, box:GetPropertyChangedSignal("Text"):Connect(function()
			local t = box.Text
			local n = utf8.len(t)
			if n and n > AIBridge.QUESTION_CHARS then
				box.Text = string.sub(t, 1, utf8.offset(t, AIBridge.QUESTION_CHARS + 1) - 1)
			end
		end))

		local function submit()
			if not alive or busy or aiPending or questionsLeft() <= 0 or AIBridge.cooldown() > 0 then return end
			local q = string.gsub(string.gsub(box.Text, "%c", " "), "%s+", " ")
			q = string.match(q, "^%s*(.-)%s*$") or ""
			if q == "" or not utf8.len(q) then return end
			box.Text = ""
			aiPending = true
			busy = true
			refreshActions()
			local qLabel, qEntry = addLine("you", q, false)
			local thinking = addThinking()
			task.spawn(function()
				local res = AIBridge.askWitness(app, wid, q, openTopics())
				if thinking.Parent then thinking:Destroy() end
				if not alive then return end
				if res and res.question and res.question ~= q then
					qLabel.Text = res.question
					if qEntry then qEntry.text = res.question end
				end
				local ti = res and res.topic
				local topic = ti and data.topics[ti]
				if topic and available(topic) and not state.asked[wid][ti] then
					-- a written topic: play it exactly as if it was tapped
					aiPending = false
					busy = false
					ask(ti, topic, true)
				elseif res and res.reply then
					state.aiAsked[wid] = (state.aiAsked[wid] or 0) + 1
					addLine("ai", res.reply, true)
					while typing and not typing.done do task.wait() end
					if not app.aiNoteShown and alive then
						app.aiNoteShown = true
						addLine("ainote", AIBridge.NOTE, false, false)
					end
					aiPending = false
					busy = false
					refreshActions()
				else
					addLine("narr", FALLBACKS[math.random(#FALLBACKS)]:format(ch.name), true)
					while typing and not typing.done do task.wait() end
					aiPending = false
					busy = false
					refreshActions()
				end
				local cd = AIBridge.cooldown()
				if cd > 0 then
					task.delay(cd + 0.05, function() if alive then updateAskRow() end end)
				end
			end)
		end

		sendBtn, sendApi = UI.button(askRow, "Ask", { pos = UDim2.fromOffset(446, 0), size = UDim2.fromOffset(94, 44), textSize = 16, onClick = submit })
		table.insert(conns, box.FocusLost:Connect(function(enter)
			if enter then submit() end
		end))

		updateAskRow = function()
			if not askRow or not askRow.Parent then return end
			local left = questionsLeft()
			if left <= 0 then
				box.Visible = false
				boxTag.Visible = false
				sendBtn.Visible = false
				counter.Position = UDim2.fromOffset(0, 0)
				counter.Size = UDim2.fromOffset(600, 44)
				counter.Text = "No more free questions for " .. ch.name .. "."
				return
			end
			counter.Text = left == 1 and "1 question left" or (left .. " questions left")
			sendApi.setEnabled(not busy and not aiPending and AIBridge.cooldown() <= 0)
		end
		updateAskRow()
	end

	local function applyLayout(aiOn)
		local L = aiOn and LAYOUT.ai or LAYOUT.plain
		paperHolder.Size = UDim2.fromOffset(660, L.paperH)
		actions.Position = UDim2.fromOffset(276, L.actionsY)
		actions.Size = UDim2.fromOffset(660, L.actionsH)
		if aiOn then buildAskRow() end
	end

	local aiOn = false
	local function onStatus(v)
		if not alive or aiOn or not v then return end
		if not AIBridge.hasWitness(app, wid) then return end
		aiOn = true
		applyLayout(true)
		scrollDown()
	end

	if #transcript > 0 then
		for _, l in transcript do addLine(l.who, l.text, false, false) end
		refreshActions()
	else
		busy = true
		refreshActions()
		playLines({ { who = "narr", text = data.intro }, data.opening }, function()
			busy = false
			refreshActions()
		end)
	end

	onStatus(AIBridge.status(onStatus))

	local skip = UI.hit({ ZIndex = 2, Parent = paper })
	skip.Activated:Connect(function()
		if typing and not typing.done then typing.skip() end
	end)

	return function()
		alive = false
		for _, c in conns do c:Disconnect() end
	end
end

return Interview
