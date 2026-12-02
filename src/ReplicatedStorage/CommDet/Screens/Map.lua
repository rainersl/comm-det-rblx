-- The town map: the hub of the investigation.
-- Places to visit, field sites (Case 01: water sampling points on the river), the clock
-- (days x parts of the day, from Case.time) and the field-work counter (Case.kits).
local CaseState = require(script.Parent.Parent.Systems.CaseState)
local VecupeMap = require(script.Parent.Parent.Art.VecupeMap)

local Map = {}

local WATER = VecupeMap.WATER
local LAND = VecupeMap.LAND
local SITE = Color3.fromRGB(170, 96, 40) -- dot colour for non-water field sites

-- Case 01 texts, used when the case data does not give its own
local DEFAULT_DEADLINE = "Council hearing: Friday, 10:00"
local DEFAULT_TIMEUP = "Friday, 9:00. The hearing starts in one hour."
local DEFAULT_NOTE = "Tap a place to visit it, or a blue dot on the river to test the water. Most actions take one part of the day. Some places close in the evening."

local function slotList(state, open)
	local names = {}
	for _, i in open do
		local n = state.slots[i]
		if n then table.insert(names, string.lower(n)) end
	end
	return table.concat(names, ", ")
end

local function evidenceLabel(case, evId)
	for _, ev in case.evidence or {} do
		if ev.id == evId then return ev.label end
	end
	return evId
end

function Map.build(app, root)
	local UI = app.UI
	local C, F = UI.C, UI.F
	local case, state = app.case, app.state
	local time = type(case.time) == "table" and case.time or {}
	local isCase01 = case.id == "murky_water"
	local conns = {}
	local function cleanup()
		for _, c in conns do c:Disconnect() end
		table.clear(conns)
	end

	-- Time is over: straight to the report
	if state.timeUp then
		task.defer(function()
			app:toast(time.timeUpToast or DEFAULT_TIMEUP, C.red)
			app:go("Report")
		end)
		return
	end

	--------------------------------------------------------------------
	-- Map paper (the shared Vecupe map + this case's landmarks)
	--------------------------------------------------------------------
	local _, map = UI.paper(root, { pos = UDim2.fromOffset(12, 12), size = UDim2.fromOffset(690, 516), color = LAND, age = false, shadowY = 7 })
	map.ClipsDescendants = true
	VecupeMap.drawBase(UI, map, case)
	VecupeMap.drawLandmarks(UI, map, case.landmarks)

	-- plant building + pipe (Case 01)
	local plantLoc
	for _, l in case.locations do if l.id == "plant" then plantLoc = l end end
	local pipeP
	for _, sp in case.samplePoints or {} do if sp.id == "pipe" then pipeP = sp end end
	if plantLoc and pipeP then
		UI.thread(map, Vector2.new(plantLoc.x, plantLoc.y + 10), Vector2.new(pipeP.x, pipeP.y), { width = 4, color = Color3.fromRGB(80, 80, 84), z = 3 })
		UI.frame({ BackgroundColor3 = Color3.fromRGB(96, 98, 104), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(plantLoc.x, plantLoc.y - 4), Size = UDim2.fromOffset(74, 38), ZIndex = 3, Parent = map })
		UI.frame({ BackgroundColor3 = Color3.fromRGB(80, 82, 88), Position = UDim2.fromOffset(plantLoc.x + 18, plantLoc.y - 50), Size = UDim2.fromOffset(10, 30), ZIndex = 3, Parent = map })
	end

	-- time-of-day tint
	if state:isNight() then
		UI.frame({ BackgroundColor3 = Color3.fromRGB(16, 24, 56), BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = map })
	elseif #state.slots >= 3 and state.slot == #state.slots - 1 then
		UI.frame({ BackgroundColor3 = Color3.fromRGB(120, 60, 30), BackgroundTransparency = 0.82, Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = map })
	end

	-- field-work counter (kits)
	local kitLabel = (type(case.kits) == "table" and case.kits.label) or "TEST KITS"
	local kitName = UI.capFirst(string.lower(kitLabel)) -- "Test kits"
	local showKits = type(case.kits) == "table" or case.samplePoints ~= nil

	--------------------------------------------------------------------
	-- Actions
	--------------------------------------------------------------------
	local function refresh() app:go("Map") end

	local function costText(cost)
		if cost == nil then return "" end
		if cost == 0 then return "   (free)" end
		if cost == 1 then return "   (1 part of the day)" end
		return ("   (%d parts of the day)"):format(cost)
	end

	local function actionCard(title, desc, extra, actions)
		app:openModal(function(m, close)
			local cardH = 150 + (#actions + 1) * 48
			local h, s = UI.indexCard(m, { pos = UDim2.fromOffset(480, 270), anchor = Vector2.new(0.5, 0.5), size = UDim2.fromOffset(500, cardH), rot = -0.8, lineTop = 50, lineGap = 26 })
			UI.pin(h, UDim2.new(0.5, 0, 0, 8))
			UI.text({ Text = UI.upper(title), FontFace = F.type, TextSize = 20, Position = UDim2.fromOffset(22, 16), Size = UDim2.new(1, -44, 0, 26), Parent = s })
			local dl = UI.text({ Text = desc or "", FontFace = F.serif, TextSize = 15, Position = UDim2.fromOffset(22, 54), Size = UDim2.new(1, -44, 0, 44), TextScaled = true, Parent = s })
			UI.new("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 12, Parent = dl })
			if extra then
				UI.text({ Text = extra, FontFace = F.hand, TextSize = 16, TextColor3 = C.blue, Position = UDim2.fromOffset(22, 98), Size = UDim2.new(1, -44, 0, 22), Parent = s })
			end
			local col = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(22, 128), Size = UDim2.new(1, -44, 0, cardH - 140), Parent = s })
			UI.list(nil, 8).Parent = col
			for i, a in actions do
				local label = a.text .. costText(a.cost)
				local _, api = UI.button(col, label, { style = a.primary and "ink" or "paper", font = F.serif, textSize = 15, order = i,
					size = UDim2.new(1, 0, 0, 40), alignX = Enum.TextXAlignment.Left,
					onClick = function()
						close()
						a.run()
					end })
				api.instance.FontFace = F.serif
				if a.disabled then api.setEnabled(false) end
			end
			UI.button(col, "Not now", { style = "paper", textSize = 14, order = 99, size = UDim2.fromOffset(130, 38), onClick = close })
		end, { closeOnDim = true })
	end

	local function openLocation(loc)
		local open = state:isOpen(loc)
		local actions = {}
		if loc.id == "office" then
			table.insert(actions, { text = "Open the case board", cost = 0, primary = true, run = function() app:go("Board") end })
			if case.money then
				table.insert(actions, { text = "Search the company register", cost = state.moneyOpened and 0 or 1, run = function()
					if not state.moneyOpened then
						state.moneyOpened = true
						app:spend(1)
					end
					app:go("MoneyTrail")
				end })
			end
		end
		if loc.witness and case.characters[loc.witness] then
			local ch = case.characters[loc.witness]
			local met = state.visited[loc.witness]
			table.insert(actions, { text = (met and "Continue talking to " or "Talk to ") .. ch.name, cost = met and 0 or 1, primary = true,
				disabled = not open, run = function()
					if not met then
						state.visited[loc.witness] = true
						app:spend(1)
					end
					app:go("Interview", { witness = loc.witness })
				end })
		end
		if loc.brochure and not state.revealed[loc.brochure] then
			local label = evidenceLabel(case, loc.brochure)
			local actionText = loc.brochureAction or (isCase01 and "Take the plant's Green Report" or ("Take the " .. label))
			local toastText = loc.brochureToast or (isCase01 and "New evidence: the plant's Green Report. Find it on your case board."
				or ("New evidence: " .. label .. ". Find it on your case board."))
			table.insert(actions, { text = actionText, cost = 0, disabled = not open, run = function()
				state:reveal(loc.brochure)
				app:toast(toastText)
			end })
		end
		if loc.records and not state.recordsRequested then
			local toastText = loc.recordsToast
			if not toastText then
				if isCase01 then
					toastText = "You received the council minutes and the official lab summary."
				else
					local names = {}
					for _, ev in loc.records do table.insert(names, evidenceLabel(case, ev)) end
					toastText = "You received: " .. table.concat(names, ", ") .. "."
				end
			end
			table.insert(actions, { text = loc.recordsAction or "Request public records", cost = 1, disabled = not open, run = function()
				state.recordsRequested = true
				for _, ev in loc.records do state:reveal(ev) end
				app:spend(1)
				app:toast(toastText)
				refresh()
			end })
		end
		local extra = open and ("Open: " .. slotList(state, loc.open)) or ("Closed now. Open: " .. slotList(state, loc.open))
		actionCard(loc.name, loc.desc, extra, actions)
	end

	local function sampleKey(id, night) return id .. (night and "_night" or "_day") end

	-- Case 01 water sample point (classic Sampling screen and args)
	local function openSample(sp)
		local night = state:isNight()
		local done = state.samples[sampleKey(sp.id, night)]
		local extra
		if done then
			extra = ("Already tested at this time: %.1f mg/L"):format(done.value)
		else
			extra = ("%s left: %d. It is %s now."):format(kitName, state.kits, string.lower(state:slotName()))
		end
		actionCard("Sample point: " .. sp.name, sp.desc, extra, {
			{ text = "Take a water sample", cost = 1, primary = true, disabled = state.kits <= 0 or done ~= nil, run = function()
				local slot, day = state:slotName(), state:dayName()
				state.kits -= 1
				app:spend(1)
				app:go("Sampling", { point = sp.id, night = night, slot = slot, day = day })
			end },
		})
	end

	-- Any other field site: opens site.screen with site.args + { site, night, slot, day }
	local function openSite(site)
		if site.sample then
			openSample(site.sample)
			return
		end
		local usesKits = site.uses == "kits"
		local used = state.sitesUsed[site.id] or 0
		local cost = site.cost or 1
		local spent = site.once and used > 0
		local extra
		if spent then
			extra = site.doneText or "You have already worked here."
		elseif usesKits then
			extra = state.kits > 0 and ("%s left: %d. It is %s now."):format(kitName, state.kits, string.lower(state:slotName()))
				or ("No %s left."):format(string.lower(kitLabel))
		else
			extra = ("It is %s now."):format(string.lower(state:slotName()))
		end
		actionCard(site.title or site.name, site.desc, extra, {
			{ text = site.action or "Investigate here", cost = cost, primary = true,
				disabled = spent or (usesKits and state.kits <= 0), run = function()
					if usesKits and state.kits <= 0 then
						app:toast(("No %s left."):format(string.lower(kitLabel)), C.red)
						return
					end
					if not site.screen or not app.screens:FindFirstChild(site.screen) then
						app:toast("This place can't be visited yet.", C.red)
						return
					end
					local night, slot, day = state:isNight(), state:slotName(), state:dayName()
					if usesKits then state.kits -= 1 end
					state.sitesUsed[site.id] = used + 1
					if cost > 0 then app:spend(cost) end
					local args = {}
					for k, v in site.args or {} do args[k] = v end
					args.site, args.night, args.slot, args.day = site.id, night, slot, day
					app:go(site.screen, args)
				end },
		})
	end

	--------------------------------------------------------------------
	-- Markers
	--------------------------------------------------------------------
	for _, loc in case.locations do
		local open = state:isOpen(loc)
		local tag = UI.new("TextButton", {
			Name = loc.id, Text = loc.name, FontFace = F.type, TextSize = 14,
			TextColor3 = open and C.ink or C.inkFaint, BackgroundColor3 = open and C.paperWhite or C.paperShade,
			BorderSizePixel = 0, AutoButtonColor = false, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0),
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(loc.x, loc.y + 10), ZIndex = 10, Parent = map,
		})
		UI.pad(9, 10).Parent = tag -- about 34 px tall: easy to tap
		UI.stroke(C.ink, 1, 0.4).Parent = tag
		UI.pin(map, UDim2.fromOffset(loc.x, loc.y + 2), open and C.red or C.inkFaint, 11)
		if loc.witness and state.visited[loc.witness] then
			UI.text({ Text = "✓", FontFace = F.handBold, TextSize = 18, TextColor3 = C.green, Position = UDim2.new(1, 0, 0, -10), Size = UDim2.fromOffset(20, 24), ZIndex = 11, Parent = tag })
		end
		tag.MouseEnter:Connect(function() UI.tween(tag, 0.1, { BackgroundColor3 = C.manila }) end)
		tag.MouseLeave:Connect(function() UI.tween(tag, 0.1, { BackgroundColor3 = open and C.paperWhite or C.paperShade }) end)
		tag.Activated:Connect(function() openLocation(loc) end)
	end

	for _, site in CaseState.fieldSitesOf(case) do
		local sp = site.sample
		local dotColor = sp and WATER or (site.color or SITE)
		local ringColor = sp and Color3.fromRGB(40, 80, 120) or C.inkSoft
		-- 36 px invisible hit area around a 24 px dot
		local hit = UI.new("TextButton", {
			Name = (sp and "Sample_" or "Site_") .. site.id, Text = "", BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(site.x, site.y), Size = UDim2.fromOffset(36, 36), ZIndex = 9, Parent = map,
		})
		local dot = UI.text({
			Text = "●", FontFace = F.sansBold, TextSize = 12, TextColor3 = dotColor,
			TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center,
			BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(24, 24), ZIndex = 9, Parent = hit,
		})
		UI.corner(UDim.new(0.5, 0)).Parent = dot
		UI.stroke(ringColor, 2).Parent = dot
		hit.Activated:Connect(function() openSite(site) end)
		hit.MouseEnter:Connect(function() UI.tween(dot, 0.1, { Size = UDim2.fromOffset(30, 30) }) end)
		hit.MouseLeave:Connect(function() UI.tween(dot, 0.1, { Size = UDim2.fromOffset(24, 24) }) end)

		local label, color
		if sp then
			-- results next to the water sample point
			local parts = {}
			local worst = 0
			for _, night in { false, true } do
				local r = state.samples[sampleKey(sp.id, night)]
				if r then
					table.insert(parts, (night and "night " or "day ") .. ("%.1f"):format(r.value))
					worst = math.max(worst, r.value)
				end
			end
			label = sp.name .. (#parts > 0 and ("\n" .. table.concat(parts, ", ")) or "")
			color = worst > (case.sampleLimit or math.huge) and C.red or Color3.fromRGB(40, 70, 110)
		else
			local note = state.siteNotes[site.id]
			local used = (state.sitesUsed[site.id] or 0) > 0
			label = site.name .. (type(note) == "string" and note ~= "" and ("\n" .. note) or (used and " ✓" or ""))
			color = Color3.fromRGB(110, 60, 24)
		end
		UI.text({
			Text = label, FontFace = F.handBold, TextSize = 13, TextWrapped = false,
			TextColor3 = color,
			AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0),
			Position = UDim2.fromOffset(site.x + 16, site.y - 26), ZIndex = 9, Parent = map,
		})
	end

	--------------------------------------------------------------------
	-- Right panel: clock, kits, buttons (starts below the sound switches)
	--------------------------------------------------------------------
	local _, clock = UI.paper(root, { pos = UDim2.fromOffset(716, 36), size = UDim2.fromOffset(232, 144), color = C.paper, age = false })
	UI.text({ Text = UI.upper(state:dayName()) .. ", DAY " .. state.day .. " OF " .. state.days, FontFace = F.type, TextSize = 13, TextColor3 = C.inkSoft,
		Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 18), Parent = clock })
	UI.text({ Text = UI.upper(state:slotName()), FontFace = F.type, TextSize = 30, TextColor3 = state:isNight() and C.blue or C.ink,
		Position = UDim2.fromOffset(14, 28), Size = UDim2.new(1, -28, 0, 36), Parent = clock })
	local track = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 70), Size = UDim2.new(1, -28, 0, 22), Parent = clock })
	UI.list(Enum.FillDirection.Horizontal, 2).Parent = track
	local now = state:timeIndex()
	local total = state:totalSlots()
	local perDay = #state.slots
	-- squares shrink when a case has many parts of the day
	local sqW = math.clamp(math.floor((204 - (state.days - 1) * 4) / total) - 2, 6, 12)
	for i = 1, total do
		local past = i < now
		local sq = UI.frame({ BackgroundColor3 = i == now and C.red or (past and C.inkSoft or C.paperWhite), Size = UDim2.fromOffset(sqW, 18), LayoutOrder = i, Parent = track })
		UI.stroke(C.ink, 1, 0.5).Parent = sq
		if i % perDay == 0 and i < total then
			UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(4, 18), LayoutOrder = i, Parent = track })
		end
	end
	UI.text({ Text = time.deadline or DEFAULT_DEADLINE, FontFace = F.handBold, TextSize = 15, TextColor3 = C.red,
		Position = UDim2.fromOffset(14, 100), Size = UDim2.new(1, -28, 0, 36), Parent = clock })

	-- field-work counter
	if showKits then
		local kitsRow = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(716, 190), Size = UDim2.fromOffset(232, 30), Parent = root })
		local kl = UI.text({ Text = UI.upper(kitLabel), FontFace = F.type, TextSize = 14, TextColor3 = C.paperShade, Size = UDim2.fromOffset(100, 30),
			TextYAlignment = Enum.TextYAlignment.Center, TextScaled = true, Parent = kitsRow })
		UI.new("UITextSizeConstraint", { MaxTextSize = 14, MinTextSize = 12, Parent = kl })
		local maxKits = math.max(state.kitsMax, state.kits)
		local gap = maxKits > 0 and math.min(26, math.floor(124 / maxKits)) or 26
		for i = 1, maxKits do
			local full = i <= state.kits
			local tube = UI.frame({ BackgroundColor3 = full and Color3.fromRGB(196, 222, 236) or C.desk, Position = UDim2.fromOffset(104 + (i - 1) * gap, 2),
				Size = UDim2.fromOffset(math.min(14, gap - 4), 26), Parent = kitsRow })
			UI.corner(UDim.new(0, 6)).Parent = tube
			UI.stroke(C.paperShade, 1.5).Parent = tube
		end
	end

	local n, totalClues = state:countFound()
	UI.text({ Text = ("Clues found: %d of %d"):format(n, totalClues), FontFace = F.hand, TextSize = 16, TextColor3 = C.paper,
		Position = UDim2.fromOffset(716, 224), Size = UDim2.fromOffset(232, 22), Parent = root })

	UI.button(root, "Case board", { style = "paper", pos = UDim2.fromOffset(716, 252), size = UDim2.fromOffset(232, 42),
		onClick = function() app:go("Board") end })

	local _, hintApi
	local function updateHint()
		if not hintApi then return end
		hintApi.setText(("Hint (%d left)"):format(state.hintsLeft))
		hintApi.setEnabled(state.hintsLeft > 0)
	end

	-- written hint from the chief (fallback when the partner screen is not there)
	local function writtenHint()
		local text = state:useHint()
		if not text then return end
		updateHint()
		local giver = case.characters.chief
		app:openModal(function(m, close)
			if giver then
				UI.polaroid(m, { pos = UDim2.fromOffset(200, 150), size = UDim2.fromOffset(150, 184), rot = -5, look = giver.look, caption = giver.name })
			end
			local h, s = UI.indexCard(m, { pos = UDim2.fromOffset(380, 160), size = UDim2.fromOffset(380, 190), rot = 1.5, lineTop = 50, lineGap = 26 })
			UI.pin(h, UDim2.new(0.5, 0, 0, 8))
			UI.text({ Text = "HINT", FontFace = F.type, TextSize = 16, TextColor3 = C.inkFaint, Position = UDim2.fromOffset(18, 18), Size = UDim2.fromOffset(200, 22), Parent = s })
			local tl = UI.text({ Text = "— " .. text, FontFace = F.serif, TextSize = 17, Position = UDim2.fromOffset(18, 50), Size = UDim2.new(1, -36, 1, -100), TextScaled = true, Parent = s })
			UI.new("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 12, Parent = tl })
			UI.text({ Text = "(each hint lowers your case score a little)", FontFace = F.hand, TextSize = 14, TextColor3 = C.inkFaint,
				Position = UDim2.new(0, 18, 1, -40), Size = UDim2.new(1, -36, 0, 20), Parent = s })
			UI.button(m, "Got it", { pos = UDim2.fromOffset(600, 370), size = UDim2.fromOffset(150, 42), onClick = close })
		end, { closeOnDim = true })
	end

	_, hintApi = UI.button(root, ("Hint (%d left)"):format(state.hintsLeft), { style = "paper", pos = UDim2.fromOffset(716, 302), size = UDim2.fromOffset(232, 40),
		textSize = 14,
		onClick = function()
			if state.hintsLeft <= 0 then return end
			-- the Bureau partner (ai agent), if that screen exists
			local partnerModule = app.screens:FindFirstChild("Partner")
			if partnerModule then
				local ok, err = pcall(function()
					require(partnerModule).open(app)
				end)
				if ok then return end
				warn("[CommDet] Partner failed, using the written hint: " .. tostring(err))
			end
			writtenHint()
		end })
	updateHint()
	-- the partner may spend a hint while it is open
	table.insert(conns, state.changed.Event:Connect(function(what)
		if what == "hint" then updateHint() end
	end))

	local note = UI.text({ Text = case.mapNote or DEFAULT_NOTE,
		FontFace = F.hand, TextSize = 15, TextColor3 = C.paperShade, Position = UDim2.fromOffset(716, 352), Size = UDim2.fromOffset(232, 108), TextScaled = true, Parent = root })
	UI.new("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 12, Parent = note })

	UI.button(root, "Go to the hearing →", { pos = UDim2.fromOffset(716, 470), size = UDim2.fromOffset(232, 50), textSize = 16,
		onClick = function()
			app:openModal(function(m, close)
				local h, s = UI.indexCard(m, { pos = UDim2.fromOffset(480, 270), anchor = Vector2.new(0.5, 0.5), size = UDim2.fromOffset(460, 220), rot = -1, lineTop = 50, lineGap = 26 })
				UI.pin(h, UDim2.new(0.5, 0, 0, 8))
				UI.text({ Text = "END THE INVESTIGATION?", FontFace = F.type, TextSize = 19, Position = UDim2.fromOffset(20, 16), Size = UDim2.new(1, -40, 0, 26), Parent = s })
				local left = state:totalSlots() - state:timeIndex() + 1
				UI.text({ Text = ("You still have %d parts of the day. Once you go to the hearing, you can't come back to the map."):format(left),
					FontFace = F.hand, TextSize = 18, TextColor3 = C.blue, Position = UDim2.fromOffset(20, 52), Size = UDim2.new(1, -40, 0, 70), Parent = s })
				UI.button(s, "Go to the hearing", { pos = UDim2.new(1, -20, 1, -16), anchor = Vector2.new(1, 1), size = UDim2.fromOffset(210, 40), textSize = 15,
					onClick = function() app:go("Report") end })
				UI.button(s, "Keep looking", { style = "paper", pos = UDim2.new(0, 20, 1, -16), anchor = Vector2.new(0, 1), size = UDim2.fromOffset(150, 40), onClick = close })
			end, { closeOnDim = true })
		end })

	-- First visit tutorial, then phone messages
	task.delay(0.5, function()
		if not root.Parent then return end
		if not state.tutorial.map then
			state.tutorial.map = true
			if case.mapTutorial ~= false then
				app:toast(case.mapTutorial or "Start anywhere. The newspaper and town chat are already on your case board.")
			end
		end
		app:checkPhone()
	end)

	return cleanup
end

return Map
