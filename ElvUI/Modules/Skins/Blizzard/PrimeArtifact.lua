local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")
local PS = S and S.PrimeSkin
if not PS then return end

--Lua functions
local _G = _G
local ipairs, select, unpack = ipairs, select, unpack
local find = string.find

--WoW API
local CreateFrame = CreateFrame

local function StripButtonArt(obj, btn)
	if not obj then return end
	if obj.GetBackdrop and obj:GetBackdrop() then
		PS.StripBackdropTextures(obj)
	end
	if obj.GetNumRegions then
		for i = 1, obj:GetNumRegions() do
			local r = select(i, obj:GetRegions())
			if r and r:IsObjectType("Texture") and r ~= btn._elvActiveBar then
				local tl = PS.TexLower(r)
				local rw, rh = r:GetSize()
				local isKeepIcon = find(tl, "readycheck", 1, true)
					or find(tl, "icons\\", 1, true)
					or find(tl, "icons/", 1, true)
					or find(tl, "coin", 1, true)
					or find(tl, "check", 1, true)
				-- Also keep tiny square icon textures (<=18x18) that are not 3-slice caps
				if not isKeepIcon and rw >= 10 and rw <= 18 and rh >= 10 and rh <= 18 and not find(tl, "atlastexture", 1, true) and not find(tl, "white8x8", 1, true) and not find(tl, "button", 1, true) then
					isKeepIcon = true
				end
				if not isKeepIcon then
					r:SetTexture(nil)
					r:SetAlpha(0)
					r.SetTexture = E.noop
					r.SetAlpha = E.noop
				end
			end
		end
	end
	if obj.GetNumChildren then
		for i = 1, obj:GetNumChildren() do
			local ch = select(i, obj:GetChildren())
			if ch and ch:IsObjectType("Frame") then
				StripButtonArt(ch, btn)
			end
		end
	end
end

local function SkinArtButton(btn, isPrimary)
	if not btn or btn._elvArtBtn then return end
	btn._elvArtBtn = true
	if btn.SetNormalTexture then btn:SetNormalTexture("") end
	if btn.SetPushedTexture then btn:SetPushedTexture("") end
	if btn.SetHighlightTexture then btn:SetHighlightTexture("") end
	if btn.SetDisabledTexture then btn:SetDisabledTexture("") end
	StripButtonArt(btn, btn)
	PS.SkinPrimeButton(btn, isPrimary)
end

local function SkinArtStatusBar(bar)
	if not bar or bar._elvArtBar then return end
	bar._elvArtBar = true
	bar:SetStatusBarTexture(E.media.normTex)
	if bar.GetBackdrop and bar:GetBackdrop() then
		PS.StripBackdropTextures(bar)
	end
	local hasOverlayBorder = false
	for i = 1, bar:GetNumRegions() do
		local r = select(i, bar:GetRegions())
		if r and r:IsObjectType("Texture") then
			local layer = r:GetDrawLayer()
			local tl = PS.TexLower(r)
			if layer == "BACKGROUND" then
				r:SetTexture(E.media.blankTex)
				r:SetVertexColor(unpack(PS.COL_BAR_BG))
			elseif layer == "OVERLAY" and find(tl, "white8x8", 1, true) then
				r:SetVertexColor(0.28, 0.28, 0.28, 0.95)
				hasOverlayBorder = true
			elseif find(tl, PS.ATLAS_TEX_MATCH, 1, true) then
				PS.KillTexture(r)
			end
		end
	end
	if not hasOverlayBorder and not bar._elvBorderLines then
		bar._elvBorderLines = true
		local function MakeEdge(p1, p2, w, h)
			local t = bar:CreateTexture(nil, "OVERLAY")
			t:SetTexture(E.media.blankTex)
			t:SetVertexColor(0.28, 0.28, 0.28, 0.95)
			if w then t:Width(w) end
			if h then t:Height(h) end
			t:Point(p1, bar, p1, 0, 0)
			t:Point(p2, bar, p2, 0, 0)
		end
		MakeEdge("TOPLEFT", "TOPRIGHT", nil, 1)
		MakeEdge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1)
		MakeEdge("TOPLEFT", "BOTTOMLEFT", 1, nil)
		MakeEdge("TOPRIGHT", "BOTTOMRIGHT", 1, nil)
	end
end

local function SkinArtCards(parent)
	if not parent or not parent.GetNumChildren then return end
	for i = 1, parent:GetNumChildren() do
		local c = select(i, parent:GetChildren())
		if c and c.GetObjectType then
			local ot = c:GetObjectType()
			if ot == "Frame" then
				if not c._elvArtCard then
					local hasBd = c.GetBackdrop and c:GetBackdrop() ~= nil
					local hasAtlas = PS.HasAtlasTexture(c)
					local w, h = c:GetSize()
					if (hasBd or hasAtlas) and w >= 120 and h >= 40 then
						c._elvArtCard = true
						PS.StripBackdropTextures(c)
						PS.StripWhiteBorders(c, false)
						c:SetTemplate("Default")
						c:SetBackdropColor(unpack(PS.COL_CARD_BG))
						c:SetBackdropBorderColor(0.28, 0.28, 0.28, 0.90)
					end
				end
				-- Crop any resource/item icons inside cards
				for rIdx = 1, c:GetNumRegions() do
					local r = select(rIdx, c:GetRegions())
					if r and r:IsObjectType("Texture") then
						local tl = PS.TexLower(r)
						if find(tl, "icons\\", 1, true) or find(tl, "icons/", 1, true) then
							r:SetTexCoord(0.08, 0.92, 0.08, 0.92)
						end
					end
				end
				SkinArtCards(c)
			elseif ot == "StatusBar" then
				SkinArtStatusBar(c)
			elseif ot == "Button" then
				local nm = c:GetName() or ""
				if nm ~= "ArtifactFrameCloseButton" then
					SkinArtButton(c, nm == "ArtifactRestoreButton" or nm == "ArtifactConfirmAccept")
				end
			end
		end
	end
end

local function SkinArtifactConfirm()
	local cf = _G.ArtifactConfirmFrame
	if not cf or cf._elvArtConfirm then return end
	cf._elvArtConfirm = true
	PS.StripBackdropTextures(cf)
	PS.StripWhiteBorders(cf, false)
	cf:SetTemplate("Transparent")
	PS.CreateHeaderStrip(cf, 34)
	SkinArtButton(_G.ArtifactConfirmAccept, true)
	SkinArtButton(_G.ArtifactConfirmCancel, false)
end

local function SkinArtifactToasts()
	for _, fname in ipairs({ "ArtifactEpochToastFrame", "ArtifactLevelToastFrame" }) do
		local f = _G[fname]
		if f and not f._elvArtToast then
			f._elvArtToast = true
			if (f.GetBackdrop and f:GetBackdrop()) or PS.HasAtlasTexture(f) then
				PS.StripBackdropTextures(f)
				f:SetTemplate("Transparent")
				f:SetBackdropColor(0.06, 0.06, 0.06, 0.92)
				f:SetBackdropBorderColor(0.85, 0.68, 0.22, 0.65)
			end
		end
	end
end

local function SkinArtifactFrame(frame)
	if not frame or not PS.SkinsEnabled() then return end
	if frame._elvArtMain then return end
	frame._elvArtMain = true

	PS.StripBackdropTextures(frame)
	PS.StripWhiteBorders(frame, false)
	frame:SetTemplate("Transparent")
	PS.CreateHeaderStrip(frame, 38)

	-- Close button
	if _G.ArtifactFrameCloseButton then
		PS.SkinCloseBtn(_G.ArtifactFrameCloseButton, frame, -8, -8)
	end

	-- Skin all inner cards, status bars, icons, and buttons
	SkinArtCards(frame)

	-- Named status bars
	SkinArtStatusBar(_G.ArtifactFrameXPBar)
	SkinArtStatusBar(_G.ArtifactFrameDayBar)

	-- EditBox for donate coins
	local inp = _G.ArtifactBuyCoinsInput
	if inp and not inp._elvArtEdit then
		inp._elvArtEdit = true
		S:HandleEditBox(inp)
		inp:SetBackdropColor(unpack(PS.COL_BAR_BG))
		inp:SetBackdropBorderColor(0.28, 0.28, 0.28, 0.90)
	end

	-- Form buttons (1..6) & Focus buttons (0..4)
	-- Detect active state reliably via gold label color (active form/focus has gold text, inactive has white/grey)
	-- or a visible non-zero-alpha checkmark texture/glyph.
	local function IsToggleBtnActive(b)
		if not b then return false end
		local function CheckObj(obj)
			if obj.GetNumRegions then
				for rIdx = 1, obj:GetNumRegions() do
					local r = select(rIdx, obj:GetRegions())
					if r and r:IsShown() and (r:GetAlpha() or 1) > 0.1 then
						if r:IsObjectType("FontString") then
							local t = r:GetText() or ""
							if t ~= "" then
								if find(t, "✓", 1, true) or find(t, "✔", 1, true) then
									return true
								end
								local cr, cg, cb = r:GetTextColor()
								if cr and cg and cb and cr > 0.85 and cg > 0.65 and cb < 0.55 then
									return true
								end
							end
						elseif r:IsObjectType("Texture") and r ~= b._elvActiveBar then
							local tl = PS.TexLower(r)
							if find(tl, "readycheck", 1, true) or find(tl, "check", 1, true) then
								return true
							end
						end
					end
				end
			end
			if obj.GetNumChildren then
				for cIdx = 1, obj:GetNumChildren() do
					local ch = select(cIdx, obj:GetChildren())
					if ch and ch:IsShown() and (ch:GetAlpha() or 1) > 0.1 and CheckObj(ch) then
						return true
					end
				end
			end
			return false
		end
		return CheckObj(b)
	end

	local formBtns = {}
	local focusBtns = {}

	local function SyncArtToggles()
		for _, b in ipairs(formBtns) do
			PS.SetPrimeToggleState(b, IsToggleBtnActive(b))
		end
		for _, b in ipairs(focusBtns) do
			PS.SetPrimeToggleState(b, IsToggleBtnActive(b))
		end
	end

	local function RefreshFormAndFocusButtons()
		for i = 1, 6 do
			local b = _G["ArtifactFormButton" .. i]
			if b then
				if not b._elvArtBtn then
					SkinArtButton(b, false)
				end
				if not b._elvFormTracked then
					b._elvFormTracked = true
					PS.AddActiveBar(b)
					b:HookScript("OnClick", function() E:Delay(0.05, SyncArtToggles) end)
					formBtns[#formBtns + 1] = b
				end
			end
		end
		for i = 0, 4 do
			local b = _G["ArtifactFocusButton" .. i]
			if b then
				if not b._elvArtBtn then
					SkinArtButton(b, false)
				end
				if not b._elvFocusTracked then
					b._elvFocusTracked = true
					PS.AddActiveBar(b)
					b:HookScript("OnClick", function() E:Delay(0.05, SyncArtToggles) end)
					focusBtns[#focusBtns + 1] = b
				end
			end
		end
		SyncArtToggles()
	end
	RefreshFormAndFocusButtons()

	-- Action buttons
	for i = 1, 4 do
		SkinArtButton(_G["ArtifactInvestOne" .. i], false)
		SkinArtButton(_G["ArtifactInvestAll" .. i], false)
	end
	SkinArtButton(_G.ArtifactBuyLevelButton, false)
	SkinArtButton(_G.ArtifactBuyButton, false)
	SkinArtButton(_G.ArtifactRestoreButton, false)

	-- Slightly widen "Добрать уровень" if needed so Russian label doesn't truncate
	if _G.ArtifactBuyLevelButton and (_G.ArtifactBuyLevelButton:GetWidth() or 0) < 122 then
		_G.ArtifactBuyLevelButton:SetWidth(122)
	end

	-- Lift ArtifactFrameDayBar slightly so it doesn't kiss the bottom border
	local dayBar = _G.ArtifactFrameDayBar
	if dayBar then
		local p, rel, rp, x, y = dayBar:GetPoint(1)
		if p and find(p, "BOTTOM", 1, true) and (y or 0) < 14 then
			dayBar:ClearAllPoints()
			dayBar:Point(p, rel, rp, x or 0, (y or 0) + 4)
		end
	end

	-- Confirm dialog & toasts
	SkinArtifactConfirm()
	SkinArtifactToasts()

	-- Keep active state in sync while ArtifactFrame is open (handles async server replies on form/focus switch)
	local syncElapsed = 0
	frame:HookScript("OnUpdate", function(_, el)
		syncElapsed = syncElapsed + el
		if syncElapsed < 0.15 then return end
		syncElapsed = 0
		SyncArtToggles()
	end)

	frame:HookScript("OnShow", function()
		syncElapsed = 0
		SkinArtCards(frame)
		SkinArtifactConfirm()
		RefreshFormAndFocusButtons()
		E:Delay(0.05, function()
			SkinArtCards(frame)
			RefreshFormAndFocusButtons()
		end)
	end)
end

local function LoadSkin()
	if not PS.IsEnabled("primeArtifact") then return end
	local done = false

	local function TrySkin()
		if not done and _G.ArtifactFrame then
			SkinArtifactFrame(_G.ArtifactFrame)
			done = true
		end
		return done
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

S:AddCallback("Prime_Artifact", LoadSkin)
