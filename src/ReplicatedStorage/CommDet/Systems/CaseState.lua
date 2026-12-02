-- Comm-Det: the state of one investigation (time, evidence, decisions, results)
local Config = require(script.Parent.Parent.Config)

local CaseState = {}
CaseState.__index = CaseState

-- Fields that come from the case data (or are live objects) and are never saved
local NOT_SAVED = {
	case = true, changed = true, days = true, slots = true, dayNames = true, kitsMax = true, finished = true,
}

function CaseState.new(case)
	local self = setmetatable({}, CaseState)
	self.case = case

	-- time settings: Case.time, or the Case 01 defaults in Config
	local t = type(case.time) == "table" and case.time or {}
	self.days = t.days or Config.DAYS
	self.slots = t.slots or Config.SLOTS
	self.dayNames = t.dayNames or Config.DAY_NAMES
	-- field-work counter: Case.kits, or Case 01's water test kits when the case has sample points
	if type(case.kits) == "table" then
		self.kitsMax = case.kits.count or Config.TEST_KITS
	elseif case.samplePoints then
		self.kitsMax = Config.TEST_KITS
	else
		self.kitsMax = 0
	end

	-- evidence & clues
	self.found = {}
	self.foundOrder = {}
	self.decoys = {}
	self.decoyCount = 0
	self.revealed = {}
	self.hintsLeft = Config.HINTS
	self.hintsUsed = 0
	self.tutorial = {}

	-- time
	self.day = 1
	self.slot = 1
	self.timeUp = false

	-- field work
	self.kits = self.kitsMax
	self.samples = {}        -- [pointId] = { value = n, night = bool }
	self.sitesUsed = {}      -- [fieldSiteId] = times used
	self.siteNotes = {}      -- [fieldSiteId] = short result line shown on the map (set by field screens)
	self.recordsRequested = false
	self.moneyOpened = false
	self.links = {}          -- ["a|b|rel"] = true
	self.falseLinks = 0

	-- interviews
	self.visited = {}
	self.asked = {}
	self.resolved = {}
	self.transcripts = {}
	self.claimFails = 0

	-- decisions & consequences
	self.decisions = {}      -- [phoneId] = choice
	self.phoneDone = {}
	self.meterBonus = { safety = 0, justice = 0, trust = 0 }
	self.institutions = {}
	self.notice = {}         -- [slotId] = option index
	self.noticeQuality = {}
	self.hearingTrust = nil

	self.changed = Instance.new("BindableEvent")
	return self
end

function CaseState:fire(what, id)
	self.changed:Fire(what, id)
end

------------------------------------------------------------------------
-- Clues & evidence
------------------------------------------------------------------------
function CaseState:has(id)
	return self.found[id] == true
end

function CaseState:hasAny(list)
	if type(list) == "string" then return self:has(list) end
	for _, id in list do
		if self:has(id) then return true end
	end
	return false
end

function CaseState:find(id)
	if self.found[id] or not self.case.clues[id] then
		return false
	end
	self.found[id] = true
	table.insert(self.foundOrder, id)
	self:fire("clue", id)
	return true
end

function CaseState:markDecoy(id)
	if self.decoys[id] then return false end
	self.decoys[id] = true
	self.decoyCount += 1
	self:fire("decoy", id)
	return true
end

function CaseState:isVisible(ev)
	return not ev.hidden or self.revealed[ev.id] == true
end

function CaseState:reveal(evId)
	if self.revealed[evId] then return false end
	self.revealed[evId] = true
	self:fire("reveal", evId)
	return true
end

function CaseState:countFound()
	local n, total = 0, 0
	for id in self.case.clues do
		total += 1
		if self.found[id] then n += 1 end
	end
	return n, total
end

function CaseState:useHint()
	if self.hintsLeft <= 0 then return nil end
	local text = self.case.hintFallback
	for _, h in self.case.hints do
		if not self:has(h.need) then
			text = h.text
			break
		end
	end
	self.hintsLeft -= 1
	self.hintsUsed += 1
	self:fire("hint")
	return text
end

function CaseState:isOptionUnlocked(opt)
	if not opt.requires then return true end
	for _, id in opt.requires do
		if not self:has(id) then return false end
	end
	return true
end

------------------------------------------------------------------------
-- Time
------------------------------------------------------------------------
function CaseState:timeIndex()
	return (self.day - 1) * #self.slots + self.slot
end

function CaseState:totalSlots()
	return self.days * #self.slots
end

function CaseState:slotName()
	return self.slots[self.slot] or ("Part " .. self.slot)
end

function CaseState:dayName()
	return self.dayNames[self.day] or ("Day " .. self.day)
end

function CaseState:isNight()
	return self.slot == #self.slots
end

function CaseState:isOpen(loc)
	return table.find(loc.open, self.slot) ~= nil
end

-- Spend time. Returns true when the investigation time is over.
function CaseState:spend(n)
	for _ = 1, n or 1 do
		if self.slot < #self.slots then
			self.slot += 1
		elseif self.day < self.days then
			self.day += 1
			self.slot = 1
		else
			self.timeUp = true
		end
	end
	self:fire("time")
	return self.timeUp
end

------------------------------------------------------------------------
-- Decisions
------------------------------------------------------------------------
function CaseState:applyEffect(phoneId, effect)
	self.phoneDone[phoneId] = true
	if not effect then return end
	self.decisions[phoneId] = effect.decision
	for _, k in { "safety", "justice", "trust" } do
		if effect[k] then
			self.meterBonus[k] += effect[k]
		end
	end
	if effect.reveal then self:reveal(effect.reveal) end
	if effect.clue then self:find(effect.clue) end
	self:fire("decision", phoneId)
end

function CaseState:pendingPhone()
	for _, msg in self.case.phone do
		if not self.phoneDone[msg.id] and msg.when(self) then
			return msg
		end
	end
end

------------------------------------------------------------------------
-- Field sites: Case.fieldSites, or built from Case.samplePoints (Case 01)
------------------------------------------------------------------------
function CaseState.fieldSitesOf(case)
	if type(case.fieldSites) == "table" then
		return case.fieldSites
	end
	local sites = {}
	for _, sp in case.samplePoints or {} do
		table.insert(sites, {
			id = sp.id, name = sp.name, x = sp.x, y = sp.y, desc = sp.desc,
			screen = "Sampling", cost = 1, uses = "kits",
			sample = sp, -- marks a Case 01 water sample point (classic Sampling args)
		})
	end
	return sites
end

------------------------------------------------------------------------
-- Saving: plain data only (strings, numbers, booleans, tables).
-- Tables that are not a clean array and not string-keyed are stored as
-- { __kv = { { key, value }, ... } } so a DataStore / JSON can hold them.
------------------------------------------------------------------------
local MAX_DEPTH = 16

local function isArray(t)
	local n = #t
	local count = 0
	for k in t do
		if type(k) ~= "number" or k < 1 or k > n or k % 1 ~= 0 then return false end
		count += 1
	end
	return count == n
end

local encode
local function encodeKey(k)
	local tk = type(k)
	if tk == "string" or tk == "boolean" then return k end
	if tk == "number" and k == k and k ~= math.huge and k ~= -math.huge then return k end
	return nil
end

function encode(v, depth)
	local tv = type(v)
	if tv == "string" or tv == "boolean" then
		return v
	elseif tv == "number" then
		if v ~= v or v == math.huge or v == -math.huge then return nil end
		return v
	elseif tv ~= "table" or depth > MAX_DEPTH then
		return nil -- functions, Instances, userdata (Vector2, Color3 ...) are skipped
	end
	if next(v) == nil then
		return {}
	end
	if isArray(v) then
		local out, ok = {}, true
		for i = 1, #v do
			local e = encode(v[i], depth + 1)
			if e == nil then
				ok = false
				break
			end
			out[i] = e
		end
		if ok then return out end
	end
	local allStrings = true
	for k in v do
		if type(k) ~= "string" or k == "__kv" then
			allStrings = false
			break
		end
	end
	if allStrings then
		local out = {}
		for k, val in v do
			local e = encode(val, depth + 1)
			if e ~= nil then out[k] = e end
		end
		return out
	end
	local pairsList = {}
	for k, val in v do
		local ek, ev = encodeKey(k), encode(val, depth + 1)
		if ek ~= nil and ev ~= nil then
			table.insert(pairsList, { ek, ev })
		end
	end
	return { __kv = pairsList }
end

local function decode(v, depth)
	if type(v) ~= "table" then return v end
	if depth > MAX_DEPTH then return nil end
	local out = {}
	if type(v.__kv) == "table" then
		for _, pair in v.__kv do
			if type(pair) == "table" and pair[1] ~= nil and pair[2] ~= nil then
				out[pair[1]] = decode(pair[2], depth + 1)
			end
		end
		return out
	end
	for k, val in v do
		out[k] = decode(val, depth + 1)
	end
	return out
end

CaseState.encode = function(v) return encode(v, 0) end
CaseState.decode = function(v) return decode(v, 0) end

-- Plain, serialisable copy of this investigation (no Instances, no functions).
function CaseState:snapshot()
	local fields = {}
	for k, v in self do
		if type(k) == "string" and not NOT_SAVED[k] then
			local e = encode(v, 0)
			if e ~= nil then fields[k] = e end
		end
	end
	return { v = 1, caseId = self.case.id, fields = fields }
end

-- Puts a snapshot back. Returns true when it belonged to this case and was applied.
function CaseState:restore(data)
	if type(data) ~= "table" or type(data.fields) ~= "table" then return false end
	if data.caseId ~= nil and data.caseId ~= self.case.id then return false end
	for k, v in data.fields do
		if type(k) == "string" and not NOT_SAVED[k] then
			local current = self[k]
			local value = decode(v, 0)
			-- never replace a field with a value of another type (e.g. a table with a number)
			if value ~= nil and (current == nil or type(current) == type(value)) and type(current) ~= "function" then
				self[k] = value
			end
		end
	end
	-- keep the derived fields consistent
	local order, seen = {}, {}
	for _, id in self.foundOrder do
		if self.found[id] and not seen[id] and self.case.clues[id] then
			seen[id] = true
			table.insert(order, id)
		end
	end
	for id in self.found do
		if not seen[id] and self.case.clues[id] then table.insert(order, id) end
	end
	self.foundOrder = order
	local n = 0
	for _ in self.decoys do n += 1 end
	self.decoyCount = n
	self.day = math.clamp(math.floor(tonumber(self.day) or 1), 1, self.days)
	self.slot = math.clamp(math.floor(tonumber(self.slot) or 1), 1, #self.slots)
	self.kits = math.clamp(math.floor(tonumber(self.kits) or 0), 0, math.max(self.kitsMax, 0))
	self.hintsLeft = math.clamp(math.floor(tonumber(self.hintsLeft) or 0), 0, Config.HINTS)
	for _, k in { "safety", "justice", "trust" } do
		if type(self.meterBonus[k]) ~= "number" then self.meterBonus[k] = 0 end
	end
	return true
end

return CaseState
