local E, L, V, P, G = unpack(select(2, ...)); --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local UF = E:GetModule("UnitFrames")
local PS = E:NewModule("PrimeSkull", "AceEvent-3.0", "AceHook-3.0")
local LSM = E.Libs.LSM

--Lua functions
local _G = _G
local select = select
local tonumber = tonumber
local strfind = string.find
local strmatch = string.match
local gsub = string.gsub
local format = string.format
local max = math.max
local floor = math.floor

--WoW API / Variables
local CreateFrame = CreateFrame
local InCombatLockdown = InCombatLockdown
local hooksecurefunc = hooksecurefunc

local function GetJustifyFromPoint(point)
	if not point then return "CENTER" end
	if strfind(point, "LEFT") then
		return "LEFT"
	elseif strfind(point, "RIGHT") then
		return "RIGHT"
	end
	return "CENTER"
end

local function FormatShortVal(val)
	if not val then return "0" end
	if E and E.ShortValue then
		return E:ShortValue(val)
	end
	if val >= 1e6 then
		return format("%.1fM", val / 1e6)
	elseif val >= 1e3 then
		return format("%.1fK", val / 1e3)
	end
	return format("%d", val)
end

function PS:GetDB()
	return E.db.unitframe and E.db.unitframe.units and E.db.unitframe.units.primeSkull
end

function PS:HideExtraBarTextures(bar)
	if not bar then return end
	local activeTex = bar:GetStatusBarTexture()
	for i = 1, bar:GetNumRegions() do
		local region = select(i, bar:GetRegions())
		if region and region:IsObjectType("Texture") and region ~= activeTex and region ~= bar.elvBG then
			if not region.elvHiding then
				region.elvHiding = true
				region:SetTexture(nil)
				region:SetAlpha(0)
				region:Hide()
				region.elvHiding = false
			end
			if not region.elvHiddenHooked then
				local function hideTex(tex)
					if tex.elvHiding then return end
					local curDB = PS:GetDB()
					if curDB and curDB.enable then
						tex.elvHiding = true
						tex:SetTexture(nil)
						tex:SetAlpha(0)
						tex:Hide()
						tex.elvHiding = false
					end
				end
				hooksecurefunc(region, "Show", hideTex)
				hooksecurefunc(region, "SetAlpha", hideTex)
				hooksecurefunc(region, "SetTexture", hideTex)
				region.elvHiddenHooked = true
			end
		end
	end
end

function PS:UpdateNameWidth()
	local f = _G.PrimeSkullUnitFrame
	local db = self:GetDB()
	if not f or not f.name or not db or not self.hpBarWidth then return end

	local nameReserve = 8
	if f.hpText and db.health and db.health.text and db.health.text.enable then
		local hpPos = db.health.text.position or "RIGHT"
		if strfind(hpPos, "RIGHT") then
			local hpW = f.hpText:GetStringWidth()
			if hpW and hpW > 0 then
				nameReserve = hpW + 14
			else
				nameReserve = 48
			end
		end
	end

	local nameCfg = db.name
	local fontSize = (nameCfg and nameCfg.size) or UF.db.fontSize or 12
	f.name:SetNonSpaceWrap(false)
	f.name:SetWidth(max(30, self.hpBarWidth - nameReserve))
	f.name:SetHeight(fontSize + 2)
end

function PS:FormatBarText(bar, fontString, isHealth)
	if not bar or not fontString or self.updatingText then return end
	local db = self:GetDB()
	if not (db and db.enable) then return end

	local val = bar:GetValue()
	local _, maxVal = bar:GetMinMaxValues()

	if not maxVal or maxVal <= 0 then
		local raw = fontString:GetText()
		if raw then
			local cleaned = gsub(raw, "%s+", "")
			local curStr, maxStr = strmatch(cleaned, "(%d+)/(%d+)")
			if curStr and maxStr then
				val = tonumber(curStr)
				maxVal = tonumber(maxStr)
			end
		end
	end

	if not val or not maxVal or maxVal <= 0 then return end

	local formatted
	if isHealth then
		local fmt = db.health and db.health.text and db.health.text.format or "CURRENT"
		local pct = (maxVal > 0) and floor((val / maxVal) * 100 + 0.5) or 0
		if fmt == "CURRENT_MAX" then
			formatted = format("%s / %s", FormatShortVal(val), FormatShortVal(maxVal))
		elseif fmt == "CURRENT_PERCENT" then
			formatted = format("%s (%d%%)", FormatShortVal(val), pct)
		elseif fmt == "CURRENT_SHORT_PERCENT" then
			formatted = format("%s | %d%%", FormatShortVal(val), pct)
		elseif fmt == "PERCENT" then
			formatted = format("%d%%", pct)
		elseif fmt == "FULL" then
			formatted = format("%d", val)
		elseif fmt == "FULL_MAX" then
			formatted = format("%d / %d", val, maxVal)
		elseif fmt == "DEFICIT" then
			local diff = maxVal - val
			formatted = (diff > 0) and format("-%s", FormatShortVal(diff)) or ""
		else
			formatted = FormatShortVal(val)
		end
	else
		formatted = format("%s / %s", FormatShortVal(val), FormatShortVal(maxVal))
	end

	if fontString:GetText() ~= formatted then
		self.updatingText = true
		fontString:SetText(formatted)
		self.updatingText = false
		if isHealth then
			self:UpdateNameWidth()
		end
	end
end

function PS:StyleBar(bar, isHealth, fontString)
	if not bar then return end

	if not bar.backdrop then
		bar:CreateBackdrop(nil, nil, nil, UF.thinBorders, true)
	else
		bar.backdrop:SetTemplate(nil, nil, nil, UF.thinBorders, true)
	end

	local statusBarTex = LSM:Fetch("statusbar", UF.db.statusbar)
	bar:SetStatusBarTexture(statusBarTex)
	UF.statusbars[bar] = true

	if not bar.elvBG then
		bar.elvBG = bar:CreateTexture(nil, "BACKGROUND")
		bar.elvBG:SetAllPoints(bar)
		bar.elvBG:SetTexture(statusBarTex)
		bar.elvBG:SetVertexColor(0.12, 0.12, 0.12, 0.85)
	else
		bar.elvBG:SetTexture(statusBarTex)
	end

	self:HideExtraBarTextures(bar)

	if not bar.elvColorHooked then
		hooksecurefunc(bar, "SetStatusBarColor", function(self)
			if PS.updatingColor then return end
			local db = PS:GetDB()
			if not (db and db.enable) then return end

			local cfg = isHealth and db.health or db.power
			if cfg and cfg.useCustomColor and cfg.color then
				PS.updatingColor = true
				self:SetStatusBarColor(cfg.color.r, cfg.color.g, cfg.color.b)
				PS.updatingColor = false
			end
		end)
		bar.elvColorHooked = true
	end

	if fontString and not bar.elvTextHooked then
		hooksecurefunc(bar, "SetValue", function()
			PS:HideExtraBarTextures(bar)
			PS:FormatBarText(bar, fontString, isHealth)
		end)
		hooksecurefunc(fontString, "SetText", function()
			if PS.updatingText then return end
			PS:FormatBarText(bar, fontString, isHealth)
		end)
		bar.elvTextHooked = true
	end
end

function PS:ConfigureText(fontString, cfg, anchorFrame, skipAutoSize, respectServerHide)
	if not fontString or not cfg or not anchorFrame then return end

	local fontPath = LSM:Fetch("font", cfg.font or UF.db.font)
	local fontSize = cfg.size or UF.db.fontSize
	fontString:FontTemplate(fontPath, fontSize, cfg.outline or UF.db.fontOutline)
	fontString:SetJustifyH(GetJustifyFromPoint(cfg.position))

	if not skipAutoSize then
		fontString:SetWidth(0)
		fontString:SetHeight(0)
	end

	self.repositioning = true
	fontString:ClearAllPoints()
	fontString:SetPoint(cfg.position or "CENTER", anchorFrame, cfg.position or "CENTER", cfg.xOffset or 0, cfg.yOffset or 0)
	self.repositioning = false

	if cfg.useCustomColor and cfg.color then
		fontString:SetTextColor(cfg.color.r, cfg.color.g, cfg.color.b)
	end

	fontString.elvCfg = cfg
	fontString.elvRespectHide = respectServerHide and true or false

	self.updatingTextVis = true
	if cfg.enable then
		if not fontString.elvRespectHide then
			fontString:Show()
		end
		fontString:SetAlpha(1)
	else
		fontString:SetAlpha(0)
		fontString:Hide()
	end
	self.updatingTextVis = false

	if not fontString.elvHooked then
		hooksecurefunc(fontString, "Show", function(self)
			if PS.updatingTextVis then return end
			local db = PS:GetDB()
			if not (db and db.enable) then return end
			if self.elvCfg and not self.elvCfg.enable then
				PS.updatingTextVis = true
				self:SetAlpha(0)
				self:Hide()
				PS.updatingTextVis = false
			else
				PS.updatingTextVis = true
				self:SetAlpha(1)
				PS.updatingTextVis = false
			end
		end)
		hooksecurefunc(fontString, "Hide", function(self)
			if PS.updatingTextVis or self.elvRespectHide then return end
			local db = PS:GetDB()
			if not (db and db.enable) then return end
			if self.elvCfg and self.elvCfg.enable then
				PS.updatingTextVis = true
				self:Show()
				self:SetAlpha(1)
				PS.updatingTextVis = false
			end
		end)
		fontString.elvHooked = true
	end
end

function PS:SetupElements(f)
	if self.styled then return end

	local parentFrame = _G.ElvUF_Parent or E.UIParent
	local db = self:GetDB()
	local width = db and db.width or 180
	local height = db and db.height or 42

	-- Контейнер и ElvUI Mover
	if not self.holder then
		self.holder = CreateFrame("Frame", "ElvUF_PrimeSkullHolder", parentFrame)
		self.holder:Size(width, height)
		self.holder:Point("BOTTOM", E.UIParent, "BOTTOM", -340, 62)
		E:CreateMover(self.holder, "ElvUF_PrimeSkullMover", rawget(L, "Prime Skull") or "Череп-страж", nil, nil, nil, "ALL,SOLO", nil, "unitframe,primeSkull,generalGroup")
	end

	-- Отключаем серверное перетаскивание, чтобы работал Mover ElvUI
	-- (SetMovable не выключаем: сервер при сбросе вызывает SetUserPlaced(false))
	if f:GetScript("OnDragStart") then
		f:SetScript("OnDragStart", nil)
	end

	-- Скрываем Blizzard-рамку вокруг юнита
	if f.frame then
		f.frame:SetTexture(nil)
		f.frame:SetAlpha(0)
		f.frame:Hide()
		hooksecurefunc(f.frame, "Show", function(tex)
			local curDB = PS:GetDB()
			if curDB and curDB.enable then
				tex:SetTexture(nil)
				tex:SetAlpha(0)
				tex:Hide()
			end
		end)
	end

	-- Скрываем стандартную овальную вспышку боя
	if f.flash then
		f.flash:SetAlpha(0)
		hooksecurefunc(f.flash, "Show", function(tex)
			local curDB = PS:GetDB()
			if curDB and curDB.enable and curDB.indicators and not curDB.indicators.flash then
				tex:SetAlpha(0)
			end
		end)
	end

	-- Отдельный держатель под квадратный портрет в стиле ElvUI
	if not self.portraitFrame then
		self.portraitFrame = CreateFrame("Frame", nil, f)
		self.portraitFrame:SetTemplate("Default", nil, nil, UF.thinBorders, true)
	end

	if f.portrait then
		f.portrait:SetParent(self.portraitFrame)
		f.portrait:SetDrawLayer("ARTWORK")
		if not f.portrait.elvTexHooked then
			hooksecurefunc(f.portrait, "SetTexture", function(tex)
				local curDB = PS:GetDB()
				if not (curDB and curDB.enable and curDB.portrait) then return end
				local c = curDB.portrait.crop or 0.14
				tex:SetTexCoord(c, 1 - c, c, 1 - c)
			end)
			f.portrait.elvTexHooked = true
		end
	end

	-- Стилизуем полосы здоровья и опыта
	self:StyleBar(f.hp, true, f.hpText)
	self:StyleBar(f.mp, false, f.mpText)

	-- Находим контейнер C3 (f.art) с текстами и поднимаем его поверх полос
	local textLayer = (f.name and f.name:GetParent()) or select(3, f:GetChildren())
	if textLayer and textLayer ~= f then
		self.textLayer = textLayer
		textLayer:ClearAllPoints()
		textLayer:SetAllPoints(f)
		textLayer:SetFrameLevel(f:GetFrameLevel() + 10)
		textLayer:SetAlpha(1)
		textLayer:Show()
	end

	-- Фиксируем позицию самого PrimeSkullUnitFrame внутри ElvUF_PrimeSkullHolder
	if not self.hooksAttached then
		self:SecureHook(f, "SetPoint", function(frame)
			if self.repositioning or not self.holder then return end
			local curDB = self:GetDB()
			if not (curDB and curDB.enable) then return end
			self.repositioning = true
			frame:ClearAllPoints()
			frame:SetPoint("CENTER", self.holder, "CENTER", 0, 0)
			self.repositioning = false
		end)

		self:SecureHookScript(f, "OnShow", "ApplyLayout")
		self.hooksAttached = true
	end

	self.styled = true
end

function PS:ApplyLayout()
	local f = _G.PrimeSkullUnitFrame
	local db = self:GetDB()
	if not f or not db then return end

	if not db.enable then
		if self.holder and self.holder.mover then
			E:DisableMover(self.holder.mover:GetName())
		end
		return
	end

	if not self.styled then
		self:SetupElements(f)
	end

	if InCombatLockdown() then return end

	local BORDER = UF.thinBorders and E.mult or E.Border
	local SPACING = UF.thinBorders and 0 or E.Spacing
	local GAP = UF.thinBorders and 1 or (BORDER + SPACING * 2)

	self.holder:Size(db.width, db.height)
	if self.holder.mover then
		self.holder.mover:Size(db.width, db.height)
		E:EnableMover(self.holder.mover:GetName())
	end

	f:SetWidth(db.width)
	f:SetHeight(db.height)

	self.repositioning = true
	f:ClearAllPoints()
	f:SetPoint("CENTER", self.holder, "CENTER", 0, 0)
	self.repositioning = false

	-- Портрет
	local showPortrait = db.portrait and db.portrait.enable
	local portraitWidth = 0
	if showPortrait and self.portraitFrame then
		portraitWidth = db.portrait.autoSize and db.height or (db.portrait.width or 42)
		self.portraitFrame:Show()
		self.portraitFrame:SetTemplate("Default", nil, nil, UF.thinBorders, true)
		self.portraitFrame:Size(portraitWidth, db.height)
		self.portraitFrame:ClearAllPoints()
		if db.portrait.position == "RIGHT" then
			self.portraitFrame:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
		else
			self.portraitFrame:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
		end

		if f.portrait then
			f.portrait:Show()
			f.portrait:ClearAllPoints()
			f.portrait:SetPoint("TOPLEFT", self.portraitFrame, "TOPLEFT", BORDER, -BORDER)
			f.portrait:SetPoint("BOTTOMRIGHT", self.portraitFrame, "BOTTOMRIGHT", -BORDER, BORDER)
			local c = db.portrait.crop or 0.14
			f.portrait:SetTexCoord(c, 1 - c, c, 1 - c)
		end
	elseif self.portraitFrame then
		self.portraitFrame:Hide()
		if f.portrait then
			f.portrait:Hide()
		end
	end

	-- Отступы для области полос с учётом стороны портрета
	local leftOffset = (showPortrait and db.portrait.position ~= "RIGHT") and (portraitWidth + GAP) or 0
	local rightOffset = (showPortrait and db.portrait.position == "RIGHT") and -(portraitWidth + GAP) or 0
	self.hpBarWidth = max(40, db.width - (showPortrait and (portraitWidth + GAP) or 0) - (BORDER * 2))

	-- Полосы здоровья и опыта
	local showHP = db.health and db.health.enable
	local showMP = db.power and db.power.enable
	local mpHeight = showMP and (db.power.height or 7) or 0

	if f.hp then
		self:HideExtraBarTextures(f.hp)
		if showHP then
			f.hp:SetAlpha(1)
			f.hp:Show()
			if f.hp.backdrop then
				f.hp.backdrop:Show()
				f.hp.backdrop:SetTemplate(nil, nil, nil, UF.thinBorders, true)
			end
			f.hp:ClearAllPoints()
			f.hp:SetPoint("TOPLEFT", f, "TOPLEFT", leftOffset + BORDER, -BORDER)
			f.hp:SetPoint("TOPRIGHT", f, "TOPRIGHT", rightOffset - BORDER, -BORDER)

			local bottomY = showMP and (mpHeight + GAP + BORDER) or BORDER
			f.hp:SetPoint("BOTTOM", f, "BOTTOM", 0, bottomY)

			local tex = LSM:Fetch("statusbar", UF.db.statusbar)
			f.hp:SetStatusBarTexture(tex)
			if f.hp.elvBG then f.hp.elvBG:SetTexture(tex) end

			if db.health.useCustomColor and db.health.color then
				self.updatingColor = true
				f.hp:SetStatusBarColor(db.health.color.r, db.health.color.g, db.health.color.b)
				self.updatingColor = false
			end
		else
			f.hp:SetAlpha(0)
			if f.hp.backdrop then f.hp.backdrop:Hide() end
		end
	end

	if f.mp then
		self:HideExtraBarTextures(f.mp)
		if showMP then
			f.mp:SetAlpha(1)
			f.mp:Show()
			if f.mp.backdrop then
				f.mp.backdrop:Show()
				f.mp.backdrop:SetTemplate(nil, nil, nil, UF.thinBorders, true)
			end
			f.mp:ClearAllPoints()
			f.mp:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", leftOffset + BORDER, BORDER)
			f.mp:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", rightOffset - BORDER, BORDER)
			if showHP then
				f.mp:SetHeight(max(2, mpHeight - (BORDER * 2)))
			else
				f.mp:SetPoint("TOP", f, "TOP", 0, -BORDER)
			end

			local tex = LSM:Fetch("statusbar", UF.db.statusbar)
			f.mp:SetStatusBarTexture(tex)
			if f.mp.elvBG then f.mp.elvBG:SetTexture(tex) end

			if db.power.useCustomColor and db.power.color then
				self.updatingColor = true
				f.mp:SetStatusBarColor(db.power.color.r, db.power.color.g, db.power.color.b)
				self.updatingColor = false
			end
		else
			f.mp:SetAlpha(0)
			if f.mp.backdrop then f.mp.backdrop:Hide() end
		end
	end

	-- Подгоняем FrameLevel слоя текстов
	if self.textLayer then
		self.textLayer:ClearAllPoints()
		self.textLayer:SetAllPoints(f)
		self.textLayer:SetFrameLevel(f:GetFrameLevel() + 10)
		self.textLayer:SetAlpha(1)
		self.textLayer:Show()
	end

	local hpAnchor = (showHP and f.hp) or f
	local mpAnchor = (showMP and f.mp) or hpAnchor

	-- Сокращаем и обновляем тексты полос, затем настраиваем шрифты и ограничение ширины имени
	self:FormatBarText(f.hp, f.hpText, true)
	self:FormatBarText(f.mp, f.mpText, false)

	self:ConfigureText(f.hpText, db.health and db.health.text, hpAnchor)
	self:ConfigureText(f.mpText, db.power and db.power.text, mpAnchor)
	self:ConfigureText(f.name, db.name, hpAnchor, true)
	self:UpdateNameWidth()
	self:ConfigureText(f.level, db.level, (self.portraitFrame and showPortrait) and self.portraitFrame or hpAnchor)
	self:ConfigureText(f.stateText, db.stateText, hpAnchor, false, true)

	-- Индикаторы
	if f.attack and db.indicators and db.indicators.attackIcon then
		local atk = db.indicators.attackIcon
		f.attack:ClearAllPoints()
		f.attack:SetSize(atk.size or 20, atk.size or 20)
		f.attack:SetPoint(atk.position or "TOPLEFT", f, atk.position or "TOPLEFT", atk.xOffset or -4, atk.yOffset or 4)
		f.attack:SetAlpha(atk.enable and 1 or 0)
	end

	if f.flash and db.indicators then
		f.flash:SetAlpha(db.indicators.flash and 1 or 0)
	end

	if f.hit and db.indicators and db.indicators.hitIndicator then
		local hitCfg = db.indicators.hitIndicator
		local hitSize = hitCfg.size or 14
		if self.textLayer and f.hit:GetParent() ~= self.textLayer then
			f.hit:SetParent(self.textLayer)
		end
		f.hit:SetDrawLayer("OVERLAY")
		f.hit:SetJustifyH("CENTER")
		f.hit:FontTemplate(LSM:Fetch("font", UF.db.font), hitSize, "OUTLINE")
		f.hit:ClearAllPoints()
		local hitAnchor = (self.portraitFrame and showPortrait) and self.portraitFrame or hpAnchor
		f.hit:SetPoint("CENTER", hitAnchor, "CENTER", 0, 0)

		if not f.hit.elvHooked then
			hooksecurefunc(f.hit, "SetTextHeight", function(fs, height)
				if PS.updatingHitHeight then return end
				local curDB = PS:GetDB()
				local cfg = curDB and curDB.indicators and curDB.indicators.hitIndicator
				if not (curDB and curDB.enable and cfg) then return end
				local maxSize = cfg.size or 14
				if not cfg.enable then
					PS.updatingHitAlpha = true
					fs:SetAlpha(0)
					PS.updatingHitAlpha = false
				elseif height and height ~= maxSize then
					PS.updatingHitHeight = true
					fs:SetTextHeight(maxSize)
					PS.updatingHitHeight = false
				end
			end)
			hooksecurefunc(f.hit, "SetAlpha", function(fs, alpha)
				if PS.updatingHitAlpha then return end
				local curDB = PS:GetDB()
				local cfg = curDB and curDB.indicators and curDB.indicators.hitIndicator
				if curDB and curDB.enable and cfg and not cfg.enable and alpha and alpha ~= 0 then
					PS.updatingHitAlpha = true
					fs:SetAlpha(0)
					PS.updatingHitAlpha = false
				end
			end)
			hooksecurefunc(f.hit, "Show", function(fs)
				local curDB = PS:GetDB()
				local cfg = curDB and curDB.indicators and curDB.indicators.hitIndicator
				if curDB and curDB.enable and cfg and not cfg.enable then
					PS.updatingHitAlpha = true
					fs:SetAlpha(0)
					PS.updatingHitAlpha = false
				end
			end)
			f.hit.elvHooked = true
		end

		if not hitCfg.enable then
			PS.updatingHitAlpha = true
			f.hit:SetAlpha(0)
			PS.updatingHitAlpha = false
		end
	end
end

function PS:ToggleTestMode()
	local f = _G.PrimeSkullUnitFrame
	if not f then
		E:Print("Фрейм PrimeSkullUnitFrame не найден в клиенте.")
		return
	end
	if InCombatLockdown() then return end

	if not f.elvOldHide then
		f.elvOldHide = f.Hide
		f.Hide = f.Show
		f:Show()
		self:ApplyLayout()
	else
		f.Hide = f.elvOldHide
		f.elvOldHide = nil
		f:Hide()
	end
end

function PS:Update()
	self:ApplyLayout()
end

function PS:PLAYER_ENTERING_WORLD()
	if _G.PrimeSkullUnitFrame then
		self:ApplyLayout()
	end
end

function PS:Initialize()
	if E.private.unitframe.enable ~= true then return end

	self:RegisterEvent("PLAYER_ENTERING_WORLD")
	if _G.PrimeSkullUnitFrame then
		self:ApplyLayout()
	end
end

hooksecurefunc(UF, "Initialize", function()
	PS:Initialize()
end)

hooksecurefunc(UF, "Update_AllFrames", function()
	if PS.styled or _G.PrimeSkullUnitFrame then
		PS:ApplyLayout()
	end
end)
