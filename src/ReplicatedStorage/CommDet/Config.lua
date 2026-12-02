-- Comm-Det: global settings
local Config = {}

-- Design "stage" size. All UI is laid out in these coordinates and scaled with
-- UIScale, so it fits both computers and phones.
Config.STAGE = Vector2.new(960, 540)

-- Time (Case 01 defaults; a case can give its own Case.time): 3 days, each split into 4 parts.
-- Most actions cost one part.
Config.DAYS = 3
Config.SLOTS = { "Morning", "Afternoon", "Evening", "Night" }
Config.DAY_NAMES = { "Tuesday", "Wednesday", "Thursday" }

Config.TEST_KITS = 4      -- water test kits (default when a case has samplePoints but no Case.kits)
Config.HINTS = 3          -- hints available
Config.PHONE_TIMER = 25   -- seconds to answer a phone message

-- AI (Roblox TextGenerator): free interview questions + hint partner. Used only when the
-- server says TextGenerator works (published place / Team Test). false = always off.
Config.AI_ENABLED = true

-- Development: start straight on a screen (nil = normal start)
Config.DEBUG_START = nil

-- Debug menu (reset progress, jump to a hearing, AI and saving status). Open it with Ctrl+Shift+D
-- or the small "debug" button on the title screen. Only these players get it: anyone in Studio,
-- the experience's owner (or the owner of its group), and the user ids listed here.
Config.DEV_USER_IDS = {}

return Config
