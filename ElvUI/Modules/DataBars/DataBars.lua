local E, L, V, P, G = unpack(select(2, ...)); --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local mod = E:GetModule("DataBars")

-- Вспомогательная функция безопасного получения опыта и уровня Paragon с сервера
local function GetParagonXP()
	local cur, max, level = 0, 0, 0

	if _G.ParagonCore then
		if ParagonCore.GetXP and ParagonCore.GetMaxXP then
			cur = ParagonCore:GetXP("player") or ParagonCore:GetXP() or 0
			max = ParagonCore:GetMaxXP("player") or ParagonCore:GetMaxXP() or 0
		elseif ParagonCore.xp and ParagonCore.maxXP then
			cur = ParagonCore.xp or 0
			max = ParagonCore.maxXP or 0
		end

		if ParagonCore.GetLevel then
			level = ParagonCore:GetLevel("player") or ParagonCore:GetLevel() or 0
		elseif ParagonCore.level then
			level = ParagonCore.level or 0
		end
	end

	-- Запасной вариант через стандартный фрейм ParagonXPBar
	if (cur == 0 and max == 0) and _G.ParagonXPBar then
		if ParagonXPBar.GetValue then
			cur = ParagonXPBar:GetValue() or 0
			local _, m = ParagonXPBar:GetMinMaxValues()
			max = m or 0
		end
	end

	return cur, max, level
end

function mod.OnLeave(self)
	if (self == ElvUI_ExperienceBar and mod.db.experience and mod.db.experience.mouseover)
	or (self == ElvUI_PetExperienceBar and mod.db.petExperience and mod.db.petExperience.mouseover)
	or (self == ElvUI_ReputationBar and mod.db.reputation and mod.db.reputation.mouseover)
	or (self == ElvUI_ParagonBar and mod.db.paragon and mod.db.paragon.mouseover)
	then
		E:UIFrameFadeOut(self, 1, self:GetAlpha(), 0)
	end

	GameTooltip:Hide()
end

local function ParagonBar_OnEnter(self)
	if mod.db and mod.db.paragon and mod.db.paragon.mouseover then
		E:UIFrameFadeIn(self, 0.2, self:GetAlpha(), 1)
	end

	GameTooltip:ClearLines()
	GameTooltip:SetOwner(self, "ANCHOR_CURSOR")

	local cur, max, level = GetParagonXP()
	GameTooltip:AddLine("Индикатор опыта Paragon", 0.2, 0.8, 1)
	GameTooltip:AddLine(" ")

	if level > 0 then
		GameTooltip:AddDoubleLine("Уровень Paragon:", level, 1, 1, 1, 1, 0.8, 0)
	end

	if max > 0 then
		GameTooltip:AddDoubleLine("Текущий опыт:", string.format("%s / %s", E:ShortValue(cur), E:ShortValue(max)), 1, 1, 1, 1, 1, 1)
		GameTooltip:AddDoubleLine("Прогресс:", string.format("%d%%", math.floor((cur / max) * 100)), 1, 1, 1, 0.2, 0.8, 1)
	else
		GameTooltip:AddLine("Данные опыта недоступны", 0.7, 0.7, 0.7)
	end

	GameTooltip:Show()
end

function mod:CreateBar(name, onEnter, onClick, ...)
	local bar = CreateFrame("Button", name, E.UIParent)
	bar:Point(...)
	bar:SetScript("OnEnter", onEnter)
	bar:SetScript("OnLeave", mod.OnLeave)
	bar:SetScript("OnClick", onClick)
	bar:SetFrameStrata("LOW")
	bar:SetTemplate("Transparent")
	bar:Hide()

	bar.statusBar = CreateFrame("StatusBar", nil, bar)
	bar.statusBar:SetInside()
	bar.statusBar:SetStatusBarTexture(E.media.normTex)
	E:RegisterStatusBar(bar.statusBar)

	bar.text = bar.statusBar:CreateFontString(nil, "OVERLAY")
	bar.text:FontTemplate()
	bar.text:Point("CENTER")

	return bar
end

function mod:CreateBarBubbles(bar)
	local bubbles = CreateFrame("Frame", "$parent_Bubbles", bar)
	bubbles:SetAllPoints()
	bubbles.textures = {}

	for i = 1, 19 do
		bubbles.textures[i] = bubbles:CreateTexture(nil, "OVERLAY")
		bubbles.textures[i]:SetTexture(0, 0, 0, 1)
	end

	bar.bubbles = bubbles

	return bubbles
end

function mod:UpdateBarBubbles(bar, db)
	if not db or not bar or not bar.bubbles then return end

	if db.showBubbles then
		local vertical = db.orientation ~= "HORIZONTAL"
		local width = vertical and db.width or 1
		local height = not vertical and db.height or 1
		local offset = (vertical and db.height or db.width) / 20

		for i, texture in ipairs(bar.bubbles.textures) do
			texture:Size(width, height)
			texture:Point("TOPLEFT", bar, "TOPLEFT", vertical and 0 or offset * i, vertical and -offset * i or 0)
			texture:Show()
		end
	else
		for _, texture in ipairs(bar.bubbles.textures) do
			texture:Hide()
		end
	end
end

-- Логика обновления полосы Paragon
function mod:ParagonBar_UpdateDimensions()
	if not self.paragonBar then return end
	local db = self.db and self.db.paragon
	if not db then return end

	self.paragonBar:Size(db.width or 496, db.height or 10)

	if self.paragonBar.statusBar and db.orientation then
		self.paragonBar.statusBar:SetOrientation(db.orientation)
		if db.orientation == "VERTICAL" then
			self.paragonBar.statusBar:SetRotatesTexture(true)
		else
			self.paragonBar.statusBar:SetRotatesTexture(false)
		end
	end

	if db.font and self.paragonBar.text then
		self.paragonBar.text:FontTemplate(E.LSM:Fetch("font", db.font), db.textSize or 12, db.fontOutline or "NONE")
	end

	self:UpdateBarBubbles(self.paragonBar, db)
	self:ParagonBar_Update()
end

function mod:ParagonBar_Update()
	if not self.paragonBar then return end
	local db = self.db and self.db.paragon
	if not db or not db.enable then
		self.paragonBar:Hide()
		return
	end

	if (db.hideInCombat and InCombatLockdown()) or (db.hideInVehicle and UnitHasVehicleUI and UnitHasVehicleUI("player")) then
		self.paragonBar:Hide()
		return
	end

	local cur, max, level = GetParagonXP()
	if max <= 0 then
		cur, max = 0, 100
	end

	self.paragonBar:Show()
	if db.mouseover then
		if not self.paragonBar:IsMouseOver() then
			self.paragonBar:SetAlpha(0)
		end
	else
		self.paragonBar:SetAlpha(1)
	end

	self.paragonBar.statusBar:SetMinMaxValues(0, max)
	self.paragonBar.statusBar:SetValue(cur)

	local textFormat = db.textFormat or "CURMAX"
	local text = ""
	local rem = max - cur
	local perc = (max > 0) and math.floor((cur / max) * 100) or 0

	if textFormat == "CUR" then
		text = E:ShortValue(cur)
	elseif textFormat == "REM" then
		text = E:ShortValue(rem)
	elseif textFormat == "PERCENT" then
		text = string.format("%d%%", perc)
	elseif textFormat == "CURMAX" then
		text = string.format("%s - %s", E:ShortValue(cur), E:ShortValue(max))
	elseif textFormat == "CURPERC" then
		text = string.format("%s - %d%%", E:ShortValue(cur), perc)
	elseif textFormat == "CURREM" then
		text = string.format("%s - %s", E:ShortValue(cur), E:ShortValue(rem))
	elseif textFormat == "CURPERCREM" then
		text = string.format("%s - %d%% (%s)", E:ShortValue(cur), perc, E:ShortValue(rem))
	elseif textFormat == "NONE" then
		text = ""
	end

	self.paragonBar.text:SetText(text)
end

function mod:ParagonBar_Toggle()
	local db = self.db and self.db.paragon
	if not db then return end

	if db.enable then
		if self.paragonBar and self.paragonBar.mover then
			E:EnableMover(self.paragonBar.mover:GetName())
		end
		self:ParagonBar_Update()
	else
		if self.paragonBar and self.paragonBar.mover then
			E:DisableMover(self.paragonBar.mover:GetName())
		end
		if self.paragonBar then
			self.paragonBar:Hide()
		end
	end
end

function mod:ParagonBar_Load()
	if not self.db.paragon then
		self.db.paragon = {
			enable = true,
			width = 496,
			height = 10,
			orientation = "HORIZONTAL",
			mouseover = false,
			hideInCombat = false,
			hideInVehicle = false,
			showBubbles = false,
			font = "PT Sans Narrow",
			textSize = 12,
			fontOutline = "NONE",
			textFormat = "CURMAX"
		}
	else
		local d = self.db.paragon
		if d.enable == nil then d.enable = true end
		if not d.width then d.width = 496 end
		if not d.height then d.height = 10 end
		if not d.orientation then d.orientation = "HORIZONTAL" end
		if d.mouseover == nil then d.mouseover = false end
		if d.hideInCombat == nil then d.hideInCombat = false end
		if d.hideInVehicle == nil then d.hideInVehicle = false end
		if d.showBubbles == nil then d.showBubbles = false end
		if not d.font then d.font = "PT Sans Narrow" end
		if not d.textSize then d.textSize = 12 end
		if not d.fontOutline then d.fontOutline = "NONE" end
		if not d.textFormat then d.textFormat = "CURMAX" end
	end

	local bar = self:CreateBar("ElvUI_ParagonBar", ParagonBar_OnEnter, nil, "BOTTOM", E.UIParent, "BOTTOM", 0, 60)
	bar.statusBar:SetStatusBarColor(0.2, 0.8, 1)
	self:CreateBarBubbles(bar)

	self.paragonBar = bar

	self:ParagonBar_UpdateDimensions()
	E:CreateMover(bar, "ElvUI_ParagonBarMover", "Индикатор опыта Paragon", nil, nil, nil, "ALL,DATABARS")

	bar:SetScript("OnUpdate", function(self, elapsed)
		self.timer = (self.timer or 0) + elapsed
		if self.timer > 0.5 then
			self.timer = 0
			mod:ParagonBar_Update()
		end
	end)

	self:ParagonBar_Toggle()
end

function mod:UpdateDataBarDimensions()
	self:ExperienceBar_UpdateDimensions()
	self:PetExperienceBar_UpdateDimensions()
	self:ReputationBar_UpdateDimensions()
	if self.ParagonBar_UpdateDimensions then
		self:ParagonBar_UpdateDimensions()
	end
end

function mod:Initialize()
	self.db = E.db.databars

	self.maxExpansionLevel = MAX_PLAYER_LEVEL_TABLE[GetAccountExpansionLevel()]

	if self.ExperienceBar_Load then self:ExperienceBar_Load() end
	if self.PetExperienceBar_Load then self:PetExperienceBar_Load() end
	if self.ReputationBar_Load then self:ReputationBar_Load() end
	if self.ParagonBar_Load then self:ParagonBar_Load() end
end

local function InitializeCallback()
	mod:Initialize()
end

E:RegisterModule(mod:GetName(), InitializeCallback)