local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")
local PS = S and S.PrimeSkin
if not PS then return end

--Lua functions
local _G = _G
local select, unpack = select, unpack
local find = string.find

--WoW API
local CreateFrame = CreateFrame

local function MuteTex(r)
	if not r then return end
	r:SetTexture(nil)
	r:SetAlpha(0)
	r.SetTexture = E.noop
	r.SetAlpha = E.noop
end

local function SkinTitanButton(btn, isPrimary)
	if not btn or btn._elvTitanBtn then return end
	btn._elvTitanBtn = true
	if btn.SetNormalTexture then btn:SetNormalTexture("") end
	if btn.SetPushedTexture then btn:SetPushedTexture("") end
	if btn.SetHighlightTexture then btn:SetHighlightTexture("") end
	if btn.SetDisabledTexture then btn:SetDisabledTexture("") end
	if btn.GetNumRegions then
		for i = 1, btn:GetNumRegions() do
			local r = select(i, btn:GetRegions())
			if r and r:IsObjectType("Texture") then
				MuteTex(r)
			end
		end
	end
	PS.SkinPrimeButton(btn, isPrimary)
end

local function SkinPrimeTitanRankFrame(frame)
	if not frame or not PS.SkinsEnabled() then return end
	if frame._elvTitanSkinned then return end
	frame._elvTitanSkinned = true

	-- Mute old 9-slice window frame (mk_k9_st), header (mk_hdr_st), and inset (mk_inset_st),
	-- while keeping the atmospheric titan_banner art intact!
	local bannerTex
	for i = 1, frame:GetNumRegions() do
		local r = select(i, frame:GetRegions())
		if r and r:IsObjectType("Texture") then
			local tl = PS.TexLower(r)
			if find(tl, "mk_k9_st", 1, true) or find(tl, "mk_hdr_st", 1, true) or find(tl, "mk_inset_st", 1, true) then
				MuteTex(r)
			elseif find(tl, "titan_banner", 1, true) then
				bannerTex = r
			end
		elseif r and r:IsObjectType("FontString") and (r:GetText() or "") == "Ступени Титана" then
			r:ClearAllPoints()
			r:Point("LEFT", frame, "TOPLEFT", 16, -18)
			r:SetTextColor(1, 0.82, 0)
		end
	end

	frame:SetTemplate("Transparent")
	PS.CreateHeaderStrip(frame, 36)

	-- Subtle 1px border around the titan banner
	if bannerTex and not frame._elvBannerBorder then
		local bb = CreateFrame("Frame", nil, frame)
		bb:SetOutside(bannerTex, 1, 1)
		bb:SetTemplate("Default")
		bb:SetBackdropColor(0, 0, 0, 0)
		bb:SetBackdropBorderColor(0.28, 0.28, 0.28, 0.85)
		bb:SetFrameLevel(frame:GetFrameLevel() + 1)
		frame._elvBannerBorder = bb
	end

	for i = 1, frame:GetNumChildren() do
		local c = select(i, frame:GetChildren())
		if c and c.GetObjectType then
			local ot = c:GetObjectType()
			local w, h = c:GetSize()

			if ot == "Button" then
				if w >= 24 and w <= 36 and h >= 24 and h <= 36 then
					-- Close button (30x30 with mk_close_st)
					for rIdx = 1, c:GetNumRegions() do
						local r = select(rIdx, c:GetRegions())
						if r and r:IsObjectType("Texture") then
							MuteTex(r)
						end
					end
					PS.SkinCloseBtn(c, frame, -8, -6)
				elseif w >= 120 and w <= 180 and h >= 22 and h <= 32 then
					-- Action button "Выбрано" / "Выбрать" (150x26)
					SkinTitanButton(c, true)
				end
			elseif ot == "Frame" and w >= 280 and h >= 220 then
				-- Right details card (expand height 276 -> 318 and widen text slightly so Titan VI-X never overflow)
				c:Size(334, 318)
				c:ClearAllPoints()
				c:Point("TOPLEFT", frame, "TOPLEFT", 364, -236)
				c:SetTemplate("Default")
				c:SetBackdropColor(unpack(PS.COL_CARD_BG))
				c:SetBackdropBorderColor(0.28, 0.28, 0.28, 0.90)
				for rIdx = 1, c:GetNumRegions() do
					local r = select(rIdx, c:GetRegions())
					if r and r:IsObjectType("FontString") and (r:GetWidth() or 0) >= 250 then
						r:SetWidth(314)
						local font, size, flags = r:GetFont()
						if font and size and size > 10 then
							r:SetFont(font, size - 1, flags)
						end
					end
				end
			end
		end
	end
end

local function LoadSkin()
	if not PS.IsEnabled("primeTitanRank") then return end
	local done = false

	local function TrySkin()
		if not done and _G.PrimeTitanRankFrame then
			SkinPrimeTitanRankFrame(_G.PrimeTitanRankFrame)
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

S:AddCallback("Prime_TitanRank", LoadSkin)
