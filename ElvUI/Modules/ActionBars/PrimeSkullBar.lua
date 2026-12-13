local E, L, V, P, G = unpack(select(2, ...)); --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local AB = E:GetModule("ActionBars")

--Lua functions
local _G = _G
local select, type, unpack = select, type, unpack
local ceil, floor, max = math.ceil, math.floor, math.max
local strfind, strlower = string.find, string.lower

--WoW API / Variables
local CreateFrame = CreateFrame
local InCombatLockdown = InCombatLockdown
local IsShiftKeyDown = IsShiftKeyDown
local hooksecurefunc = hooksecurefunc

local LSM = E.Libs.LSM
local NUM_SKULL_BUTTONS = 12
local HANDLE_WIDTH = 20

local bar = CreateFrame("Frame", "ElvUI_BarPrimeSkull", E.UIParent)
bar:SetFrameStrata("LOW")

AB.primeSkullHandledButtons = AB.primeSkullHandledButtons or {}

local function GetMoverTitle()
	return (L and rawget(L, "Prime Skull Bar")) or "Панель черепа-стража"
end

local function GetSkullFrame()
	return _G.PrimeSkullBarFrame
end

local function GetSkullHandle()
	local frame = GetSkullFrame()
	return _G.PrimeSkullBarHandle or (frame and frame.handle)
end

local function IsHandleEnabled()
	local db = AB.db and AB.db.barPrimeSkull
	return db and db.enabled and db.showHandle
end

local function StartBarDrag()
	local mover = bar.mover
	if not mover or mover.elvPrimeDragging then return end
	if InCombatLockdown() then
		if ERR_NOT_IN_COMBAT then
			E:Print(ERR_NOT_IN_COMBAT)
		end
		return
	end

	mover.elvPrimeDragging = true
	mover.elvPrimeWasHidden = not mover:IsShown()
	if mover.elvPrimeWasHidden then
		mover:SetAlpha(0)
		mover:EnableMouse(false)
		mover:Show()
	end

	local Sticky = E.Libs and E.Libs.SimpleSticky
	if E.db and E.db.general and E.db.general.stickyFrames and Sticky and E.snapBars then
		local snapOffset = mover.snapOffset or -2
		Sticky:StartMoving(mover, E.snapBars, snapOffset, snapOffset, snapOffset, snapOffset)
	else
		mover:StartMoving()
	end
end

local function StopBarDrag()
	local mover = bar.mover
	if not mover or not mover.elvPrimeDragging then return end
	mover.elvPrimeDragging = nil

	local Sticky = E.Libs and E.Libs.SimpleSticky
	if E.db and E.db.general and E.db.general.stickyFrames and Sticky then
		Sticky:StopMoving(mover)
	else
		mover:StopMovingOrSizing()
	end

	if not InCombatLockdown() and E.CalculateMoverPoints and E.SaveMoverPosition then
		local x2, y2, p2 = E:CalculateMoverPoints(mover)
		mover:ClearAllPoints()
		mover:Point(p2, E.UIParent, p2, x2, y2)
		E:SaveMoverPosition("ElvBar_PrimeSkull")
	end

	mover:SetUserPlaced(false)

	if mover.elvPrimeWasHidden then
		mover.elvPrimeWasHidden = nil
		if not E.configMode then
			mover:Hide()
		end
		mover:SetAlpha(1)
		mover:EnableMouse(true)
	end
end

local function HideRegionSafely(region, checkHandle)
	if not region then return end
	if checkHandle and IsHandleEnabled() then return end

	if region.Hide then region:Hide() end
	if region.SetAlpha then region:SetAlpha(0) end
	if region.EnableMouse then region:EnableMouse(false) end

	if not region.elvPrimeHooked then
		if region.Show then
			hooksecurefunc(region, "Show", function(self)
				if self.elvPrimeHiding then return end
				if checkHandle and IsHandleEnabled() then return end
				self.elvPrimeHiding = true
				self:Hide()
				if self.SetAlpha then self:SetAlpha(0) end
				self.elvPrimeHiding = nil
			end)
		end
		if region.SetAlpha then
			hooksecurefunc(region, "SetAlpha", function(self, alpha)
				if self.elvPrimeHiding then return end
				if checkHandle and IsHandleEnabled() then return end
				if alpha and alpha ~= 0 then
					self.elvPrimeHiding = true
					self:SetAlpha(0)
					self.elvPrimeHiding = nil
				end
			end)
		end
		region.elvPrimeHooked = true
	end
end

local function HidePlateAndSyncHandle()
	local frame = GetSkullFrame()
	HideRegionSafely(_G.PrimeSkullBarPlate or (frame and frame.plate), false)

	local handle = GetSkullHandle()
	if handle and not IsHandleEnabled() then
		HideRegionSafely(handle, true)
	end
end

local function SyncBarVisuals()
	local db = AB.db and AB.db.barPrimeSkull
	if not db then return end

	if not db.enabled then
		if bar.backdrop then bar.backdrop:Hide() end
		bar:SetAlpha(0)
		return
	end

	local frame = GetSkullFrame()
	if frame and frame:IsShown() then
		if bar.backdrop then
			if db.backdrop == true then
				bar.backdrop:Show()
			else
				bar.backdrop:Hide()
			end
		end

		if bar.mouseover then
			bar:SetAlpha(0)
		else
			bar:SetAlpha(db.alpha or 1)
		end
	else
		if bar.backdrop then
			bar.backdrop:Hide()
		end
		bar:SetAlpha(0)
	end
end

local function OnBarEnter()
	local db = AB.db and AB.db.barPrimeSkull
	if not db or not db.enabled then return end

	local frame = GetSkullFrame()
	if not frame or not frame:IsShown() then return end

	if AB.fadeParent and bar:GetParent() == AB.fadeParent then
		if not AB.fadeParent.mouseLock then
			E:UIFrameFadeIn(AB.fadeParent, 0.2, AB.fadeParent:GetAlpha(), 1)
		end
	end

	if bar.mouseover then
		E:UIFrameFadeIn(bar, 0.2, bar:GetAlpha(), db.alpha or 1)
	end
end

local function OnBarLeave()
	local db = AB.db and AB.db.barPrimeSkull
	if not db or not db.enabled then return end

	local frame = GetSkullFrame()
	if not frame or not frame:IsShown() then return end

	if AB.fadeParent and bar:GetParent() == AB.fadeParent then
		if not AB.fadeParent.mouseLock then
			E:UIFrameFadeOut(AB.fadeParent, 0.2, AB.fadeParent:GetAlpha(), 1 - (AB.db.globalFadeAlpha or 0))
		end
	end

	if bar.mouseover then
		E:UIFrameFadeOut(bar, 0.2, bar:GetAlpha(), 0)
	end
end

local function UpdateHandle(size, sideSpacing, point, horizontalGrowth, verticalGrowth)
	local handle = GetSkullHandle()
	if not handle then return end

	if not IsHandleEnabled() then
		if handle.RegisterForDrag then
			handle:RegisterForDrag()
		end
		HideRegionSafely(handle, true)
		return E:Scale(0)
	end

	local handleWidth = E:Scale(HANDLE_WIDTH)

	-- Ensure hooks exist so turning showHandle off later stays respected
	if not handle.elvPrimeHooked then
		HideRegionSafely(handle, true)
	end

	handle.elvPrimeHiding = true
	handle:Show()
	handle:SetAlpha(1)
	handle:EnableMouse(true)
	if handle.RegisterForDrag then
		handle:RegisterForDrag("LeftButton")
	end
	local hx, hy
	if horizontalGrowth == "RIGHT" then
		hx = sideSpacing
	else
		hx = -sideSpacing
	end
	if verticalGrowth == "UP" then
		hy = sideSpacing
	else
		hy = -sideSpacing
	end

	handle.elvPrimeAnchorPoint = point
	handle.elvPrimeAnchorX = hx
	handle.elvPrimeAnchorY = hy
	handle.elvPrimeSettingPoint = true
	handle:ClearAllPoints()
	handle:Size(handleWidth, size)
	handle:Point(point, bar, point, hx, hy)
	handle.elvPrimeSettingPoint = nil

	if not handle.elvPointHooked then
		hooksecurefunc(handle, "SetPoint", function(self)
			if self.elvPrimeSettingPoint or InCombatLockdown() then return end
			if not IsHandleEnabled() or not self.elvPrimeAnchorPoint then return end
			self.elvPrimeSettingPoint = true
			self:ClearAllPoints()
			self:Point(self.elvPrimeAnchorPoint, bar, self.elvPrimeAnchorPoint, self.elvPrimeAnchorX or 0, self.elvPrimeAnchorY or 0)
			self.elvPrimeSettingPoint = nil
		end)
		handle.elvPointHooked = true
	end

	if not handle.backdrop then
		handle:CreateBackdrop(AB.db and AB.db.transparentButtons and "Transparent", true)
		if handle.backdrop then
			handle.backdrop:SetAllPoints()
		end
	end

	if not handle.elvDragWrapped then
		handle.elvOrigOnDragStart = handle:GetScript("OnDragStart")
		handle.elvOrigOnDragStop = handle:GetScript("OnDragStop")

		handle:SetScript("OnDragStart", function(self, ...)
			if IsHandleEnabled() then
				StartBarDrag()
			elseif self.elvOrigOnDragStart then
				self.elvOrigOnDragStart(self, ...)
			end
		end)

		handle:SetScript("OnDragStop", function(self, ...)
			if bar.mover and bar.mover.elvPrimeDragging then
				StopBarDrag()
			elseif self.elvOrigOnDragStop then
				self.elvOrigOnDragStop(self, ...)
			end
		end)

		handle:HookScript("OnHide", function()
			if bar.mover and bar.mover.elvPrimeDragging then
				StopBarDrag()
			end
		end)

		handle.elvDragWrapped = true
	end

	if not handle.elvHoverHooked then
		handle:HookScript("OnEnter", OnBarEnter)
		handle:HookScript("OnLeave", OnBarLeave)
		handle.elvHoverHooked = true
	end

	handle.elvPrimeHiding = nil
	return handleWidth
end

local function StyleSkullButton(button, size, useMasque)
	if not button then return end

	local name = button:GetName()
	local icon = name and _G[name.."Icon"]
	local count = name and _G[name.."Count"]
	local flash = name and _G[name.."Flash"]
	local hotkey = name and _G[name.."HotKey"]
	local border = name and _G[name.."Border"]
	local macroText = name and _G[name.."Name"]
	local normal = name and _G[name.."NormalTexture"]
	local normal2 = button.GetNormalTexture and button:GetNormalTexture()
	local buttonCooldown = name and _G[name.."Cooldown"]
	local autoCast = name and _G[name.."AutoCastable"]
	local shine = name and _G[name.."Shine"]

	local db = AB.db
	local color = db and db.fontColor or {r = 1, g = 1, b = 1}
	local countPosition = (db and db.countTextPosition) or "BOTTOMRIGHT"
	local countXOffset = (db and db.countTextXOffset) or 0
	local countYOffset = (db and db.countTextYOffset) or 2
	local font = LSM and db and LSM:Fetch("font", db.font)
	local fontSize = (db and db.fontSize) or 12
	local fontOutline = (db and db.fontOutline) or "OUTLINE"

	button.useMasque = useMasque

	if flash then flash:SetTexture(nil) end
	if normal then normal:SetTexture(nil); normal:Hide(); normal:SetAlpha(0) end
	if normal2 and normal2 ~= normal then normal2:SetTexture(nil); normal2:Hide(); normal2:SetAlpha(0) end
	if border and not button.useMasque then border:Kill() end

	if not button.elvNormalHooked then
		hooksecurefunc(button, "SetNormalTexture", function(self)
			local n = self:GetName() and _G[self:GetName().."NormalTexture"]
			local n2 = self.GetNormalTexture and self:GetNormalTexture()
			if n then n:SetTexture(nil); n:Hide(); n:SetAlpha(0) end
			if n2 then n2:SetTexture(nil); n2:Hide(); n2:SetAlpha(0) end
		end)
		button.elvNormalHooked = true
	end

	-- Scan unnamed button regions: hide inherited slot background (Bags) and resize lock icon if present
	local numRegions = button.GetNumRegions and button:GetNumRegions() or 0
	for rIdx = 1, numRegions do
		local region = select(rIdx, button:GetRegions())
		if region and region:GetObjectType() == "Texture" and not region:GetName() then
			local tex = region:GetTexture()
			if type(tex) == "string" then
				local lowerTex = strlower(tex)
				if strfind(lowerTex, "containerframe\\bags", 1, true) then
					HideRegionSafely(region, false)
				elseif strfind(lowerTex, "petbattle-lockicon", 1, true) then
					button.primeLockIcon = region
				end
			end
		end
	end

	if button.primeLockIcon then
		local lockSize = E:Scale(max(12, floor(size * 0.52)))
		button.primeLockIcon:ClearAllPoints()
		button.primeLockIcon:Point("CENTER", button, "CENTER", 0, 0)
		button.primeLockIcon:Size(lockSize)
		button.primeLockIcon:SetDrawLayer("OVERLAY")
	end

	if count then
		count:ClearAllPoints()
		count:Point(countPosition, countXOffset, countYOffset)
		if font then
			count:FontTemplate(font, fontSize, fontOutline)
		end
		count:SetTextColor(color.r, color.g, color.b)
	end

	if macroText then
		macroText:ClearAllPoints()
		macroText:Point("BOTTOM", 0, 1)
		if font then
			macroText:FontTemplate(font, fontSize, fontOutline)
		end
		macroText:SetTextColor(color.r, color.g, color.b)
	end

	if not button.backdrop and not button.useMasque then
		button:CreateBackdrop(db and db.transparentButtons and "Transparent", true)
		if button.backdrop then
			button.backdrop:SetAllPoints()
		end
	end

	if icon then
		icon:SetTexCoord(unpack(E.TexCoords))
		icon:SetInside()
	end

	if hotkey then
		if db and (db.hotkeytext or db.useRangeColorText) then
			if font then
				hotkey:FontTemplate(font, fontSize, fontOutline)
			end
			hotkey:SetTextColor(color.r, color.g, color.b)
		end

		local text = hotkey:GetText()
		if text == RANGE_INDICATOR and LSM then
			hotkey:FontTemplate(LSM:Fetch("font", [[Fonts\NIM_____.ttf]]), hotkey.fontSize, hotkey.fontStyle)
		end

		AB:FixKeybindText(button)
	end

	if not button.useMasque then
		button:StyleButton()
	else
		button:StyleButton(true, true, true)
	end

	if autoCast then
		local autoCastSize = (size / 2) - (size / 7.5)
		autoCast:SetOutside(button, autoCastSize, autoCastSize)
	end

	if shine then
		shine:Size(size - E.Border * 2)
	end

	if buttonCooldown then
		buttonCooldown:SetInside()
		if not AB.primeSkullHandledButtons[button] then
			buttonCooldown.CooldownOverride = "actionbar"
			if E.RegisterCooldown then
				E:RegisterCooldown(buttonCooldown)
			end
		end
	end

	if button.RegisterForDrag then
		button:RegisterForDrag("LeftButton")
	end

	if not button.elvDragWrapped then
		button.elvOrigOnDragStart = button:GetScript("OnDragStart")
		button.elvOrigOnDragStop = button:GetScript("OnDragStop")

		button:SetScript("OnDragStart", function(self, ...)
			if IsShiftKeyDown() then
				if IsHandleEnabled() then
					StartBarDrag()
				end
			elseif self.elvOrigOnDragStart then
				self.elvOrigOnDragStart(self, ...)
			end
		end)

		button:SetScript("OnDragStop", function(self, ...)
			if bar.mover and bar.mover.elvPrimeDragging then
				StopBarDrag()
			elseif self.elvOrigOnDragStop then
				self.elvOrigOnDragStop(self, ...)
			end
		end)

		button:HookScript("OnHide", function()
			if bar.mover and bar.mover.elvPrimeDragging then
				StopBarDrag()
			end
		end)

		button.elvDragWrapped = true
	end

	if not button.elvHoverHooked then
		button:HookScript("OnEnter", OnBarEnter)
		button:HookScript("OnLeave", OnBarLeave)

		if (AB.LBFGroup or AB.MSQGroup) and E.private.actionbar and E.private.actionbar.lbf and E.private.actionbar.lbf.enable then
			(AB.LBFGroup or AB.MSQGroup):AddButton(button)
		end
		button.elvHoverHooked = true
	end

	AB.primeSkullHandledButtons[button] = true
end

function AB:PositionAndSizeBarPrimeSkull()
	if not bar or not bar.initialized then return end

	if InCombatLockdown() then
		self.NeedsPositionAndSizeBarPrimeSkull = true
		self:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end

	local db = self.db and self.db.barPrimeSkull
	if not db then return end

	local buttonSpacing = E:Scale(db.buttonspacing or 2)
	local backdropSpacing = E:Scale(db.backdropSpacing or db.buttonspacing or 2)
	local buttonsPerRow = db.buttonsPerRow or NUM_SKULL_BUTTONS
	local numButtons = db.buttons or NUM_SKULL_BUTTONS
	local size = E:Scale(db.buttonsize or 32)
	local point = db.point or "BOTTOMLEFT"
	local widthMult = db.widthMult or 1
	local heightMult = db.heightMult or 1

	bar.db = db

	if numButtons < 1 then numButtons = 1 end
	if numButtons > NUM_SKULL_BUTTONS then numButtons = NUM_SKULL_BUTTONS end
	if buttonsPerRow < 1 then buttonsPerRow = 1 end
	if numButtons < buttonsPerRow then
		buttonsPerRow = numButtons
	end

	local numColumns = ceil(numButtons / buttonsPerRow)
	if numColumns < 1 then
		numColumns = 1
	end

	if db.backdrop ~= true then
		widthMult = 1
		heightMult = 1
	end

	local horizontalGrowth, verticalGrowth
	if point == "TOPLEFT" or point == "TOPRIGHT" then
		verticalGrowth = "DOWN"
	else
		verticalGrowth = "UP"
	end

	if point == "BOTTOMLEFT" or point == "TOPLEFT" then
		horizontalGrowth = "RIGHT"
	else
		horizontalGrowth = "LEFT"
	end

	local sideSpacing = (db.backdrop == true and (E.Border + backdropSpacing) or E.Spacing)
	local handleExtraWidth = 0
	if IsHandleEnabled() and GetSkullHandle() then
		handleExtraWidth = E:Scale(HANDLE_WIDTH) + buttonSpacing
	end

	local barWidth = (size * (buttonsPerRow * widthMult)) + ((buttonSpacing * (buttonsPerRow - 1)) * widthMult) + (buttonSpacing * (widthMult - 1)) + (sideSpacing * 2) + handleExtraWidth
	local barHeight = (size * (numColumns * heightMult)) + ((buttonSpacing * (numColumns - 1)) * heightMult) + (buttonSpacing * (heightMult - 1)) + (sideSpacing * 2)
	bar:Width(barWidth)
	bar:Height(barHeight)

	local frame = GetSkullFrame()
	if frame then
		frame:SetParent(bar)
		frame.elvPrimeSettingPoint = true
		frame:ClearAllPoints()
		frame:SetAllPoints(bar)
		frame.elvPrimeSettingPoint = nil
		frame:EnableMouse(false)
		HidePlateAndSyncHandle()
	end

	UpdateHandle(size, sideSpacing, point, horizontalGrowth, verticalGrowth)

	if db.enabled then
		bar:SetScale(1)
		bar:Show()
		if bar.mover then
			E:EnableMover(bar.mover:GetName())
		end
	else
		bar:SetScale(0.0001)
		bar:Hide()
		if bar.mover then
			E:DisableMover(bar.mover:GetName())
		end
	end

	bar.mouseover = db.mouseover

	if db.inheritGlobalFade and self.fadeParent then
		bar:SetParent(self.fadeParent)
	else
		bar:SetParent(E.UIParent)
	end

	local useMasque = ((self.LBFGroup or self.MSQGroup) and E.private.actionbar and E.private.actionbar.lbf and E.private.actionbar.lbf.enable) and true or nil

	local button, lastButton, lastColumnButton
	for i = 1, NUM_SKULL_BUTTONS do
		button = _G["PrimeSkullBarButton"..i]
		if button then
			lastButton = _G["PrimeSkullBarButton"..(i - 1)]
			lastColumnButton = _G["PrimeSkullBarButton"..(i - buttonsPerRow)]

			button:ClearAllPoints()
			button:Size(size)

			if i == 1 then
				local x, y
				if point == "BOTTOMLEFT" then
					x, y = sideSpacing + handleExtraWidth, sideSpacing
				elseif point == "TOPRIGHT" then
					x, y = -(sideSpacing + handleExtraWidth), -sideSpacing
				elseif point == "TOPLEFT" then
					x, y = sideSpacing + handleExtraWidth, -sideSpacing
				else
					x, y = -(sideSpacing + handleExtraWidth), sideSpacing
				end

				button:Point(point, bar, point, x, y)
			elseif (i - 1) % buttonsPerRow == 0 and lastColumnButton then
				local y = -buttonSpacing
				local buttonPoint, anchorPoint = "TOP", "BOTTOM"
				if verticalGrowth == "UP" then
					y = buttonSpacing
					buttonPoint = "BOTTOM"
					anchorPoint = "TOP"
				end
				button:Point(buttonPoint, lastColumnButton, anchorPoint, 0, y)
			elseif lastButton then
				local x = buttonSpacing
				local buttonPoint, anchorPoint = "LEFT", "RIGHT"
				if horizontalGrowth == "LEFT" then
					x = -buttonSpacing
					buttonPoint = "RIGHT"
					anchorPoint = "LEFT"
				end
				button:Point(buttonPoint, lastButton, anchorPoint, x, 0)
			end

			if i > numButtons then
				button:SetScale(0.0001)
				button:SetAlpha(0)
				button:EnableMouse(false)
			else
				button:SetScale(1)
				button:SetAlpha(1)
				button:EnableMouse(true)
			end

			StyleSkullButton(button, size, useMasque)
		end
	end

	SyncBarVisuals()

	local onSizeChanged = bar:GetScript("OnSizeChanged")
	if onSizeChanged then
		onSizeChanged(bar)
	end

	if self.LBFGroup and E.private.actionbar and E.private.actionbar.lbf and E.private.actionbar.lbf.enable then
		self.LBFGroup:Skin(E.private.actionbar.lbf.skin)
	elseif self.MSQGroup and E.private.actionbar and E.private.actionbar.lbf and E.private.actionbar.lbf.enable then
		self.MSQGroup:ReSkin()
	end
end

function AB:CreateBarPrimeSkull()
	if bar.initialized then return end

	local frame = GetSkullFrame()
	if not frame then
		if not self.primeSkullWaitRegistered then
			self.primeSkullWaitRegistered = true
			self:RegisterEvent("PLAYER_ENTERING_WORLD", function()
				if GetSkullFrame() and not bar.initialized then
					AB:CreateBarPrimeSkull()
				end
			end)
		end
		return
	end

	bar:CreateBackdrop(self.db and self.db.transparentBackdrops and "Transparent")
	if bar.backdrop then
		bar.backdrop:SetAllPoints()
	end
	bar:Point("BOTTOM", E.UIParent, "BOTTOM", 0, 235)
	bar:EnableMouse(false)

	bar:HookScript("OnEnter", OnBarEnter)
	bar:HookScript("OnLeave", OnBarLeave)

	frame:HookScript("OnShow", function()
		HidePlateAndSyncHandle()
		SyncBarVisuals()
		if not InCombatLockdown() then
			AB:PositionAndSizeBarPrimeSkull()
		else
			AB.NeedsPositionAndSizeBarPrimeSkull = true
			AB:RegisterEvent("PLAYER_REGEN_ENABLED")
		end
	end)

	frame:HookScript("OnHide", function()
		if bar.mover and bar.mover.elvPrimeDragging then
			StopBarDrag()
		end
		SyncBarVisuals()
	end)

	hooksecurefunc(frame, "SetPoint", function(self)
		if self.elvPrimeSettingPoint or InCombatLockdown() then return end
		self.elvPrimeSettingPoint = true
		self:ClearAllPoints()
		self:SetAllPoints(bar)
		self.elvPrimeSettingPoint = nil
	end)

	hooksecurefunc(frame, "SetUserPlaced", function(self, placed)
		if placed or self.elvPrimeResetting or InCombatLockdown() then return end
		self.elvPrimeResetting = true
		E:ResetMovers(GetMoverTitle())
		AB:PositionAndSizeBarPrimeSkull()
		self.elvPrimeResetting = nil
	end)

	E:CreateMover(bar, "ElvBar_PrimeSkull", GetMoverTitle(), nil, nil, nil, "ALL,ACTIONBARS", nil, "actionbar,barPrimeSkull")

	bar.initialized = true
	self:PositionAndSizeBarPrimeSkull()
end

hooksecurefunc(AB, "Initialize", function(self)
	if not self.Initialized then return end
	if E.private.actionbar and E.private.actionbar.enable ~= true then return end
	self:CreateBarPrimeSkull()
end)

hooksecurefunc(AB, "UpdateButtonSettings", function(self)
	if not self.Initialized then return end
	if E.private.actionbar and E.private.actionbar.enable ~= true then return end
	if bar.initialized then
		self:PositionAndSizeBarPrimeSkull()
	else
		self:CreateBarPrimeSkull()
	end
end)

hooksecurefunc(AB, "PLAYER_REGEN_ENABLED", function(self)
	if self.NeedsPositionAndSizeBarPrimeSkull then
		self.NeedsPositionAndSizeBarPrimeSkull = nil
		if bar.initialized then
			self:PositionAndSizeBarPrimeSkull()
		end
	end
end)
