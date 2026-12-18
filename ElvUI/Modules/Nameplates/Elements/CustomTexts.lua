local E, L, V, P, G = unpack(select(2, ...)); --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local NP = E:GetModule("NamePlates")
local LSM = E.Libs.LSM
local ElvUF = E.oUF

--Lua functions
local pairs, next, type, pcall = pairs, next, type, pcall
local tonumber, tostring, floor, ceil = tonumber, tostring, math.floor, math.ceil
local format, gsub, gmatch, match, sub = string.format, string.gsub, string.gmatch, string.match, string.sub
local tconcat = table.concat
local utf8lower = string.utf8lower
local utf8sub = string.utf8sub
--WoW API / Variables
local CreateFrame = CreateFrame
local GetGuildInfo = GetGuildInfo
local GetQuestDifficultyColor = GetQuestDifficultyColor
local GetThreatStatusColor = GetThreatStatusColor
local UnitClass = UnitClass
local UnitCreatureType = UnitCreatureType
local UnitDetailedThreatSituation = UnitDetailedThreatSituation
local UnitExists = UnitExists
local UnitHealth = UnitHealth
local UnitHealthMax = UnitHealthMax
local UnitIsAFK = UnitIsAFK
local UnitIsDND = UnitIsDND
local UnitIsDead = UnitIsDead
local UnitIsGhost = UnitIsGhost
local UnitIsPVP = UnitIsPVP
local UnitIsPlayer = UnitIsPlayer
local UnitLevel = UnitLevel
local UnitName = UnitName
local UnitPower = UnitPower
local UnitPowerMax = UnitPowerMax
local UnitPowerType = UnitPowerType
local UnitRace = UnitRace
local RAID_CLASS_COLORS = RAID_CLASS_COLORS
local CUSTOM_CLASS_COLORS = CUSTOM_CLASS_COLORS
local FACTION_BAR_COLORS = FACTION_BAR_COLORS
local DEAD = DEAD
local GHOST = GHOST or "Ghost"
local PVP = PVP

local function Hex(r, g, b)
	if type(r) == "table" then
		if r.r then
			r, g, b = r.r, r.g, r.b
		else
			r, g, b = r[1], r[2], r[3]
		end
	end
	if not r or not g or not b then return "|cffffffff" end
	if r < 0 then r = 0 elseif r > 1 then r = 1 end
	if g < 0 then g = 0 elseif g > 1 then g = 1 end
	if b < 0 then b = 0 elseif b > 1 then b = 1 end
	return format("|cff%02x%02x%02x", floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5))
end

local function AbbrevName(name)
	if not name or name == "" then return "" end
	local letters, lastWord = "", match(name, ".+%s(.+)$")
	if lastWord then
		for word in gmatch(name, ".-%s") do
			local firstLetter = utf8sub(gsub(word, "^[%s%p]*", ""), 1, 1)
			if firstLetter ~= utf8lower(firstLetter) then
				letters = format("%s%s. ", letters, firstLetter)
			end
		end
		return format("%s%s", letters, lastWord)
	end
	return name
end

local function ShortenString(str, numChars)
	if not str then return "" end
	if E.ShortenString then
		return E:ShortenString(str, numChars)
	end
	return utf8sub(str, 1, numChars)
end

local function GetPlateHealth(frame)
	local unit = frame.unit
	if unit and UnitExists(unit) then
		local cur = UnitHealth(unit)
		local maxVal = UnitHealthMax(unit)
		if maxVal and maxVal > 0 then
			return cur, maxVal
		end
	end

	local bar = frame.oldHealthBar or frame.Health
	if bar then
		local cur = bar:GetValue() or 0
		local _, maxVal = bar:GetMinMaxValues()
		if maxVal and maxVal > 0 then
			return cur, maxVal
		end
	end
	return 0, 1
end

local function GetPlateReactionColor(frame)
	local db = NP.db and NP.db.colors and NP.db.colors.reactions
	local reaction = frame.UnitReaction
	if db then
		if reaction == 4 then
			return db.neutral
		elseif reaction and reaction > 4 then
			if frame.UnitType == "FRIENDLY_PLAYER" then
				return db.friendlyPlayer
			end
			return db.good
		else
			return db.bad
		end
	end
	return (reaction and FACTION_BAR_COLORS and FACTION_BAR_COLORS[reaction]) or { r = 1, g = 1, b = 1 }
end

local function GetPlateClassColor(frame)
	local class = frame.UnitClass
	if not class and frame.unit and UnitExists(frame.unit) then
		_, class = UnitClass(frame.unit)
	end
	if class then
		return (CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[class]) or RAID_CLASS_COLORS[class]
	end
end

local function GetPlateClassification(frame)
	local isBoss = frame.BossIcon and frame.BossIcon:IsShown()
	local isElite = frame.EliteIcon and frame.EliteIcon:IsShown()
	if frame.unit and UnitExists(frame.unit) then
		local c = UnitClassification(frame.unit)
		if c == "worldboss" then return "Boss", "B"
		elseif c == "rareelite" then return "Rare Elite", "R+"
		elseif c == "elite" then return "Elite", "+"
		elseif c == "rare" then return "Rare", "R"
		end
	end
	if isBoss then
		return "Boss", "B"
	elseif isElite then
		return "Elite", "+"
	end
	return "", ""
end

local PlateTags = {
	-- Names
	["name"] = function(f) return f.UnitName or "" end,
	["name:veryshort"] = function(f) return ShortenString(f.UnitName or "", 5) end,
	["name:short"] = function(f) return ShortenString(f.UnitName or "", 10) end,
	["name:medium"] = function(f) return ShortenString(f.UnitName or "", 15) end,
	["name:long"] = function(f) return ShortenString(f.UnitName or "", 20) end,
	["name:abbrev"] = function(f) return AbbrevName(f.UnitName or "") end,
	["name:abbrev:veryshort"] = function(f) return ShortenString(AbbrevName(f.UnitName or ""), 5) end,
	["name:abbrev:short"] = function(f) return ShortenString(AbbrevName(f.UnitName or ""), 10) end,
	["name:abbrev:medium"] = function(f) return ShortenString(AbbrevName(f.UnitName or ""), 15) end,
	["name:abbrev:long"] = function(f) return ShortenString(AbbrevName(f.UnitName or ""), 20) end,
	["name:last"] = function(f)
		local n = f.UnitName or ""
		return match(n, "%S+$") or n
	end,

	-- Health
	["curhp"] = function(f)
		local cur = GetPlateHealth(f)
		return tostring(floor(cur + 0.5))
	end,
	["maxhp"] = function(f)
		local _, maxVal = GetPlateHealth(f)
		return tostring(floor(maxVal + 0.5))
	end,
	["perhp"] = function(f)
		local cur, maxVal = GetPlateHealth(f)
		if maxVal == 0 then return "0" end
		return tostring(floor(cur / maxVal * 100 + 0.5))
	end,
	["missinghp"] = function(f)
		local cur, maxVal = GetPlateHealth(f)
		local diff = maxVal - cur
		if diff > 0 then
			return tostring(floor(diff + 0.5))
		end
		return ""
	end,
	["health:current"] = function(f)
		local cur, maxVal = GetPlateHealth(f)
		return E:GetFormattedText("CURRENT", cur, maxVal)
	end,
	["health:max"] = function(f)
		local _, maxVal = GetPlateHealth(f)
		return E:ShortValue(maxVal)
	end,
	["health:percent"] = function(f)
		local cur, maxVal = GetPlateHealth(f)
		return E:GetFormattedText("PERCENT", cur, maxVal)
	end,
	["health:current-percent"] = function(f)
		local cur, maxVal = GetPlateHealth(f)
		return E:GetFormattedText("CURRENT_PERCENT", cur, maxVal)
	end,
	["health:current-max"] = function(f)
		local cur, maxVal = GetPlateHealth(f)
		return E:GetFormattedText("CURRENT_MAX", cur, maxVal)
	end,
	["health:current-max-percent"] = function(f)
		local cur, maxVal = GetPlateHealth(f)
		return E:GetFormattedText("CURRENT_MAX_PERCENT", cur, maxVal)
	end,
	["health:deficit"] = function(f)
		local cur, maxVal = GetPlateHealth(f)
		return E:GetFormattedText("DEFICIT", cur, maxVal)
	end,
	["health:current:shortvalue"] = function(f)
		local cur = GetPlateHealth(f)
		return E:ShortValue(cur)
	end,
	["health:max:shortvalue"] = function(f)
		local _, maxVal = GetPlateHealth(f)
		return E:ShortValue(maxVal)
	end,
	["health:current-percent:shortvalue"] = function(f)
		local cur, maxVal = GetPlateHealth(f)
		if cur == maxVal then
			return E:ShortValue(cur)
		end
		return format("%s - %d%%", E:ShortValue(cur), floor(cur / maxVal * 100 + 0.5))
	end,
	["health:current-max:shortvalue"] = function(f)
		local cur, maxVal = GetPlateHealth(f)
		if cur == maxVal then
			return E:ShortValue(cur)
		end
		return format("%s - %s", E:ShortValue(cur), E:ShortValue(maxVal))
	end,
	["health:current-max-percent:shortvalue"] = function(f)
		local cur, maxVal = GetPlateHealth(f)
		if cur == maxVal then
			return E:ShortValue(cur)
		end
		return format("%s - %s | %d%%", E:ShortValue(cur), E:ShortValue(maxVal), floor(cur / maxVal * 100 + 0.5))
	end,
	["health:deficit:shortvalue"] = function(f)
		local cur, maxVal = GetPlateHealth(f)
		local diff = maxVal - cur
		if diff > 0 then
			return "-" .. E:ShortValue(diff)
		end
		return ""
	end,

	-- Colors
	["namecolor"] = function(f)
		if f.UnitType == "FRIENDLY_PLAYER" or f.UnitType == "ENEMY_PLAYER" then
			local cc = GetPlateClassColor(f)
			if cc then return Hex(cc) end
		end
		return Hex(GetPlateReactionColor(f))
	end,
	["classcolor"] = function(f)
		local cc = GetPlateClassColor(f)
		if cc then return Hex(cc) end
		return "|cffffffff"
	end,
	["reactioncolor"] = function(f)
		return Hex(GetPlateReactionColor(f))
	end,
	["difficultycolor"] = function(f)
		local lvl, r, g, b = NP:UnitLevel(f)
		if r and g and b then
			return Hex(r, g, b)
		end
		if type(lvl) == "number" then
			return Hex(GetQuestDifficultyColor(lvl))
		end
		return "|cffff0000"
	end,
	["healthcolor"] = function(f)
		local cur, maxVal = GetPlateHealth(f)
		if ElvUF and ElvUF.ColorGradient then
			local r, g, b = ElvUF.ColorGradient(cur, maxVal, 0.69, 0.31, 0.31, 0.65, 0.63, 0.35, 0.33, 0.59, 0.33)
			return Hex(r, g, b)
		end
		return "|cffffffff"
	end,
	["threatcolor"] = function(f)
		local status = f.ThreatStatus
		if f.unit and UnitExists(f.unit) then
			local _, unitStatus = UnitDetailedThreatSituation("player", f.unit)
			if unitStatus then status = unitStatus end
		end
		if status and GetThreatStatusColor then
			return Hex(GetThreatStatusColor(status))
		end
		return ""
	end,

	-- Level & classification
	["level"] = function(f)
		local lvl = NP:UnitLevel(f)
		return lvl and tostring(lvl) or "??"
	end,
	["smartlevel"] = function(f)
		local lvl = NP:UnitLevel(f)
		if lvl == "??" then return "??" end
		if tonumber(lvl) == E.mylevel then return "" end
		return lvl and tostring(lvl) or ""
	end,
	["classification"] = function(f)
		local full = GetPlateClassification(f)
		return full
	end,
	["shortclassification"] = function(f)
		local _, short = GetPlateClassification(f)
		return short
	end,
	["plus"] = function(f)
		local _, short = GetPlateClassification(f)
		return (short == "+" or short == "R+") and "+" or ""
	end,

	-- Threat
	["threat:percent"] = function(f)
		if f.unit and UnitExists(f.unit) then
			local _, _, percent = UnitDetailedThreatSituation("player", f.unit)
			if percent and percent > 0 then
				return format("%.0f%%", percent)
			end
		elseif f.ThreatStatus then
			if f.ThreatStatus == 3 then return "100%"
			elseif f.ThreatStatus == 2 then return "99%"
			elseif f.ThreatStatus == 1 then return "80%"
			end
		end
		return ""
	end,
	["threat:current"] = function(f)
		if f.unit and UnitExists(f.unit) then
			local _, _, _, _, threatvalue = UnitDetailedThreatSituation("player", f.unit)
			if threatvalue and threatvalue > 0 then
				return E:ShortValue(threatvalue / 100)
			end
		end
		return ""
	end,

	-- Cast
	["cast:name"] = function(f)
		if f.CastBar and f.CastBar:IsShown() and f.CastBar.spellName then
			return f.CastBar.spellName
		end
		return ""
	end,

	-- Unit-backed info (available on target / mouseover / group / raid / arena)
	["target"] = function(f)
		if f.unit and UnitExists(f.unit .. "target") then
			return UnitName(f.unit .. "target") or ""
		end
		return ""
	end,
	["guild"] = function(f)
		if f.unit and UnitExists(f.unit) then
			return GetGuildInfo(f.unit) or ""
		end
		return ""
	end,
	["guild:brackets"] = function(f)
		if f.unit and UnitExists(f.unit) then
			local g = GetGuildInfo(f.unit)
			if g then return format("<%s>", g) end
		end
		return ""
	end,
	["class"] = function(f)
		if f.unit and UnitExists(f.unit) then
			return UnitClass(f.unit) or ""
		end
		return f.UnitClass or ""
	end,
	["race"] = function(f)
		if f.unit and UnitExists(f.unit) then
			return UnitRace(f.unit) or ""
		end
		return ""
	end,
	["creature"] = function(f)
		if f.unit and UnitExists(f.unit) then
			return UnitCreatureType(f.unit) or ""
		end
		return ""
	end,
	["curpp"] = function(f)
		if f.unit and UnitExists(f.unit) then
			local p = UnitPower(f.unit)
			return p > 0 and tostring(p) or ""
		end
		return ""
	end,
	["maxpp"] = function(f)
		if f.unit and UnitExists(f.unit) then
			local m = UnitPowerMax(f.unit)
			return m > 0 and tostring(m) or ""
		end
		return ""
	end,
	["perpp"] = function(f)
		if f.unit and UnitExists(f.unit) then
			local m = UnitPowerMax(f.unit)
			if m and m > 0 then
				return tostring(floor(UnitPower(f.unit) / m * 100 + 0.5))
			end
		end
		return ""
	end,
	["power:current"] = function(f)
		if f.unit and UnitExists(f.unit) then
			local cur, maxVal = UnitPower(f.unit), UnitPowerMax(f.unit)
			if maxVal and maxVal > 0 then
				return E:GetFormattedText("CURRENT", cur, maxVal)
			end
		end
		return ""
	end,
	["power:percent"] = function(f)
		if f.unit and UnitExists(f.unit) then
			local cur, maxVal = UnitPower(f.unit), UnitPowerMax(f.unit)
			if maxVal and maxVal > 0 then
				return E:GetFormattedText("PERCENT", cur, maxVal)
			end
		end
		return ""
	end,
	["power:current-percent"] = function(f)
		if f.unit and UnitExists(f.unit) then
			local cur, maxVal = UnitPower(f.unit), UnitPowerMax(f.unit)
			if maxVal and maxVal > 0 then
				return E:GetFormattedText("CURRENT_PERCENT", cur, maxVal)
			end
		end
		return ""
	end,
	["powercolor"] = function(f)
		if f.unit and UnitExists(f.unit) then
			local pType, pToken = UnitPowerType(f.unit)
			local color = ElvUF and ElvUF.colors and ElvUF.colors.power and (ElvUF.colors.power[pToken] or ElvUF.colors.power[pType])
			if color then return Hex(color) end
		end
		return "|cffffffff"
	end,
	["status"] = function(f)
		if f.unit and UnitExists(f.unit) then
			if UnitIsDead(f.unit) then return DEAD
			elseif UnitIsGhost(f.unit) then return GHOST
			elseif UnitIsAFK(f.unit) then return "AFK"
			elseif UnitIsDND(f.unit) then return "DND"
			end
		end
		return ""
	end,
	["pvp"] = function(f)
		if f.unit and UnitExists(f.unit) and UnitIsPVP(f.unit) then
			return PVP
		end
		return ""
	end,
}

-- Compiled tag pattern cache for high-FPS updates
local compiledCache = {}

local function ParseSingleTag(rawTag)
	-- Support oUF prefix/suffix syntax: [prefix>tag<suffix] and tag(arg)
	local prefix, body, suffix = match(rawTag, "^([^>]-)>(.-)<([^<]-)$")
	if not body then
		prefix, body = match(rawTag, "^([^>]-)>(.+)$")
	end
	if not body then
		body, suffix = match(rawTag, "^(.-)<([^<]-)$")
	end
	body = body or rawTag

	local tagName, tagArgs = match(body, "^([^(]+)%((.*)%)$")
	tagName = tagName or body

	return {
		isTag = true,
		tagName = tagName,
		tagArgs = tagArgs,
		prefix = prefix or "",
		suffix = suffix or "",
	}
end

local function CompileTagFormat(tagFormat)
	local cached = compiledCache[tagFormat]
	if cached then return cached end

	local tokens = {}
	local pos = 1
	local len = #tagFormat
	while pos <= len do
		local openPos = string.find(tagFormat, "[", pos, true)
		if not openPos then
			tokens[#tokens + 1] = { isTag = false, text = sub(tagFormat, pos) }
			break
		end
		if openPos > pos then
			tokens[#tokens + 1] = { isTag = false, text = sub(tagFormat, pos, openPos - 1) }
		end
		local closePos = string.find(tagFormat, "]", openPos + 1, true)
		if not closePos then
			tokens[#tokens + 1] = { isTag = false, text = sub(tagFormat, openPos) }
			break
		end
		local rawTag = sub(tagFormat, openPos + 1, closePos - 1)
		tokens[#tokens + 1] = ParseSingleTag(rawTag)
		pos = closePos + 1
	end

	compiledCache[tagFormat] = tokens
	return tokens
end

local evalBuf = {}
function NP:EvaluateTagString(frame, tagFormat)
	if not tagFormat or tagFormat == "" then return "" end

	local tokens = CompileTagFormat(tagFormat)
	local count = 0
	local oUFMethods = ElvUF and ElvUF.Tags and ElvUF.Tags.Methods

	for i = 1, #tokens do
		local tok = tokens[i]
		if not tok.isTag then
			count = count + 1
			evalBuf[count] = tok.text
		else
			local val
			local plateFn = PlateTags[tok.tagName]
			if plateFn then
				val = plateFn(frame, tok.tagArgs)
			elseif oUFMethods and oUFMethods[tok.tagName] and frame.unit and UnitExists(frame.unit) then
				local ok, res = pcall(oUFMethods[tok.tagName], frame.unit, frame.unit, tok.tagArgs)
				if ok and res ~= nil then
					val = tostring(res)
				end
			end

			if val and val ~= "" then
				if tok.prefix ~= "" then
					count = count + 1
					evalBuf[count] = tok.prefix
				end
				count = count + 1
				evalBuf[count] = val
				if tok.suffix ~= "" then
					count = count + 1
					evalBuf[count] = tok.suffix
				end
			end
		end
	end

	if count == 0 then return "" end
	return tconcat(evalBuf, "", 1, count)
end

function NP:Construct_CustomTexts(frame)
	frame.customTexts = frame.customTexts or {}
end

function NP:Configure_CustomTexts(frame)
	if not frame or not frame.UnitType then return end
	local unitDB = self.db and self.db.units and self.db.units[frame.UnitType]
	local customDB = unitDB and unitDB.customTexts

	frame.customTexts = frame.customTexts or {}

	-- Hide/clean removed custom texts
	for objectName, fs in pairs(frame.customTexts) do
		if not (customDB and customDB[objectName]) then
			fs:SetText("")
			fs:Hide()
		end
	end

	if not customDB then
		frame.hasActiveCustomTexts = nil
		return
	end

	local hasActive = false
	for objectName, objectDB in pairs(customDB) do
		local fs = frame.customTexts[objectName]
		if not fs then
			fs = frame:CreateFontString(nil, "OVERLAY")
			frame.customTexts[objectName] = fs
		end

		if objectDB.enable == nil then
			objectDB.enable = true
		end

		local anchorKey = objectDB.attachTextTo or "Health"
		local anchor = (anchorKey == "Health" and frame.Health)
			or (anchorKey == "CastBar" and frame.CastBar)
			or frame

		local parent = (anchor == frame.Health and frame.Health:IsShown() and frame.Health) or frame
		if fs:GetParent() ~= parent then
			fs:SetParent(parent)
		end

		fs:FontTemplate(
			LSM:Fetch("font", objectDB.font or self.db.font),
			objectDB.size or self.db.fontSize or 11,
			objectDB.fontOutline or self.db.fontOutline or "OUTLINE"
		)
		fs:SetJustifyH(objectDB.justifyH or "CENTER")
		fs:ClearAllPoints()
		fs:Point(
			objectDB.justifyH or "CENTER",
			anchor,
			objectDB.justifyH or "CENTER",
			objectDB.xOffset or 0,
			objectDB.yOffset or 0
		)

		if objectDB.enable and objectDB.text_format and objectDB.text_format ~= "" then
			fs._tagFormat = objectDB.text_format
			fs._enabled = true
			fs:Show()
			hasActive = true
		else
			fs._tagFormat = nil
			fs._enabled = nil
			fs:SetText("")
			fs:Hide()
		end
	end

	frame.hasActiveCustomTexts = hasActive or nil
end

function NP:Update_CustomTexts(frame)
	if not frame or not frame.hasActiveCustomTexts or not frame.customTexts then return end

	for _, fs in pairs(frame.customTexts) do
		if fs._enabled and fs._tagFormat then
			local text = self:EvaluateTagString(frame, fs._tagFormat)
			if fs._lastText ~= text then
				fs._lastText = text
				fs:SetText(text)
			end
		end
	end
end

function NP:Hide_CustomTexts(frame)
	if not frame or not frame.customTexts then return end
	for _, fs in pairs(frame.customTexts) do
		fs._lastText = nil
		fs:SetText("")
		fs:Hide()
	end
end

-- Lightweight periodic updater (0.2s) for live dynamic tags (target-of-target, power, oUF custom tags)
local customTextUpdater = CreateFrame("Frame")
local ctElapsed = 0
customTextUpdater:SetScript("OnUpdate", function(_, dt)
	ctElapsed = ctElapsed + dt
	if ctElapsed < 0.2 then return end
	ctElapsed = 0

	if not NP.VisiblePlates then return end
	for frame in pairs(NP.VisiblePlates) do
		if frame.hasActiveCustomTexts then
			NP:Update_CustomTexts(frame)
		end
	end
end)
