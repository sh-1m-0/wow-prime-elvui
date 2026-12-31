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

	-- Skin WoW Prime's new Glyph Collection panel (PrimeUI_Core/GlyphView.lua classic mode)
	local PS = S and S.PrimeSkin
	local function MuteTex(r)
		if not r then return end
		r:SetTexture(nil)
		r:SetAlpha(0)
		r:Hide()
	end

	local function EnsureActiveGlyphSummary(book)
		if not book then return nil end
		local panel = book._elvGlyphSummary
		if not panel then
			local blankTex = (E and E.media and E.media.blankTex) or "Interface\\Buttons\\WHITE8x8"
			local ru = GetLocale() == "ruRU"
			local function tr(a, b) return ru and a or b end

			panel = CreateFrame("Frame", nil, book)
			panel:SetPoint("BOTTOMLEFT", book, "BOTTOMLEFT", 10, 10)
			panel:SetPoint("BOTTOMRIGHT", book, "BOTTOMRIGHT", -10, 10)
			panel:SetHeight(140)
			panel:SetFrameLevel(book.shade:GetFrameLevel() + 2)
			panel:SetTemplate("Default")
			panel:SetBackdropColor(0.06, 0.06, 0.06, 0.90)
			panel:Hide()

			local colW = 296
			local function makeColHeader(x, titleText)
				local h = panel:CreateFontString(nil, "OVERLAY")
				h:FontTemplate(nil, 11.5, "OUTLINE")
				h:SetTextColor(1, 0.82, 0)
				h:SetPoint("TOPLEFT", panel, "TOPLEFT", x, -7)
				h:SetText(titleText)

				local line = panel:CreateTexture(nil, "ARTWORK")
				line:SetTexture(blankTex)
				line:SetVertexColor(0.85, 0.68, 0.22, 0.35)
				line:SetHeight(1)
				line:SetPoint("TOPLEFT", panel, "TOPLEFT", x, -23)
				line:SetWidth(colW)
			end

			makeColHeader(10, tr("Большие символы", "Major Glyphs"))
			makeColHeader(314, tr("Малые символы", "Minor Glyphs"))

			panel.rows = {}
			-- Slots 1, 4, 6 = Major; Slots 2, 3, 5 = Minor
			local layout = {
				{ slot = 1, col = 0, row = 0 },
				{ slot = 4, col = 0, row = 1 },
				{ slot = 6, col = 0, row = 2 },
				{ slot = 2, col = 1, row = 0 },
				{ slot = 3, col = 1, row = 1 },
				{ slot = 5, col = 1, row = 2 },
			}

			for idx, info in ipairs(layout) do
				local r = CreateFrame("Button", nil, panel)
				r:SetSize(colW, 32)
				r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
				r:SetPoint("TOPLEFT", panel, "TOPLEFT", 10 + info.col * 304, -(29 + info.row * 36))
				r:SetTemplate("Default")
				r:SetBackdropColor(0.09, 0.09, 0.09, 0.85)
				r.slotId = info.slot

				local ih = CreateFrame("Frame", nil, r)
				ih:SetSize(26, 26)
				ih:SetPoint("LEFT", r, "LEFT", 3, 0)
				ih:SetTemplate("Default")
				r.iconHolder = ih

				r.icon = ih:CreateTexture(nil, "ARTWORK")
				r.icon:SetPoint("TOPLEFT", 1, -1)
				r.icon:SetPoint("BOTTOMRIGHT", -1, 1)
				r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

				r.name = r:CreateFontString(nil, "OVERLAY")
				r.name:FontTemplate(nil, 11)
				r.name:SetPoint("LEFT", ih, "RIGHT", 7, 0)
				r.name:SetPoint("RIGHT", r, "RIGHT", -6, 0)
				r.name:SetJustifyH("LEFT")

				r:SetScript("OnEnter", function(self)
					self:SetBackdropColor(0.15, 0.15, 0.15, 0.95)
					self:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
					GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
					GameTooltip:SetGlyph(self.slotId, (PlayerTalentFrame and PlayerTalentFrame.talentGroup) or 1)
					GameTooltip:Show()
				end)
				r:SetScript("OnLeave", function(self)
					self:SetBackdropColor(0.09, 0.09, 0.09, 0.85)
					self:SetBackdropBorderColor(unpack(E.media.bordercolor))
					if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
				end)
				r:SetScript("OnClick", function(self, button)
					if button == "LeftButton" and IsModifiedClick("CHATLINK") and GetGlyphLink and ChatEdit_InsertLink then
						local link = GetGlyphLink(self.slotId, (PlayerTalentFrame and PlayerTalentFrame.talentGroup) or 1)
						if link and link ~= "" then
							ChatEdit_InsertLink(link)
							return
						end
					end
					if button == "RightButton" and IsShiftKeyDown() then
						local gBtn = _G["GlyphFrameGlyph"..self.slotId]
						if gBtn and type(_G.GlyphFrameGlyph_OnClick) == "function" then
							_G.GlyphFrameGlyph_OnClick(gBtn, "RightButton")
						elseif gBtn and gBtn.Click then
							gBtn:Click("RightButton")
						end
						return
					end
					local gBtn = _G["GlyphFrameGlyph"..self.slotId]
					if gBtn and gBtn.Click then gBtn:Click("LeftButton") end
				end)

				panel.rows[idx] = r
			end

			function panel:Refresh()
				local group = (PlayerTalentFrame and PlayerTalentFrame.talentGroup) or 1
				local pg = _G.PrimeUICore and _G.PrimeUICore.Glyphs
				local pgLayout = pg and type(pg.Layout) == "function" and pg.Layout(group)
				for _, r in ipairs(self.rows) do
					local enabled, _, glyphSpellID, icon = GetGlyphSocketInfo(r.slotId, group)
					local pgEntry
					if pg and pg.byId then
						local gid = pgLayout and pgLayout[r.slotId]
						if gid and gid ~= 0 then
							pgEntry = pg.byId[gid]
						end
						if not pgEntry and glyphSpellID and pg.rows then
							for _, d in ipairs(pg.rows) do
								if d.aura == glyphSpellID then
									pgEntry = d
									break
								end
							end
						end
					end
					if not enabled then
						r.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
						r.icon:SetDesaturated(true)
						r.icon:SetAlpha(0.35)
						r.name:SetText(tr("Гнездо закрыто", "Locked"))
						r.name:SetTextColor(0.45, 0.45, 0.45)
						r.iconHolder:SetBackdropBorderColor(0.25, 0.25, 0.25)
					elseif glyphSpellID or pgEntry then
						local spName, _, spIcon = glyphSpellID and GetSpellInfo(glyphSpellID)
						local tex = (pgEntry and pgEntry.texture) or spIcon or icon or "Interface\\Icons\\INV_Glyph_MajorPaladin"
						r.icon:SetTexture(tex)
						r.icon:SetDesaturated(false)
						r.icon:SetAlpha(1)
						r.name:SetText((pgEntry and pgEntry.name) or spName or tr("Символ", "Glyph"))
						r.name:SetTextColor(1, 0.94, 0.78)
						r.iconHolder:SetBackdropBorderColor(0.85, 0.68, 0.22)
					else
						r.icon:SetTexture("Interface\\PaperDoll\\UI-Backpack-EmptySlot")
						r.icon:SetDesaturated(true)
						r.icon:SetAlpha(0.45)
						r.name:SetText(tr("Пустой слот", "Empty socket"))
						r.name:SetTextColor(0.55, 0.55, 0.55)
						r.iconHolder:SetBackdropBorderColor(unpack(E.media.bordercolor))
					end
				end
			end

			book._elvGlyphSummary = panel
		end
		return panel
	end

	local function EnsureCombatOverlay(root)
		if not root or not root._elvPane then return nil end
		local ov = root._elvPaneCombatOverlay
		if not ov then
			local ru = GetLocale() == "ruRU"
			local pane = root._elvPane
			ov = CreateFrame("Frame", nil, root)
			ov:SetAllPoints(pane)
			ov:SetFrameLevel(pane:GetFrameLevel() + 30)
			ov:EnableMouse(true)
			ov:EnableMouseWheel(true)
			ov:SetScript("OnMouseWheel", function() end)

			local dim = ov:CreateTexture(nil, "BACKGROUND")
			dim:SetAllPoints(ov)
			dim:SetTexture(0.03, 0.03, 0.03, 0.78)

			local pill = CreateFrame("Frame", nil, ov)
			pill:SetSize(210, 44)
			pill:SetPoint("CENTER", ov, "CENTER", 0, 0)
			pill:SetTemplate("Default")
			pill:SetBackdropColor(0.06, 0.06, 0.06, 0.96)
			pill:SetBackdropBorderColor(0.85, 0.68, 0.22, 0.90)

			local icon = pill:CreateTexture(nil, "ARTWORK")
			icon:SetSize(20, 20)
			icon:SetPoint("LEFT", pill, "LEFT", 12, 0)
			icon:SetTexture("Interface\\LFGFrame\\UI-LFG-ICON-LOCK")
			icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

			local txt = pill:CreateFontString(nil, "OVERLAY")
			txt:FontTemplate(nil, 12.5, "OUTLINE")
			txt:SetTextColor(1, 0.82, 0)
			txt:SetPoint("LEFT", icon, "RIGHT", 8, 0)
			txt:SetText(ru and "Недоступно в бою" or "Locked in combat")

			ov:Hide()
			root._elvPaneCombatOverlay = ov
		end
		return ov
	end
	local function EnsureCombatRightPlaceholder(book)
		if not book or not book.shade then return nil end
		local ph = book._elvGlyphCombatPlaceholder
		if not ph then
			local ru = GetLocale() == "ruRU"
			ph = CreateFrame("Frame", nil, book)
			ph:SetPoint("TOPRIGHT", book.shade, "TOPRIGHT", -6, -8)
			ph:SetSize(316, 356)
			ph:SetFrameLevel(book.shade:GetFrameLevel() + 10)
			ph:SetTemplate("Default")
			ph:SetBackdropColor(0.05, 0.05, 0.05, 0.90)
			ph:EnableMouse(true)

			local pill = CreateFrame("Frame", nil, ph)
			pill:SetSize(210, 44)
			pill:SetPoint("CENTER", ph, "CENTER", 0, 0)
			pill:SetTemplate("Default")
			pill:SetBackdropColor(0.06, 0.06, 0.06, 0.96)
			pill:SetBackdropBorderColor(0.85, 0.68, 0.22, 0.90)

			local icon = pill:CreateTexture(nil, "ARTWORK")
			icon:SetSize(20, 20)
			icon:SetPoint("LEFT", pill, "LEFT", 12, 0)
			icon:SetTexture("Interface\\LFGFrame\\UI-LFG-ICON-LOCK")
			icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

			local txt = pill:CreateFontString(nil, "OVERLAY")
			txt:FontTemplate(nil, 12.5, "OUTLINE")
			txt:SetTextColor(1, 0.82, 0)
			txt:SetPoint("LEFT", icon, "RIGHT", 8, 0)
			txt:SetText(ru and "Недоступно в бою" or "Locked in combat")

			ph:Hide()
			book._elvGlyphCombatPlaceholder = ph
		end
		return ph
	end

	_G.ElvUI_ShowGlyphCombatView = function(book, show)
		local esc = _G.PrimeGlyphClassicEscape
		local root = esc and esc.GetParent and esc:GetParent()
		if root then
			if book and book._elvGlyphCombatPlaceholder then book._elvGlyphCombatPlaceholder:Hide() end
			if show then
				if not root:IsShown() then root:Show() end
				local ov = EnsureCombatOverlay(root)
				if ov then
					ov:SetFrameLevel((root._elvPane and root._elvPane:GetFrameLevel() or root:GetFrameLevel()) + 30)
					ov:Show()
				end
			else
				if root._elvPaneCombatOverlay then root._elvPaneCombatOverlay:Hide() end
			end
		elseif book then
			if show then
				local ph = EnsureCombatRightPlaceholder(book)
				if ph then
					ph:SetFrameLevel(book.shade:GetFrameLevel() + 10)
					ph:Show()
				end
				local summary = EnsureActiveGlyphSummary(book)
				if summary then
					summary:SetFrameLevel(book.shade:GetFrameLevel() + 8)
					summary:Refresh()
					summary:Show()
				end
			else
				if book._elvGlyphCombatPlaceholder then book._elvGlyphCombatPlaceholder:Hide() end
			end
		end
	end

	local function LayoutPrimeGlyphInBook(root)
		if not root then return end
		local book = _G.ElvUI_WideTalentFrame
		local onGlyphTab = GlyphFrame and GlyphFrame:IsShown()
			and PlayerTalentFrame and PlayerTalentFrame:IsShown()
			and PanelTemplates_GetSelectedTab and PanelTemplates_GetSelectedTab(PlayerTalentFrame) == 4
		if book and book:IsShown() and book.shade and onGlyphTab and (root:IsShown() or InCombatLockdown()) then
			if InCombatLockdown() and not root:IsShown() then
				root:Show()
			end
			local shade = book.shade
			-- Expand book.shade to start right below the 34px header strip (zero wasted top void)
			shade:ClearAllPoints()
			shade:SetPoint("TOPLEFT", book, "TOPLEFT", 8, -38)
			shade:SetSize(624, 372)

			local relScale = (book:GetEffectiveScale() or 1) / ((root:GetParent() and root:GetParent():GetEffectiveScale()) or 1)
			local fitScale = math.min(1, 618 / 696) * relScale
			root:SetAlpha(1)
			root:SetScale(fitScale)
			root:ClearAllPoints()
			-- Content inside classic.root spans x=17..712 (center 364.5 vs 360 -> -4.5) and y=37..437 (center 237 vs 220.5 -> +16.5)
			root:SetPoint("CENTER", shade, "CENTER", -4, 16)
			-- Keep classic.root & its modal at low FrameLevels so PlayerTalentFrame never hits the 128 cap!
			local baseLvl = shade:GetFrameLevel() + 2
			root:SetFrameLevel(baseLvl)
			if root._elvWheel then root._elvWheel:SetFrameLevel(baseLvl + 1) end
			if root._elvPane then root._elvPane:SetFrameLevel(baseLvl + 2) end
			if root._elvModal then
				root._elvModal:SetFrameStrata("DIALOG")
				root._elvModal:SetFrameLevel(20)
			end
			if root._elvChrome then root._elvChrome:Hide() end
			if root._elvHeaderBg then root._elvHeaderBg:Hide() end
			if root._elvHeaderDivider then root._elvHeaderDivider:Hide() end
			root:SetBackdropColor(0, 0, 0, 0)
			root:SetBackdropBorderColor(0, 0, 0, 0)
			if GlyphFrame then GlyphFrame:SetAlpha(0) end
			if PlayerTalentFrameCloseButton then
				PlayerTalentFrameCloseButton:SetAlpha(0)
			end
			local summary = EnsureActiveGlyphSummary(book)
			if summary then
				summary:SetFrameLevel(baseLvl + 1)
				summary:Refresh()
				summary:Show()
			end
			if _G.ElvUI_ShowGlyphCombatView then
				_G.ElvUI_ShowGlyphCombatView(book, InCombatLockdown())
			end
		else
			if book and book._elvGlyphSummary then book._elvGlyphSummary:Hide() end
			if root._elvPaneCombatOverlay then root._elvPaneCombatOverlay:Hide() end
			if not onGlyphTab then return end
			root:SetScale(1)
			root:ClearAllPoints()
			root:SetPoint("TOPLEFT", PlayerTalentFrame, "TOPLEFT", 0, 0)
			if root._elvChrome then root._elvChrome:Show() end
			if root._elvHeaderBg then root._elvHeaderBg:Show() end
			if root._elvHeaderDivider then root._elvHeaderDivider:Show() end
			root:SetBackdropColor(0.05, 0.05, 0.05, 0.96)
			root:SetBackdropBorderColor(unpack(E.media.bordercolor))
		end
	end

	local function SkinPrimeGlyphClassic()
		local esc = _G.PrimeGlyphClassicEscape
		if not esc or not esc.GetParent then return end
		local root = esc:GetParent()
		if not root then return end

		if not root._elvPrimeGlyphSkinned then
			root._elvPrimeGlyphSkinned = true

			local blankTex = (E and E.media and E.media.blankTex) or "Interface\\Buttons\\WHITE8x8"
			local find, lower = string.find, string.lower

			-- 1. Strip Blizzard parchment background on root & give it ElvUI Transparent template + header strip
			for i = 1, root:GetNumRegions() do
				local r = select(i, root:GetRegions())
				if r and r:IsObjectType("Texture") then
					MuteTex(r)
				end
			end
			root:SetTemplate("Transparent")
			root:SetBackdropColor(0.05, 0.05, 0.05, 0.96)
			if PS and PS.CreateHeaderStrip then
				PS.CreateHeaderStrip(root, 34)
			end

			-- 2. Walk direct children of classic.root (wheel, pane, right-metal, chrome, modal)
			for i = 1, root:GetNumChildren() do
				local c = select(i, root:GetChildren())
				if c and c ~= esc then
					local w, h = c:GetSize()
					w, h = math.floor((w or 0) + 0.5), math.floor((h or 0) + 0.5)

					if w == 370 and h == 441 then
						-- Blizzard right-hand metal border frame (UI-Character-General-*)
						for rIdx = 1, c:GetNumRegions() do
							local r = select(rIdx, c:GetRegions())
							if r and r:IsObjectType("Texture") then MuteTex(r) end
						end
					elseif w == 720 and h == 38 then
						root._elvChrome = c
						-- Top chrome bar: strip Blizzard parchment strips, restyle portrait to crisp 22x22 square
						for rIdx = 1, c:GetNumRegions() do
							local r = select(rIdx, c:GetRegions())
							if r and r:IsObjectType("Texture") then
								local rw, rh = r:GetSize()
								if math.floor((rw or 0) + 0.5) == 60 and math.floor((rh or 0) + 0.5) == 60 then
									local holder = CreateFrame("Frame", nil, c)
									holder:SetSize(22, 22)
									holder:SetPoint("TOPLEFT", root, "TOPLEFT", 8, -6)
									holder:SetTemplate("Default")
									r:SetParent(holder)
									r:ClearAllPoints()
									r:SetPoint("TOPLEFT", holder, "TOPLEFT", 1, -1)
									r:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", -1, 1)
									r:SetTexCoord(0.08, 0.92, 0.08, 0.92)
								else
									MuteTex(r)
								end
							elseif r and r:IsObjectType("FontString") then
								r:ClearAllPoints()
								r:SetPoint("TOP", root, "TOP", 0, -9)
								r:SetWidth(620)
								r:SetHeight(18)
								r:SetJustifyH("CENTER")
								if r.FontTemplate then r:FontTemplate(nil, 13, "OUTLINE") end
								r:SetTextColor(1, 0.82, 0)
							end
						end
					elseif w == 332 and h >= 390 then
						root._elvWheel = c
						-- Left glyph wheel container: keep parchment & spell-icon sockets intact, add crisp 1px border
						if not c._elvWheelBorder then
							local bd = CreateFrame("Frame", nil, c)
							bd:SetPoint("TOPLEFT", c, "TOPLEFT", -1, 1)
							bd:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", 1, -1)
							bd:SetFrameLevel(math.max(1, c:GetFrameLevel() - 1))
							bd:SetTemplate("Default")
							bd:SetBackdropColor(0.04, 0.04, 0.04, 0.9)
							c._elvWheelBorder = bd
						end
					elseif w == 362 and h >= 390 then
						root._elvPane = c
						-- Right Glyph Collection pane
						for rIdx = 1, c:GetNumRegions() do
							local r = select(rIdx, c:GetRegions())
							if r and r:IsObjectType("Texture") then
								local tp = r.GetTexture and r:GetTexture()
								if type(tp) == "string" and find(lower(tp), "ui-dialogbox-background", 1, true) then
									MuteTex(r)
								end
							end
						end
						c:SetTemplate("Default")
						c:SetBackdropColor(0.07, 0.07, 0.07, 0.82)

						local paneSlider, paneUpBtn, paneDownBtn
						local function WalkPane(node, depth)
							if not node or depth > 3 or not node.GetNumChildren then return end
							for k = 1, node:GetNumChildren() do
								local ch = select(k, node:GetChildren())
								if ch and ch.GetObjectType then
									local ot = ch:GetObjectType()
									if ot == "Button" then
										local isRedBtn = false
										local nt = ch.GetNormalTexture and ch:GetNormalTexture()
										local ntp = nt and nt.GetTexture and nt:GetTexture()
										if type(ntp) == "string" then
											local low = lower(ntp)
											if find(low, "ui-panel-button", 1, true) then
												isRedBtn = true
											elseif find(low, "scrollupbutton", 1, true) then
												S:HandleNextPrevButton(ch, "up")
												paneUpBtn = ch
											elseif find(low, "scrolldownbutton", 1, true) then
												S:HandleNextPrevButton(ch, "down")
												paneDownBtn = ch
											end
										end
										if not isRedBtn and ch.GetNumRegions then
											for rIdx = 1, ch:GetNumRegions() do
												local r = select(rIdx, ch:GetRegions())
												if r and r:IsObjectType("Texture") then
													local rp = r:GetTexture()
													if type(rp) == "string" and find(lower(rp), "ui-panel-button", 1, true) then
														isRedBtn = true
														break
													end
												end
											end
										end
										if isRedBtn then
											S:HandleButton(ch)
										end
									elseif ot == "Slider" then
										paneSlider = ch
										local p, rel, rp, x, y = ch:GetPoint(1)
										if p and rel and rp then
											ch:ClearAllPoints()
											ch:SetPoint(p, rel, rp, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5))
										end
										local newThumb = ch:CreateTexture(nil, "OVERLAY")
										newThumb:SetTexture(blankTex)
										newThumb:SetVertexColor(0.48, 0.48, 0.48, 0.95)
										newThumb:SetSize(11, 22)
										newThumb.SetSize = E.noop
										ch:SetThumbTexture(newThumb)
									elseif ot == "Frame" then
										WalkPane(ch, depth + 1)
									end
								end
							end
						end
						WalkPane(c, 0)
						if paneSlider then
							if paneUpBtn then
								paneUpBtn:SetSize(13, 13)
								paneUpBtn:ClearAllPoints()
								paneUpBtn:SetPoint("BOTTOM", paneSlider, "TOP", 0, 2)
							end
							if paneDownBtn then
								paneDownBtn:SetSize(13, 13)
								paneDownBtn:ClearAllPoints()
								paneDownBtn:SetPoint("TOP", paneSlider, "BOTTOM", 0, -2)
							end
						end
					elseif w == 720 and h == 441 then
						root._elvModal = c
						c:SetFrameStrata("DIALOG")
						c:SetFrameLevel(20)
						-- Modal confirmation overlay (yes/no UIPanelButtonTemplate buttons)
						for k = 1, c:GetNumChildren() do
							local card = select(k, c:GetChildren())
							if card and card.GetNumChildren then
								card:SetTemplate("Transparent")
								card:SetBackdropColor(0.06, 0.06, 0.06, 0.97)
								for m = 1, card:GetNumChildren() do
									local btn = select(m, card:GetChildren())
									if btn and btn:IsObjectType("Button") then
										S:HandleButton(btn)
									end
								end
							end
						end
					end
				end
			end

			root:HookScript("OnShow", function(self)
				LayoutPrimeGlyphInBook(self)
			end)
			root:HookScript("OnHide", function(self)
				local book = _G.ElvUI_WideTalentFrame
				local onGlyphTab = GlyphFrame and GlyphFrame:IsShown()
					and PlayerTalentFrame and PlayerTalentFrame:IsShown()
					and PanelTemplates_GetSelectedTab and PanelTemplates_GetSelectedTab(PlayerTalentFrame) == 4
				if InCombatLockdown() and onGlyphTab and book and book:IsShown() then
					-- PrimeUI_Core hides classic.root in combat; keep it visible and lock only the right collection pane!
					if not self._elvCombatReshow then
						self._elvCombatReshow = true
						self:Show()
						self._elvCombatReshow = nil
					end
					if _G.ElvUI_ShowGlyphCombatView then
						_G.ElvUI_ShowGlyphCombatView(book, true)
					end
					return
				end
				if book and book._elvGlyphSummary then
					book._elvGlyphSummary:Hide()
				end
				if self._elvPaneCombatOverlay then
					self._elvPaneCombatOverlay:Hide()
				end
			end)
		end

		LayoutPrimeGlyphInBook(root)
	end
	_G.ElvUI_SyncPrimeGlyphLayout = SkinPrimeGlyphClassic

	local function HookPrimeGlyphs()
		SkinPrimeGlyphClassic()
		if _G.PrimeUICore and _G.PrimeUICore.Glyphs and type(_G.PrimeUICore.Glyphs.Refresh) == "function" and not _G.PrimeUICore.Glyphs._elvSkinHooked then
			_G.PrimeUICore.Glyphs._elvSkinHooked = true
			hooksecurefunc(_G.PrimeUICore.Glyphs, "Refresh", SkinPrimeGlyphClassic)
		end
	end

	GlyphFrame:HookScript("OnShow", function()
		HookPrimeGlyphs()
		E:Delay(0.02, SkinPrimeGlyphClassic)
	end)
	HookPrimeGlyphs()
end)