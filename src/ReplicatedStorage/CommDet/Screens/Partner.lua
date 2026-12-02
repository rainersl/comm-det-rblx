-- Partner: the hint conversation with a Bureau colleague (opened by the map's Hint button).
-- One conversation costs one hint. With AI available, the partner asks a guiding question
-- (labelled AI) and the player may reply twice. Without AI, or if anything fails, the
-- partner says the written hint from Case.hints, exactly like the old hint card.
local AIBridge = require(script.Parent.Parent.Systems.AIBridge)

local Partner = {}

-- Small "AI" label used on every AI-written line (also used by Interview).
-- A small "AI" tag: blue text on a light blue tint. No outline on purpose: a thin UIStroke
-- loses its top and bottom edges when the stage is scaled up on a big screen.
function Partner.aiTag(parent, pos, z)
	local Theme = require(script.Parent.Parent.Theme)
	local tag = Instance.new("TextLabel")
	tag.Name = "AITag"
	tag.Text = "AI"
	tag.FontFace = Theme.F.sansBold
	tag.TextSize = 11
	tag.TextColor3 = Theme.C.blue
	tag.BackgroundColor3 = Theme.C.blue
	tag.BackgroundTransparency = 0.84
	tag.BorderSizePixel = 0
	tag.Size = UDim2.fromOffset(24, 16)
	tag.Position = pos or UDim2.new()
	tag.ZIndex = z or 1
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = tag
	tag.Parent = parent
	return tag
end

-- Speaker name for an AI-written line: the usual name, with the AI mark right after it.
function Partner.aiName(UI, row, name, color)
	local head = UI.frame({ Name = "Speaker", BackgroundTransparency = 1, Size = UDim2.fromOffset(120, 22), Parent = row })
	UI.list(Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Top).Parent = head
	UI.text({ Text = name, FontFace = UI.F.type, TextSize = 12, TextColor3 = color, TextWrapped = false,
		Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X, TextYAlignment = Enum.TextYAlignment.Center, LayoutOrder = 1, Parent = head })
	Partner.aiTag(head).LayoutOrder = 2
	return head
end

-- The AI mark inside the right end of a text box (drawn above it, so the box's padding doesn't move it).
function Partner.boxTag(box)
	local p, s = box.Position, box.Size
	return Partner.aiTag(box.Parent, UDim2.new(p.X.Scale, p.X.Offset + s.X.Offset - 34, p.Y.Scale, p.Y.Offset + math.floor((s.Y.Offset - 16) / 2)), box.ZIndex + 1)
end

local NO_HINTS = "We're out of hints on this case. You know more than you think. Read your case board again: the answer is often already pinned there."
local KEEP_GOING = "Trust the evidence, not me. Go and check it yourself."

local function firstWord(s)
	return string.match(s, "^(%S+)") or s
end

function Partner.open(app, onHintUsed)
	local UI = app.UI
	local C, F = UI.C, UI.F
	local state = app.state
	local info = AIBridge.partnerInfo(app)
	local short = info.short or firstWord(info.name)

	local noHints = state.hintsLeft <= 0
	local hintText
	if not noHints then
		hintText = state:useHint()
		if not hintText then noHints = true end
		if onHintUsed then task.spawn(onHintUsed) end
	end
	local useAI = not noHints and AIBridge.status() and AIBridge.isEnabled()

	local alive = true
	local conns = {}
	local function buildContent(m, close)
		-- the modal can also vanish without close() (screen change, phone message)
		local function live()
			return alive and m.Parent ~= nil
		end

		-- partner photo and role
		local pol = UI.polaroid(m, { pos = UDim2.fromOffset(70, 70), size = UDim2.fromOffset(190, 232), rot = -4, look = info.look, caption = info.name, captionSize = 17 })
		UI.tape(pol, UDim2.new(0.5, 0, 0, 0), 3, 70)
		local _, card = UI.paper(m, { pos = UDim2.fromOffset(70, 318), size = UDim2.fromOffset(190, 64), rot = 1, color = C.paperWhite, age = false })
		local roleText = UI.text({ Text = UI.upper(info.role), FontFace = F.type, TextSize = 12, TextScaled = true, Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 1, -16), Parent = card })
		UI.new("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 11, Parent = roleText })
		UI.text({ Text = "(each hint lowers your case score a little)", FontFace = F.hand, TextSize = 14, TextColor3 = C.paperShade,
			Position = UDim2.fromOffset(66, 396), Size = UDim2.fromOffset(200, 44), Parent = m })

		-- conversation sheet
		local _, sheet = UI.paper(m, { pos = UDim2.fromOffset(292, 34), size = UDim2.fromOffset(608, 388), rot = 0, color = C.paper })
		UI.text({ Text = "HINT: A WORD WITH " .. UI.upper(info.name), FontFace = F.type, TextSize = 16, Position = UDim2.fromOffset(24, 16), Size = UDim2.new(1, -48, 0, 20), Parent = sheet })
		UI.frame({ BackgroundColor3 = C.ink, Position = UDim2.fromOffset(24, 40), Size = UDim2.new(1, -48, 0, 1), Parent = sheet })
		local scroll = UI.new("ScrollingFrame", {
			BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(24, 48), Size = UDim2.new(1, -36, 1, -60),
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = C.inkFaint,
			ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 3, Parent = sheet,
		})
		UI.list(nil, 10).Parent = scroll
		UI.pad(0, 12, 8, 0).Parent = scroll

		local order = 0
		local typing
		local function scrollDown()
			task.defer(function()
				scroll.CanvasPosition = Vector2.new(0, math.max(0, scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteWindowSize.Y))
			end)
		end

		-- who: "them" (written), "ai" (AI-written), "you", "narr"
		local function addLine(who, text, animate)
			order += 1
			local row = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = scroll })
			local label
			if who == "narr" then
				label = UI.text({ Text = text, FontFace = F.serifItalic, TextSize = 15, TextColor3 = C.inkFaint, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = row })
			else
				local name = who == "you" and "DETECTIVE" or UI.upper(short)
				local nameColor = who == "you" and C.blue or C.red
				if who == "ai" then
					Partner.aiName(UI, row, name, nameColor)
				else
					UI.text({ Text = name, FontFace = F.type, TextSize = 12, TextColor3 = nameColor, Size = UDim2.fromOffset(120, 22), Parent = row })
				end
				label = UI.text({ Text = text, FontFace = who == "you" and F.serifItalic or F.serif, TextSize = 16, TextColor3 = who == "you" and C.inkSoft or C.ink,
					Position = UDim2.fromOffset(122, 0), Size = UDim2.new(1, -122, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LineHeight = 1.1, Parent = row })
			end
			if animate then typing = UI.typewrite(label, 70) end
			scrollDown()
			return row
		end

		local function waitTyping()
			while typing and not typing.done do task.wait() end
		end

		local function addThinking()
			order += 1
			local row = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24), LayoutOrder = order, Parent = scroll })
			local lbl = UI.text({ Text = short .. " is thinking", FontFace = F.serifItalic, TextSize = 15, TextColor3 = C.inkFaint,
				Position = UDim2.fromOffset(122, 0), Size = UDim2.new(1, -122, 1, 0), Parent = row })
			task.spawn(function()
				local dots = 0
				while row.Parent do
					dots = dots % 3 + 1
					lbl.Text = short .. " is thinking" .. string.rep(".", dots)
					task.wait(0.4)
				end
			end)
			scrollDown()
			return row
		end

		local skip = UI.hit({ ZIndex = 2, Parent = sheet })
		table.insert(conns, skip.Activated:Connect(function()
			if typing and not typing.done then typing.skip() end
		end))

		-- bottom: reply box, written hint, done
		local pending = false
		local writtenShown = false
		local repliesLeft = AIBridge.PARTNER_REPLIES
		local replyRow = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(292, 434), Size = UDim2.fromOffset(608, 44), Visible = false, Parent = m })
		local box = UI.new("TextBox", {
			Name = "Reply", Text = "", PlaceholderText = "Reply to " .. short, ClearTextOnFocus = false,
			FontFace = F.serifItalic, TextSize = 15, TextScaled = true, TextWrapped = true, TextColor3 = C.ink, PlaceholderColor3 = C.inkFaint,
			TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, ClipsDescendants = true,
			BackgroundColor3 = C.paperWhite, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(398, 44), Parent = replyRow,
		})
		UI.new("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 12, Parent = box })
		UI.pad(2, 40, 2, 10).Parent = box
		UI.stroke(C.ink, 1.5).Parent = box
		Partner.boxTag(box)
		local counter = UI.text({ FontFace = F.hand, TextSize = 17, TextColor3 = C.paperShade, TextYAlignment = Enum.TextYAlignment.Center,
			Position = UDim2.fromOffset(510, 0), Size = UDim2.fromOffset(98, 44), Parent = replyRow })
		table.insert(conns, box:GetPropertyChangedSignal("Text"):Connect(function()
			local t = box.Text
			local n = utf8.len(t)
			if n and n > AIBridge.QUESTION_CHARS then
				box.Text = string.sub(t, 1, utf8.offset(t, AIBridge.QUESTION_CHARS + 1) - 1)
			end
		end))

		local note = UI.text({ Text = AIBridge.NOTE, FontFace = F.serifItalic, TextSize = 12, TextColor3 = C.paperShade, Visible = false,
			Position = UDim2.fromOffset(510, 484), Size = UDim2.fromOffset(250, 48), Parent = m })

		local sendApi, writtenBtn, writtenApi
		local function updateRow()
			if not live() then return end
			if repliesLeft <= 0 then
				replyRow.Visible = false
				return
			end
			counter.Text = repliesLeft == 1 and "1 reply left" or (repliesLeft .. " replies left")
			sendApi.setEnabled(not pending and AIBridge.cooldown() <= 0)
			writtenApi.setEnabled(not pending)
		end

		local function showWritten(animate)
			writtenShown = true
			writtenBtn.Visible = false
			addLine("them", hintText, animate)
		end

		local function sendReply()
			if not live() or pending or repliesLeft <= 0 or AIBridge.cooldown() > 0 then return end
			local text = string.gsub(string.gsub(box.Text, "%c", " "), "%s+", " ")
			text = string.match(text, "^%s*(.-)%s*$") or ""
			if text == "" or not utf8.len(text) then return end
			box.Text = ""
			pending = true
			repliesLeft -= 1
			updateRow()
			addLine("you", text, false)
			local thinking = addThinking()
			task.spawn(function()
				local reply = AIBridge.askPartner(app, text)
				if thinking.Parent then thinking:Destroy() end
				if not live() then return end
				if reply then
					addLine("ai", reply, true)
				elseif not writtenShown then
					showWritten(true)
				else
					addLine("them", KEEP_GOING, true)
				end
				waitTyping()
				pending = false
				updateRow()
				local cd = AIBridge.cooldown()
				if cd > 0 then task.delay(cd + 0.05, updateRow) end
			end)
		end

		sendApi = select(2, UI.button(replyRow, "Reply", { pos = UDim2.fromOffset(406, 0), size = UDim2.fromOffset(96, 44), textSize = 16, onClick = sendReply }))
		table.insert(conns, box.FocusLost:Connect(function(enter)
			if enter then sendReply() end
		end))

		writtenBtn, writtenApi = UI.button(m, "Written hint", { style = "paper", pos = UDim2.fromOffset(292, 488), size = UDim2.fromOffset(190, 40), textSize = 14,
			onClick = function()
				if pending or writtenShown then return end
				showWritten(true)
			end })
		writtenBtn.Visible = false

		UI.button(m, "Got it", { pos = UDim2.fromOffset(780, 488), size = UDim2.fromOffset(120, 40), onClick = close })

		-- the conversation itself
		if noHints then
			addLine("them", NO_HINTS, true)
			return
		end
		if not useAI then
			showWritten(true)
			return
		end
		pending = true
		local thinking = addThinking()
		task.spawn(function()
			local reply = AIBridge.askPartner(app)
			if thinking.Parent then thinking:Destroy() end
			if not live() then return end
			if reply then
				note.Visible = true
				addLine("ai", reply, true)
				waitTyping()
				pending = false
				replyRow.Visible = true
				writtenBtn.Visible = not writtenShown
				updateRow()
				local cd = AIBridge.cooldown()
				if cd > 0 then task.delay(cd + 0.05, updateRow) end
			else
				pending = false
				showWritten(true)
			end
		end)
	end

	-- Plain written card, used only if the conversation view itself fails to build
	local function writtenCard(m, close)
		local h, s = UI.indexCard(m, { pos = UDim2.fromOffset(480, 250), anchor = Vector2.new(0.5, 0.5), size = UDim2.fromOffset(420, 200), rot = 1.5, lineTop = 50, lineGap = 26 })
		UI.pin(h, UDim2.new(0.5, 0, 0, 8))
		UI.text({ Text = "HINT: " .. UI.upper(info.name), FontFace = F.type, TextSize = 16, TextColor3 = C.inkFaint, Position = UDim2.fromOffset(18, 18), Size = UDim2.new(1, -36, 0, 22), Parent = s })
		local tl = UI.text({ Text = noHints and NO_HINTS or hintText, FontFace = F.serif, TextSize = 17, TextScaled = true, Position = UDim2.fromOffset(18, 50), Size = UDim2.new(1, -36, 1, -66), Parent = s })
		UI.new("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 12, Parent = tl })
		UI.button(m, "Got it", { pos = UDim2.fromOffset(560, 370), size = UDim2.fromOffset(150, 42), onClick = close })
	end

	-- Never throw from here: the hint is already spent, so any error falls back to the written card.
	app:openModal(function(m, close)
		local ok, err = pcall(buildContent, m, close)
		if not ok then
			warn("[CommDet] Partner view failed, showing the written hint: " .. tostring(err))
			for _, c in m:GetChildren() do c:Destroy() end
			pcall(writtenCard, m, close)
		end
	end, {
		closeOnDim = false,
		onClose = function()
			alive = false
			for _, c in conns do c:Disconnect() end
		end,
	})
end

return Partner
