local E, L, V, P, G = unpack(ElvUI)
local UF = E:GetModule('UnitFrames')
local ElvUF = E.oUF or oUF or ElvUF

-- =========================================================
-- 1. Функция обновления рамок ElvUI
-- =========================================================
local function RefreshElvUIParagonFrames()
	if UF and UF.Update_AllFrames then
		UF:Update_AllFrames()
	end
end

-- =========================================================
-- 2. Получение данных Paragon
-- =========================================================
local function GetRawParagonLevel(unit)
	if not unit or not UnitIsPlayer(unit) then return nil end

	if not UnitIsUnit(unit, "player") and ParagonTarget and type(ParagonTarget.Request) == "function" then
		local name = UnitName(unit)
		if name and name ~= "" then
			ParagonTarget.Request(name)
		end
	end

	local level
	if ParagonTarget and type(ParagonTarget.LevelOf) == "function" then
		level = ParagonTarget.LevelOf(unit)
	end

	if not level and UnitIsUnit(unit, "player") then
		if ParagonCore and ParagonCore.serverData and ParagonCore.serverData.level then
			level = ParagonCore.serverData.level
		elseif _G.serverData and _G.serverData.level then
			level = _G.serverData.level
		end
	end

	return tonumber(level)
end

local function GetParagonXPData()
	if ParagonXPBarText and ParagonXPBarText.GetText then
		local text = ParagonXPBarText:GetText()
		if text then
			local curStr, maxStr = string.match(text, "(%d[%d%s]*)%s*/%s*(%d[%d%s]*)")
			if curStr and maxStr then
				local cur = tonumber((curStr:gsub("%s+", "")))
				local max = tonumber((maxStr:gsub("%s+", "")))
				if cur and max and max > 0 then
					return cur, max, (cur / max) * 100
				end
			end
		end
	end
	return nil, nil, nil
end

-- =========================================================
-- 3. Функции тегов
-- =========================================================
local function TagParagonLevel(unit)
	local lvl = GetRawParagonLevel(unit)
	return (lvl and lvl > 0) and tostring(lvl) or ""
end

local function TagParagonColorLevel(unit)
	local lvl = GetRawParagonLevel(unit)
	return (lvl and lvl > 0) and string.format("|cff00a8ff%d|r", lvl) or ""
end

local function TagParagonShort(unit)
	local lvl = GetRawParagonLevel(unit)
	return (lvl and lvl > 0) and string.format("P: %d", lvl) or ""
end

local function TagParagonXP(unit)
	if not UnitIsUnit(unit, "player") then return "" end
	local cur, max = GetParagonXPData()
	if cur and max then
		return string.format("%d / %d", cur, max)
	end
	return ""
end

local function TagParagonPercent(unit)
	if not UnitIsUnit(unit, "player") then return "" end
	local _, _, pct = GetParagonXPData()
	if pct then
		return string.format("%.1f%%", pct)
	end
	return ""
end

-- =========================================================
-- 4. Регистрация тегов в ElvUI
-- =========================================================
local events = 'PLAYER_TARGET_CHANGED UNIT_NAME_UPDATE PLAYER_ENTERING_WORLD'

local tagsToRegister = {
	['paragon:level'] = TagParagonLevel,
	['paragon:color-level'] = TagParagonColorLevel,
	['paragon:short'] = TagParagonShort,
	['paragon:xp'] = TagParagonXP,
	['paragon:percent'] = TagParagonPercent,
}

for tagName, tagFunc in pairs(tagsToRegister) do
	if E.AddTag then
		E:AddTag(tagName, events, tagFunc)
	elseif ElvUF and ElvUF.Tags then
		ElvUF.Tags.Methods[tagName] = tagFunc
		ElvUF.Tags.Events[tagName] = events
	end
end

-- =========================================================
-- 5. Глобальные колбэки для сервера
-- =========================================================
function XPerl_RefreshPlayerParagonLevel(level)
	RefreshElvUIParagonFrames()
end

function XPerl_RefreshTargetParagonLevel(level)
	RefreshElvUIParagonFrames()
end

-- =========================================================
-- 6. Подписка на обновления
-- =========================================================
local listener = CreateFrame("Frame")
listener:RegisterEvent("PLAYER_ENTERING_WORLD")
listener:SetScript("OnEvent", function(self)
	if ParagonCore and type(ParagonCore.On) == "function" and not self.subscribed then
		self.subscribed = true
		ParagonCore.On("level", RefreshElvUIParagonFrames)
		ParagonCore.On("xp", RefreshElvUIParagonFrames)
		ParagonCore.On("data", RefreshElvUIParagonFrames)
	end

	if ParagonTarget and not self.hooked then
		self.hooked = true
		if type(ParagonTarget.OnBroadcast) == "function" then
			hooksecurefunc(ParagonTarget, "OnBroadcast", RefreshElvUIParagonFrames)
		end
		if type(ParagonTarget.OnTargetLevel) == "function" then
			hooksecurefunc(ParagonTarget, "OnTargetLevel", RefreshElvUIParagonFrames)
		end
	end
end)

-- =========================================================
-- 7. Внедрение информации Paragon с интерактивными полями для копирования
-- =========================================================
local function InjectIntoLevelTab()
	if not E.Options or not E.Options.args or not E.Options.args.tagGroup or not E.Options.args.tagGroup.args then return end
	local tagGroup = E.Options.args.tagGroup.args
	if not tagGroup.Level or not tagGroup.Level.args then return end
	if tagGroup.Level.args.paragonHeader then return end

	local levelArgs = tagGroup.Level.args

	levelArgs.paragonHeader = {
		order = 100,
		type = 'header',
		name = 'Теги проекта Paragon',
	}

	-- 1. [paragon:level]
	levelArgs.descLevel = {
		order = 101,
		type = 'description',
		name = '|cffffd100Отображает числовой уровень Paragon персонажа или цели:|r',
	}
	levelArgs.tagLevel = {
		order = 102,
		type = 'input',
		name = '',
		width = 'full',
		get = function() return "[paragon:level]" end,
		set = function() end,
	}

	-- 2. [paragon:color-level]
	levelArgs.descColorLevel = {
		order = 103,
		type = 'description',
		name = '|cffffd100Отображает уровень Paragon красивым голубым цветом:|r',
	}
	levelArgs.tagColorLevel = {
		order = 104,
		type = 'input',
		name = '',
		width = 'full',
		get = function() return "[paragon:color-level]" end,
		set = function() end,
	}

	-- 3. [paragon:short]
	levelArgs.descShort = {
		order = 105,
		type = 'description',
		name = '|cffffd100Отображает уровень с префиксом (например: P: 108):|r',
	}
	levelArgs.tagShort = {
		order = 106,
		type = 'input',
		name = '',
		width = 'full',
		get = function() return "[paragon:short]" end,
		set = function() end,
	}

	-- 4. [paragon:xp]
	levelArgs.descXP = {
		order = 107,
		type = 'description',
		name = '|cffffd100Отображает текущий и максимальный опыт Paragon (только для своего персонажа):|r',
	}
	levelArgs.tagXP = {
		order = 108,
		type = 'input',
		name = '',
		width = 'full',
		get = function() return "[paragon:xp]" end,
		set = function() end,
	}

	-- 5. [paragon:percent]
	levelArgs.descPercent = {
		order = 109,
		type = 'description',
		name = '|cffffd100Отображает процент опыта Paragon до следующего уровня (только для своего персонажа):|r',
	}
	levelArgs.tagPercent = {
		order = 110,
		type = 'input',
		name = '',
		width = 'full',
		get = function() return "[paragon:percent]" end,
		set = function() end,
	}

	local Registry = LibStub and LibStub("AceConfigRegistry-3.0", true)
	if Registry then
		Registry:NotifyChange("ElvUI")
	end
end

local configListener = CreateFrame("Frame")
configListener:RegisterEvent("ADDON_LOADED")
configListener:SetScript("OnEvent", function(self, event, addonName)
	if addonName == "ElvUI_OptionsUI" or addonName == "ElvUI_Config" then
		InjectIntoLevelTab()
	end
end)

if IsAddOnLoaded("ElvUI_OptionsUI") or IsAddOnLoaded("ElvUI_Config") then
	InjectIntoLevelTab()
end