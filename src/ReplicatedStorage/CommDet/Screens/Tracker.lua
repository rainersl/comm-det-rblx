-- Case 02 hands-on field work: the GPS tracker. Opened from the map (Case.fieldSites).
--
--   mode = "plant" (bale yard): four steps
--     1. PICK   - choose a bay (cardboard is a fair control, plastic is the question)
--     2. SNEAK  - hold to move, let go when the watchman looks your way
--     3. HIDE   - hold to push the tracker into the bale, let go in the green zone
--     4. LOG    - copy the bale number from the tag, switch on and seal
--   mode = "trace" (your desk): drag a timeline, watch the dot drive across a sketch map
--     and pin the moments that matter. The last pin of the plastic route shows the quarry.
--
-- All content (bays, map, routes, pins) is data: Case.tracker in the case module.
-- Progress is kept in state.tracker (plain data, saved with the rest of the case):
--   { used = n, inHand = n, tags = { [bayId] = { n, name, bale, index, day, slot, slips } },
--     traced = { [bayId] = { done = true, slips = n } } }
-- Mistakes are counted as slips. They cost evidence quality, never the case.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Audio = require(script.Parent.Parent.Systems.Audio)
local YardScene = require(script.Parent.Parent.Art.YardScene)
local RouteMap = require(script.Parent.Parent.Art.RouteMap)
local QuarryScene = require(script.Parent.Parent.Art.QuarryScene)

local Tracker = {}

-- sneak
local SNEAK_NEED = 4.2      -- seconds of moving needed to reach the bale
local SNEAK_GRACE = 0.2     -- seconds you may still be moving after he turns round
-- hide
local HIDE_MIN, HIDE_MAX, HIDE_THROUGH = 0.56, 0.82, 1.0
-- trace
local PLAY_SPEED = 12       -- timeline minutes per second while playing
local ASSIST_AFTER = 3      -- wrong pins on one question before the right stretch is marked

-- a mouse button or a finger (used for both press and release events)
local function isPointer(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

local function clock(minutes)
	local m = math.floor(minutes) % 1440
	return ("%02d:%02d"):format(math.floor(m / 60), m % 60)
end

function Tracker.build(app, root, args)
	args = args or {}
	local UI = app.UI
	local C, F = UI.C, UI.F
	local case, state = app.case, app.state
	local T = case.tracker

	local conns = {}
	local alive = true
	local function cleanup()
		alive = false
		for _, c in conns do c:Disconnect() end
		table.clear(conns)
	end
	local function toMap() app:go("Map") end

	local function header(text)
		local _, hs = UI.paper(root, { pos = UDim2.fromOffset(30, 16), size = UDim2.fromOffset(560, 44), rot = -0.6, color = C.paperWhite, age = false })
		local hl = UI.text({ Text = text, FontFace = F.type, TextSize = 18, TextScaled = true, Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -32, 1, 0), TextWrapped = false,
			TextYAlignment = Enum.TextYAlignment.Center, Parent = hs })
		UI.new("UITextSizeConstraint", { MaxTextSize = 18, MinTextSize = 12, Parent = hl })
	end

	-- a case without tracker data: never leave the player on an empty page
	if type(T) ~= "table" or type(T.bays) ~= "table" then
		header("TRACKER")
		local _, s = UI.paper(root, { pos = UDim2.fromOffset(480, 270), anchor = Vector2.new(0.5, 0.5), size = UDim2.fromOffset(420, 150), color = C.paper })
		UI.text({ Text = "There is nothing to track in this case.", FontFace = F.hand, TextSize = 18, TextColor3 = C.blue, Position = UDim2.fromOffset(20, 20), Size = UDim2.new(1, -40, 0, 50), Parent = s })
		UI.button(s, "Back to the map", { pos = UDim2.new(1, -20, 1, -18), anchor = Vector2.new(1, 1), size = UDim2.fromOffset(200, 42), onClick = toMap })
		return cleanup
	end

	------------------------------------------------------------------
	-- Saved progress of the trackers
	------------------------------------------------------------------
	if type(state.tracker) ~= "table" then state.tracker = {} end
	local data = state.tracker
	if type(data.tags) ~= "table" then data.tags = {} end
	if type(data.traced) ~= "table" then data.traced = {} end
	data.used = tonumber(data.used) or 0
	data.inHand = tonumber(data.inHand) or 0
	if type(state.siteNotes) ~= "table" then state.siteNotes = {} end

	local slots = state.slots or (type(case.time) == "table" and case.time.slots) or { "Morning", "Afternoon", "Evening", "Night" }
	local dayNames = state.dayNames or (type(case.time) == "table" and case.time.dayNames) or {}
	local perDay = math.max(#slots, 1)
	local totalSlots = (state.days or (type(case.time) == "table" and case.time.days) or 3) * perDay

	local function whenName(index)
		local d = math.ceil(index / perDay)
		local s = (index - 1) % perDay + 1
		return (dayNames[d] or ("Day " .. d)) .. " " .. string.lower(slots[s] or "")
	end
	-- the part of the day in which this tag's bale is collected
	local function runIndex(bay, tag)
		local n = math.max(1, tonumber(tag.index) or 1)
		for _ = 1, perDay do
			if (n - 1) % perDay + 1 == bay.leaves then break end
			n += 1
		end
		return n
	end
	-- "traced" | "ready" | "waiting" | "late"
	local function statusOf(bay)
		local tag = data.tags[bay.id]
		if type(tag) ~= "table" then return nil end
		if type(data.traced[bay.id]) == "table" and data.traced[bay.id].done then return "traced" end
		local run = runIndex(bay, tag)
		if run >= totalSlots then return "late" end
		if state:timeIndex() > run then return "ready" end
		return "waiting"
	end
	local function updateSiteNotes()
		local tagged, list, sealed = {}, {}, 0
		for _, bay in T.bays do
			local tag = data.tags[bay.id]
			if type(tag) == "table" then
				table.insert(tagged, { n = tonumber(tag.n) or 0, text = ("%s: %s"):format(tostring(tag.name), string.lower(bay.name)) })
				if statusOf(bay) == "traced" then sealed += 1 end
			end
		end
		table.sort(tagged, function(a, b) return a.n < b.n end)
		for _, e in tagged do table.insert(list, e.text) end
		local plantSite, traceSite
		for _, site in case.fieldSites or {} do
			if site.screen == "Tracker" and type(site.args) == "table" then
				if site.args.mode == "plant" then plantSite = site.id elseif site.args.mode == "trace" then traceSite = site.id end
			end
		end
		if plantSite then state.siteNotes[plantSite] = #list > 0 and table.concat(list, ", ") or nil end
		if traceSite then
			state.siteNotes[traceSite] = sealed > 0 and (sealed == 1 and "1 route sealed" or (sealed .. " routes sealed")) or nil
		end
	end
	-- an interrupted visit: the tracker that was not hidden is still in your pocket
	local function refundInHand()
		if data.inHand > 0 then
			local max = state.kitsMax or ((state.kits or 0) + data.inHand)
			state.kits = math.min((state.kits or 0) + data.inHand, max)
			data.inHand = 0
			return true
		end
		return false
	end

	------------------------------------------------------------------
	-- Shared right-hand layout (same places as the water test, so it feels familiar)
	------------------------------------------------------------------
	local function infoCard()
		local _, info = UI.indexCard(root, { pos = UDim2.fromOffset(462, 110), size = UDim2.fromOffset(468, 100), rot = 0.6, lineTop = 36, lineGap = 22 })
		local title = UI.text({ Text = "", FontFace = F.type, TextSize = 15, Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -32, 0, 22), Parent = info })
		local text = UI.text({ Text = "", FontFace = F.hand, TextSize = 16, TextColor3 = C.blue, TextScaled = true, Position = UDim2.fromOffset(16, 34), Size = UDim2.new(1, -32, 1, -40), Parent = info })
		UI.new("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 12, Parent = text })
		return title, text
	end
	local function gauge(parent, y)
		local bar = UI.frame({ BackgroundColor3 = Color3.fromRGB(222, 216, 200), Position = UDim2.fromOffset(14, y), Size = UDim2.fromOffset(440, 26), ClipsDescendants = true, Parent = parent })
		UI.stroke(C.ink, 1, 0.5).Parent = bar
		local function zone(a, b, color, transp)
			return UI.frame({ BackgroundColor3 = color, BackgroundTransparency = transp or 0.45, Position = UDim2.fromScale(a, 0), Size = UDim2.fromScale(b - a, 1), ZIndex = 2, Parent = bar })
		end
		return bar, zone
	end

	--==================================================================
	-- A. HIDE A TRACKER (bale yard)
	--==================================================================
	local function buildPlant()
		local night = args.night == true
		local slotName = args.slot or state:slotName()
		local dayName = args.day or state:dayName()
		local di, si = table.find(dayNames, dayName), table.find(slots, slotName)
		local plantIndex = (di and si) and ((di - 1) * perDay + si) or math.max(1, state:timeIndex() - 1)
		local slips = 0
		local function oops(msg)
			slips += 1
			if msg then app:toast(msg, C.red) end
		end

		-- a tracker left over from an interrupted visit goes back to the counter
		refundInHand()
		data.inHand = 1

		if night then Audio.ambience({ "crickets" }) end
		header(("TRACKER: SORTING YARD, %s %s"):format(UI.upper(dayName), UI.upper(slotName)))

		local art = YardScene.build(UI, root, { night = night, slot = slotName, bays = T.bays })

		local STEPS = { "Pick", "Sneak", "Hide", "Log" }
		local stepTags = {}
		for i, name in STEPS do
			local tag = UI.text({ Text = ("%d  %s"):format(i, UI.upper(name)), FontFace = F.type, TextSize = 13, TextColor3 = C.paperShade,
				TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center, BackgroundColor3 = C.ink, BackgroundTransparency = 1,
				Position = UDim2.fromOffset(462 + (i - 1) * 118, 76), Size = UDim2.fromOffset(110, 24), Parent = root })
			UI.stroke(C.paperShade, 1, 0.6).Parent = tag
			stepTags[i] = tag
		end
		local infoTitle, infoText = infoCard()
		local work = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(462, 222), Size = UDim2.fromOffset(468, 300), Parent = root })

		local function setStep(i, title, text)
			for j, tag in stepTags do
				if j < i then
					tag.Text = "✓  " .. UI.upper(STEPS[j]); tag.TextColor3 = Color3.fromRGB(150, 206, 150); tag.BackgroundTransparency = 1
				elseif j == i then
					tag.Text = ("%d  %s"):format(j, UI.upper(STEPS[j])); tag.TextColor3 = C.paper; tag.BackgroundTransparency = 0
				else
					tag.Text = ("%d  %s"):format(j, UI.upper(STEPS[j])); tag.TextColor3 = C.paperShade; tag.BackgroundTransparency = 1
				end
			end
			infoTitle.Text = title
			infoText.Text = text
		end
		local function clearWork()
			for _, ch in work:GetChildren() do ch:Destroy() end
		end
		local function sheet(h, color)
			local _, s = UI.paper(work, { size = UDim2.fromOffset(468, h), rot = 0, color = color or C.paperWhite, age = false })
			return s
		end

		local bay -- the bay chosen in step 1
		local stagePick, stageSneak, stageHide, stageLog, showResult

		-- a way out at any step: the time is spent, the tracker goes back to the counter
		local leaveBtn = UI.button(root, "Leave the yard", { style = "paper", pos = UDim2.fromOffset(930, 488), anchor = Vector2.new(1, 0), size = UDim2.fromOffset(190, 38), textSize = 14,
			onClick = function()
				refundInHand()
				state:fire("field", "tracker")
				app:toast("You slip out of the yard with the tracker still in your pocket.")
				toMap()
			end })

		-- every bay already carries a tracker (should not happen with two trackers and two bays)
		local free = 0
		for _, b in T.bays do if not data.tags[b.id] then free += 1 end end
		if free == 0 then
			refundInHand()
			setStep(0, "NOTHING LEFT TO TAG", "Every pile already carries one of your trackers. Read their signal at your desk.")
			local s = sheet(120)
			UI.text({ Text = "You put the spare tracker back in your pocket.", FontFace = F.hand, TextSize = 17, TextColor3 = C.blue, Position = UDim2.fromOffset(16, 14), Size = UDim2.new(1, -32, 0, 44), Parent = s })
			UI.button(s, "Back to the map", { pos = UDim2.new(1, -16, 1, -14), anchor = Vector2.new(1, 1), size = UDim2.fromOffset(200, 42), onClick = toMap })
			leaveBtn.Visible = false
			return
		end

		----------------------------------------------------------------
		-- 1. PICK
		----------------------------------------------------------------
		stagePick = function()
			clearWork()
			setStep(1, "STEP 1: PICK A PILE", "Each pile has a clipboard on the wall. Read them, then choose the bundle that gets your tracker. You can tap a stack in the yard, too.")
			local chosen = false
			local function choose(b)
				if chosen or not alive or data.tags[b.id] then return end
				chosen = true
				bay = b
				art.select(b.id)
				Audio.play("paper")
				task.delay(0.6, function() if alive then stageSneak() end end)
			end
			for i, b in T.bays do
				local tagged = data.tags[b.id]
				local x = (i - 1) * 238
				local h, s = UI.paper(work, { pos = UDim2.fromOffset(x, 4), size = UDim2.fromOffset(230, 246), rot = i % 2 == 1 and -0.8 or 0.8, color = C.manila, age = false })
				-- clipboard clip
				local clip = UI.frame({ BackgroundColor3 = Color3.fromRGB(120, 124, 130), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -6), Size = UDim2.fromOffset(70, 16), ZIndex = 3, Parent = h })
				UI.corner(4).Parent = clip
				local page = UI.frame({ BackgroundColor3 = C.paperWhite, Position = UDim2.fromOffset(10, 16), Size = UDim2.new(1, -20, 0, 158), Parent = s })
				local lines = b.board or { b.name }
				UI.text({ Text = lines[1] or b.name, FontFace = F.type, TextSize = 14, Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 34), Parent = page })
				for li = 2, #lines do
					local y = 46 + (li - 2) * 34
					local label, value = string.match(lines[li], "^(.-:)%s*(.*)$")
					if not label then label, value = "", lines[li] end
					UI.text({ Text = label, FontFace = F.mono, TextSize = 12, TextColor3 = C.inkSoft, Position = UDim2.fromOffset(10, y), Size = UDim2.new(1, -20, 0, 14), Parent = page })
					local blank = value == ""
					UI.text({ Text = blank and "" or value, FontFace = F.handBold, TextSize = 15, TextColor3 = C.blue, Position = UDim2.fromOffset(14, y + 13), Size = UDim2.new(1, -24, 0, 18),
						TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Parent = page })
					UI.frame({ BackgroundColor3 = C.inkFaint, BackgroundTransparency = 0.4, Position = UDim2.fromOffset(10, y + 31), Size = UDim2.new(1, -20, 0, 1), Parent = page })
				end
				local _, api = UI.button(s, tagged and (tostring(tagged.name) .. " is in this pile") or ("Tag " .. string.lower(b.name)), {
					pos = UDim2.new(0.5, 0, 1, -12), anchor = Vector2.new(0.5, 1), size = UDim2.fromOffset(206, 46), textSize = 15,
					onClick = function() choose(b) end })
				if tagged then api.setEnabled(false) end
				local hit = art.hits[b.id]
				if hit then
					table.insert(conns, hit.Activated:Connect(function() choose(b) end))
				end
			end
		end

		----------------------------------------------------------------
		-- 2. SNEAK
		----------------------------------------------------------------
		stageSneak = function()
			clearWork()
			for _, hit in art.hits do hit.Visible = false end
			setStep(2, "STEP 2: GET TO THE BUNDLE", "Hold the button to move. Let go the moment the guard starts to turn: if he is looking your way while you move, he sees you.")
			local s = sheet(206)
			UI.text({ Text = "THE GUARD IS", FontFace = F.type, TextSize = 14, Position = UDim2.fromOffset(14, 10), Size = UDim2.fromOffset(170, 20), Parent = s })
			local pill = UI.text({ Text = "LOOKING AWAY", FontFace = F.type, TextSize = 16, TextColor3 = C.paperWhite, BackgroundColor3 = C.green, BackgroundTransparency = 0,
				TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center, Position = UDim2.fromOffset(190, 6), Size = UDim2.fromOffset(264, 30), Parent = s })
			UI.corner(4).Parent = pill
			local bar = gauge(s, 48)
			local fill = UI.frame({ BackgroundColor3 = C.ink, BackgroundTransparency = 0.25, Size = UDim2.fromScale(0, 1), ZIndex = 3, Parent = bar })
			UI.text({ Text = "crates", FontFace = F.handBold, TextSize = 14, TextColor3 = C.inkSoft, Position = UDim2.fromOffset(14, 76), Size = UDim2.fromOffset(80, 18), Parent = s })
			UI.text({ Text = "the bundle", FontFace = F.handBold, TextSize = 14, TextColor3 = C.green, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(354, 76), Size = UDim2.fromOffset(100, 18), Parent = s })
			local status = UI.text({ Text = "He is looking at the shed. Go.", FontFace = F.serifItalic, TextSize = 14, Position = UDim2.fromOffset(14, 100), Size = UDim2.fromOffset(440, 40), Parent = s })
			local btn, api = UI.button(s, "Hold to move", { pos = UDim2.fromOffset(14, 148), size = UDim2.fromOffset(240, 48) })

			local progress, holding, locked, frozen = 0, false, false, 0
			local watch, left, grace = "away", night and 3.0 or 2.6, 0
			local seen = 0 -- after three sightings the watchman gets bored and looks away for longer
			local rng = Random.new()
			local IDLE = { away = "He is looking at the shed. Go.", turning = "He is turning round. Stop now.", watching = "He is looking your way. Stay still." }
			local function setWatch(w)
				watch = w
				art.setWatch(w)
				-- while you stand still, the line under the bar says what he is doing
				if not holding and not locked and frozen <= 0 and status and IDLE[w] then
					status.TextColor3 = w == "away" and C.ink or C.red
					status.Text = IDLE[w]
				end
				if w == "away" then
					pill.Text = "LOOKING AWAY"; pill.BackgroundColor3 = C.green
				elseif w == "turning" then
					pill.Text = "TURNING ROUND…"; pill.BackgroundColor3 = Color3.fromRGB(196, 136, 30)
				else
					pill.Text = "LOOKING YOUR WAY"; pill.BackgroundColor3 = C.redBright
				end
			end
			local function show()
				fill.Size = UDim2.fromScale(math.clamp(progress, 0, 1), 1)
				art.setPlayer(progress)
			end
			setWatch("away")
			show()

			local function release()
				if not holding then return end
				holding = false
				if not locked and frozen <= 0 then
					status.TextColor3 = C.ink
					status.Text = watch == "away" and "You stop. He is still looking away: keep going." or "You freeze. Wait until he looks away again."
				end
			end
			local function spotted()
				holding = false
				frozen = 1.6
				progress = 0
				show()
				art.caught()
				Audio.play("torch")
				status.TextColor3 = C.red
				status.Text = night and "The torch swings over you. You duck back behind the crates and wait." or "He looks straight at you. You duck back behind the crates and wait."
				oops()
				seen += 1
				api.setEnabled(false)
			end
			btn.MouseButton1Down:Connect(function()
				if locked or frozen > 0 or not alive then return end
				holding = true
				grace = 0
				status.TextColor3 = C.ink
				status.Text = "Moving…"
			end)
			btn.MouseButton1Up:Connect(release)
			table.insert(conns, UserInputService.InputEnded:Connect(function(input) if isPointer(input) then release() end end))
			table.insert(conns, RunService.Heartbeat:Connect(function(dt)
				if locked or not alive then return end
				if frozen > 0 then
					frozen -= dt
					if frozen <= 0 then
						api.setEnabled(true)
						setWatch("away")
						left = night and 3.0 or 2.6
						status.TextColor3 = C.ink
						status.Text = seen >= 3 and "He yawns and turns back to the shed. He is getting tired of looking. Try again."
							or "He turns back to the shed. Try again."
					end
					return
				end
				-- the watchman's rhythm
				left -= dt
				if left <= 0 then
					if watch == "away" then
						setWatch("turning"); left = 0.7
					elseif watch == "turning" then
						setWatch("watching"); left = seen >= 3 and 0.9 or rng:NextNumber(1.1, 1.8)
					else
						setWatch("away"); left = rng:NextNumber(1.8, 2.8) + (night and 0.4 or 0) + (seen >= 3 and 1.6 or 0)
					end
				end
				if not holding then return end
				if watch == "watching" then
					grace += dt
					if grace > SNEAK_GRACE then spotted() end
					return
				end
				progress += dt / SNEAK_NEED
				show()
				if progress >= 1 then
					locked = true
					holding = false
					api.setEnabled(false)
					setWatch("away")
					status.TextColor3 = C.green
					status.Text = "You are at the bundle, in its shadow. He saw nothing."
					task.delay(0.9, function() if alive then stageHide() end end)
				end
			end))
		end

		----------------------------------------------------------------
		-- 3. HIDE
		----------------------------------------------------------------
		stageHide = function()
			clearWork()
			art.setPlayer(1)
			art.showTag(bay.bale)
			setStep(3, "STEP 3: HIDE THE TRACKER", "Hold to push the tracker between the layers. Let go in the green zone: deep enough that the forklift clamp can't squeeze it out, not so deep that it falls out the back.")
			local s = sheet(250)
			UI.text({ Text = ("BUNDLE %s, SEEN FROM THE SIDE"):format(bay.bale), FontFace = F.type, TextSize = 14, Position = UDim2.fromOffset(14, 10), Size = UDim2.fromOffset(440, 20), Parent = s })

			-- cross-section of the bale: you push from the left
			local isCard = bay.id == "cardboard"
			local slice = UI.frame({ BackgroundColor3 = isCard and Color3.fromRGB(184, 142, 92) or Color3.fromRGB(158, 166, 174), Position = UDim2.fromOffset(60, 38), Size = UDim2.fromOffset(380, 70), ClipsDescendants = true, Parent = s })
			UI.stroke(C.ink, 1.5, 0.3).Parent = slice
			local r = Random.new(isCard and 5 or 9)
			local cols = { Color3.fromRGB(70, 130, 190), Color3.fromRGB(214, 74, 66), Color3.fromRGB(236, 206, 84), Color3.fromRGB(240, 240, 236), Color3.fromRGB(80, 164, 110) }
			for i = 1, isCard and 12 or 46 do
				if isCard then
					UI.frame({ BackgroundColor3 = Color3.fromRGB(120, 88, 52), BackgroundTransparency = 0.55, Position = UDim2.fromOffset(0, i * 6 - 3 + r:NextInteger(-1, 1)), Size = UDim2.new(1, 0, 0, 1), Parent = slice })
				else
					local chip = UI.frame({ BackgroundColor3 = cols[r:NextInteger(1, #cols)], BackgroundTransparency = 0.15, Position = UDim2.fromOffset(r:NextInteger(-6, 372), r:NextInteger(-4, 64)),
						Size = UDim2.fromOffset(r:NextInteger(12, 26), r:NextInteger(6, 12)), Parent = slice })
					UI.corner(3).Parent = chip
				end
			end
			for _, sx in { 0.18, 0.5, 0.82 } do
				UI.frame({ BackgroundColor3 = Color3.fromRGB(40, 40, 44), BackgroundTransparency = 0.2, Position = UDim2.new(sx, 0, 0, 0), Size = UDim2.new(0, 3, 1, 0), ZIndex = 2, Parent = slice })
			end
			-- the slit and the tracker (outside the clipped slice, so it can start in your hand)
			UI.frame({ BackgroundColor3 = C.ink, BackgroundTransparency = 0.5, Position = UDim2.fromOffset(60, 72), Size = UDim2.fromOffset(380, 2), ZIndex = 3, Parent = s })
			local tr = UI.frame({ BackgroundColor3 = Color3.fromRGB(26, 28, 32), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromOffset(56, 73), Size = UDim2.fromOffset(38, 18), ZIndex = 4, Parent = s })
			UI.corner(4).Parent = tr
			UI.stroke(Color3.fromRGB(200, 204, 210), 1, 0.4).Parent = tr
			local led = UI.frame({ BackgroundColor3 = Color3.fromRGB(90, 96, 104), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(6, 6), ZIndex = 5, Parent = tr })
			UI.corner(UDim.new(0.5, 0)).Parent = led
			UI.text({ Text = "you", FontFace = F.handBold, TextSize = 14, TextColor3 = C.inkSoft, Position = UDim2.fromOffset(14, 86), Size = UDim2.fromOffset(44, 18), Parent = s })

			local bar, zone = gauge(s, 118)
			bar.Position = UDim2.fromOffset(60, 118)
			bar.Size = UDim2.fromOffset(380, 20)
			zone(HIDE_MIN, HIDE_MAX, C.green, 0.5)
			zone(HIDE_MAX, 1, C.redBright, 0.78)
			zone(0.95, 1, C.redBright, 0.4)
			local needle = UI.frame({ BackgroundColor3 = C.ink, Size = UDim2.new(0, 3, 1, 0), ZIndex = 4, Parent = bar })
			UI.text({ Text = "deep enough", FontFace = F.handBold, TextSize = 14, TextColor3 = C.green, TextXAlignment = Enum.TextXAlignment.Center,
				Position = UDim2.fromOffset(60 + 380 * HIDE_MIN - 10, 140), Size = UDim2.fromOffset(380 * (HIDE_MAX - HIDE_MIN) + 20, 18), Parent = s })
			UI.text({ Text = "too deep", FontFace = F.handBold, TextSize = 14, TextColor3 = C.redBright, TextXAlignment = Enum.TextXAlignment.Right,
				Position = UDim2.fromOffset(366, 140), Size = UDim2.fromOffset(88, 18), Parent = s })
			local status = UI.text({ Text = "", FontFace = F.serifItalic, TextSize = 14, Position = UDim2.fromOffset(14, 160), Size = UDim2.fromOffset(440, 36), Parent = s })
			local btn, api = UI.button(s, "Hold to push", { pos = UDim2.fromOffset(14, 198), size = UDim2.fromOffset(240, 46) })

			local depth, holding, locked = 0, false, false
			local missed = 0 -- after three misses you push more carefully (slower)
			local function show()
				local d = math.clamp(depth, 0, 1)
				needle.Position = UDim2.fromScale(d, 0)
				tr.Position = UDim2.fromOffset(56 + 380 * d, 73)
			end
			show()
			local function release()
				if not holding then return end
				holding = false
				if locked then return end
				if depth < HIDE_MIN then
					status.TextColor3 = C.ink
					status.Text = "Too shallow: the clamp would squeeze it out. Hold again and push it deeper."
				elseif depth <= HIDE_MAX then
					locked = true
					api.setEnabled(false)
					status.TextColor3 = C.green
					status.Text = "Snug between the layers. Nobody will find it there."
					art.setLed(true)
					task.delay(0.9, function() if alive then stageLog() end end)
				else
					status.TextColor3 = C.red
					status.Text = "Too deep: on the far side the straps are loose, and it would drop out on the road. You pull it back."
					oops()
					missed += 1
					depth = 0.3
					task.delay(0.3, function() if alive then show() end end)
				end
			end
			local function through()
				holding = false
				status.TextColor3 = C.red
				status.Text = "It went right through and fell out the back. You crawl round, pick it up and start again."
				UI.shake(slice, 5)
				oops()
				missed += 1
				depth = 0
				task.delay(0.3, function() if alive then show() end end)
			end
			btn.MouseButton1Down:Connect(function()
				if locked or not alive then return end
				holding = true
				status.TextColor3 = C.ink
				status.Text = "Pushing…"
			end)
			btn.MouseButton1Up:Connect(release)
			table.insert(conns, UserInputService.InputEnded:Connect(function(input) if isPointer(input) then release() end end))
			table.insert(conns, RunService.Heartbeat:Connect(function(dt)
				if not holding or locked then return end
				-- tight layers are slow, loose pockets are fast
				depth += dt * (0.30 + 0.16 * math.sin(depth * 10)) * (missed >= 3 and 0.55 or 1)
				show()
				if depth >= HIDE_THROUGH then through() end
			end))
		end

		----------------------------------------------------------------
		-- 4. LOG
		----------------------------------------------------------------
		stageLog = function()
			clearWork()
			local name = T.names and T.names[data.used + 1] or ("T-" .. (data.used + 1))
			setStep(4, "STEP 4: LOG IT", "A route only counts as evidence if anyone can check which bundle it was. Copy the number from the paper tag on the bundle, then switch the tracker on.")
			local s = sheet(250, C.manila)
			UI.text({ Text = "TRACKER LOG: " .. name, FontFace = F.type, TextSize = 16, Position = UDim2.fromOffset(16, 10), Size = UDim2.fromOffset(300, 22), Parent = s })
			local rows = { { "Hidden in", ("%s, %s"):format(bay.name, string.lower(bay.material)) }, { "When", ("%s %s"):format(dayName, string.lower(slotName)) } }
			for i, r in rows do
				local y = 40 + (i - 1) * 28
				UI.text({ Text = r[1] .. ":", FontFace = F.type, TextSize = 14, Position = UDim2.fromOffset(16, y + 4), Size = UDim2.fromOffset(110, 20), Parent = s })
				UI.text({ Text = r[2], FontFace = F.handBold, TextSize = 19, TextColor3 = C.blue, Position = UDim2.fromOffset(130, y), Size = UDim2.fromOffset(320, 24), Parent = s })
				UI.frame({ BackgroundColor3 = C.manilaDark, BackgroundTransparency = 0.3, Position = UDim2.fromOffset(126, y + 24), Size = UDim2.fromOffset(320, 1), Parent = s })
			end
			local ty = 40 + 2 * 28
			UI.text({ Text = "Bundle number:", FontFace = F.type, TextSize = 14, Position = UDim2.fromOffset(16, ty + 10), Size = UDim2.fromOffset(110, 20), Parent = s })
			-- the right number among three that look alike (fixed order per bay)
			local options = { bay.bale }
			for _, w in bay.wrongTags or {} do table.insert(options, w) end
			local order = Random.new(#bay.id * 7 + #options)
			for i = #options, 2, -1 do
				local j = order:NextInteger(1, i)
				options[i], options[j] = options[j], options[i]
			end
			local chosen = false
			local sealApi
			local chips = {}
			for i, opt in options do
				local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
				local chip
				chip = UI.button(s, opt, { style = "paper", font = F.mono, pos = UDim2.fromOffset(130 + col * 164, ty + 2 + row * 42), size = UDim2.fromOffset(156, 36), textSize = 15, padX = 2, padY = 2,
					onClick = function()
						if chosen then return end
						if opt == bay.bale then
							chosen = true
							for _, c in chips do c.BackgroundTransparency = c == chip and 0 or 0.6 end
							UI.stroke(C.blue, 2).Parent = chip
							sealApi.setEnabled(true)
						else
							oops("That is not the number on the tag. A wrong bundle number would make the whole route worthless as evidence.")
							UI.shake(chip, 4)
						end
					end })
				chip.FontFace = F.mono
				table.insert(chips, chip)
			end
			local sigY = ty + 2 + 2 * 42 + 4
			UI.text({ Text = "Signed:", FontFace = F.type, TextSize = 14, Position = UDim2.fromOffset(16, sigY + 10), Size = UDim2.fromOffset(110, 20), Parent = s })
			local lp = Players.LocalPlayer
			local sig = UI.text({ Text = lp and lp.DisplayName or "Detective", FontFace = F.handBold, TextSize = 24, TextColor3 = C.blue, TextTransparency = 1,
				Position = UDim2.fromOffset(130, sigY + 2), Size = UDim2.fromOffset(150, 30), TextTruncate = Enum.TextTruncate.AtEnd, Parent = s })
			local _, sApi = UI.button(s, "Switch on & seal", { pos = UDim2.fromOffset(280, sigY), size = UDim2.fromOffset(174, 42), textSize = 14, padX = 6, disabled = true, onClick = function()
				sealApi.setEnabled(false)
				Audio.play("torch")
				UI.tween(sig, 0.5, { TextTransparency = 0 })
				UI.stamp(s, "Hidden", { pos = UDim2.new(1, -80, 0, 34), rot = 10, size = 22, z = 20 })
				task.delay(1.1, function() if alive then showResult(name) end end)
			end })
			sealApi = sApi
		end

		----------------------------------------------------------------
		-- Result
		----------------------------------------------------------------
		showResult = function(name)
			clearWork()
			for _, tag in stepTags do tag.Visible = false end
			leaveBtn.Visible = false
			data.used += 1
			data.inHand = 0
			data.tags[bay.id] = { n = data.used, name = name, bale = bay.bale, index = plantIndex, day = dayName, slot = slotName, slips = slips }
			updateSiteNotes()
			state:fire("field", "tracker")

			local st = statusOf(bay)
			local late = st == "late"
			setStep(5, "TRACKER HIDDEN", slips == 0 and "Clean work: nobody saw you, and the log is in order."
				or ("Done, with %d slip%s on the way. Real field work is fiddly too."):format(slips, slips == 1 and "" or "s"))

			local h, rs = UI.paper(work, { size = UDim2.fromOffset(468, 150), rot = -0.6, color = C.paperWhite, age = false })
			UI.text({ Text = ("%s is in bundle %s, %s"):format(name, bay.bale, string.lower(bay.name)), FontFace = F.type, TextSize = 16, TextColor3 = C.green,
				Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 22), Parent = rs })
			local body
			if late then
				body = bay.tooLate or "This tracker will report too late."
			elseif st == "ready" then
				body = "The bundle is already on its way. Read the tracker signal at your desk in the Bureau."
			else
				body = "A tracker only reports after its bundle has moved. Carry on with the investigation, and read the tracker signal at your desk in the Bureau later."
			end
			local bl = UI.text({ Text = body, FontFace = F.serif, TextSize = 15, TextColor3 = late and C.red or C.ink, Position = UDim2.fromOffset(14, 40), Size = UDim2.new(1, -28, 0, 60), TextScaled = true, Parent = rs })
			UI.new("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 12, Parent = bl })
			local left = math.max(state.kits or 0, 0)
			UI.text({ Text = left > 0 and ("Trackers left: %d. The other pile is still untagged."):format(left) or "No trackers left.",
				FontFace = F.hand, TextSize = 15, TextColor3 = C.blue, Position = UDim2.fromOffset(14, 106), Size = UDim2.new(1, -28, 0, 36), Parent = rs })
			UI.stamp(h, late and "Too late?" or "Signal on", { pos = UDim2.new(1, -70, 0, 20), rot = 8, size = 14, z = 40, color = late and C.red or C.green })
			UI.button(work, "Back to the map", { pos = UDim2.fromOffset(468, 166), anchor = Vector2.new(1, 0), size = UDim2.fromOffset(220, 46), textSize = 15, onClick = toMap })
		end

		stagePick()
	end

	--==================================================================
	-- B. READ THE TRACKER SIGNAL (your desk)
	--==================================================================
	local function buildTrace()
		local returned = refundInHand()
		updateSiteNotes()
		if returned then state:fire("field", "tracker") end
		header(("TRACKER SIGNAL: %s %s"):format(UI.upper(state:dayName()), UI.upper(state:slotName())))

		local map = RouteMap.build(UI, root, { map = T.map, pos = UDim2.fromOffset(30, 70) })
		-- status strip on the tracker display
		local strip = UI.text({ Text = "", FontFace = F.mono, TextSize = 13, TextColor3 = Color3.fromRGB(196, 230, 204), BackgroundColor3 = Color3.fromRGB(8, 14, 24), BackgroundTransparency = 0.25,
			TextYAlignment = Enum.TextYAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(340, 22), ZIndex = 10, Parent = map.frame })
		UI.pad(0, 6).Parent = strip

		-- right column
		-- (the top 30 px of this corner belong to the sound and music switches)
		local tabs = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(606, 36), Size = UDim2.fromOffset(330, 38), Parent = root })
		UI.list(Enum.FillDirection.Horizontal, 6).Parent = tabs
		local _, info = UI.indexCard(root, { pos = UDim2.fromOffset(606, 82), size = UDim2.fromOffset(330, 164), rot = 0.5, lineTop = 36, lineGap = 22 })
		local infoTitle = UI.text({ Text = "", FontFace = F.type, TextSize = 14, Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 22), TextTruncate = Enum.TextTruncate.AtEnd, Parent = info })
		local askText = UI.text({ Text = "", FontFace = F.serifBold, TextSize = 15, Position = UDim2.fromOffset(14, 34), Size = UDim2.new(1, -28, 0, 46), TextScaled = true, Parent = info })
		UI.new("UITextSizeConstraint", { MaxTextSize = 16, MinTextSize = 12, Parent = askText })
		local noteText = UI.text({ Text = "", FontFace = F.hand, TextSize = 15, TextColor3 = C.blue, Position = UDim2.fromOffset(14, 84), Size = UDim2.new(1, -28, 0, 74), TextScaled = true, Parent = info })
		UI.new("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 12, Parent = noteText })

		local _, check = UI.paper(root, { pos = UDim2.fromOffset(606, 254), size = UDim2.fromOffset(330, 118), rot = -0.4, color = C.paperWhite, age = false })
		UI.text({ Text = "ROUTE LOG", FontFace = F.type, TextSize = 13, TextColor3 = C.inkSoft, Position = UDim2.fromOffset(12, 6), Size = UDim2.fromOffset(200, 16), Parent = check })
		local checkRows = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 24), Size = UDim2.new(1, -24, 1, -28), Parent = check })
		UI.list(nil, 2).Parent = checkRows

		local _, pinApi
		_, pinApi = UI.button(root, "Pin this moment", { pos = UDim2.fromOffset(606, 380), size = UDim2.fromOffset(330, 50), textSize = 17 })
		pinApi.instance.BackgroundColor3 = C.red
		local _, sceneApi
		_, sceneApi = UI.button(root, "Look at the quarry", { style = "paper", pos = UDim2.fromOffset(606, 380), size = UDim2.fromOffset(330, 50), textSize = 15 })
		sceneApi.instance.Visible = false

		UI.button(root, "Wait for the next part of the day", { style = "paper", pos = UDim2.fromOffset(606, 438), size = UDim2.fromOffset(330, 38), textSize = 13, padX = 6, onClick = function()
			app:openModal(function(m, close)
				local h, s = UI.indexCard(m, { pos = UDim2.fromOffset(480, 270), anchor = Vector2.new(0.5, 0.5), size = UDim2.fromOffset(460, 200), rot = -1, lineTop = 50, lineGap = 26 })
				UI.pin(h, UDim2.new(0.5, 0, 0, 8))
				UI.text({ Text = "WAIT AT YOUR DESK?", FontFace = F.type, TextSize = 19, Position = UDim2.fromOffset(20, 16), Size = UDim2.new(1, -40, 0, 26), Parent = s })
				local last = state:timeIndex() >= totalSlots
				UI.text({ Text = last and "This is the last part of the investigation. If you wait now, it is Friday morning and time to send your report."
					or "You make coffee and watch the screen. One part of the day goes by.", FontFace = F.hand, TextSize = 18, TextColor3 = last and C.red or C.blue,
					Position = UDim2.fromOffset(20, 52), Size = UDim2.new(1, -40, 0, 76), Parent = s })
				UI.button(s, "Wait", { pos = UDim2.new(1, -20, 1, -16), anchor = Vector2.new(1, 1), size = UDim2.fromOffset(170, 42), textSize = 15, onClick = function()
					close()
					app:spend(1)
					toMap()
				end })
				UI.button(s, "Not now", { style = "paper", pos = UDim2.new(0, 20, 1, -16), anchor = Vector2.new(0, 1), size = UDim2.fromOffset(150, 42), onClick = close })
			end, { closeOnDim = true })
		end })
		UI.button(root, "Back to the map", { pos = UDim2.fromOffset(606, 484), size = UDim2.fromOffset(330, 42), textSize = 15, onClick = toMap })

		-- timeline panel
		local _, tl = UI.paper(root, { pos = UDim2.fromOffset(30, 410), size = UDim2.fromOffset(560, 116), rot = 0, color = C.paperWhite, age = false })
		local clockText = UI.text({ Text = "--:--", FontFace = F.type, TextSize = 30, TextWrapped = false, Position = UDim2.fromOffset(14, 4), Size = UDim2.fromOffset(112, 36), TextYAlignment = Enum.TextYAlignment.Center, Parent = tl })
		local whenText = UI.text({ Text = "", FontFace = F.hand, TextSize = 14, TextColor3 = C.inkSoft, Position = UDim2.fromOffset(130, 6), Size = UDim2.fromOffset(146, 34), TextYAlignment = Enum.TextYAlignment.Center, Parent = tl })
		local BX, BW = 26, 508
		local bar = UI.frame({ BackgroundColor3 = Color3.fromRGB(222, 216, 200), Position = UDim2.fromOffset(BX, 56), Size = UDim2.fromOffset(BW, 16), Parent = tl })
		UI.stroke(C.ink, 1, 0.5).Parent = bar
		local played = UI.frame({ BackgroundColor3 = C.blue, BackgroundTransparency = 0.45, Size = UDim2.fromScale(0, 1), Parent = bar })
		local assist = UI.frame({ BackgroundColor3 = C.lamp, BackgroundTransparency = 0.25, Visible = false, Size = UDim2.fromScale(0, 1), ZIndex = 2, Parent = bar })
		local ticks = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(BX, 74), Size = UDim2.fromOffset(BW, 30), Parent = tl })
		local knob = UI.frame({ BackgroundColor3 = C.red, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(12, 34), ZIndex = 4, Parent = bar })
		UI.corner(4).Parent = knob
		UI.stroke(C.ink, 1.5, 0.2).Parent = knob
		-- finger-sized drag area over the whole bar
		local drag = UI.hit({ Name = "Drag", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -14, 0.5, 0), Size = UDim2.new(1, 28, 0, 46), ZIndex = 5, Parent = bar })
		local controls = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(282, 4), Size = UDim2.fromOffset(266, 40), Parent = tl })
		local cover = UI.text({ Text = "", FontFace = F.hand, TextSize = 17, TextColor3 = C.blue, BackgroundColor3 = C.paperWhite, BackgroundTransparency = 0, Visible = false, Active = true,
			TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center, Size = UDim2.fromScale(1, 1), ZIndex = 8, Parent = tl })
		UI.pad(8, 20).Parent = cover

		-- state of the entry on screen
		local entries = {}
		for _, bay in T.bays do
			if type(data.tags[bay.id]) == "table" then
				table.insert(entries, { bay = bay, tag = data.tags[bay.id], route = T.routes and T.routes[bay.id] })
			end
		end
		table.sort(entries, function(a, b) return (tonumber(a.tag.n) or 0) < (tonumber(b.tag.n) or 0) end)
		local current       -- entry
		local t = 0         -- minute on the timeline
		local playing, dragging = false, false
		local pinIndex, wrong, slips = 1, 0, 0
		local done = false
		local scene         -- the quarry picture, when shown
		local playApi
		local tabButtons = {}

		local function hideScene()
			if scene then
				scene.frame:Destroy()
				scene = nil
			end
			sceneApi.setText("Look at the quarry")
		end
		local function showScene(withStamp)
			if scene or not alive then return end
			scene = QuarryScene.build(UI, root, { pos = UDim2.fromOffset(30, 70), size = Vector2.new(RouteMap.W, RouteMap.H), z = 20 })
			scene.frame.GroupTransparency = 1
			UI.tween(scene.frame, 1.1, { GroupTransparency = 0 })
			sceneApi.setText("Back to the route map")
			if withStamp and current and current.route and current.route.stamp then
				local frame = scene.frame
				task.delay(1.2, function()
					if alive and frame.Parent then
						UI.stamp(frame, current.route.stamp, { pos = UDim2.fromOffset(170, 44), rot = -6, size = 24, z = 30, color = C.redBright })
					end
				end)
			end
		end
		sceneApi.instance.Activated:Connect(function()
			if scene then hideScene() else showScene(false) end
		end)

		local function rowsFor(route, upTo)
			for _, ch in checkRows:GetChildren() do if ch:IsA("GuiObject") then ch:Destroy() end end
			for i, pin in route.pins do
				local ok = i <= upTo
				local row = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 28), LayoutOrder = i, Parent = checkRows })
				UI.text({ Text = ok and "✓" or (i == upTo + 1 and "→" or ""), FontFace = F.handBold, TextSize = 18, TextColor3 = ok and C.green or C.red, Size = UDim2.fromOffset(22, 28),
					TextYAlignment = Enum.TextYAlignment.Center, Parent = row })
				UI.text({ Text = pin.short or pin.ask, FontFace = F.serif, TextSize = 14, TextColor3 = (ok or i == upTo + 1) and C.ink or C.inkFaint, Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -90, 1, 0),
					TextYAlignment = Enum.TextYAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
				if ok then
					UI.text({ Text = clock(route.from + (pin.at or pin.from)), FontFace = F.mono, TextSize = 13, TextColor3 = C.blue, TextXAlignment = Enum.TextXAlignment.Right,
						Position = UDim2.new(1, -60, 0, 0), Size = UDim2.fromOffset(60, 28), TextYAlignment = Enum.TextYAlignment.Center, Parent = row })
				end
			end
		end

		local function placeText(route, minute)
			if route.lost and minute >= route.lost then return route.lostText or "No signal." end
			for _, p in route.places or {} do
				if minute <= p.to then return p.text end
			end
			return ""
		end

		local function update()
			local route = current and current.route
			if not route then return end
			local pos, moving, signal = RouteMap.at(route, T.map, t)
			map.setTruck(pos, (not signal) and "lost" or (moving and "moving" or "still"))
			map.showTrail(t)
			clockText.Text = clock(route.from + t)
			strip.Text = clock(route.from + t) .. "  " .. placeText(route, t)
			local k = math.clamp(t / route.length, 0, 1)
			knob.Position = UDim2.new(k, 0, 0.5, 0)
			played.Size = UDim2.fromScale(k, 1)
		end

		local function setTime(minute)
			local route = current and current.route
			if not route then return end
			t = math.clamp(math.floor(minute + 0.5), 0, route.length)
			update()
		end

		local function setPlaying(on)
			playing = on
			if playApi then playApi.setText(on and "Pause" or "Play") end
		end

		local function askCurrent()
			local route = current.route
			local pin = route.pins[pinIndex]
			if pin then
				askText.Text = pin.ask
				pinApi.setEnabled(true)
			end
			rowsFor(route, pinIndex - 1)
		end

		-- a pin on the map, at the exact minute the log gives for that moment
		local function pinMoment(route, pin)
			local minute = pin.at or pin.from
			local pos = RouteMap.at(route, T.map, minute)
			map.addPin(pos, clock(route.from + minute), C.redBright)
		end

		local function finishRoute()
			local route, bay = current.route, current.bay
			done = true
			setPlaying(false)
			data.traced[bay.id] = { done = true, slips = slips }
			updateSiteNotes()
			if route.reveal and state:reveal(route.reveal) then
				for _, ev in case.evidence or {} do
					if ev.id == route.reveal then
						app:toast("New evidence: " .. ev.label .. ". It's on your case board.", C.red)
					end
				end
			end
			state:fire("field", "tracker")
			assist.Visible = false
			pinApi.instance.Visible = false
			askText.Text = slips <= 1 and "Route sealed. A clean log: every pin in the right place." or ("Route sealed, with %d wrong pins on the way. Marta raises an eyebrow, but it holds."):format(slips)
			noteText.TextColor3 = C.blue
			noteText.Text = route.summary or ""
			rowsFor(route, #route.pins)
			local last = route.points[#route.points]
			local node = T.map.nodes[last.at]
			if node then map.ring(Vector2.new(node.x, node.y)) end
			if route.payoff == "quarry" then
				sceneApi.instance.Visible = true
				task.delay(1.4, function() if alive and current and current.route == route then showScene(true) end end)
			elseif route.stamp then
				UI.stamp(map.frame, route.stamp, { pos = UDim2.new(1, -120, 0, 40), rot = -6, size = 22, z = 12, color = C.green })
			end
		end

		pinApi.instance.Activated:Connect(function()
			if not current or not current.route or done or current.status == "waiting" or current.status == "late" then return end
			local route = current.route
			local pin = route.pins[pinIndex]
			if not pin then return end
			setPlaying(false)
			Audio.play("click")
			if t >= pin.from and t <= pin.to then
				Audio.play("pin")
				pinMoment(route, pin)
				noteText.TextColor3 = C.green
				noteText.Text = pin.done or "Pinned."
				if pin.clue and state:find(pin.clue) then
					local clue = case.clues[pin.clue]
					app:toast("New clue: " .. clue.title, clue.kind == "fact" and C.blue or C.red)
				end
				wrong = 0
				assist.Visible = false
				pinIndex += 1
				if pinIndex > #route.pins then
					finishRoute()
				else
					askCurrent()
				end
			else
				slips += 1
				wrong += 1
				local msg
				for _, trap in route.traps or {} do
					if t >= trap.from and t <= trap.to and (trap.pin == nil or trap.pin == pin.id) then msg = trap.text end
				end
				if not msg then
					if t < pin.from then
						msg = pin.early or "Too early. Move forward on the timeline."
					else
						msg = pin.late or "Too late. Go back on the timeline."
					end
				end
				noteText.TextColor3 = C.red
				noteText.Text = msg
				UI.shake(pinApi.instance, 4)
				if wrong >= ASSIST_AFTER then
					assist.Position = UDim2.fromScale(pin.from / route.length, 0)
					assist.Size = UDim2.fromScale(math.max((pin.to - pin.from) / route.length, 0.012), 1)
					assist.Visible = true
					app:toast("Marta leans over your shoulder and marks a stretch of the timeline in yellow.")
				end
			end
		end)

		-- timeline controls: steps and play
		do
			local defs = { { "−10", -10 }, { "−1", -1 }, { "Play", 0 }, { "+1", 1 }, { "+10", 10 } }
			local x = 0
			for _, d in defs do
				local w = d[2] == 0 and 74 or 44
				local _, api = UI.button(controls, d[1], { style = "paper", font = F.mono, pos = UDim2.fromOffset(x, 0), size = UDim2.fromOffset(w, 38), textSize = 14, padX = 2, padY = 2,
					onClick = function()
						if not current or not current.route then return end
						if d[2] == 0 then
							if not playing and t >= current.route.length then setTime(0) end
							setPlaying(not playing)
						else
							setPlaying(false)
							setTime(t + d[2])
						end
					end })
				api.instance.FontFace = F.mono
				if d[2] == 0 then playApi = api end
				x += w + 4
			end
		end

		-- dragging the knob (mouse and touch)
		local function dragTo(input)
			local route = current and current.route
			if not route then return end
			local width = bar.AbsoluteSize.X
			if width <= 0 then return end
			local k = (input.Position.X - bar.AbsolutePosition.X) / width
			setTime(math.clamp(k, 0, 1) * route.length)
		end
		table.insert(conns, drag.InputBegan:Connect(function(input)
			if isPointer(input) then
				dragging = true
				setPlaying(false)
				dragTo(input)
			end
		end))
		table.insert(conns, UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				dragTo(input)
			end
		end))
		table.insert(conns, UserInputService.InputEnded:Connect(function(input)
			if isPointer(input) then dragging = false end
		end))
		table.insert(conns, RunService.Heartbeat:Connect(function(dt)
			if not playing or dragging or not current or not current.route then return end
			local route = current.route
			local nt = t + dt * PLAY_SPEED
			if nt >= route.length then
				t = route.length
				update()
				setPlaying(false)
			else
				-- keep fractions while playing, show whole minutes
				t = nt
				update()
			end
		end))

		local function buildTicks(route)
			ticks:ClearAllChildren()
			local step = route.length > 150 and 30 or 15
			local first = (step - route.from % step) % step
			local m = first
			while m <= route.length do
				local k = m / route.length
				UI.frame({ BackgroundColor3 = C.inkSoft, Position = UDim2.new(k, 0, 0, 0), Size = UDim2.fromOffset(1, 6), Parent = ticks })
				UI.text({ Text = clock(route.from + m), FontFace = F.mono, TextSize = 12, TextColor3 = C.inkSoft, TextXAlignment = Enum.TextXAlignment.Center,
					AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(k, 0, 0, 8), Size = UDim2.fromOffset(44, 14), Parent = ticks })
				m += step
			end
		end

		local function selectEntry(entry)
			hideScene()
			current = entry
			setPlaying(false)
			dragging = false
			done = false
			pinIndex, wrong, slips = 1, 0, 0
			assist.Visible = false
			map.clearPins()
			sceneApi.instance.Visible = false
			for e, b in tabButtons do
				b.BackgroundColor3 = e == entry and C.manila or C.manilaDark
			end
			local bay, tag, route = entry.bay, entry.tag, entry.route
			local status = statusOf(bay)
			entry.status = status
			infoTitle.Text = UI.upper(("%s: %s"):format(tostring(tag.name), route and route.title or bay.name))
			noteText.TextColor3 = C.blue

			if not route or status == "waiting" or status == "late" then
				-- nothing to trace yet: the dot sits in the yard
				local first = route and route.points[1]
				local node = first and T.map.nodes[first.at]
				map.setTrail({})
				if node then map.setTruck(Vector2.new(node.x, node.y), "still") end
				strip.Text = "No movement."
				cover.Visible = true
				cover.TextColor3 = status == "late" and C.red or C.blue
				cover.Text = status == "late" and (bay.tooLate or "This tracker will report too late.") or "No movement yet. The timeline starts when the bundle does."
				pinApi.instance.Visible = false
				for _, ch in checkRows:GetChildren() do if ch:IsA("GuiObject") then ch:Destroy() end end
				UI.text({ Text = "Nothing to log yet.", FontFace = F.hand, TextSize = 15, TextColor3 = C.inkFaint, Size = UDim2.new(1, 0, 0, 24), Parent = checkRows })
				askText.Text = ("Hidden on %s."):format(whenName(tonumber(tag.index) or 1))
				noteText.Text = status == "late" and (bay.tooLate or "") or (bay.waiting or "It has not moved yet. Come back later.")
				return
			end

			cover.Visible = false
			-- trail samples: one dot every few pixels of road
			local samples, lastPos = {}, nil
			for m = 0, route.length do
				local pos, moving = RouteMap.at(route, T.map, m)
				if moving and (not lastPos or (pos - lastPos).Magnitude >= 5) then
					table.insert(samples, { t = m, pos = pos })
					lastPos = pos
				end
			end
			map.setTrail(samples)
			buildTicks(route)
			whenText.Text = whenName(runIndex(bay, tag))

			if status == "traced" then
				done = true
				pinIndex = #route.pins + 1
				pinApi.instance.Visible = false
				for _, pin in route.pins do
					pinMoment(route, pin)
				end
				rowsFor(route, #route.pins)
				askText.Text = "Route sealed. Drag the timeline to watch it again."
				noteText.Text = route.summary or ""
				sceneApi.instance.Visible = route.payoff == "quarry"
				setTime(route.length)
			else
				pinApi.instance.Visible = true
				noteText.Text = "Drag the red marker along the timeline, or use the step buttons. When the screen shows the moment you are looking for, pin it."
				askCurrent()
				setTime(0)
			end
		end

		if #entries == 0 then
			-- nothing hidden yet
			infoTitle.Text = "NO TRACKER OUT THERE"
			askText.Text = "The screen shows an empty map."
			noteText.Text = "Hide a tracker in a bundle at the sorting yard first. It reports here once its bundle has moved."
			strip.Text = "No signal."
			cover.Visible = true
			cover.Text = "No tracker is switched on."
			pinApi.instance.Visible = false
			local node = T.map.nodes.yard
			if node then map.setTruck(Vector2.new(node.x, node.y), "lost") end
		else
			for ei, entry in entries do
				local label = ("%s %s"):format(tostring(entry.tag.name), UI.upper((string.gsub(entry.bay.material, ",.*", ""))))
				local b = UI.new("TextButton", { Text = label, FontFace = F.type, TextSize = 13, TextColor3 = C.ink, BackgroundColor3 = C.manilaDark, BorderSizePixel = 0, AutoButtonColor = false,
					Size = UDim2.fromOffset(#entries > 1 and 162 or 330, 40), LayoutOrder = ei, Parent = tabs })
				UI.corner(4).Parent = b
				tabButtons[entry] = b
				b.Activated:Connect(function()
					if current ~= entry then
						Audio.play("click")
						selectEntry(entry)
					end
				end)
			end
			-- open the most useful one first: ready, then traced, then waiting
			local pick
			for _, want in { "ready", "traced", "waiting", "late" } do
				for _, entry in entries do
					if not pick and statusOf(entry.bay) == want then pick = entry end
				end
			end
			selectEntry(pick or entries[1])
		end

		if returned then
			task.delay(0.6, function()
				if alive then app:toast("An unused tracker from your last visit to the yard is back on your desk.") end
			end)
		end
	end

	if args.mode == "plant" then
		buildPlant()
	else
		buildTrace()
	end
	return cleanup
end

return Tracker
