local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")
local PS = S and S.PrimeSkin
if not PS then return end

--Lua functions
local _G = _G
local ipairs, select, type, unpack = ipairs, select, type, unpack
local find = string.find

--WoW API
local CreateFrame = CreateFrame
local hooksecurefunc = hooksecurefunc

local PRIME_LOGO_TEX = [[Interface\AddOns\ElvUI\Media\Textures\PrimeLogo]]

local function StripPrimeControlsButton(btn, isPrimary)
	if not btn or btn._elvHubBtn then return end
	btn._elvHubBtn = true
	if btn.GetNumRegions then
		for i = 1, btn:GetNumRegions() do
			local r = select(i, btn:GetRegions())
			if r and r:IsObjectType("Texture") then
				local tl = PS.TexLower(r)
				if find(tl, "primecontrols", 1, true) or find(tl, "btn_", 1, true) or find(tl, PS.ATLAS_TEX_MATCH, 1, true) then
					PS.KillTexture(r)
				end
			end
		end
	end
	if btn.SetNormalTexture then btn:SetNormalTexture("") end
	if btn.SetPushedTexture then btn:SetPushedTexture("") end
	if btn.SetDisabledTexture then btn:SetDisabledTexture("") end
	if btn.SetHighlightTexture then btn:SetHighlightTexture("") end
	btn:SetTemplate("Default")
	local bg = isPrimary and PS.COL_ACTIVE_BG or PS.COL_BTN_BG
	local br = isPrimary and PS.COL_GOLD_LINE or E.media.bordercolor
	btn._elvBaseBg = bg
	btn._elvBaseBorder = br
	btn:SetBackdropColor(unpack(bg))
	btn:SetBackdropBorderColor(unpack(br))
	PS.ApplyButtonHover(btn)
end

local function SkinPrimeHubSettings(settingsFrame)
	if not settingsFrame or not PS.SkinsEnabled() then return end
	local function Walk(f, depth)
		if not f or depth > 5 or not f.GetNumChildren then return end
		for i = 1, f:GetNumChildren() do
			local c = select(i, f:GetChildren())
			if c and c.GetObjectType then
				local ot = c:GetObjectType()
				local w, h = c:GetSize()
				if ot == "Button" then
					local isCheck = false
					if c.GetNumChildren and h <= 26 then
						for j = 1, c:GetNumChildren() do
							local sub = select(j, c:GetChildren())
							if sub and sub:IsObjectType("Frame") then
								local sw, sh = sub:GetSize()
								if sw == 16 and sh == 16 then
									isCheck = true
									if not sub._elvHubChkBox then
										sub._elvHubChkBox = true
										PS.StripWhiteBorders(sub, false)
										sub:SetTemplate("Default")
										sub:SetBackdropColor(unpack(PS.COL_BAR_BG))
									end
								end
							end
						end
					end
					if not isCheck and (c.primeButton or (w >= 48 and h >= 18 and h <= 34)) then
						StripPrimeControlsButton(c, false)
					end
				elseif ot == "Frame" then
					local bd = c.GetBackdrop and c:GetBackdrop()
					if bd and not c._elvHubCard then
						c._elvHubCard = true
						PS.StripBackdropTextures(c)
						c:SetTemplate("Default")
						c:SetBackdropColor(unpack(PS.COL_CARD_BG))
					end
					Walk(c, depth + 1)
				end
			end
		end
	end
	Walk(settingsFrame, 0)
end

local function SkinPrimeHubCenter(F)
	if not F or not PS.SkinsEnabled() then return end
	if F._elvHubCenter then return end
	F._elvHubCenter = true

	-- Hide NineSlice metal trim & rock background
	if F.primeMetal then F.primeMetal:Hide() end
	for i = 1, F:GetNumRegions() do
		local r = select(i, F:GetRegions())
		if r and r:IsObjectType("Texture") then
			local tl = PS.TexLower(r)
			if find(tl, "ui-background-rock", 1, true) then
				PS.KillTexture(r)
			elseif r:GetDrawLayer() == "BORDER" and r:GetHeight() >= 36 and r:GetHeight() <= 44 then
				r:SetTexture(E.media.blankTex)
				r:SetVertexColor(unpack(PS.COL_HEADER_BG))
			elseif r:GetDrawLayer() == "ARTWORK" and r:GetHeight() <= 2 and r:GetWidth() >= 400 then
				r:SetTexture(E.media.blankTex)
				r:SetVertexColor(unpack(PS.COL_HEADER_LINE))
			end
		end
	end

	F:SetTemplate("Transparent")
	PS.CreateHeaderStrip(F, 30)

	-- WoW Prime crest logo protruding cleanly above the top edge
	local logoHolder = CreateFrame("Frame", nil, F)
	logoHolder:SetFrameLevel(F:GetFrameLevel() + 28)
	logoHolder:Size(230, 115)
	logoHolder:Point("CENTER", F, "TOP", 0, 14)
	logoHolder:EnableMouse(false)

	local logoTex = logoHolder:CreateTexture(nil, "OVERLAY")
	logoTex:SetAllPoints(logoHolder)
	logoTex:SetTexture(PRIME_LOGO_TEX)
	F._elvLogoHolder = logoHolder

	-- Hide "WoW Prime" plain text when on tiles view (logo replaces it); show settings title if in settings
	local function SyncLogoAndTitle()
		local inSettings = F.settings and F.settings:IsShown()
		if inSettings then
			logoHolder:Hide()
			if F.title then F.title:SetAlpha(1) end
		else
			logoHolder:Show()
			if F.title then F.title:SetAlpha(0) end
		end
	end

	-- Nudge realm subtitle ("HARD TEST") slightly lower so it never collides with logo bottom tip
	for i = 1, F:GetNumChildren() do
		local ch = select(i, F:GetChildren())
		if ch and ch.GetNumRegions then
			for rIdx = 1, ch:GetNumRegions() do
				local r = select(rIdx, ch:GetRegions())
				if r and r:IsObjectType("FontString") and r ~= F.title then
					local p, rel, rp, x, y = r:GetPoint(1)
					if p == "TOP" and rel == F and rp == "TOP" and (tonumber(y) or 0) <= -28 and (tonumber(y) or 0) >= -36 then
						r:ClearAllPoints()
						r:Point("TOP", F, "TOP", 0, -44)
					end
				end
			end
		end
	end

	if F.close then
		PS.SkinCloseBtn(F.close, F, -4, -3)
	end

	-- Dynamically skin ALL tiles in F.tile (covers original systems + AttuneParser + any future addons)
	if type(F.tile) == "table" then
		for _, t in ipairs(F.tile) do
			if t and not t._elvHubTile then
				t._elvHubTile = true
				PS.StripBackdropTextures(t)
				t:SetTemplate("Default")
				t:SetBackdropColor(unpack(PS.COL_CARD_BG))
				if t.hov then
					t.hov:SetTexture(E.media.blankTex)
					t.hov:SetVertexColor(1, 0.82, 0, 0.08)
					t.hov:ClearAllPoints()
					t.hov:SetInside(t, 1, 1)
				end
				t:HookScript("OnEnter", function(self)
					self:SetBackdropColor(unpack(PS.COL_BTN_HOVER))
					self:SetBackdropBorderColor(unpack(PS.COL_GOLD))
				end)
				t:HookScript("OnLeave", function(self)
					self:SetBackdropColor(unpack(PS.COL_CARD_BG))
					self:SetBackdropBorderColor(unpack(E.media.bordercolor))
				end)
				t:HookScript("OnHide", function(self)
					self:SetBackdropColor(unpack(PS.COL_CARD_BG))
					self:SetBackdropBorderColor(unpack(E.media.bordercolor))
				end)
			end
		end
	end

	if F.setBtn then
		StripPrimeControlsButton(F.setBtn, false)
		F.setBtn:HookScript("OnClick", function()
			if F.settings then SkinPrimeHubSettings(F.settings) end
			SyncLogoAndTitle()
		end)
	end

	if F.pager and F.pager.GetNumChildren then
		for i = 1, F.pager:GetNumChildren() do
			local pb = select(i, F.pager:GetChildren())
			if pb and pb:IsObjectType("Button") then
				StripPrimeControlsButton(pb, false)
			end
		end
	end

	if F.settings then
		SkinPrimeHubSettings(F.settings)
		F.settings:HookScript("OnShow", function(self)
			SkinPrimeHubSettings(self)
			SyncLogoAndTitle()
		end)
		F.settings:HookScript("OnHide", SyncLogoAndTitle)
	end
	F:HookScript("OnShow", SyncLogoAndTitle)
	SyncLogoAndTitle()
end

local function SkinPrimeHubMenu(M)
	if not M or not PS.SkinsEnabled() then return end
	if M._elvHubMenu then return end
	M._elvHubMenu = true
	if M.primeMetal then M.primeMetal:Hide() end
	for i = 1, M:GetNumRegions() do
		local r = select(i, M:GetRegions())
		if r and r:IsObjectType("Texture") and find(PS.TexLower(r), "ui-background-rock", 1, true) then
			PS.KillTexture(r)
		end
	end
	M:SetTemplate("Transparent")
	M:SetBackdropColor(0.06, 0.06, 0.06, 0.96)
	PS.CreateHeaderStrip(M, 26)
end

local function LoadSkin()
	if not PS.IsEnabled("primeHub") then return end
	local doneHub = false
	local hookedHubToggle = false

	local function TrySkin()
		if not doneHub then
			if _G.PrimeHubCenter then
				SkinPrimeHubCenter(_G.PrimeHubCenter)
				doneHub = true
			end
			if _G.PrimeHubMenu then
				SkinPrimeHubMenu(_G.PrimeHubMenu)
			end
			if not hookedHubToggle and type(_G.PrimeHub) == "table" then
				hookedHubToggle = true
				if type(_G.PrimeHub.ToggleCenter) == "function" then
					hooksecurefunc(_G.PrimeHub, "ToggleCenter", function()
						if _G.PrimeHubCenter then
							SkinPrimeHubCenter(_G.PrimeHubCenter)
							doneHub = true
						end
					end)
				end
				if type(_G.PrimeHub.ToggleMenu) == "function" then
					hooksecurefunc(_G.PrimeHub, "ToggleMenu", function()
						if _G.PrimeHubMenu then SkinPrimeHubMenu(_G.PrimeHubMenu) end
					end)
				end
				if type(_G.PrimeHub.Shelf) == "table" and type(_G.PrimeHub.Shelf.PaintSettings) == "function" then
					hooksecurefunc(_G.PrimeHub.Shelf, "PaintSettings", function(sf)
						SkinPrimeHubSettings(sf)
					end)
				end
			end
		end
		return doneHub
	end

	if TrySkin() then return end

	local watcher = CreateFrame("Frame")
	local function Check()
		if TrySkin() then
			watcher:UnregisterAllEvents()
			watcher:SetScript("OnUpdate", nil)
			watcher:SetScript("OnEvent", nil)
			watcher:Hide()
		end
	end
	watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
	watcher:RegisterEvent("ADDON_LOADED")
	watcher:SetScript("OnEvent", Check)
	watcher:SetScript("OnUpdate", Check)
end

S:AddCallback("Prime_Hub", LoadSkin)
