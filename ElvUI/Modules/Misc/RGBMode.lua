local E, L, V, P, G = unpack(select(2, ...))
local RGB = E:NewModule("RGBMode", "AceHook-3.0", "AceEvent-3.0")

-- Lua functions
local pairs, unpack, select, type, pcall = pairs, unpack, select, type, pcall
local abs, cos, floor, max, min, pi, sin, sqrt = math.abs, math.cos, math.floor, math.max, math.min, math.pi, math.sin, math.sqrt
local format = string.format
local tremove, wipe = table.remove, table.wipe

-- WoW API / Variables
local CreateFrame = CreateFrame
local EnumerateFrames = EnumerateFrames
local GetLocale = GetLocale
local GetTime = GetTime
local InCombatLockdown = InCombatLockdown
local IsAddOnLoaded = IsAddOnLoaded
local UIParent = UIParent
local UnitAffectingCombat = UnitAffectingCombat
local UnitCastingInfo = UnitCastingInfo
local UnitChannelInfo = UnitChannelInfo
local UnitHealth = UnitHealth
local UnitHealthMax = UnitHealthMax

-- Настройки профиля по умолчанию
if P and P.general then
	P.general.rgbMode = false
	P.general.rgbStyle = "SPECTRUM"
	P.general.rgbSpeed = 1.0
end

local isRU = (GetLocale() == "ruRU")

local LOC = {
	HEADER = isRU and "RGB Режим" or "RGB Mode",
	ENABLE_NAME = isRU and "RGB режим" or "RGB Mode",
	ENABLE_DESC = isRU
		and "Включает динамическую RGB-подсветку границ, фонов и цветовых акцентов интерфейса. При выключении восстанавливает цвета, которые были заданы до включения."
		or "Enables dynamic RGB lighting for UI borders, backdrops, and color accents. Restores the colors that were set before enabling when disabled.",
	STYLE_NAME = isRU and "Режим RGB" or "RGB Mode Style",
	STYLE_DESC = isRU
		and "Выбор эффекта подсветки:\n"
			.. "• Спектр — плавный перелив всей радуги.\n"
			.. "• Волна — горизонтальная RGB-волна по всему экрану.\n"
			.. "• Пульсация от центра — круговая волна от центра экрана.\n"
			.. "• Дыхание — плавное затухание и смена цвета.\n"
			.. "• Киберпанк — неоновые переливы (циан, маджента, фиолетовый).\n"
			.. "• Огонь и лава — живое мерцание в красно-золотых тонах.\n"
			.. "• Северное сияние — изумрудные, бирюзовые и синие переливы.\n"
			.. "• Матрица — падающие зелёные капли кода по фреймам.\n"
			.. "• Звёздная ночь — глубокий космос с мерцанием отдельных звёзд.\n"
			.. "• Диско — резкая ритмичная смена ярких цветов.\n"
			.. "• Мигалка — красно-синий стробоскоп.\n"
			.. "• Реакция на бой — спокойный синий вне боя, алый пульс в бою.\n"
			.. "• По уровню здоровья — цвет меняется от зелёного к красному по HP.\n"
			.. "• Вспышка при касте — ускоренное золотое свечение при чтении заклинаний.\n"
			.. "• Реактивная вспышка — яркая RGB-вспышка и волна при нажатии кнопок."
		or "Select the RGB lighting effect:\n"
			.. "• Spectrum — smooth rainbow color cycle.\n"
			.. "• Wave — horizontal RGB wave across the screen.\n"
			.. "• Center Ripple — radial wave expanding from screen center.\n"
			.. "• Breathing — smooth fade in/out with color shifts.\n"
			.. "• Cyberpunk Neon — cyan, magenta, and violet transitions.\n"
			.. "• Fire & Lava — flickering crimson, orange, and gold.\n"
			.. "• Aurora — emerald, cyan, and indigo northern lights.\n"
			.. "• Matrix — falling digital neon green rain across frames.\n"
			.. "• Starlight — deep cosmic blue with individual twinkling stars.\n"
			.. "• Disco — rhythmic vivid color beats.\n"
			.. "• Police — alternating red/blue strobe.\n"
			.. "• Combat Reactive — calm blue out of combat, crimson pulse in combat.\n"
			.. "• Health Based — shifts from green to red based on player HP.\n"
			.. "• Cast Glow — surges in bright gold while casting/channeling.\n"
			.. "• Reactive Flash — bright RGB starburst & border wave on button press.",
	SPEED_NAME = isRU and "Скорость RGB" or "RGB Speed",
	SPEED_DESC = isRU
		and "Регулирует скорость анимации и переливания цветов для выбранного RGB-режима."
		or "Controls the animation and color cycling speed for the active RGB mode.",
}

local RGB_STYLES = isRU and {
	SPECTRUM  = "Спектр",
	WAVE      = "Волна",
	RIPPLE    = "Пульсация от центра",
	BREATHING = "Дыхание",
	NEON      = "Киберпанк",
	FIRE      = "Огонь и лава",
	AURORA    = "Северное сияние",
	MATRIX    = "Матрица",
	STARLIGHT = "Звёздная ночь",
	DISCO     = "Диско",
	POLICE    = "Мигалка",
	COMBAT    = "Реакция на бой",
	HP        = "По уровню здоровья",
	CAST      = "Вспышка при касте",
	REACTIVE  = "Реактивная вспышка",
} or {
	SPECTRUM  = "Spectrum",
	WAVE      = "Wave",
	RIPPLE    = "Center Ripple",
	BREATHING = "Breathing",
	NEON      = "Cyberpunk Neon",
	FIRE      = "Fire & Lava",
	AURORA    = "Aurora Borealis",
	MATRIX    = "Matrix",
	STARLIGHT = "Starlight",
	DISCO     = "Disco",
	POLICE    = "Police Strobe",
	COMBAT    = "Combat Reactive",
	HP        = "Health Based",
	CAST      = "Cast Glow",
	REACTIVE  = "Reactive Flash",
}

local MAX_PULSES = 14
local PULSE_DURATION = 0.55

local rgbFrame
local isRGBRunning = false
local isRestoringMedia = false
local optionsInjected = false

local updateTimer = 0
local valueTimer = 0
local scanTimer = 0
local reactiveHue = 0

local reactiveOverlay
local reactivePool = {}
local activePulses = {}
local hookedReactiveFrames = {}

local RGBOnUpdate

local function HSVToRGB(h, s, v)
	if s <= 0 then return v, v, v end
	h = (h % 1) * 6
	local i = floor(h)
	local f = h - i
	local p = v * (1 - s)
	local q = v * (1 - s * f)
	local t = v * (1 - s * (1 - f))

	if i == 0 then return v, t, p
	elseif i == 1 then return q, v, p
	elseif i == 2 then return p, v, t
	elseif i == 3 then return p, q, v
	elseif i == 4 then return t, p, v
	else return v, p, q end
end

local function LerpRGB(r1, g1, b1, r2, g2, b2, t)
	if t < 0 then t = 0 elseif t > 1 then t = 1 end
	return r1 + (r2 - r1) * t, g1 + (g2 - g1) * t, b1 + (b2 - b1) * t
end

local function EnsureRGBFrame()
	if not rgbFrame then
		rgbFrame = CreateFrame("Frame", "ElvUI_RGBModeFrame", UIParent)
		rgbFrame:Hide()
	end
	return rgbFrame
end

local function EnsureReactiveOverlay()
	if reactiveOverlay then return end

	reactiveOverlay = CreateFrame("Frame", nil, UIParent)
	reactiveOverlay:SetAllPoints(UIParent)
	reactiveOverlay:SetFrameStrata("FULLSCREEN_DIALOG")
	if reactiveOverlay.EnableMouse then
		reactiveOverlay:EnableMouse(false)
	end

	for i = 1, MAX_PULSES do
		local holder = CreateFrame("Frame", nil, reactiveOverlay)
		holder:SetSize(256, 256)
		if holder.EnableMouse then
			holder:EnableMouse(false)
		end
		holder:Hide()

		local glow = holder:CreateTexture(nil, "ARTWORK")
		glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
		glow:SetBlendMode("ADD")
		glow:SetPoint("CENTER", holder, "CENTER")
		glow:SetSize(140, 140)
		holder.glow = glow

		local ring = holder:CreateTexture(nil, "ARTWORK")
		ring:SetTexture("Interface\\Cooldown\\ping4")
		ring:SetBlendMode("ADD")
		ring:SetPoint("CENTER", holder, "CENTER")
		ring:SetSize(96, 96)
		holder.ring = ring

		local star1 = holder:CreateTexture(nil, "OVERLAY")
		star1:SetTexture("Interface\\Cooldown\\star4")
		star1:SetBlendMode("ADD")
		star1:SetPoint("CENTER", holder, "CENTER")
		star1:SetSize(150, 150)
		holder.star1 = star1

		local star2 = holder:CreateTexture(nil, "OVERLAY")
		star2:SetTexture("Interface\\Cooldown\\star4")
		star2:SetBlendMode("ADD")
		star2:SetPoint("CENTER", holder, "CENTER")
		star2:SetSize(120, 120)
		if star2.SetRotation then
			star2:SetRotation(0.7854)
		end
		holder.star2 = star2

		local core = holder:CreateTexture(nil, "OVERLAY")
		core:SetTexture("Interface\\Cooldown\\star4")
		core:SetBlendMode("ADD")
		core:SetPoint("CENTER", holder, "CENTER")
		core:SetSize(84, 84)
		holder.core = core

		reactivePool[i] = holder
	end
end

local function ClearReactiveVisuals()
	wipe(activePulses)
	for i = 1, #reactivePool do
		local holder = reactivePool[i]
		if holder then
			holder:Hide()
		end
	end
end

local function SpawnReactivePulse(btn)
	if not (E.db and E.db.general and E.db.general.rgbMode and E.db.general.rgbStyle == "REACTIVE") then
		return
	end
	if not btn or not btn.GetCenter or not btn.IsVisible or not btn:IsVisible() then
		return
	end

	local cx, cy = btn:GetCenter()
	if not cx or not cy then return end

	local uiScale = UIParent:GetEffectiveScale() or 1
	local bScale = (btn.GetEffectiveScale and btn:GetEffectiveScale()) or uiScale
	cx = cx * (bScale / uiScale)
	cy = cy * (bScale / uiScale)

	EnsureReactiveOverlay()

	if #activePulses >= MAX_PULSES then
		tremove(activePulses, 1)
	end

	reactiveHue = (reactiveHue + 0.13) % 1
	activePulses[#activePulses + 1] = {
		x = cx,
		y = cy,
		startTime = GetTime(),
		hueOffset = reactiveHue,
	}

	local f = EnsureRGBFrame()
	if f:GetScript("OnUpdate") ~= RGBOnUpdate then
		f:SetScript("OnUpdate", RGBOnUpdate)
	end
	if not f:IsShown() then
		f:Show()
	end
end

local function OnReactiveButtonClick(btn)
	SpawnReactivePulse(btn)
end

local function ScanReactiveButtons()
	if InCombatLockdown() then return end

	local frame = EnumerateFrames()
	while frame do
		if not hookedReactiveFrames[frame] then
			if frame.IsObjectType and frame:IsObjectType("Button") and frame.HasScript and frame:HasScript("PostClick") then
				hookedReactiveFrames[frame] = true
				pcall(frame.HookScript, frame, "PostClick", OnReactiveButtonClick)
			end
		end
		frame = EnumerateFrames(frame)
	end
end

local function RestoreOriginalColors()
	isRestoringMedia = true
	E:UpdateMedia()
	E:UpdateBorderColors()
	E:UpdateBackdropColors()
	isRestoringMedia = false
end

local function GetStyleBaseColor(style, now, speed)
	local t = now * speed

	if style == "SPECTRUM" or style == "WAVE" or style == "RIPPLE" then
		return HSVToRGB((t * 0.18) % 1, 1, 1)

	elseif style == "BREATHING" then
		local cycle = t * 0.25
		local hue = (floor(cycle) * 0.17) % 1
		local breath = 0.22 + 0.78 * (0.5 - 0.5 * cos((cycle % 1) * 2 * pi))
		return HSVToRGB(hue, 1, breath)

	elseif style == "NEON" then
		local wave = 0.5 + 0.5 * sin(t * 1.4)
		local hue = 0.52 + 0.34 * wave
		return HSVToRGB(hue % 1, 0.95, 1)

	elseif style == "FIRE" then
		local flicker = 0.72 + 0.28 * sin(t * 7.3) * cos(t * 4.1)
		local hue = 0.01 + 0.09 * (0.5 + 0.5 * sin(t * 2.1))
		return HSVToRGB(hue, 1, max(0.35, min(1, flicker)))

	elseif style == "AURORA" then
		local wave = 0.5 + 0.5 * sin(t * 0.9)
		local hue = 0.36 + 0.34 * wave
		local val = 0.65 + 0.35 * sin(t * 1.7)
		return HSVToRGB(hue, 0.9, max(0.35, val))

	elseif style == "MATRIX" then
		local pulse = 0.55 + 0.45 * (0.5 + 0.5 * sin(t * 2.4))
		return 0.06 * pulse, 0.95 * pulse, 0.22 * pulse

	elseif style == "STARLIGHT" then
		local wave = 0.5 + 0.5 * sin(t * 0.8)
		return LerpRGB(0.18, 0.32, 0.85, 0.52, 0.35, 0.95, wave)

	elseif style == "DISCO" then
		local step = floor(t * 2.6)
		local hue = (step * 0.29) % 1
		local beat = 0.65 + 0.35 * (1 - ((t * 2.6) % 1))
		return HSVToRGB(hue, 1, beat)

	elseif style == "POLICE" then
		local phase = (t * 3.2) % 2
		if phase < 1 then
			local flash = (phase < 0.35 or (phase > 0.5 and phase < 0.85)) and 1 or 0.15
			return flash, 0.05 * flash, 0.08 * flash
		else
			local p2 = phase - 1
			local flash = (p2 < 0.35 or (p2 > 0.5 and p2 < 0.85)) and 1 or 0.15
			return 0.08 * flash, 0.32 * flash, flash
		end

	elseif style == "COMBAT" then
		if UnitAffectingCombat("player") then
			local pulse = 0.55 + 0.45 * sin(t * 6.0)
			return 1.0, 0.12 * pulse, 0.04
		else
			local calm = 0.5 + 0.5 * sin(t * 1.1)
			return LerpRGB(0.12, 0.48, 0.95, 0.20, 0.80, 1.0, calm)
		end

	elseif style == "HP" then
		local hp = UnitHealth("player") or 1
		local hpMax = UnitHealthMax("player") or 1
		if hpMax <= 0 then hpMax = 1 end
		local pct = max(0, min(1, hp / hpMax))
		local r, g, b
		if pct > 0.5 then
			r, g, b = LerpRGB(1, 0.85, 0, 0.15, 0.95, 0.25, (pct - 0.5) * 2)
		else
			r, g, b = LerpRGB(1, 0.08, 0.08, 1, 0.85, 0, pct * 2)
		end
		if pct < 0.30 then
			local alarm = 0.45 + 0.55 * (0.5 + 0.5 * sin(t * 7.5))
			r, g, b = r * alarm, g * alarm, b * alarm
		end
		return r, g, b

	elseif style == "CAST" then
		local casting = UnitCastingInfo("player") or UnitChannelInfo("player")
		if casting then
			local hue = 0.10 + (t * 0.8) % 0.18
			local glow = 0.78 + 0.22 * sin(t * 10.0)
			return HSVToRGB(hue, 0.9, glow)
		else
			local wave = 0.5 + 0.5 * sin(t * 1.2)
			return LerpRGB(0.22, 0.45, 0.95, 0.52, 0.28, 0.95, wave)
		end
	end

	return HSVToRGB((t * 0.18) % 1, 1, 1)
end

local function ApplyFrameSpatialBorders(style, now, speed, baseR, baseG, baseB)
	local uiScale = UIParent:GetEffectiveScale() or 1
	local screenW = UIParent:GetWidth() or 1920
	local screenH = UIParent:GetHeight() or 1080
	if screenW <= 0 then screenW = 1920 end
	if screenH <= 0 then screenH = 1080 end

	local cx = screenW * 0.5
	local cy = screenH * 0.5
	local maxDist = sqrt(cx * cx + cy * cy)
	if maxDist <= 0 then maxDist = 1000 end

	local t = now * speed

	for frame in pairs(E.frames) do
		if frame and not frame.ignoreUpdates then
			if not frame.ignoreBorderColors then
				if frame.template == "Default" or frame.template == "Transparent" or frame.template == nil then
					if frame.IsVisible and frame:IsVisible() and frame.GetCenter then
						local fx, fy = frame:GetCenter()
						if fx and fy then
							local fScale = (frame.GetEffectiveScale and frame:GetEffectiveScale()) or uiScale
							fx = fx * (fScale / uiScale)
							fy = fy * (fScale / uiScale)

							local fr, fg, fb = baseR, baseG, baseB
							if style == "WAVE" then
								local hue = (t * 0.22 - (fx / screenW) * 0.75) % 1
								fr, fg, fb = HSVToRGB(hue, 1, 1)
							elseif style == "RIPPLE" then
								local dx, dy = fx - cx, fy - cy
								local dist = sqrt(dx * dx + dy * dy) / maxDist
								local hue = (t * 0.25 - dist * 1.1) % 1
								fr, fg, fb = HSVToRGB(hue, 1, 1)
							elseif style == "AURORA" then
								local shift = (fx / screenW) * 0.35 + (fy / screenH) * 0.15
								local hue = 0.34 + 0.36 * (0.5 + 0.5 * sin(t * 0.9 + shift * 6.0))
								fr, fg, fb = HSVToRGB(hue, 0.9, 1)
							elseif style == "MATRIX" then
								local col = floor(fx / 75)
								local colSpeed = 0.8 + ((col * 37) % 11) * 0.08
								local colPhase = ((col * 53) % 19) * 0.37
								local fall = (fy / screenH + t * 0.45 * colSpeed + colPhase) % 1
								if fall < 0.14 then
									local head = 1 - (fall / 0.14)
									fr, fg, fb = LerpRGB(0.10, 0.95, 0.25, 0.72, 1.0, 0.78, head)
								elseif fall < 0.55 then
									local trail = 1 - ((fall - 0.14) / 0.41)
									fr, fg, fb = 0.02 + 0.08 * trail, 0.22 + 0.73 * trail, 0.05 + 0.20 * trail
								else
									fr, fg, fb = 0.02, 0.18, 0.04
								end
							elseif style == "STARLIGHT" then
								local seed = abs(fx * 0.017 + fy * 0.031)
								local baseWave = 0.5 + 0.5 * sin(t * 0.8 + seed)
								fr, fg, fb = LerpRGB(0.08, 0.16, 0.58, 0.38, 0.18, 0.85, baseWave)
								local twinkle = sin(t * 2.3 + seed * 3.1) * sin(t * 3.7 + seed * 5.7)
								if twinkle > 0.62 then
									local boost = (twinkle - 0.62) / 0.38
									fr, fg, fb = LerpRGB(fr, fg, fb, 0.88, 0.96, 1.0, boost)
								end
							end
							frame:SetBackdropBorderColor(fr, fg, fb)
						else
							frame:SetBackdropBorderColor(baseR, baseG, baseB)
						end
					else
						frame:SetBackdropBorderColor(baseR, baseG, baseB)
					end
				end
			end
		else
			E.frames[frame] = nil
		end
	end

	for frame in pairs(E.unitFrameElements) do
		if frame and not frame.ignoreUpdates then
			if not frame.ignoreBorderColors then
				if frame.template == "Default" or frame.template == "Transparent" or frame.template == nil then
					frame:SetBackdropBorderColor(baseR, baseG, baseB)
				end
			end
		else
			E.unitFrameElements[frame] = nil
		end
	end
end

function RGB:ApplyReactiveFrame(now)
	EnsureReactiveOverlay()

	local i = 1
	while i <= #activePulses do
		local pulse = activePulses[i]
		local startTime = pulse and (pulse.startTime or pulse.start)
		local elapsed = startTime and (now - startTime) or PULSE_DURATION

		if elapsed >= PULSE_DURATION or elapsed < 0 then
			tremove(activePulses, i)
		else
			local holder = reactivePool[i]
			if holder then
				local progress = elapsed / PULSE_DURATION
				local inv = 1 - progress
				local easeOut = 1 - inv * inv
				local alpha = inv * inv
				local coreAlpha = inv * inv * sqrt(inv)

				local hueBase = ((pulse.hueOffset or pulse.hue or 0) + progress * 0.45) % 1
				local r1, g1, b1 = HSVToRGB(hueBase, 1, 1)
				local r2, g2, b2 = HSVToRGB((hueBase + 0.18) % 1, 0.95, 1)
				local rCore = 0.55 + 0.45 * r1
				local gCore = 0.55 + 0.45 * g1
				local bCore = 0.55 + 0.45 * b1

				holder:ClearAllPoints()
				holder:SetPoint("CENTER", reactiveOverlay, "BOTTOMLEFT", pulse.x, pulse.y)

				local glowSize = 72 + 132 * easeOut
				holder.glow:SetSize(glowSize, glowSize)
				holder.glow:SetVertexColor(r1, g1, b1, alpha * 0.95)

				local ringSize = 36 + 174 * easeOut
				holder.ring:SetSize(ringSize, ringSize)
				holder.ring:SetVertexColor(r2, g2, b2, alpha * 0.9)

				local star1Size = 68 + 148 * easeOut
				holder.star1:SetSize(star1Size, star1Size)
				holder.star1:SetVertexColor(r1, g1, b1, alpha)
				if holder.star1.SetRotation then
					holder.star1:SetRotation(progress * 1.4)
				end

				local star2Size = 54 + 122 * easeOut
				holder.star2:SetSize(star2Size, star2Size)
				holder.star2:SetVertexColor(r2, g2, b2, alpha * 0.95)
				if holder.star2.SetRotation then
					holder.star2:SetRotation(0.7854 - progress * 1.4)
				end

				local coreSize = 46 + 68 * easeOut
				holder.core:SetSize(coreSize, coreSize)
				holder.core:SetVertexColor(rCore, gCore, bCore, coreAlpha)

				holder:Show()
			end
			i = i + 1
		end
	end

	for j = #activePulses + 1, MAX_PULSES do
		local holder = reactivePool[j]
		if holder then
			holder:Hide()
		end
	end

	local bc = E.db and E.db.general and E.db.general.bordercolor
	local baseR = (bc and bc.r) or 0
	local baseG = (bc and bc.g) or 0
	local baseB = (bc and bc.b) or 0

	local pulseCount = #activePulses
	local uiScale = UIParent:GetEffectiveScale() or 1
	local maxRadius = 650
	local band = 130

	for frame in pairs(E.frames) do
		if frame and not frame.ignoreUpdates and not frame.ignoreBorderColors then
			if frame.template == "Default" or frame.template == "Transparent" or frame.template == nil then
				if pulseCount > 0 and frame.IsVisible and frame:IsVisible() and frame.GetCenter then
					local fx, fy = frame:GetCenter()
					if fx and fy then
						local fScale = (frame.GetEffectiveScale and frame:GetEffectiveScale()) or uiScale
						fx = fx * (fScale / uiScale)
						fy = fy * (fScale / uiScale)

						local bestW, waveR, waveG, waveB = 0, 0, 0, 0
						for p = 1, pulseCount do
							local pulse = activePulses[p]
							local startTime = pulse.startTime or pulse.start
							local prog = (now - startTime) / PULSE_DURATION
							local radius = prog * maxRadius
							local dx, dy = fx - pulse.x, fy - pulse.y
							local diff = abs(sqrt(dx * dx + dy * dy) - radius)

							if diff < band then
								local w = (1 - diff / band) * (1 - prog)
								if w > bestW then
									bestW = w
								end
								local hue = ((pulse.hueOffset or pulse.hue or 0) + prog * 0.45) % 1
								local pr, pg, pb = HSVToRGB(hue, 1, 1)
								waveR = waveR + pr * w
								waveG = waveG + pg * w
								waveB = waveB + pb * w
							end
						end

						if bestW > 0 then
							if waveR > 1 then waveR = 1 end
							if waveG > 1 then waveG = 1 end
							if waveB > 1 then waveB = 1 end
							local invW = 1 - bestW
							frame:SetBackdropBorderColor(
								baseR * invW + waveR,
								baseG * invW + waveG,
								baseB * invW + waveB
							)
						else
							frame:SetBackdropBorderColor(baseR, baseG, baseB)
						end
					end
				elseif frame.SetBackdropBorderColor then
					frame:SetBackdropBorderColor(baseR, baseG, baseB)
				end
			end
		end
	end

	if pulseCount == 0 and rgbFrame then
		rgbFrame:Hide()
	end
end

local function ApplyContinuousRGB(style, now, speed, updateValues)
	local r, g, b = GetStyleBaseColor(style, now, speed)

	if type(E.media.bordercolor) ~= "table" then E.media.bordercolor = {0, 0, 0} end
	E.media.bordercolor[1], E.media.bordercolor[2], E.media.bordercolor[3] = r, g, b

	if type(E.media.unitframeBorderColor) ~= "table" then E.media.unitframeBorderColor = {0, 0, 0} end
	E.media.unitframeBorderColor[1], E.media.unitframeBorderColor[2], E.media.unitframeBorderColor[3] = r, g, b

	local origBg = E.db.general.backdropcolor
	if type(E.media.backdropcolor) ~= "table" then E.media.backdropcolor = {0.1, 0.1, 0.1} end
	E.media.backdropcolor[1] = (origBg and origBg.r or 0.1) * 0.72 + r * 0.08
	E.media.backdropcolor[2] = (origBg and origBg.g or 0.1) * 0.72 + g * 0.08
	E.media.backdropcolor[3] = (origBg and origBg.b or 0.1) * 0.72 + b * 0.08

	local origFade = E.db.general.backdropfadecolor
	if type(E.media.backdropfadecolor) ~= "table" then E.media.backdropfadecolor = {0.06, 0.06, 0.06, 0.8} end
	E.media.backdropfadecolor[1] = (origFade and origFade.r or 0.06) * 0.72 + r * 0.06
	E.media.backdropfadecolor[2] = (origFade and origFade.g or 0.06) * 0.72 + g * 0.06
	E.media.backdropfadecolor[3] = (origFade and origFade.b or 0.06) * 0.72 + b * 0.06
	E.media.backdropfadecolor[4] = (origFade and origFade.a) or 0.8

	if style == "WAVE" or style == "RIPPLE" or style == "AURORA" or style == "MATRIX" or style == "STARLIGHT" then
		ApplyFrameSpatialBorders(style, now, speed, r, g, b)
	else
		E:UpdateBorderColors()
	end
	E:UpdateBackdropColors()

	if updateValues then
		if type(E.media.rgbvaluecolor) ~= "table" then E.media.rgbvaluecolor = {r, g, b} end
		E.media.rgbvaluecolor[1], E.media.rgbvaluecolor[2], E.media.rgbvaluecolor[3] = r, g, b
		E.media.hexvaluecolor = format("|cff%02x%02x%02x", floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5))
		E:ValueFuncCall()
	end
end

RGBOnUpdate = function(_, elapsed)
	if not (E.db and E.db.general and E.db.general.rgbMode) then
		if rgbFrame then
			rgbFrame:SetScript("OnUpdate", nil)
			rgbFrame:Hide()
		end
		return
	end

	local style = E.db.general.rgbStyle or "SPECTRUM"

	if style == "REACTIVE" then
		updateTimer = updateTimer + elapsed
		if updateTimer < 0.016 then return end
		updateTimer = 0
		RGB:ApplyReactiveFrame(GetTime())
		return
	end

	updateTimer = updateTimer + elapsed
	valueTimer = valueTimer + elapsed
	if updateTimer < 0.033 then return end
	updateTimer = 0

	local doValues = false
	if valueTimer >= 0.066 then
		valueTimer = 0
		doValues = true
	end

	local speed = E.db.general.rgbSpeed or 1.0
	ApplyContinuousRGB(style, GetTime(), speed, doValues)
end

function RGB:ToggleRGBMode()
	local f = EnsureRGBFrame()
	local enabled = E.db and E.db.general and E.db.general.rgbMode
	local style = (E.db and E.db.general and E.db.general.rgbStyle) or "SPECTRUM"

	if enabled then
		isRGBRunning = true
		updateTimer = 0
		valueTimer = 0

		if style == "REACTIVE" then
			RestoreOriginalColors()
			ScanReactiveButtons()
			f:SetScript("OnUpdate", RGBOnUpdate)
			if #activePulses > 0 then
				f:Show()
			else
				f:Hide()
			end
		else
			ClearReactiveVisuals()
			f:SetScript("OnUpdate", RGBOnUpdate)
			f:Show()
			ApplyContinuousRGB(style, GetTime(), E.db.general.rgbSpeed or 1.0, true)
		end
	else
		f:SetScript("OnUpdate", nil)
		f:Hide()
		ClearReactiveVisuals()
		if isRGBRunning then
			isRGBRunning = false
			RestoreOriginalColors()
		end
	end
end

function RGB:OnUpdateMedia()
	if isRestoringMedia then return end
	if E.db and E.db.general and E.db.general.rgbMode then
		local style = E.db.general.rgbStyle or "SPECTRUM"
		if style ~= "REACTIVE" then
			ApplyContinuousRGB(style, GetTime(), E.db.general.rgbSpeed or 1.0, true)
		end
	elseif isRGBRunning then
		self:ToggleRGBMode()
	end
end

function RGB:InjectOptions()
	if optionsInjected then return end
	local general = E.Options and E.Options.args and E.Options.args.general
	local media = general and general.args and general.args.media
	local colorsGroup = media and media.args and media.args.colorsGroup
	if not (colorsGroup and colorsGroup.args) then return end

	colorsGroup.args.rgbHeader = {
		order = 6,
		type = "header",
		name = LOC.HEADER,
	}

	colorsGroup.args.rgbMode = {
		order = 7,
		type = "toggle",
		name = LOC.ENABLE_NAME,
		desc = LOC.ENABLE_DESC,
		get = function()
			return E.db.general.rgbMode
		end,
		set = function(_, value)
			E.db.general.rgbMode = value
			RGB:ToggleRGBMode()
		end,
	}

	colorsGroup.args.rgbStyle = {
		order = 8,
		type = "select",
		name = LOC.STYLE_NAME,
		desc = LOC.STYLE_DESC,
		values = RGB_STYLES,
		disabled = function()
			return not E.db.general.rgbMode
		end,
		get = function()
			return E.db.general.rgbStyle or "SPECTRUM"
		end,
		set = function(_, value)
			E.db.general.rgbStyle = value
			RGB:ToggleRGBMode()
		end,
	}

	colorsGroup.args.rgbSpeed = {
		order = 9,
		type = "range",
		name = LOC.SPEED_NAME,
		desc = LOC.SPEED_DESC,
		min = 0.2,
		max = 4.0,
		step = 0.1,
		disabled = function()
			return not E.db.general.rgbMode or E.db.general.rgbStyle == "REACTIVE"
		end,
		get = function()
			return E.db.general.rgbSpeed or 1.0
		end,
		set = function(_, value)
			E.db.general.rgbSpeed = value
		end,
	}

	optionsInjected = true
end

function RGB:OnToggleOptionsUI()
	self:InjectOptions()
	if E.db and E.db.general and E.db.general.rgbMode and E.db.general.rgbStyle == "REACTIVE" then
		ScanReactiveButtons()
	end
end

function RGB:ADDON_LOADED(_, addon)
	if addon == "ElvUI_OptionsUI" then
		self:InjectOptions()
	elseif E.db and E.db.general and E.db.general.rgbMode and E.db.general.rgbStyle == "REACTIVE" then
		ScanReactiveButtons()
	end
end

function RGB:PLAYER_REGEN_ENABLED()
	if E.db and E.db.general and E.db.general.rgbMode and E.db.general.rgbStyle == "REACTIVE" then
		ScanReactiveButtons()
	end
end

function RGB:OnEventUpdate()
	if E.db and E.db.general and E.db.general.rgbMode and E.db.general.rgbStyle == "REACTIVE" then
		local now = GetTime()
		if now - scanTimer > 2 then
			scanTimer = now
			ScanReactiveButtons()
		end
	end
end

function RGB:Initialize()
	self:RegisterEvent("ADDON_LOADED")
	self:RegisterEvent("PLAYER_REGEN_ENABLED")
	self:RegisterEvent("PLAYER_ENTERING_WORLD", "OnEventUpdate")

	self:SecureHook(E, "UpdateMedia", "OnUpdateMedia")
	self:SecureHook(E, "ToggleOptionsUI", "OnToggleOptionsUI")
	self:SecureHook("ShowUIPanel", "OnEventUpdate")

	if IsAddOnLoaded("ElvUI_OptionsUI") then
		self:InjectOptions()
	end

	self:ToggleRGBMode()
end

E:RegisterModule(RGB:GetName())
--Ничего не трогать, а то Дёма обидится!