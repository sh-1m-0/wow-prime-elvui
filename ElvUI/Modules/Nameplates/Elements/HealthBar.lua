local E, L, V, P, G = unpack(select(2, ...)); --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local NP = E:GetModule("NamePlates")
local LSM = E.Libs.LSM

--Lua functions
local select, unpack, pairs, ipairs, pcall, string, type, tinsert = select, unpack, pairs, ipairs, pcall, string, type, table.insert
local format, tostring = string.format, tostring
--WoW API / Variables
local CreateFrame = CreateFrame
local UnitHealth, UnitHealthMax = UnitHealth, UnitHealthMax

function NP:Update_HealthOnValueChanged()
	local frame = self:GetParent().UnitFrame
	if not frame or not frame.UnitType then return end

	NP:Update_Health(frame)
	NP:Update_HealthColor(frame)
	NP:Update_Glow(frame)
	NP:Update_CustomTexts(frame)
	NP:StyleFilterUpdate(frame, "UNIT_HEALTH")
end

function NP:Update_HealthColor(frame)
	if not frame or not frame.Health or not frame.Health:IsShown() then return end

	local r, g, b
	local scale = 1

	local class = frame.UnitClass
	local classColor = CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[class] or RAID_CLASS_COLORS[class]
	local useClassColor = NP.db.units[frame.UnitType] and NP.db.units[frame.UnitType].health and NP.db.units[frame.UnitType].health.useClassColor
	if classColor and ((frame.UnitType == "FRIENDLY_PLAYER" and useClassColor) or (frame.UnitType == "ENEMY_PLAYER" and useClassColor)) then
		r, g, b = classColor.r, classColor.g, classColor.b
	else
		local db = self.db.colors
		local status = frame.ThreatStatus
		if status then
			if status == 3 then
				if E.Role == "Tank" then
					r, g, b = db.threat.goodColor.r, db.threat.goodColor.g, db.threat.goodColor.b
					scale = NP.db.threat.goodScale
				else
					r, g, b = db.threat.badColor.r, db.threat.badColor.g, db.threat.badColor.b
					scale = NP.db.threat.badScale
				end
			elseif status == 2 then
				if E.Role == "Tank" then
					r, g, b = db.threat.badTransition.r, db.threat.badTransition.g, db.threat.badTransition.b
				else
					r, g, b = db.threat.goodTransition.r, db.threat.goodTransition.g, db.threat.goodTransition.b
				end
				scale = 1
			elseif status == 1 then
				if E.Role == "Tank" then
					r, g, b = db.threat.goodTransition.r, db.threat.goodTransition.g, db.threat.goodTransition.b
				else
					r, g, b = db.threat.badTransition.r, db.threat.badTransition.g, db.threat.badTransition.b
				end
				scale = 1
			else
				if E.Role == "Tank" then
					r, g, b = db.threat.badColor.r, db.threat.badColor.g, db.threat.badColor.b
					scale = self.db.threat.badScale
				else
					r, g, b = db.threat.goodColor.r, db.threat.goodColor.g, db.threat.goodColor.b
					scale = NP.db.threat.goodScale
				end
			end
		end

		if (not status) or (status and not NP.db.threat.useThreatColor) then
			local reactionType = frame.UnitReaction
			if reactionType == 4 then
				r, g, b = db.reactions.neutral.r, db.reactions.neutral.g, db.reactions.neutral.b
			elseif reactionType and reactionType > 4 then
				if frame.UnitType == "FRIENDLY_PLAYER" then
					r, g, b = db.reactions.friendlyPlayer.r, db.reactions.friendlyPlayer.g, db.reactions.friendlyPlayer.b
				else
					r, g, b = db.reactions.good.r, db.reactions.good.g, db.reactions.good.b
				end
			else
				r, g, b = db.reactions.bad.r, db.reactions.bad.g, db.reactions.bad.b
			end
		end
	end

	if r ~= frame.Health.r or g ~= frame.Health.g or b ~= frame.Health.b then
		if not frame.HealthColorChanged then
			frame.Health:SetStatusBarColor(r, g, b)

			if frame.HealthColorChangeCallbacks then
				for _, cb in ipairs(frame.HealthColorChangeCallbacks) do
					cb(self, frame, r, g, b)
				end
			end
		end
		frame.Health.r, frame.Health.g, frame.Health.b = r, g, b
	end

	if frame.ThreatScale ~= scale then
		frame.ThreatScale = scale
		if frame.isTarget and self.db.useTargetScale then
			scale = scale * self.db.targetScale
		end
		self:SetFrameScale(frame, scale * (frame.ActionScale or 1))
	end
end

function NP:Update_Health(frame)
	if not frame or not frame.Health then return end

	local oldBar = frame.oldHealthBar or frame.Health
	local health = oldBar and oldBar:GetValue() or 0
	local maxHealth = 100
	if oldBar then
		local _, maxVal = oldBar:GetMinMaxValues()
		if maxVal and maxVal > 0 then
			maxHealth = maxVal
		end
	end

	-- Получаем реальное HP юнита из API WoW 3.3.5a для текущей цели или фокуса
	if frame.isTarget then
		local uHealth = UnitHealth("target")
		local uMax = UnitHealthMax("target")
		if uHealth and uMax and uMax > 0 then
			health = uHealth
			maxHealth = uMax
		end
	elseif frame.unit then
		local uHealth = UnitHealth(frame.unit)
		local uMax = UnitHealthMax(frame.unit)
		if uHealth and uMax and uMax > 0 then
			health = uHealth
			maxHealth = uMax
		end
	end

	if not health then health = 0 end
	if not maxHealth or maxHealth == 0 then maxHealth = 100 end

	if maxHealth < health then
		maxHealth = health
	end

	frame.Health:SetMinMaxValues(0, maxHealth)
	frame.Health:SetValue(health)

	if frame.HealthValueChangeCallbacks then
		for _, cb in ipairs(frame.HealthValueChangeCallbacks) do
			cb(self, frame, health, maxHealth)
		end
	end

	if frame.FlashTexture then
		frame.FlashTexture:Point("TOPRIGHT", frame.Health:GetStatusBarTexture(), "TOPRIGHT")
	end

	local unitType = frame.UnitType or "ENEMY_NPC"
	local unitdb = (NP.db and NP.db.units and NP.db.units[unitType]) or frame.db or {}
	local healthdb = unitdb.health or {}
	local textdb = healthdb.text or {}

	if not frame.Health.Text then
		frame.Health.Text = frame.Health:CreateFontString(nil, "OVERLAY")
		frame.Health.Text:SetParent(frame.Health)
		frame.Health.Text:SetAllPoints(frame.Health)
		frame.Health.Text:SetWordWrap(false)
	end

	if textdb.enable then
		local formatStr = textdb.format or "[health:current]"
		local text = formatStr
		local cur = health
		local max = maxHealth
		local perc = max > 0 and (cur / max) * 100 or 0

		local function SafeReplace(str, pattern, repl)
			if not str or not pattern or not repl then return str end
			local safeRepl = tostring(repl):gsub("%%", "%%%%")
			local ok, res = pcall(string.gsub, str, pattern, safeRepl)
			return ok and res or str
		end

		-- Замена тэгов [maxhp] и [health:max]
		if text:find("%[maxhp%]") then
			text = SafeReplace(text, "%[maxhp%]", E:ShortValue(max))
		end
		if text:find("%[health:max%]") then
			text = SafeReplace(text, "%[health:max%]", E:ShortValue(max))
		end

		-- Замена тэгов [curhp] и [health:current]
		if text:find("%[curhp%]") then
			text = SafeReplace(text, "%[curhp%]", E:ShortValue(cur))
		end
		if text:find("%[health:current%]") then
			text = SafeReplace(text, "%[health:current%]", E:ShortValue(cur))
		end

		-- Замена процентных тэгов [perhp], [healthper], [percent], [health:percent], [health:perc]
		if text:find("%[perhp%]") then
			text = SafeReplace(text, "%[perhp%]", format("%.1f%%", perc))
		end
		if text:find("%[healthper%]") then
			text = SafeReplace(text, "%[healthper%]", format("%.1f%%", perc))
		end
		if text:find("%[percent%]") then
			text = SafeReplace(text, "%[percent%]", format("%.1f%%", perc))
		end
		if text:find("%[health:percent%]") then
			text = SafeReplace(text, "%[health:percent%]", format("%.1f%%", perc))
		end
		if text:find("%[health:perc%]") then
			text = SafeReplace(text, "%[health:perc%]", format("%.1f%%", perc))
		end

		-- Составные тэги
		if text:find("%[health:current%-percent%]") then
			text = SafeReplace(text, "%[health:current%-percent%]", format("%s | %.1f%%", E:ShortValue(cur), perc))
		end
		if text:find("%[health:current:percent%]") then
			text = SafeReplace(text, "%[health:current:percent%]", format("%s | %.1f%%", E:ShortValue(cur), perc))
		end
		if text:find("%[health:current%-max%]") then
			text = SafeReplace(text, "%[health:current%-max%]", format("%s | %s", E:ShortValue(cur), E:ShortValue(max)))
		end
		if text:find("%[health:deficit%]") then
			local deficit = max - cur
			text = SafeReplace(text, "%[health:deficit%]", deficit > 0 and E:ShortValue(deficit) or "")
		end

		-- Старые форматы-строки
		if text == "CURRENT" then
			text = E:ShortValue(cur)
		elseif text == "PERCENT" then
			text = format("%.1f%%", perc)
		elseif text == "CURRENT_PERCENT" then
			text = format("%s | %.1f%%", E:ShortValue(cur), perc)
		elseif text == "CURRENT_MAX" then
			text = format("%s | %s", E:ShortValue(cur), E:ShortValue(max))
		end

		-- Динамическая замена остальных oUF тэгов, если таковые есть
		if text:find("%[") and text:find("%]") then
			for tag in text:gmatch("%[([%w%:%-_]+)%]") do
				local func = (ElvUF and ElvUF.Tags and ElvUF.Tags.Methods and ElvUF.Tags.Methods[tag])
				          or (E.oUF and E.oUF.Tags and E.oUF.Tags.Methods and E.oUF.Tags.Methods[tag])
				if func then
					local unit = frame.unit or (frame.isTarget and "target") or "target"
					local val = func(unit)
					if val then
						text = SafeReplace(text, "%[" .. tag:gsub("%-", "%%-") .. "%]", val)
					end
				end
			end
		end

		if text:find("%[") and text:find("%]") and NP.SetNPText then
			pcall(NP.SetNPText, NP, frame.Health.Text, text)
		else
			frame.Health.Text:SetText(text)
		end

		frame.Health.Text:Show()
	else
		frame.Health.Text:Hide()
	end
end

function NP:RegisterHealthBarCallbacks(frame, valueChangeCB, colorChangeCB)
	if valueChangeCB then
		frame.HealthValueChangeCallbacks = frame.HealthValueChangeCallbacks or {}
		tinsert(frame.HealthValueChangeCallbacks, valueChangeCB)
	end

	if colorChangeCB then
		frame.HealthColorChangeCallbacks = frame.HealthColorChangeCallbacks or {}
		tinsert(frame.HealthColorChangeCallbacks, colorChangeCB)
	end
end

function NP:Update_HealthBar(frame)
	local unitType = frame.UnitType or "ENEMY_NPC"
	local unitdb = (NP.db and NP.db.units and NP.db.units[unitType]) or {}
	local healthdb = unitdb.health or {}

	if healthdb.enable or (frame.isTarget and self.db.alwaysShowTargetHealth) then
		frame.Health:Show()
	else
		frame.Health:Hide()
	end
end

function NP:Configure_HealthBarScale(frame, scale, noPlayAnimation)
	local unitType = frame.UnitType or "ENEMY_NPC"
	local unitdb = (NP.db and NP.db.units and NP.db.units[unitType]) or {}
	local healthdb = unitdb.health or {}
	local width = healthdb.width or 170
	local height = healthdb.height or 20

	if noPlayAnimation then
		frame.Health:SetWidth(width * scale)
		frame.Health:SetHeight(height * scale)
	else
		if frame.Health.scale:IsPlaying() then
			frame.Health.scale:Stop()
		end

		frame.Health.scale.width:SetChange(width * scale)
		frame.Health.scale.height:SetChange(height * scale)
		frame.Health.scale:Play()
	end
end

function NP:Configure_HealthBar(frame, configuring)
	local unitType = frame.UnitType or "ENEMY_NPC"
	local unitdb = (NP.db and NP.db.units and NP.db.units[unitType]) or {}
	local db = unitdb.health or {}
	local healthBar = frame.Health

	healthBar:SetPoint("TOP", frame, "TOP", 0, 0)

	if configuring then
		healthBar:SetStatusBarTexture(LSM:Fetch("statusbar", self.db.statusbar), "BORDER")

		self:Configure_HealthBarScale(frame, frame.currentScale or 1, configuring)

		E:SetSmoothing(healthBar, self.db.smoothbars)

		if db.text and db.text.enable then
			if not healthBar.Text then
				healthBar.Text = healthBar:CreateFontString(nil, "OVERLAY")
				healthBar.Text:SetWordWrap(false)
			end

			healthBar.Text:ClearAllPoints()

			local parentName = db.text.parent
			local parentFrame
			if parentName == "Nameplate" or parentName == "Индикатор" then
				parentFrame = frame
			elseif parentName == "Health" or parentName == "Здоровье" then
				parentFrame = healthBar
			else
				parentFrame = (frame[parentName] or healthBar)
			end
			if not parentFrame then parentFrame = healthBar end

			healthBar.Text:SetParent(parentFrame)
			local pos = db.text.position or "CENTER"
			local invPos = (E.InversePoints and E.InversePoints[pos]) or pos
			healthBar.Text:Point(invPos, parentFrame, pos, db.text.xOffset or 0, db.text.yOffset or 0)

			local fontPath = LSM:Fetch("font", db.text.font) or E.media.normFont
			healthBar.Text:FontTemplate(fontPath, db.text.fontSize or 10, db.text.fontOutline or "OUTLINE")
			healthBar.Text:SetDrawLayer("OVERLAY", 7)
			healthBar.Text:Show()
		elseif healthBar.Text then
			healthBar.Text:Hide()
		end
	end
end

local function HealthBar_OnSizeChanged(self, width)
	local health = self:GetValue()
	local _, maxHealth = self:GetMinMaxValues()
	if not maxHealth or maxHealth == 0 then return end
	self:GetStatusBarTexture():SetPoint("TOPRIGHT", -(width * ((maxHealth - health) / maxHealth)), 0)
end

function NP:Construct_HealthBar(parent)
	local frame = CreateFrame("StatusBar", "$parentHealthBar", parent)
	frame:SetStatusBarTexture(LSM:Fetch("statusbar", self.db.statusbar), "BORDER")
	self:StyleFrame(frame)

	frame:SetScript("OnSizeChanged", HealthBar_OnSizeChanged)

	parent.FlashTexture = frame:CreateTexture(nil, "OVERLAY")
	parent.FlashTexture:SetTexture(LSM:Fetch("background", "ElvUI Blank"))
	parent.FlashTexture:Point("BOTTOMLEFT", frame:GetStatusBarTexture(), "BOTTOMLEFT")
	parent.FlashTexture:Point("TOPRIGHT", frame:GetStatusBarTexture(), "TOPRIGHT")
	parent.FlashTexture:Hide()

	frame.Text = frame:CreateFontString(nil, "OVERLAY")
	frame.Text:SetParent(frame)
	frame.Text:SetAllPoints(frame.Text and frame or parent)
	frame.Text:SetWordWrap(false)

	frame.scale = CreateAnimationGroup(frame)
	frame.scale.width = frame.scale:CreateAnimation("Width")
	frame.scale.width:SetDuration(0.2)
	frame.scale.height = frame.scale:CreateAnimation("Height")
	frame.scale.height:SetDuration(0.2)

	frame:Hide()

	return frame
end