local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")

--Lua functions
local _G = _G
local unpack = unpack

S:AddCallbackForAddon("Blizzard_GlyphUI", "Skin_Blizzard_GlyphUI", function()
	if not E.private.skins.blizzard.enable or not E.private.skins.blizzard.talent then return end

	if not PlayerTalentFrame then
		TalentFrame_LoadUI()
	end

	GlyphFrame:StripTextures()

	local function MatchTalentFrameSize()
		if PlayerTalentFrame then
			GlyphFrame:ClearAllPoints()
			GlyphFrame:SetAllPoints(PlayerTalentFrame)
		end
	end

	GlyphFrame:HookScript("OnShow", MatchTalentFrameSize)
	MatchTalentFrameSize()

	-- ==== TUNING ====
	-- Масштаб подогнан под стандартный PlayerTalentFrame.backdrop (341x424)
	local paperScale = 0.95
	local slotScale  = 0.95
	local yOffset    = -10
	-- =================

	local baseW, baseH = 335, 349

	local holder = _G.GlyphFrameElvUIHolder
	if not holder then
		holder = CreateFrame("Frame", "GlyphFrameElvUIHolder", GlyphFrame)
	end

	local anchorFrame = (PlayerTalentFrame and PlayerTalentFrame.backdrop) or GlyphFrame
	holder:ClearAllPoints()
	holder:SetPoint("CENTER", anchorFrame, "CENTER", 0, yOffset)
	holder:SetSize(baseW * paperScale, baseH * paperScale)
	holder:SetFrameLevel(GlyphFrame:GetFrameLevel() + 1)

	if not holder.backdrop then
		holder:CreateBackdrop("Default")
	end

	if GlyphFrameTitleText then
		GlyphFrameTitleText:ClearAllPoints()
		GlyphFrameTitleText:Point("TOP", anchorFrame, "TOP", 0, -7)
	end

	-- Parchment texture
	GlyphFrameBackground:ClearAllPoints()
	GlyphFrameBackground:SetParent(holder)
	GlyphFrameBackground:SetAllPoints(holder)
	GlyphFrameBackground:SetDrawLayer("BACKGROUND", 0)
	GlyphFrameBackground:SetTexture("Interface\\Spellbook\\UI-GlyphFrame")
	GlyphFrameBackground:SetTexCoord(0.041015625, 0.65625, 0.140625, 0.8046875)

	-- Glow
	GlyphFrameGlow:ClearAllPoints()
	GlyphFrameGlow:SetParent(holder)
	GlyphFrameGlow:SetAllPoints(holder)
	GlyphFrameGlow:SetDrawLayer("BACKGROUND", 1)
	GlyphFrameGlow:SetTexture("Interface\\Spellbook\\UI-GlyphFrame-Glow")
	GlyphFrameGlow:SetTexCoord(0.05859375, 0.673828125, 0.06640625, 0.73046875)

	local glyphPositions = {
		{"CENTER", -1, 126},      -- 1 top
		{"CENTER", -1, -119},     -- 2 bottom
		{"TOPLEFT", 8, -62},      -- 3 top-left
		{"BOTTOMRIGHT", -10, 70}, -- 4 bottom-right
		{"TOPRIGHT", -8, -62},    -- 5 top-right
		{"BOTTOMLEFT", 7, 70}     -- 6 bottom-left
	}

	local function ApplyGlyphLayout()
		local glyphFrameLevel = holder:GetFrameLevel() + 5
		local posRatio = paperScale / slotScale

		for i = 1, 6 do
			local btn = _G["GlyphFrameGlyph" .. i]
			if btn then
				btn:SetParent(holder)
				btn:SetFrameLevel(glyphFrameLevel)
				btn:SetScale(slotScale)

				btn:ClearAllPoints()
				local p, x, y = glyphPositions[i][1], glyphPositions[i][2], glyphPositions[i][3]
				btn:SetPoint(p, holder, p, x * posRatio, y * posRatio)
			end
		end
	end

	ApplyGlyphLayout()

	hooksecurefunc("GlyphFrame_Update", function()
		if GlyphFrame and GlyphFrame:IsShown() then
			ApplyGlyphLayout()
		end
	end)

	GlyphFrame:HookScript("OnShow", function()
		if PlayerTalentFrameTitleText then PlayerTalentFrameTitleText:Hide() end
		if PlayerTalentFramePointsBar then PlayerTalentFramePointsBar:Hide() end
		if PlayerTalentFrameScrollFrame then PlayerTalentFrameScrollFrame:Hide() end
		if PlayerTalentFrameStatusFrame then PlayerTalentFrameStatusFrame:Hide() end
		if PlayerTalentFrameActivateButton then PlayerTalentFrameActivateButton:Hide() end
		if PlayerTalentFramePreviewBar then PlayerTalentFramePreviewBar:Hide() end

		if PlayerTalentFrame and PlayerTalentFrame.ElvUI_UpdateTalentOffset then
			PlayerTalentFrame.ElvUI_UpdateTalentOffset(nil, nil, true)
		end
	end)

	GlyphFrame:HookScript("OnHide", function()
		if PlayerTalentFrameTitleText then PlayerTalentFrameTitleText:Show() end
		if PlayerTalentFramePointsBar then PlayerTalentFramePointsBar:Show() end
		if PlayerTalentFrameScrollFrame then PlayerTalentFrameScrollFrame:Show() end

		if PlayerTalentFrame and PlayerTalentFrame.ElvUI_UpdateTalentOffset then
			PlayerTalentFrame.ElvUI_UpdateTalentOffset(nil, nil, true)
		end
	end)

	if PlayerTalentFrame and PlayerTalentFrame.updateFunction then
		hooksecurefunc(PlayerTalentFrame, "updateFunction", function()
			if GlyphFrame and GlyphFrame:IsShown() then
				if PlayerTalentFramePreviewBar then PlayerTalentFramePreviewBar:Hide() end
			end
		end)
	end
end)