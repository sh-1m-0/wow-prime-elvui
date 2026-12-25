local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")
local PS = S and S.PrimeSkin
if not PS then return end

--Lua functions
local _G = _G
local ipairs, pairs, select, unpack = ipairs, pairs, select, unpack
local max = math.max

--WoW API
local CreateFrame = CreateFrame
local hooksecurefunc = hooksecurefunc

local COL_PRIMARY_BG     = { 0.19, 0.15, 0.09, 0.95 }
local COL_PRIMARY_HOVER  = { 0.26, 0.20, 0.11, 0.98 }
local COL_PRIMARY_BORDER = { 0.85, 0.68, 0.22, 0.95 }
local COL_DISABLED_BG    = { 0.07, 0.07, 0.07, 0.72 }
local COL_DISABLED_BDR   = { 0.18, 0.18, 0.18, 0.85 }
local COL_TAB_BORDER     = { 0.24, 0.24, 0.24, 0.90 }
local COL_TAB_HOVER_BDR  = { 0.58, 0.48, 0.22, 0.95 }

local function MuteTex(t)
	if not t then return end
	t:SetTexture(nil)
	t:SetAlpha(0)
	t:Hide()
	t.SetTexture = E.noop
	t.SetAlpha = E.noop
	t.Show = E.noop
end

local function StyleCard(frame, bgCol)
	if not frame then return end
	frame:SetTemplate("Default")
	frame:SetBackdropColor(unpack(bgCol or PS.COL_CARD_BG))
	frame:SetBackdropBorderColor(unpack(COL_TAB_BORDER))
end

local function KillSlice3(s)
	if not s then return end
	MuteTex(s.l)
	MuteTex(s.m)
	MuteTex(s.r)
	s.SetAlpha = E.noop
	s.Show = E.noop
	s.SetVertexColor = E.noop
end

local function RefreshButtonState(b)
	if not b or not b._elvPbgBtn then return end
	if b.off then
		b:SetBackdropColor(unpack(COL_DISABLED_BG))
		b:SetBackdropBorderColor(unpack(COL_DISABLED_BDR))
		if b.label then b.label:SetAlpha(0.45) end
	elseif b._elvPbgHover then
		b:SetBackdropColor(unpack(b._elvHoverBg))
		b:SetBackdropBorderColor(unpack(b._elvHoverBorder))
		if b.label then b.label:SetAlpha(1) end
	else
		b:SetBackdropColor(unpack(b._elvBaseBg))
		b:SetBackdropBorderColor(unpack(b._elvBaseBorder))
		if b.label then b.label:SetAlpha(1) end
	end
end

local function SkinPbgWindow(f, w, h, frameTex, inner, wide)
	if not f or f._elvPbgWindow then return end
	f._elvPbgWindow = true

	if f.bg then MuteTex(f.bg) end
	if f.art and f.art.GetNumRegions then
		for i = 1, f.art:GetNumRegions() do
			local r = select(i, f.art:GetRegions())
			if r and r:IsObjectType("Texture") then
				MuteTex(r)
			end
		end
	end

	local dx, dy, pw, ph
	if wide and inner then
		dx = inner[1] - 10
		dy = (frameTex == "frame_q" and 144 or inner[2]) - 34
		pw = inner[3] + 10 - dx
		ph = inner[4] + 10 - dy
	elseif inner then
		dx = inner[1] - 8
		dy = inner[2] - 32
		pw = inner[3] + 8 - dx
		ph = inner[4] + 8 - dy
	else
		dx, dy, pw, ph = 0, 0, w, h
	end

	local pane = CreateFrame("Frame", nil, f)
	pane:SetPoint("TOPLEFT", f, "TOPLEFT", dx, -dy)
	pane:SetSize(pw, ph)
	pane:SetFrameLevel(max(1, f:GetFrameLevel()))
	pane:EnableMouse(false)
	pane:SetTemplate("Transparent")
	PS.CreateHeaderStrip(pane, 28)

	f.primeSurface = pane
	f.ApplyPrimeSurface = nil
	f:SetHitRectInsets(dx, max(0, w - (dx + pw)), dy, max(0, h - (dy + ph)))

	if f.title then
		f.title:SetFont(STANDARD_TEXT_FONT, 14)
		f.title:SetTextColor(unpack(PS.COL_GOLD))
		local function PlaceTitle()
			if f.title._elvPlacing then return end
			f.title._elvPlacing = true
			f.title:ClearAllPoints()
			f.title:SetPoint("CENTER", pane, "TOP", 0, -14)
			f.title._elvPlacing = nil
		end
		PlaceTitle()
		hooksecurefunc(f.title, "SetPoint", PlaceTitle)
	end

	if f.closeBtn then
		local cb = f.closeBtn
		if cb.glow then MuteTex(cb.glow) end
		cb:SetScript("OnEnter", nil)
		cb:SetScript("OnLeave", nil)
		PS.SkinCloseBtn(cb, pane, -3, -2)
		cb:SetFrameLevel(f.art and (f.art:GetFrameLevel() + 2) or (f:GetFrameLevel() + 22))
	end
end

local function SkinQueueRow(b)
	if not b or b._elvPbgRow then return end
	b._elvPbgRow = true

	KillSlice3(b.plate)
	KillSlice3(b.hover)
	if b.glow then MuteTex(b.glow) end

	b:SetTemplate("Default")
	b:SetBackdropColor(unpack(PS.COL_CARD_BG))
	b:SetBackdropBorderColor(unpack(COL_TAB_BORDER))

	if b.selTex then
		b.selTex:SetTexture(E.media.blankTex)
		b.selTex:SetVertexColor(0.85, 0.68, 0.22, 0.16)
		b.selTex:ClearAllPoints()
		b.selTex:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
		b.selTex:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
	end

	if b.thumb then
		b.thumb:SetTexCoord(0.04, 0.96, 0.06, 0.94)
	end

	local function UpdateRowBorder(self)
		local state = self.on and 1 or (self._elvHover and 2 or 3)
		if self._elvBdrState == state then return end
		self._elvBdrState = state
		if state == 1 then
			self:SetBackdropBorderColor(unpack(PS.COL_GOLD))
		elseif state == 2 then
			self:SetBackdropBorderColor(unpack(COL_TAB_HOVER_BDR))
		else
			self:SetBackdropBorderColor(unpack(COL_TAB_BORDER))
		end
	end
	b._elvUpdateBorder = UpdateRowBorder

	b:HookScript("OnEnter", function(self)
		self._elvHover = true
		if not self.on then
			self:SetBackdropColor(unpack(PS.COL_BTN_HOVER))
		end
		UpdateRowBorder(self)
	end)
	b:HookScript("OnLeave", function(self)
		self._elvHover = nil
		self:SetBackdropColor(unpack(PS.COL_CARD_BG))
		UpdateRowBorder(self)
	end)
end

local function SyncQueueRowBorders(F)
	if not F or not F.content then return end
	for i = 1, F.content:GetNumChildren() do
		local c = select(i, F.content:GetChildren())
		if c and c._elvUpdateBorder then
			c:_elvUpdateBorder()
		end
	end
end

local function SkinHelpSlider(panel)
	if not panel or panel._elvPbgHelpSkinned then return end
	panel._elvPbgHelpSkinned = true

	local function Walk(fr)
		if not fr or not fr.GetNumChildren then return end
		for i = 1, fr:GetNumChildren() do
			local c = select(i, fr:GetChildren())
			if c then
				if c:IsObjectType("Slider") and not c._elvPbgSlider then
					c._elvPbgSlider = true
					c:SetTemplate("Default")
					c:SetBackdropColor(unpack(PS.COL_BAR_BG))
					local thumb = c:GetThumbTexture()
					if thumb then
						thumb:SetTexture(E.media.blankTex)
						thumb:SetVertexColor(0.55, 0.55, 0.55, 0.95)
						thumb:SetWidth(8)
					end
				end
				Walk(c)
			end
		end
	end
	Walk(panel)
end

local function SkinQueueFrame(F)
	if not F or F._elvPbgQueueSkinned then return end
	F._elvPbgQueueSkinned = true

	if F.content then
		for i = 1, F.content:GetNumChildren() do
			local c = select(i, F.content:GetChildren())
			if c and c:IsObjectType("Button") and c.plate and c.selTex then
				SkinQueueRow(c)
			end
		end
	end

	if F.card1 then
		StyleCard(F.card1, PS.COL_CARD_BG)
	end
	if F.card2 then
		StyleCard(F.card2, PS.COL_CARD_BG)
	end

	if F.roster then
		F.roster:SetTemplate("Transparent")
	end

	if F.rkBox then
		F.rkBox:ClearAllPoints()
		F.rkBox:SetPoint("TOPLEFT", F, "TOPLEFT", 64, -364)
		F.rkBox:SetHeight(192)
		if F.rkBox.cb and F.rkBox.cb.box then
			F.rkBox.cb.box:SetTexture(0.05, 0.05, 0.05, 0.95)
		end
	end

	if F.hg then
		F.hg:ClearAllPoints()
		F.hg:SetPoint("TOPLEFT", F, "TOPLEFT", 64, -568)
	end
	if F.wg then
		F.wg:ClearAllPoints()
		F.wg:SetPoint("LEFT", F, "TOPLEFT", 102, -583)
	end

	if F.extra and F.extra.guide and F.extra.guide.panel then
		F.extra.guide.panel:HookScript("OnShow", function(self)
			SkinHelpSlider(self)
		end)
	end

	F:HookScript("OnUpdate", function(self)
		SyncQueueRowBorders(self)
	end)
	F:HookScript("OnShow", function(self)
		SyncQueueRowBorders(self)
	end)
	SyncQueueRowBorders(F)
end

local hooked = false
local function HookPrimeBG()
	if hooked then return end
	if not PS.IsEnabled("primeBG") then return end
	local PBG = _G.PrimeBG
	if not PBG or not PBG.Window then return end
	hooked = true

	-- 1. Window factory (PrimeBGQueue, PrimeBGScore, PrimeBGReady, PrimeBGSeasonFx)
	local origWindow = PBG.Window
	PBG.Window = function(name, w, h, frameTex, inner, close, strata, wide, bgTop, bgDim)
		local f = origWindow(name, w, h, frameTex, inner, close, strata, wide, bgTop, bgDim)
		SkinPbgWindow(f, w, h, frameTex, inner, wide)
		return f
	end

	-- 2. ArtButton factory (btn_red, btn_dark; tabs handled by Tab wrapper)
	local origArtButton = PBG.ArtButton
	PBG.ArtButton = function(parent, w, h, text, style, fontSize, textColor)
		local b = origArtButton(parent, w, h, text, style, fontSize, textColor)
		if style == "btn_red" or style == "btn_dark" then
			KillSlice3(b.normal)
			KillSlice3(b.hover)
			KillSlice3(b.down)
			b.primeButton = E.noop

			b:SetTemplate("Default")
			b._elvPbgBtn = true
			if style == "btn_red" then
				b._elvBaseBg = COL_PRIMARY_BG
				b._elvBaseBorder = COL_PRIMARY_BORDER
				b._elvHoverBg = COL_PRIMARY_HOVER
				b._elvHoverBorder = PS.COL_GOLD
			else
				b._elvBaseBg = PS.COL_BTN_BG
				b._elvBaseBorder = E.media.bordercolor
				b._elvHoverBg = PS.COL_BTN_HOVER
				b._elvHoverBorder = PS.COL_GOLD
			end
			RefreshButtonState(b)

			b:SetScript("OnEnter", function(self)
				if self.off then return end
				self._elvPbgHover = true
				RefreshButtonState(self)
			end)
			b:SetScript("OnLeave", function(self)
				self._elvPbgHover = nil
				RefreshButtonState(self)
			end)
		end
		return b
	end

	-- 3. SetOff helper
	if PBG.SetOff then
		local origSetOff = PBG.SetOff
		PBG.SetOff = function(b, off)
			origSetOff(b, off)
			RefreshButtonState(b)
		end
	end

	-- 4. Tab factory (top 6 tabs + sub-tabs in Season / Ranks / Score)
	local origTab = PBG.Tab
	PBG.Tab = function(parent, w, h, text)
		local b = origTab(parent, w, h, text)
		KillSlice3(b.normal)
		KillSlice3(b.hover)
		KillSlice3(b.gold)
		b.primeButton = E.noop

		b:SetTemplate("Default")
		PS.AddActiveBar(b)
		b._elvPbgTab = true

		b.SetOn = function(self, on)
			self.on = on
			if on then
				self:SetBackdropColor(unpack(PS.COL_ACTIVE_BG))
				self:SetBackdropBorderColor(unpack(PS.COL_GOLD))
				if self._activeBar then self._activeBar:Show() end
				if self.label then
					self.label:SetTextColor(unpack(PS.COL_GOLD))
					self.label:SetShadowColor(0, 0, 0, 0.9)
				end
			else
				self:SetBackdropColor(unpack(PS.COL_BTN_BG))
				self:SetBackdropBorderColor(unpack(COL_TAB_BORDER))
				if self._activeBar then self._activeBar:Hide() end
				if self.label then
					self.label:SetTextColor(0.90, 0.90, 0.90)
					self.label:SetShadowColor(0, 0, 0, 0.9)
				end
			end
		end

		b:SetScript("OnEnter", function(self)
			if self.on or self.off then return end
			self:SetBackdropColor(unpack(PS.COL_BTN_HOVER))
			self:SetBackdropBorderColor(unpack(COL_TAB_HOVER_BDR))
		end)
		b:SetScript("OnLeave", function(self)
			if self.on or self.off then return end
			self:SetBackdropColor(unpack(PS.COL_BTN_BG))
			self:SetBackdropBorderColor(unpack(COL_TAB_BORDER))
		end)

		b:SetOn(false, true)
		return b
	end

	-- 5. Input factory (arena team name / invite editbox)
	if PBG.Input then
		local origInput = PBG.Input
		PBG.Input = function(parent, w, h, hint, maxLetters)
			local e = origInput(parent, w, h, hint, maxLetters)
			KillSlice3(e.plate)
			e:SetTemplate("Default")
			e:SetBackdropColor(unpack(PS.COL_BAR_BG))
			e:SetBackdropBorderColor(unpack(COL_TAB_BORDER))
			e:HookScript("OnEditFocusGained", function(self)
				self:SetBackdropBorderColor(unpack(PS.COL_GOLD))
			end)
			e:HookScript("OnEditFocusLost", function(self)
				self:SetBackdropBorderColor(unpack(COL_TAB_BORDER))
			end)
			return e
		end
	end

	-- 6. Pulse (suppress legacy glow_btn halo around flat ElvUI buttons)
	if PBG.Pulse then
		PBG.Pulse = function(b)
			if b and not b.glow then
				local g = b:CreateTexture(nil, "OVERLAY")
				g:SetAlpha(0)
				g:Hide()
				b.glow = g
			end
		end
	end

	-- 7. Slice3 for Task / Score list rows (name == "row" on plain Frame)
	if PBG.Slice3 then
		local origSlice3 = PBG.Slice3
		PBG.Slice3 = function(parent, name, layer, h, cap, capU)
			local s = origSlice3(parent, name, layer, h, cap, capU)
			if name == "row" and parent and parent:IsObjectType("Frame") and not parent:IsObjectType("Button") and not parent:IsObjectType("EditBox") then
				KillSlice3(s)
				StyleCard(parent, PS.COL_CARD_BG)
			end
			return s
		end
	end

	-- 8. Gornilo shared Panel & Bar helpers (Season, Tasks, Ranks, Help, Rk)
	if PBG.G then
		if PBG.G.Panel then
			local origPanel = PBG.G.Panel
			PBG.G.Panel = function(parent, x, y, w, h)
				local f = origPanel(parent, x, y, w, h)
				for i = 1, f:GetNumRegions() do
					local r = select(i, f:GetRegions())
					if r and r:IsObjectType("Texture") and r:GetDrawLayer() == "BACKGROUND" then
						MuteTex(r)
					end
				end
				StyleCard(f, PS.COL_PANEL_BG)
				return f
			end
		end
		if PBG.G.Bar then
			local origBar = PBG.G.Bar
			PBG.G.Bar = function(parent, w, h)
				local b = origBar(parent, w, h)
				b:SetTemplate("Default")
				b:SetBackdropColor(unpack(PS.COL_BAR_BG))
				if b.fill then
					b.fill:SetTexture(E.media.normTex)
				end
				return b
			end
		end
	end

	-- 9. Hook ToggleQueue / OpenTab to skin PrimeBGQueue specific widgets synchronously
	if PBG.ToggleQueue then
		hooksecurefunc(PBG, "ToggleQueue", function()
			if _G.PrimeBGQueue then SkinQueueFrame(_G.PrimeBGQueue) end
		end)
	end
	if PBG.OpenTab then
		hooksecurefunc(PBG, "OpenTab", function()
			if _G.PrimeBGQueue then SkinQueueFrame(_G.PrimeBGQueue) end
		end)
	end
	if _G.PrimeBGQueue then
		SkinQueueFrame(_G.PrimeBGQueue)
	end
end

local function LoadSkin()
	if not PS.IsEnabled("primeBG") then return end
	HookPrimeBG()
	if not hooked then
		local f = CreateFrame("Frame")
		f:RegisterEvent("ADDON_LOADED")
		f:RegisterEvent("PLAYER_LOGIN")
		f:SetScript("OnEvent", function(self, event, arg1)
			if event == "ADDON_LOADED" and arg1 ~= "PrimeBG" then return end
			HookPrimeBG()
			if hooked then
				self:UnregisterAllEvents()
			end
		end)
	end
end

S:AddCallback("Skin_PrimeBG", LoadSkin)
