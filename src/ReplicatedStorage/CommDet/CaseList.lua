-- Comm-Det: the list of cases, in the order they appear on the case-select screen.
-- module = ModuleScript name in Cases/. unlockAfter = case id that is recommended first
-- (shown as a note only; every case can be started from the beginning, see LOCKED below).
local CaseList = {
	{ module = "MurkyWater" },
	{ module = "FakeRecycling", unlockAfter = "murky_water" },
}

-- true = a case with unlockAfter cannot be started until that case is solved
CaseList.LOCKED = false

-- Loads every case module that exists. Missing or broken modules are skipped.
-- Returns { { module = "MurkyWater", instance = ModuleScript, case = Case, entry = entry, index = n }, ... }
function CaseList.load(casesFolder)
	local out = {}
	if not casesFolder then return out end
	for i, entry in ipairs(CaseList) do
		local inst = casesFolder:FindFirstChild(entry.module)
		if inst and inst:IsA("ModuleScript") then
			local ok, case = pcall(require, inst)
			if ok and type(case) == "table" and type(case.id) == "string" then
				table.insert(out, { module = entry.module, instance = inst, case = case, entry = entry, index = i })
			else
				warn("[CommDet] case module " .. entry.module .. " could not be loaded: " .. tostring(case))
			end
		end
	end
	return out
end

-- Number of cases in the list (including ones whose module is not there yet)
function CaseList.count()
	return #CaseList
end

return CaseList
