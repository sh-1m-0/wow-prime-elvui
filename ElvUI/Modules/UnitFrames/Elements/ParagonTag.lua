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
	if E.UpdateParagonBadge then
		E:UpdateParagonBadge()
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

local function TagParagonSmartLevel(unit)
	local pLvl = GetRawParagonLevel(unit)
	if pLvl and pLvl > 0 then
		return tostring(pLvl)
	end
	local level = UnitLevel(unit)
	if level and level > 0 then
		return tostring(level)
	elseif level then
		return "??"
	end
	return ""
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
local events = 'PLAYER_TARGET_CHANGED UNIT_NAME_UPDATE PLAYER_ENTERING_WORLD UNIT_LEVEL PLAYER_LEVEL_UP'

local tagsToRegister = {
	['paragon:level'] = TagParagonLevel,
	['paragon:smartlevel'] = TagParagonSmartLevel,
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

	-- 6. [paragon:smartlevel]
	levelArgs.descSmartLevel = {
		order = 111,
		type = 'description',
		name = '|cffffd100Отображает уровень Paragon, а если его нет — обычный уровень юнита:|r',
	}
	levelArgs.tagSmartLevel = {
		order = 112,
		type = 'input',
		name = '',
		width = 'full',
		get = function() return "[paragon:smartlevel]" end,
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

-- =========================================================
-- 8. Интерактивное наведение и клик прямо по тегу Paragon на рамке игрока
-- =========================================================
local isRu = GetLocale() == "ruRU"

local function PluralRuLevel(n)
	local m100 = n % 100
	if m100 >= 11 and m100 <= 14 then return "уровней" end
	local m10 = n % 10
	if m10 == 1 then return "уровень" end
	if m10 >= 2 and m10 <= 4 then return "уровня" end
	return "уровней"
end

local function FormatBonusPct(val)
	if val == math.floor(val) then
		return string.format("+%d%%", val)
	end
	local s = string.format("+%.1f%%", val)
	return isRu and (s:gsub("%.", ",")) or s
end

local function GetParagonFreePoints()
	local sd = (ParagonCore and ParagonCore.serverData) or _G.serverData
	if type(sd) == "table" then
		local pts = sd.points or sd.freePoints or sd.unspentPoints or sd.availablePoints
		if type(pts) == "number" and pts > 0 then
			return pts
		end
	end
	return 0
end

local function GetParagonTierInfo(lvl)
	if lvl >= 1000 then
		return isRu and "Золотая" or "Gold", nil, nil
	elseif lvl >= 500 then
		return isRu and "Серебряная" or "Silver", isRu and "Золотая" or "Gold", 1000
	elseif lvl >= 100 then
		return isRu and "Бронзовая" or "Bronze", isRu and "Серебряная" or "Silver", 500
	else
		return isRu and "Обычная" or "Standard", isRu and "Бронзовая" or "Bronze", 100
	end
end

local function ToggleParagonWindow()
	if _G.ParagonUI and type(_G.ParagonUI.Toggle) == "function" then
		_G.ParagonUI.Toggle()
	elseif _G.ParagonMenuFrame then
		if _G.ParagonMenuFrame:IsShown() then
			_G.ParagonMenuFrame:Hide()
		else
			_G.ParagonMenuFrame:Show()
		end
	elseif _G.SlashCmdList and _G.SlashCmdList["PARAGON"] then
		_G.SlashCmdList["PARAGON"]("")
	end
end

local function ShowParagonTagTooltip(self)
	local lvl = GetRawParagonLevel("player") or 0
	local freePts = GetParagonFreePoints()
	local bonus = math.min(25, math.floor(lvl / 100) * 2.5)
	local curFrame, nextFrame, nextFrameLvl = GetParagonTierInfo(lvl)

	GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
	GameTooltip:ClearLines()

	if isRu then
		GameTooltip:AddLine(string.format("Уровень Paragon: %d", lvl), 0.2, 0.68, 1.0)
		GameTooltip:AddLine("Меню Paragon есть и в окне персонажа: «Бонусы -> Paragon».", 0.75, 0.75, 0.75, true)
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(string.format("Бонус уровня Paragon: %s", FormatBonusPct(bonus)), 0.1, 1.0, 0.1)
		GameTooltip:AddLine("к силе, ловкости, выносливости, интеллекту и духу (к итоговым значениям), к силе заклинаний и силе исцеления", 1.0, 0.82, 0.0, true)

		if lvl < 1000 then
			local nextTier = (math.floor(lvl / 100) + 1) * 100
			local nextBonus = math.min(25, (nextTier / 100) * 2.5)
			local rem = nextTier - lvl
			GameTooltip:AddLine(string.format("До %s: ещё %d %s (уровень %d)", FormatBonusPct(nextBonus), rem, PluralRuLevel(rem), nextTier), 0.9, 0.9, 0.9)
		end
		GameTooltip:AddLine("Каждые 100 уровней: +2,5%, максимум +25% на уровне 1 000.", 0.65, 0.65, 0.65, true)

		GameTooltip:AddLine(string.format("|cffffffffРамка портрета:|r %s", curFrame), 0.85, 0.85, 0.85)
		if nextFrame and nextFrameLvl then
			local remF = nextFrameLvl - lvl
			local lvlStr = nextFrameLvl == 1000 and "1 000" or tostring(nextFrameLvl)
			GameTooltip:AddLine(string.format("Следующая: |cffffffff%s|r на уровне %s (ещё %d)", nextFrame, lvlStr, remF), 0.75, 0.75, 0.75)
		end

		if freePts > 0 then
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine(string.format("Свободно очков: %d", freePts), 0.2, 1.0, 0.2)
		end

		GameTooltip:AddLine(" ")
		GameTooltip:AddLine("ЛКМ — открыть окно Paragon", 0.2, 0.85, 1.0)
	else
		GameTooltip:AddLine(string.format("Paragon Level: %d", lvl), 0.2, 0.68, 1.0)
		GameTooltip:AddLine("Paragon menu is also in the Character window: Bonuses -> Paragon.", 0.75, 0.75, 0.75, true)
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(string.format("Paragon Level Bonus: %s", FormatBonusPct(bonus)), 0.1, 1.0, 0.1)
		GameTooltip:AddLine("to Strength, Agility, Stamina, Intellect, Spirit (total values), Spell Power and Healing", 1.0, 0.82, 0.0, true)

		if lvl < 1000 then
			local nextTier = (math.floor(lvl / 100) + 1) * 100
			local nextBonus = math.min(25, (nextTier / 100) * 2.5)
			local rem = nextTier - lvl
			GameTooltip:AddLine(string.format("Next %s: %d more levels (level %d)", FormatBonusPct(nextBonus), rem, nextTier), 0.9, 0.9, 0.9)
		end
		GameTooltip:AddLine("Every 100 levels: +2.5%, max +25% at level 1,000.", 0.65, 0.65, 0.65, true)
		GameTooltip:AddLine(string.format("|cffffffffPortrait Frame:|r %s", curFrame), 0.85, 0.85, 0.85)
		if nextFrame and nextFrameLvl then
			GameTooltip:AddLine(string.format("Next: |cffffffff%s|r at level %d (%d left)", nextFrame, nextFrameLvl, nextFrameLvl - lvl), 0.75, 0.75, 0.75)
		end
		if freePts > 0 then
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine(string.format("Unspent points: %d", freePts), 0.2, 1.0, 0.2)
		end
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine("Left-Click to open Paragon window", 0.2, 0.85, 1.0)
	end

	GameTooltip:Show()
end

local tagHitboxes = {}

local function SyncHitboxGeometry(fs, btn)
	if not fs or not btn then return end
	local text = fs:GetText()
	local lvl = GetRawParagonLevel("player")
	local hasParagonUI = (_G.ParagonUI and type(_G.ParagonUI.Toggle) == "function") or _G.ParagonMenuFrame ~= nil
	local hasParagon = (lvl and lvl > 0) or ((UnitLevel("player") or 0) >= 80 and hasParagonUI)

	if not fs._elvHasParagonTag or not hasParagon or not fs:IsShown() or not text or text == "" then
		btn:Hide()
		return
	end

	local sw = math.max(18, math.ceil((fs:GetStringWidth() or 18) + 6))
	local sh = math.max(14, math.ceil((fs:GetStringHeight() or 14) + 4))
	local justify = (fs.GetJustifyH and fs:GetJustifyH()) or "CENTER"

	btn:ClearAllPoints()
	if justify == "LEFT" then
		btn:SetPoint("LEFT", fs, "LEFT", -2, 0)
	elseif justify == "RIGHT" then
		btn:SetPoint("RIGHT", fs, "RIGHT", 2, 0)
	else
		btn:SetPoint("CENTER", fs, "CENTER", 0, 0)
	end
	btn:SetSize(sw, sh)
	btn:Show()
end

local function EnsureTagHitbox(playerFrame, fs)
	if not playerFrame or not fs then return end
	local btn = tagHitboxes[fs]
	if not btn then
		btn = CreateFrame("Button", nil, playerFrame)
		btn:SetFrameLevel(playerFrame:GetFrameLevel() + 15)
		btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		btn:SetScript("OnEnter", ShowParagonTagTooltip)
		btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
		btn:SetScript("OnClick", function(_, mouseButton)
			if mouseButton == "RightButton" then
				if not InCombatLockdown() and _G.ToggleDropDownMenu and _G.PlayerFrameDropDown then
					_G.ToggleDropDownMenu(1, nil, _G.PlayerFrameDropDown, "cursor")
				end
			else
				ToggleParagonWindow()
			end
		end)
		tagHitboxes[fs] = btn
	end
	SyncHitboxGeometry(fs, btn)
end

local function HookPlayerTagging(playerFrame)
	if not playerFrame or playerFrame._elvParagonTagHooked then return end
	playerFrame._elvParagonTagHooked = true

	if type(playerFrame.Tag) == "function" then
		hooksecurefunc(playerFrame, "Tag", function(self, fs, tagstr)
			if not fs then return end
			fs._elvHasParagonTag = (type(tagstr) == "string" and tagstr:find("paragon:", 1, true) ~= nil)
			if fs._elvHasParagonTag then
				EnsureTagHitbox(self, fs)
				if E.Delay then
					E:Delay(0.1, function()
						if tagHitboxes[fs] then SyncHitboxGeometry(fs, tagHitboxes[fs]) end
					end)
				end
			elseif tagHitboxes[fs] then
				tagHitboxes[fs]:Hide()
			end
		end)
	end

	if type(playerFrame.Untag) == "function" then
		hooksecurefunc(playerFrame, "Untag", function(_, fs)
			if not fs then return end
			fs._elvHasParagonTag = false
			if tagHitboxes[fs] then
				tagHitboxes[fs]:Hide()
			end
		end)
	end
end

function E:UpdateParagonBadge()
	local playerFrame = _G.ElvUF_Player
	if not playerFrame then return end

	HookPlayerTagging(playerFrame)

	local db = E.db and E.db.unitframe and E.db.unitframe.units and E.db.unitframe.units.player
	if db then
		local function checkFS(fs, fmt)
			if not fs then return end
			local has = (type(fmt) == "string" and fmt:find("paragon:", 1, true) ~= nil)
			if has or fs._elvHasParagonTag then
				fs._elvHasParagonTag = has
				if has then
					EnsureTagHitbox(playerFrame, fs)
				elseif tagHitboxes[fs] then
					tagHitboxes[fs]:Hide()
				end
			end
		end

		if playerFrame.Name and db.name then
			checkFS(playerFrame.Name, db.name.text_format)
		end
		if playerFrame.Health and playerFrame.Health.value and db.health then
			checkFS(playerFrame.Health.value, db.health.text_format)
		end
		if playerFrame.Power and playerFrame.Power.value and db.power then
			checkFS(playerFrame.Power.value, db.power.text_format)
		end
		if playerFrame.customTexts and db.customTexts then
			for textName, fs in pairs(playerFrame.customTexts) do
				local cfg = db.customTexts[textName]
				checkFS(fs, cfg and cfg.text_format)
			end
		end
	end

	for fs, btn in pairs(tagHitboxes) do
		SyncHitboxGeometry(fs, btn)
	end
end

local badgeEventFrame = CreateFrame("Frame")
badgeEventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
badgeEventFrame:RegisterEvent("PLAYER_LEVEL_UP")
badgeEventFrame:SetScript("OnEvent", function()
	if E.Delay then
		E:Delay(0.5, function() E:UpdateParagonBadge() end)
	else
		E:UpdateParagonBadge()
	end
end)