local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")

--Lua functions
local _G = _G
local unpack = unpack
--WoW API / Variables

S:AddCallbackForAddon("Blizzard_TalentUI", "Skin_Blizzard_TalentUI", function()
	if not E.private.skins.blizzard.enable or not E.private.skins.blizzard.talent then return end

	PlayerTalentFrame:StripTextures(true)
	PlayerTalentFrame:CreateBackdrop("Transparent")
	PlayerTalentFrame.backdrop:Point("TOPLEFT", 11, -12)
	PlayerTalentFrame.backdrop:Point("BOTTOMRIGHT", -32, 76)

	S:SetBackdropHitRect(PlayerTalentFrame)


do
		local TALENT_CHARFRAME_OFFSET = 211

		-- numTalentGroups, numPetTalentGroups
		-- force = true
		local function UpdateTalentFrameOffset(numTalentGroups, numPetTalentGroups, force)
			if not numTalentGroups or not numPetTalentGroups then
				numTalentGroups = GetNumTalentGroups(false, false)
				numPetTalentGroups = GetNumTalentGroups(false, true)
			end

			local needOffset = (numTalentGroups + numPetTalentGroups) > 1

			if needOffset then
				if force or not PlayerTalentFrame.ElvUI_OffsetActive then
					S:SetUIPanelWindowInfo(PlayerTalentFrame, "width", nil, TALENT_CHARFRAME_OFFSET)
					PlayerTalentFrame.ElvUI_OffsetActive = true
				end
			else
				if force or PlayerTalentFrame.ElvUI_OffsetActive then
					S:SetUIPanelWindowInfo(PlayerTalentFrame, "width")
					PlayerTalentFrame.ElvUI_OffsetActive = false
				end
			end
		end

		PlayerTalentFrame.ElvUI_UpdateTalentOffset = UpdateTalentFrameOffset

		if not PlayerTalentFrame.ElvUI_TalentOffsetHooked then
			PlayerTalentFrame.ElvUI_TalentOffsetHooked = true

			hooksecurefunc("PlayerTalentFrame_UpdateSpecs", function(_, numTalentGroups, _, numPetTalentGroups)
				UpdateTalentFrameOffset(numTalentGroups, numPetTalentGroups)
			end)
		end

		UpdateTalentFrameOffset(nil, nil, true)
	end

	S:HandleCloseButton(PlayerTalentFrameCloseButton, PlayerTalentFrame.backdrop)

	local function glyphFrameOnShow(self)
		if GlyphFrame and GlyphFrame:IsShown() then
			self:Hide()
		end
	end

	PlayerTalentFrameStatusFrame:HookScript("OnShow", glyphFrameOnShow)
	PlayerTalentFrameActivateButton:HookScript("OnShow", glyphFrameOnShow)

	PlayerTalentFrameStatusFrame:StripTextures()
	PlayerTalentFramePointsBar:StripTextures()
	PlayerTalentFramePreviewBar:StripTextures()

	S:HandleButton(PlayerTalentFrameActivateButton)
	S:HandleButton(PlayerTalentFrameResetButton)
	S:HandleButton(PlayerTalentFrameLearnButton)

	if PlayerTalentFramePointsBarResetButton then
		S:HandleButton(PlayerTalentFramePointsBarResetButton)
	end

	--PlayerTalentFramePreviewBarFiller:StripTextures()

	PlayerTalentFrameScrollFrame:StripTextures()
	PlayerTalentFrameScrollFrame:CreateBackdrop("Default")
	S:HandleScrollBar(PlayerTalentFrameScrollFrameScrollBar)

	for i = 1, MAX_NUM_TALENTS do
		local talent = _G["PlayerTalentFrameTalent"..i]
		local icon = _G["PlayerTalentFrameTalent"..i.."IconTexture"]
		local rank = _G["PlayerTalentFrameTalent"..i.."Rank"]

		if talent then
			talent:StripTextures()
			talent:SetTemplate("Default")
			talent:StyleButton()

			icon:SetInside()
			icon:SetTexCoord(unpack(E.TexCoords))
			icon:SetDrawLayer("ARTWORK")

			rank:SetFont(E.LSM:Fetch("font", E.db.general.font), 12, "OUTLINE")
		end
	end

	for i = 1, 5 do
		S:HandleTab(_G["PlayerTalentFrameTab"..i])
	end

	for i = 1, MAX_TALENT_TABS do
		local tab = _G["PlayerSpecTab"..i]
		tab:GetRegions():Hide()

		tab:SetTemplate("Default")
		tab:StyleButton(nil, true)

		tab:GetNormalTexture():SetInside()
		tab:GetNormalTexture():SetTexCoord(unpack(E.TexCoords))
	end

	PlayerTalentFrameStatusFrame:Point("TOPLEFT", 57, -40)
	PlayerTalentFrameActivateButton:Point("TOP", 0, -40)

	PlayerTalentFrameScrollFrame:Width(302)
	PlayerTalentFrameScrollFrame:Point("TOPRIGHT", PlayerTalentFrame, "TOPRIGHT", -62, -77)
	PlayerTalentFrameScrollFrame:SetPoint("BOTTOM", PlayerTalentFramePointsBar, "TOP", 0, 0)

	PlayerTalentFrameScrollFrameScrollBar:Point("TOPLEFT", PlayerTalentFrameScrollFrame, "TOPRIGHT", 4, -18)
	PlayerTalentFrameScrollFrameScrollBar:Point("BOTTOMLEFT", PlayerTalentFrameScrollFrame, "BOTTOMRIGHT", 4, 18)

	PlayerTalentFrameResetButton:Point("RIGHT", -4, 1)
	PlayerTalentFrameLearnButton:Point("RIGHT", PlayerTalentFrameResetButton, "LEFT", -3, 0)

	PlayerSpecTab1:Point("TOPLEFT", PlayerTalentFrame, "TOPRIGHT", -33, -65)
	PlayerSpecTab1.ClearAllPoints = E.noop
	PlayerSpecTab1.SetPoint = E.noop

	PlayerTalentFrameTab1:Point("BOTTOMLEFT", 11, 46)

	-- Широкое тройное окно талантов (3 ветки рядом, компактный современный стиль в дизайне ElvUI)
	do
		local W, HGT, COL, CH, COL_GAP = 640, 566, 200, 468, 8
		local ru = GetLocale() == "ruRU"
		local function tr(a, b) return ru and a or b end
		local blankTex = (E and E.media and E.media.blankTex) or "Interface\\Buttons\\WHITE8x8"
		local roleTex = "Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES"
		local ROLE_COORDS = {
			TANK   = { 0, 19/64, 22/64, 41/64 },
			HEALER = { 20/64, 39/64, 1/64, 20/64 },
			DAMAGER = { 20/64, 39/64, 22/64, 41/64 },
		}
		-- Роли веток талантов для всех 10 классов WotLK 3.3.5a
		local CLASS_TREE_ROLES = {
			DEATHKNIGHT = { {"DAMAGER","TANK"}, {"DAMAGER","TANK"}, {"DAMAGER"} },
			DRUID       = { {"DAMAGER"}, {"DAMAGER","TANK"}, {"HEALER"} },
			HUNTER      = { {"DAMAGER"}, {"DAMAGER"}, {"DAMAGER"} },
			MAGE        = { {"DAMAGER"}, {"DAMAGER"}, {"DAMAGER"} },
			PALADIN     = { {"HEALER"}, {"TANK"}, {"DAMAGER"} },
			PRIEST      = { {"HEALER"}, {"HEALER"}, {"DAMAGER"} },
			ROGUE       = { {"DAMAGER"}, {"DAMAGER"}, {"DAMAGER"} },
			SHAMAN      = { {"DAMAGER"}, {"DAMAGER"}, {"HEALER"} },
			WARLOCK     = { {"DAMAGER"}, {"DAMAGER"}, {"DAMAGER"} },
			WARRIOR     = { {"DAMAGER"}, {"DAMAGER"}, {"TANK"} },
		}

		local book = nil
		local useSingleTree = false
		local paint

		local function native(suffix)
			return _G["PlayerTalentFrame"..suffix]
		end

		local function isBtnEnabled(btn)
			if not btn or not btn:IsShown() then return false end
			local on = btn:IsEnabled()
			return on and on ~= 0
		end

		local function selectedTab()
			return PanelTemplates_GetSelectedTab and PanelTemplates_GetSelectedTab(PlayerTalentFrame) or 1
		end

		local function getSource(btn)
			return btn and btn.sourceName and _G[btn.sourceName]
		end

		local function relayClick(btn, mouseButton)
			local src = getSource(btn)
			if PlayerTalentFrame and PlayerTalentFrame:IsShown() and isBtnEnabled(src) then
				src:Click(mouseButton)
				if paint then paint() end
			end
		end

		local function hideTooltip(self)
			if GameTooltip:IsOwned(self) then
				GameTooltip:Hide()
			end
		end

		local function getPetSpecTab()
			for i = 1, 9 do
				local src = _G["PlayerSpecTab"..i]
				if src and src:IsShown() and src.specIndex == "petspec1" then
					return src
				end
			end
			return nil
		end

		local function getActivePlayerSpecTab()
			local activeGroup = GetActiveTalentGroup(false, false) or 1
			local fallback
			for i = 1, 9 do
				local src = _G["PlayerSpecTab"..i]
				if src and src:IsShown() and src.specIndex ~= "petspec1" then
					if not fallback then fallback = src end
					local idx = tonumber((src.specIndex or ""):match("%d+"))
					if idx == activeGroup then
						return src
					end
				end
			end
			return fallback
		end

		local function hidePetPanel()
			if book and book.petPanel then
				book.petPanel:Hide()
			end
		end
		local function setNativeHidden(hidden)
			if not PlayerTalentFrame then return end
			local targetAlpha = hidden and 0 or 1
			if PlayerTalentFrame.backdrop then
				PlayerTalentFrame.backdrop:SetAlpha(targetAlpha)
			end
			-- Hide all native PlayerTalentFrame regions & children (old 1-tree scroll, tabs, title, Prime buttons)
			-- while keeping our wide `book` and `GlyphFrame` completely untouched!
			if PlayerTalentFrame.GetNumRegions then
				for i = 1, PlayerTalentFrame:GetNumRegions() do
					local r = select(i, PlayerTalentFrame:GetRegions())
					if r and r.SetAlpha then
						r:SetAlpha(targetAlpha)
					end
				end
			end
			if PlayerTalentFrame.GetNumChildren then
				local primeGlyphRoot = _G.PrimeGlyphClassicEscape and _G.PrimeGlyphClassicEscape.GetParent and _G.PrimeGlyphClassicEscape:GetParent()
				for i = 1, PlayerTalentFrame:GetNumChildren() do
					local c = select(i, PlayerTalentFrame:GetChildren())
					if c and c ~= book and c ~= _G.GlyphFrame and c ~= primeGlyphRoot and c.SetAlpha then
						c:SetAlpha(targetAlpha)
					end
				end
			end
			if _G.UIPanelWindows and _G.UIPanelWindows.PlayerTalentFrame then
				_G.UIPanelWindows.PlayerTalentFrame.width = hidden and (W + 44) or 384
				_G.UIPanelWindows.PlayerTalentFrame.pushable = hidden and 0 or 6
			end
		end

		local function restoreGlyphs()
			if GlyphFrame then GlyphFrame:SetAlpha(1) end
			if GlyphFrameTitleText then GlyphFrameTitleText:SetAlpha(1) end
			if book and book._elvGlyphSummary then book._elvGlyphSummary:Hide() end
			if book and book._elvGlyphCombatPlaceholder then book._elvGlyphCombatPlaceholder:Hide() end
			local esc = _G.PrimeGlyphClassicEscape
			local pgRoot = esc and esc.GetParent and esc:GetParent()
			if pgRoot then
				if pgRoot._elvPaneCombatOverlay then pgRoot._elvPaneCombatOverlay:Hide() end
				if pgRoot:IsShown() and PanelTemplates_GetSelectedTab and PanelTemplates_GetSelectedTab(PlayerTalentFrame) ~= 4 then
					pgRoot:Hide()
				end
			end
			if book and book.shade then
				book.shade:Hide()
				book.shade:ClearAllPoints()
				book.shade:SetPoint("TOPLEFT", book, "TOPLEFT", 12, -58)
				book.shade:SetSize(W - 24, CH)
			end
			local h = book and book.glyphHome
			if not h then return end
			book.glyphHome = nil

			local target = h.target
			if target then
				target:ClearAllPoints()
				target:SetScale(h.scale)
				target:SetFrameStrata(h.strata)
				target:SetFrameLevel(h.level)
				for i = 1, #h do
					target:SetPoint(unpack(h[i]))
				end
			end

			if book.columns then
				for i = 1, #book.columns do
					book.columns[i]:Show()
				end
			end
			if book.shade then book.shade:Hide() end
		end

		local function showSingleTree()
			restoreGlyphs()
			if book then book:Hide() end
			setNativeHidden(false)
		end

		local function syncControl(btn, alwaysShow)
			local src = getSource(btn)
			if not src or (not alwaysShow and not src:IsShown()) then
				btn:Hide()
				return
			end
			local txt = src:GetText()
			if txt and txt ~= "" then
				btn:SetText(txt)
				local fs = btn:GetFontString()
				if fs and btn == book.activate then
					btn:SetWidth(math.max(196, math.floor((fs:GetStringWidth() or 170) + 24 + 0.5)))
				end
			end
			if isBtnEnabled(src) then
				btn:Enable()
				btn:SetAlpha(1)
			else
				btn:Disable()
				btn:SetAlpha(0.45)
			end
			btn:Show()
		end

		local function makeElvButton(parent, width, height, text, sourceSuffix)
			local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
			b:SetSize(width, height)
			if text then b:SetText(text) end
			S:HandleButton(b)
			local fs = b:GetFontString()
			if fs and fs.FontTemplate then
				fs:FontTemplate(nil, 12, "OUTLINE")
			end
			if sourceSuffix then
				b.sourceName = "PlayerTalentFrame"..sourceSuffix
				b:SetScript("OnClick", relayClick)
			end
			return b
		end

		local function makeBottomTab(parent, width, text)
			local b = CreateFrame("Button", nil, parent)
			b:SetSize(width, 26)
			b:SetTemplate("Default", true)
			b.text = b:CreateFontString(nil, "OVERLAY")
			b.text:FontTemplate(nil, 12, "OUTLINE")
			b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
			b.text:SetText(text)
			b:SetScript("OnEnter", function(self)
				self:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
			end)
			b:SetScript("OnLeave", function(self)
				if self._active then
					self:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
				else
					self:SetBackdropBorderColor(unpack(E.media.bordercolor))
				end
			end)
			return b
		end

		local function setBottomTabActive(tabBtn, active)
			if not tabBtn then return end
			tabBtn._active = active
			if active then
				tabBtn:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
				tabBtn.text:SetTextColor(1, 1, 1)
			else
				tabBtn:SetBackdropBorderColor(unpack(E.media.bordercolor))
				tabBtn.text:SetTextColor(1, 0.82, 0)
			end
		end

		local function buildTalentExportString(group)
			local parts = {}
			local summary = {}
			local preview = GetCVarBool("previewTalents")
			for t = 1, 3 do
				local name, _, spent, _, previewSpent = GetTalentTabInfo(t, false, false, group)
				local total = (spent or 0) + (preview and (previewSpent or 0) or 0)
				summary[t] = tostring(total)
				local digits = {}
				local count = GetNumTalents(t, false, false) or 0
				for i = 1, count do
					local _, _, _, _, rank, _, _, _, staged = GetTalentInfo(t, i, false, false, group)
					local r = (preview and staged) or rank or 0
					digits[i] = tostring(r)
				end
				parts[t] = table.concat(digits):gsub("0+$", "")
			end
			local _, classFile = UnitClass("player")
			return string.format("%s (%s) — %s-%s-%s",
				UnitClass("player") or (classFile or ""),
				table.concat(summary, "/"),
				parts[1] or "", parts[2] or "", parts[3] or "")
		end

		local function tipNode(btn)
			if not btn.entry then return end
			GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
			GameTooltip:SetTalent(btn.tree, btn.entry.id, false, false, PlayerTalentFrame.talentGroup, GetCVarBool("previewTalents"))
		end

		local function onNodeClick(btn, mouseButton)
			local e = btn.entry
			if not e or not book or not book:IsVisible() or PlayerTalentFrame.pet or PlayerTalentFrame.inspect then
				return
			end
			if IsModifiedClick("CHATLINK") then
				if GetTalentLink and ChatEdit_InsertLink then
					local link = GetTalentLink(btn.tree, e.id, false, false, btn.group or PlayerTalentFrame.talentGroup)
					if link then
						ChatEdit_InsertLink(link)
					end
				end
				return
			end
			if btn.group ~= PlayerTalentFrame.talentGroup then
				return
			end
			if selectedTab() ~= btn.tree then
				local tab = native("Tab"..btn.tree)
				if not isBtnEnabled(tab) then return end
				tab:Click("LeftButton")
			end
			if selectedTab() ~= btn.tree or btn.group ~= PlayerTalentFrame.talentGroup or PlayerTalentFrame.pet or PlayerTalentFrame.inspect or not book:IsVisible() then
				return
			end
			local src = native("Talent"..e.id)
			if not isBtnEnabled(src) or src:GetID() ~= e.id then return end
			local name, icon, tier, col = GetTalentInfo(btn.tree, e.id, false, false, PlayerTalentFrame.talentGroup)
			if name ~= e.name or icon ~= e.icon or tier ~= e.tier or col ~= e.col then return end
			src:Click(mouseButton)
			if paint then paint() end
		end

		local function getOrCreateNode(colFrame, index)
			local b = colFrame.nodes[index]
			if b then return b end

			b = CreateFrame("Button", nil, colFrame)
			colFrame.nodes[index] = b
			b.tree = colFrame.tree
			b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
			b:SetFrameLevel(colFrame:GetFrameLevel() + 2)

			b.rim = b:CreateTexture(nil, "BACKGROUND")
			b.rim:SetAllPoints(b)
			b.rim:SetTexture(blankTex)
			b.rim:SetVertexColor(0.35, 0.35, 0.35, 1)

			local innerBg = b:CreateTexture(nil, "BORDER")
			innerBg:SetPoint("TOPLEFT", 1, -1)
			innerBg:SetPoint("BOTTOMRIGHT", -1, 1)
			innerBg:SetTexture(blankTex)
			innerBg:SetVertexColor(0.03, 0.03, 0.03, 1)

			b.pic = b:CreateTexture(nil, "ARTWORK")
			b.pic:SetPoint("TOPLEFT", 2, -2)
			b.pic:SetPoint("BOTTOMRIGHT", -2, 2)
			b.pic:SetTexCoord(0.08, 0.92, 0.08, 0.92)

			local hl = b:CreateTexture(nil, "HIGHLIGHT")
			hl:SetPoint("TOPLEFT", 2, -2)
			hl:SetPoint("BOTTOMRIGHT", -2, 2)
			hl:SetTexture(1, 1, 1, 0.25)

			b.badge = CreateFrame("Frame", nil, b)
			b.badge:SetSize(14, 13)
			b.badge:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 1, -1)
			b.badge:SetFrameLevel(b:GetFrameLevel() + 1)

			local badgeBg = b.badge:CreateTexture(nil, "BACKGROUND")
			badgeBg:SetAllPoints(b.badge)
			badgeBg:SetTexture(blankTex)
			badgeBg:SetVertexColor(0.02, 0.02, 0.02, 0.88)

			b.rank = b.badge:CreateFontString(nil, "OVERLAY")
			b.rank:FontTemplate(nil, 11, "OUTLINE")
			b.rank:SetPoint("CENTER", b.badge, "CENTER", 0, 0)

			b:SetScript("OnClick", onNodeClick)
			b:SetScript("OnEnter", tipNode)
			b:SetScript("OnLeave", hideTooltip)
			b:SetScript("OnHide", hideTooltip)
			return b
		end

		local function addLineSegment(colFrame, x1, y1, x2, y2, active)
			if x1 == x2 and y1 == y2 then return end
			colFrame.usedLines = colFrame.usedLines + 1
			local idx = colFrame.usedLines
			local bg = colFrame.lineBgs[idx]
			if not bg then
				bg = colFrame:CreateTexture(nil, "ARTWORK")
				bg:SetTexture(blankTex)
				bg:SetVertexColor(0, 0, 0, 0.9)
				colFrame.lineBgs[idx] = bg
			end
			local t = colFrame.lines[idx]
			if not t then
				t = colFrame:CreateTexture(nil, "OVERLAY")
				t:SetTexture(blankTex)
				colFrame.lines[idx] = t
			end
			if active then
				t:SetVertexColor(0.95, 0.78, 0.16, 0.95)
			else
				t:SetVertexColor(0.52, 0.52, 0.52, 0.85)
			end
			local minX, minY = math.min(x1, x2), math.min(y1, y2)
			local dx, dy = math.abs(x2 - x1), math.abs(y2 - y1)
			bg:ClearAllPoints()
			bg:SetPoint("TOPLEFT", colFrame, "TOPLEFT", minX - 3, -(minY - 3))
			bg:SetSize(dx + 6, dy + 6)
			bg:Show()
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", colFrame, "TOPLEFT", minX - 2, -(minY - 2))
			t:SetSize(dx + 4, dy + 4)
			t:Show()
		end

		local function connectPrereqs(colFrame, entry, grid, ...)
			local count = select("#", ...)
			for i = 1, count, 4 do
				local pRow, pCol = select(i, ...)
				local parentEntry = pRow and pCol and grid[pRow * 10 + pCol]
				if parentEntry then
					local lit = (parentEntry.rank > 0) and entry.met
					local midY = (parentEntry.y + entry.y) / 2
					if parentEntry.x == entry.x or parentEntry.y == entry.y then
						addLineSegment(colFrame, parentEntry.x, parentEntry.y, entry.x, entry.y, lit)
					else
						addLineSegment(colFrame, parentEntry.x, parentEntry.y, parentEntry.x, midY, lit)
						addLineSegment(colFrame, parentEntry.x, midY, entry.x, midY, lit)
						addLineSegment(colFrame, entry.x, midY, entry.x, entry.y, lit)
					end
				end
			end
		end

		local function createColumn(treeIndex)
			local p = CreateFrame("Frame", nil, book)
			p:SetPoint("TOPLEFT", book, "TOPLEFT", 12 + (COL + COL_GAP) * (treeIndex - 1), -58)
			p:SetSize(COL, CH)
			p:SetTemplate("Default")
			p:SetBackdropColor(0.04, 0.04, 0.04, 0.96)
			p.nodes, p.lines, p.lineBgs, p.art, p.tree = {}, {}, {}, {}, treeIndex

			local artW = COL - 2
			local artH = CH - 35
			local leftW = math.floor(artW * 0.84)
			local rightW = artW - leftW
			local topH = math.floor(artH * 0.77)
			local botH = artH - topH

			local function addArtPiece(key, x, y, w, h, u, v)
				local art = p:CreateTexture(nil, "BORDER")
				art:SetPoint("TOPLEFT", p, "TOPLEFT", x, -y)
				art:SetSize(w, h)
				art:SetTexCoord(0, u, 0, v)
				art:SetVertexColor(0.92, 0.92, 0.92)
				p.art[key] = art
			end
			addArtPiece("TopLeft",     1,          34,       leftW,  topH, 1,      1)
			addArtPiece("TopRight",    1 + leftW,  34,       rightW, topH, 0.6875, 1)
			addArtPiece("BottomLeft",  1,          34 + topH, leftW, botH, 1,      0.5859375)
			addArtPiece("BottomRight", 1 + leftW,  34 + topH, rightW, botH, 0.6875, 0.5859375)

			p.shade = p:CreateTexture(nil, "ARTWORK")
			p.shade:SetPoint("TOPLEFT", 1, -34)
			p.shade:SetPoint("BOTTOMRIGHT", -1, 1)
			p.shade:SetTexture(blankTex)
			p.shade:SetVertexColor(0.01, 0.01, 0.01, 0.12)

			local cap = CreateFrame("Frame", nil, p)
			cap:SetPoint("TOPLEFT", 1, -1)
			cap:SetSize(COL - 2, 33)
			cap:SetFrameLevel(p:GetFrameLevel() + 3)

			local capBg = cap:CreateTexture(nil, "BACKGROUND")
			capBg:SetAllPoints(cap)
			capBg:SetTexture(blankTex)
			capBg:SetVertexColor(0.06, 0.06, 0.06, 0.96)

			p.focus = cap:CreateTexture(nil, "BORDER")
			p.focus:SetAllPoints(cap)
			p.focus:SetTexture(blankTex)
			p.focus:SetVertexColor(1, 0.82, 0.2, 0.12)

			local capLine = cap:CreateTexture(nil, "ARTWORK")
			capLine:SetPoint("BOTTOMLEFT", cap, "BOTTOMLEFT", 0, 0)
			capLine:SetPoint("BOTTOMRIGHT", cap, "BOTTOMRIGHT", 0, 0)
			capLine:SetHeight(1)
			capLine:SetTexture(blankTex)
			capLine:SetVertexColor(0.24, 0.24, 0.24, 0.95)

			local iconHolder = CreateFrame("Frame", nil, cap)
			iconHolder:SetSize(26, 26)
			iconHolder:SetPoint("LEFT", cap, "LEFT", 4, 0)
			iconHolder:SetTemplate("Default")
			p.icon = iconHolder:CreateTexture(nil, "ARTWORK")
			p.icon:SetPoint("TOPLEFT", 1, -1)
			p.icon:SetPoint("BOTTOMRIGHT", -1, 1)
			p.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

			p.roleIcons = {}
			for rIdx = 1, 2 do
				local rt = cap:CreateTexture(nil, "OVERLAY")
				rt:SetSize(13, 13)
				rt:SetTexture(roleTex)
				rt:SetPoint("RIGHT", cap, "RIGHT", -4 - (rIdx - 1) * 14, 0)
				rt:Hide()
				p.roleIcons[rIdx] = rt
			end

			p.points = cap:CreateFontString(nil, "OVERLAY")
			p.points:FontTemplate(nil, 13, "OUTLINE")
			p.points:SetTextColor(1, 1, 1)
			p.points:SetPoint("RIGHT", cap, "RIGHT", -34, 0)
			p.points:SetJustifyH("RIGHT")

			p.name = cap:CreateFontString(nil, "OVERLAY")
			p.name:FontTemplate(nil, 12, "OUTLINE")
			p.name:SetTextColor(1, 0.82, 0)
			p.name:SetPoint("LEFT", iconHolder, "RIGHT", 5, 0)
			p.name:SetPoint("RIGHT", p.points, "LEFT", -3, 0)
			p.name:SetJustifyH("LEFT")

			return p
		end

		local function readTrees(group, preview)
			local trees, maxDepth = {}, 0
			for t = 1, 3 do
				local name, icon, spent, bg, previewSpent = GetTalentTabInfo(t, false, false, group)
				local count = GetNumTalents(t, false, false)
				if not name or not bg or not count or count < 1 or not native("Tab"..t) or not native("Tab"..t):IsShown() then
					return nil
				end
				local data = {
					name = name,
					icon = icon,
					spent = (spent or 0) + (preview and (previewSpent or 0) or 0),
					bg = bg,
					grid = {},
				}
				for i = 1, count do
					local n, tex, row, col, rank, cap, _, met, staged, canStage = GetTalentInfo(t, i, false, false, group)
					if not n or not tex or not cap or not row or row < 1 or row > 11 or not col or col < 1 or col > 4
						or data.grid[row * 10 + col] or not native("Talent"..i) then
						return nil
					end
					if preview then
						rank = staged or rank
						met = canStage
					end
					local entry = { id = i, name = n, icon = tex, rank = rank or 0, cap = cap, tier = row, col = col, met = met }
					data.grid[row * 10 + col] = entry
					data[i] = entry
					if row > maxDepth then maxDepth = row end
				end
				trees[t] = data
			end
			return trees, maxDepth
		end

		local function drawColumn(colFrame, data, group, depth, available, active, isPrimary)
			if colFrame.bg ~= data.bg then
				local base = "Interface\\TalentFrame\\"..data.bg.."-"
				for key, art in pairs(colFrame.art) do
					art:SetTexture(base..key)
				end
				colFrame.bg = data.bg
			end

			colFrame.icon:SetTexture(data.icon)
			colFrame.name:SetText(data.name or "")
			colFrame.points:SetText(data.spent or 0)
			colFrame.shade:SetVertexColor(0.01, 0.01, 0.01, active and 0.12 or 0.48)

			-- Роли ветки
			local _, classFile = UnitClass("player")
			local roles = classFile and CLASS_TREE_ROLES[classFile] and CLASS_TREE_ROLES[classFile][colFrame.tree]
			local roleCount = roles and #roles or 0
			for rIdx = 1, 2 do
				local rt = colFrame.roleIcons[rIdx]
				local roleKey = roles and roles[roleCount - rIdx + 1]
				if roleKey and ROLE_COORDS[roleKey] then
					rt:SetTexCoord(unpack(ROLE_COORDS[roleKey]))
					rt:Show()
				else
					rt:Hide()
				end
			end
			colFrame.points:ClearAllPoints()
			colFrame.points:SetPoint("RIGHT", colFrame.points:GetParent(), "RIGHT", -(6 + roleCount * 15), 0)

			if isPrimary then
				colFrame.focus:Show()
			else
				colFrame.focus:Hide()
			end

			local step = math.min(46, 390 / math.max(1, depth - 1))
			local dim = math.min(32, math.floor(step - 6))
			local startY = 252 - (depth - 1) * step / 2

			for i = 1, #data do
				local e = data[i]
				e.x = 29 + (e.col - 1) * 47
				e.y = startY + (e.tier - 1) * step
			end

			colFrame.usedLines = 0
			for i = 1, #data do
				local e = data[i]
				local b = getOrCreateNode(colFrame, i)
				b.entry = e
				b.group = group
				b:ClearAllPoints()
				b:SetPoint("CENTER", colFrame, "TOPLEFT", e.x, -e.y)
				b:SetSize(dim, dim)
				b.pic:SetTexture(e.icon)

				local open = e.met and ((e.tier - 1) * (PLAYER_TALENTS_PER_TIER or 5) <= data.spent)
				local spent = e.rank > 0
				local live = spent or (open and active and available > 0)

				local r, g, bl
				if not live then
					r, g, bl = 0.28, 0.28, 0.28
				elseif e.rank >= e.cap then
					r, g, bl = 1.0, 0.82, 0.0
				else
					r, g, bl = 0.20, 0.95, 0.25
				end

				b.pic:SetDesaturated(not live)
				b.pic:SetVertexColor(live and 1 or 0.65, live and 1 or 0.65, live and 1 or 0.65)
				b.rim:SetVertexColor(r, g, bl, 1)

				if spent then
					b.rank:SetText(tostring(e.rank))
					b.rank:SetTextColor(r, g, bl)
					b.badge:Show()
				else
					b.badge:Hide()
				end

				connectPrereqs(colFrame, e, data.grid, GetTalentPrereqs(colFrame.tree, i, false, false, group))
				b:Show()
				if GameTooltip:IsOwned(b) then tipNode(b) end
			end

			for i = #data + 1, #colFrame.nodes do
				colFrame.nodes[i]:Hide()
			end
			for i = colFrame.usedLines + 1, #colFrame.lines do
				colFrame.lines[i]:Hide()
				if colFrame.lineBgs[i] then colFrame.lineBgs[i]:Hide() end
			end
		end

		local function buildWideBook()
			if not InCombatLockdown() and (PlayerTalentFrame:GetFrameLevel() or 0) > 60 then
				PlayerTalentFrame:SetFrameLevel(10)
				if PlayerTalentFrame.backdrop then
					PlayerTalentFrame.backdrop:SetFrameLevel(9)
				end
			end
			book = CreateFrame("Frame", "ElvUI_WideTalentFrame", PlayerTalentFrame)
			book:SetSize(W, HGT)
			book:SetPoint("TOPLEFT", PlayerTalentFrame, "TOPLEFT", 11, -12)
			book:SetFrameStrata(PlayerTalentFrame:GetFrameStrata() or "MEDIUM")
			book:SetFrameLevel(PlayerTalentFrame:GetFrameLevel() + 3)
			book:EnableMouse(true)
			book:SetClampedToScreen(true)
			book:SetTemplate("Transparent")
			book:SetBackdropColor(0.05, 0.05, 0.05, 0.96)
			book:Hide()

			-- Перетаскивание Alt + ЛКМ / сброс Alt + ПКМ обрабатывается централизованно в MoveFrames.lua

			book.title = book:CreateFontString(nil, "OVERLAY")
			book.title:FontTemplate(nil, 13, "OUTLINE")
			book.title:SetTextColor(1, 0.82, 0)
			book.title:SetPoint("TOP", book, "TOP", 0, -8)
			book.title:SetText(TALENTS or tr("Таланты", "Talents"))

			local close = CreateFrame("Button", nil, book, "UIPanelCloseButton")
			S:HandleCloseButton(close, book)
			close:SetScript("OnClick", function() HideUIPanel(PlayerTalentFrame) end)

			-- Кнопка копирования/импорта билда рядом с крестиком
			book.copyBtn = CreateFrame("Button", nil, book)
			book.copyBtn:SetSize(20, 20)
			book.copyBtn:SetPoint("RIGHT", close, "LEFT", -6, 0)
			book.copyBtn.tex = book.copyBtn:CreateTexture(nil, "ARTWORK")
			book.copyBtn.tex:SetAllPoints()
			book.copyBtn.tex:SetTexture([[Interface\AddOns\ElvUI\Media\Textures\copy]])
			book.copyBtn.tex:SetVertexColor(0.85, 0.85, 0.85)
			book.copyBtn:SetScript("OnEnter", function(self)
				self.tex:SetVertexColor(1, 0.82, 0)
				GameTooltip:SetOwner(self, "ANCHOR_TOP")
				GameTooltip:AddLine(tr("Экспорт / Импорт билда", "Export / Import Build"), 1, 0.82, 0)
				GameTooltip:AddLine(tr("Скопировать свой билд (Ctrl+C) или вставить чужой в предпросмотр.", "Copy your build (Ctrl+C) or paste one into preview."), 1, 1, 1)
				GameTooltip:Show()
			end)
			book.copyBtn:SetScript("OnLeave", function(self)
				self.tex:SetVertexColor(0.85, 0.85, 0.85)
				hideTooltip(self)
			end)
			book.copyBtn:SetScript("OnClick", function()
				local code = E:BuildTalentExportString(PlayerTalentFrame.talentGroup)
				E:OpenTalentBuildPopup(code)
			end)

			-- Кнопка отправки кликабельной ссылки на билд в чат
			book.linkBtn = CreateFrame("Button", nil, book)
			book.linkBtn:SetSize(20, 20)
			book.linkBtn:SetPoint("RIGHT", book.copyBtn, "LEFT", -8, 0)
			book.linkBtn.tex = book.linkBtn:CreateTexture(nil, "ARTWORK")
			book.linkBtn.tex:SetAllPoints()
			book.linkBtn.tex:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-Chat-Up")
			book.linkBtn.tex:SetVertexColor(0.95, 0.82, 0.25)
			book.linkBtn:SetScript("OnEnter", function(self)
				self.tex:SetVertexColor(1, 1, 1)
				GameTooltip:SetOwner(self, "ANCHOR_TOP")
				GameTooltip:AddLine(tr("Отправить ссылку на билд в чат", "Link Talent Build in Chat"), 1, 0.82, 0)
				GameTooltip:AddLine(tr("Игроки с ElvUI увидят кликабельную ссылку и смогут загрузить билд в предпросмотр.", "ElvUI users see a clickable link to load your build into preview."), 1, 1, 1)
				GameTooltip:Show()
			end)
			book.linkBtn:SetScript("OnLeave", function(self)
				self.tex:SetVertexColor(0.95, 0.82, 0.25)
				hideTooltip(self)
			end)
			book.linkBtn:SetScript("OnClick", function()
				local chatLink = E:BuildTalentChatLink(PlayerTalentFrame.talentGroup)
				local eb = ChatEdit_ChooseBoxForSend and ChatEdit_ChooseBoxForSend()
				if eb then
					if not eb:IsShown() and ChatEdit_ActivateChat then
						ChatEdit_ActivateChat(eb)
					end
					eb:Insert(chatLink)
				end
			end)

			book.points = book:CreateFontString(nil, "OVERLAY")
			book.points:FontTemplate(nil, 12, "OUTLINE")
			book.points:SetTextColor(1, 0.82, 0)
			book.points:SetPoint("LEFT", book, "TOPLEFT", 14, -40)

			book.status = book:CreateFontString(nil, "OVERLAY")
			book.status:FontTemplate(nil, 11, "OUTLINE")
			book.status:SetTextColor(0.78, 0.78, 0.78)
			book.status:SetPoint("LEFT", book.points, "RIGHT", 10, 0)

			-- Кнопка активации неактивного спека (верх-право, авто-ширина под русский текст)
			book.activate = makeElvButton(book, 200, 22, "", "ActivateButton")
			book.activate:SetPoint("TOPRIGHT", book, "TOPRIGHT", -12, -29)

			-- Боковые вертикальные вкладки спеков СПРАВА снаружи окна (как на скрине)
			book.specs = {}
			for i = 1, 9 do
				local b = CreateFrame("Button", nil, book)
				b:SetSize(28, 28)
				b.sourceName = "PlayerSpecTab"..i
				b:SetTemplate("Default")
				b.pic = b:CreateTexture(nil, "ARTWORK")
				b.pic:SetPoint("TOPLEFT", 1, -1)
				b.pic:SetPoint("BOTTOMRIGHT", -1, 1)
				b.pic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				local hl = b:CreateTexture(nil, "HIGHLIGHT")
				hl:SetPoint("TOPLEFT", 1, -1)
				hl:SetPoint("BOTTOMRIGHT", -1, 1)
				hl:SetTexture(1, 1, 1, 0.25)
				b:SetScript("OnClick", relayClick)
				b:SetScript("OnEnter", function(self)
					local src = getSource(self)
					if not src then return end
					local caption = (src.specIndex == "petspec1") and (PET or tr("Питомец", "Pet"))
						or (tr("Набор талантов ", "Talent set ")..((src.specIndex or ""):match("%d+") or ""))
					GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
					GameTooltip:AddLine(caption, 1, 0.82, 0)
					GameTooltip:Show()
				end)
				b:SetScript("OnLeave", hideTooltip)
				book.specs[i] = b
			end

			book.columns = { createColumn(1), createColumn(2), createColumn(3) }

			-- Нижние кнопки внутри окна (ровно по центру: «Изучить» | «Сброс»)
			book.learn = makeElvButton(book, 100, 20, tr("Изучить", "Learn"))
			book.learn:SetPoint("BOTTOM", book, "BOTTOM", -54, 10)
			book.learn:SetScript("OnClick", function()
				if PlayerTalentFrame and PlayerTalentFrame.pet then
					if LearnPreviewTalents then
						LearnPreviewTalents(true)
					else
						local src = native("LearnButton")
						if isBtnEnabled(src) then src:Click("LeftButton") end
					end
				else
					local src = native("LearnButton")
					if isBtnEnabled(src) then
						src:Click("LeftButton")
					elseif LearnPreviewTalents then
						LearnPreviewTalents(false)
					end
				end
				if paint then paint() end
			end)

			book.reset = makeElvButton(book, 100, 20, tr("Сброс", "Reset"))
			book.reset:SetPoint("BOTTOM", book, "BOTTOM", 54, 10)
			book.reset:SetScript("OnClick", function()
				local isPet = PlayerTalentFrame and PlayerTalentFrame.pet and true or false
				local group = isPet and (GetActiveTalentGroup(false, true) or 1) or (PlayerTalentFrame and PlayerTalentFrame.talentGroup or GetActiveTalentGroup(false, false) or 1)
				if ResetGroupPreviewTalentPoints then
					ResetGroupPreviewTalentPoints(isPet, group)
				else
					local src = native("ResetButton")
					if isBtnEnabled(src) then src:Click("LeftButton") end
				end
				if PlayerTalentFrame_Refresh then PlayerTalentFrame_Refresh() end
				if paint then paint() end
			end)

			-- Нижние внешние вкладки (Таланты / Таланты питомца / Символы)
			book.talentsTab = makeBottomTab(book, 88, TALENTS or tr("Таланты", "Talents"))
			book.talentsTab:SetPoint("TOPLEFT", book, "BOTTOMLEFT", 10, -2)
			book.talentsTab:SetScript("OnClick", function()
				if PlayerTalentFrame and PlayerTalentFrame.pet then
					local pSpec = getActivePlayerSpecTab()
					if pSpec and isBtnEnabled(pSpec) then
						pSpec:Click("LeftButton")
						if paint then paint() end
					end
					return
				end
				local tab = native("Tab"..(book.lastTree or 1))
				if isBtnEnabled(tab) then
					tab:Click()
					if paint then paint() end
				end
			end)

			book.petTab = makeBottomTab(book, 126, tr("Таланты питомца", "Pet Talents"))
			book.petTab:SetPoint("LEFT", book.talentsTab, "RIGHT", 6, 0)
			book.petTab:SetScript("OnClick", function()
				local petSpec = getPetSpecTab()
				if petSpec and isBtnEnabled(petSpec) then
					petSpec:Click("LeftButton")
					if paint then paint() end
				end
			end)
			book.petTab:Hide()

			book.glyphTab = makeBottomTab(book, 88, GLYPHS or tr("Символы", "Glyphs"))
			book.glyphTab:SetPoint("LEFT", book.talentsTab, "RIGHT", 6, 0)
			book.glyphTab.sourceName = "PlayerTalentFrameTab4"
			book.glyphTab:SetScript("OnClick", function(self, mouseButton)
				if PlayerTalentFrame and PlayerTalentFrame.pet then
					local pSpec = getActivePlayerSpecTab()
					if pSpec and isBtnEnabled(pSpec) then
						pSpec:Click("LeftButton")
					end
				end
				relayClick(self, mouseButton)
			end)

			-- === Панель талантов питомца (3D модель слева + ветка питомца справа + инфо-блок снизу) ===
			local petPanel = CreateFrame("Frame", nil, book)
			petPanel:SetPoint("TOPLEFT", book, "TOPLEFT", 12, -58)
			petPanel:SetSize(W - 24, CH)
			petPanel:SetFrameLevel(book:GetFrameLevel() + 5)
			petPanel:Hide()
			book.petPanel = petPanel

			local topH = 352
			local leftW = 398
			local rightW = (W - 24) - leftW - 8

			-- Левая карточка с 3D-моделью питомца
			local petCard = CreateFrame("Frame", nil, petPanel)
			petCard:SetPoint("TOPLEFT", petPanel, "TOPLEFT", 0, 0)
			petCard:SetSize(leftW, topH)
			petCard:SetTemplate("Default")
			petCard:SetBackdropColor(0.03, 0.03, 0.03, 0.96)

			local petCap = CreateFrame("Frame", nil, petCard)
			petCap:SetPoint("TOPLEFT", 1, -1)
			petCap:SetSize(leftW - 2, 36)
			local petCapBg = petCap:CreateTexture(nil, "BACKGROUND")
			petCapBg:SetAllPoints(petCap)
			petCapBg:SetTexture(blankTex)
			petCapBg:SetVertexColor(0.07, 0.07, 0.07, 0.96)
			local petCapLine = petCap:CreateTexture(nil, "ARTWORK")
			petCapLine:SetPoint("BOTTOMLEFT", 0, 0)
			petCapLine:SetPoint("BOTTOMRIGHT", 0, 0)
			petCapLine:SetHeight(1)
			petCapLine:SetTexture(blankTex)
			petCapLine:SetVertexColor(0.24, 0.24, 0.24, 0.95)

			local petPortHolder = CreateFrame("Frame", nil, petCap)
			petPortHolder:SetSize(28, 28)
			petPortHolder:SetPoint("LEFT", petCap, "LEFT", 5, 0)
			petPortHolder:SetTemplate("Default")
			petPanel.petPortrait = petPortHolder:CreateTexture(nil, "ARTWORK")
			petPanel.petPortrait:SetPoint("TOPLEFT", 1, -1)
			petPanel.petPortrait:SetPoint("BOTTOMRIGHT", -1, 1)
			petPanel.petPortrait:SetTexCoord(0.08, 0.92, 0.08, 0.92)

			petPanel.petName = petCap:CreateFontString(nil, "OVERLAY")
			petPanel.petName:FontTemplate(nil, 13, "OUTLINE")
			petPanel.petName:SetTextColor(1, 0.82, 0)
			petPanel.petName:SetPoint("TOPLEFT", petPortHolder, "TOPRIGHT", 7, -1)

			petPanel.petLevel = petCap:CreateFontString(nil, "OVERLAY")
			petPanel.petLevel:FontTemplate(nil, 11, "OUTLINE")
			petPanel.petLevel:SetTextColor(0.9, 0.9, 0.9)
			petPanel.petLevel:SetPoint("BOTTOMLEFT", petPortHolder, "BOTTOMRIGHT", 7, 1)

			local petFamIconHolder = CreateFrame("Frame", nil, petCap)
			petFamIconHolder:SetSize(24, 24)
			petFamIconHolder:SetPoint("RIGHT", petCap, "RIGHT", -6, 0)
			petFamIconHolder:SetTemplate("Default")
			petPanel.petFamIcon = petFamIconHolder:CreateTexture(nil, "ARTWORK")
			petPanel.petFamIcon:SetPoint("TOPLEFT", 1, -1)
			petPanel.petFamIcon:SetPoint("BOTTOMRIGHT", -1, 1)
			petPanel.petFamIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

			petPanel.petFamily = petCap:CreateFontString(nil, "OVERLAY")
			petPanel.petFamily:FontTemplate(nil, 12, "OUTLINE")
			petPanel.petFamily:SetTextColor(0.9, 0.9, 0.9)
			petPanel.petFamily:SetPoint("RIGHT", petFamIconHolder, "LEFT", -6, 0)

			local petModel = CreateFrame("PlayerModel", "ElvUI_PetTalentModel", petCard)
			petModel:SetPoint("TOPLEFT", petCard, "TOPLEFT", 2, -38)
			petModel:SetPoint("BOTTOMRIGHT", petCard, "BOTTOMRIGHT", -2, 2)
			petModel:EnableMouse(true)
			petModel._facing = 0.25
			petModel:SetScript("OnMouseDown", function(self, btn)
				if btn == "LeftButton" then
					self._rotating = true
					self._lastX = select(1, GetCursorPosition())
				end
			end)
			petModel:SetScript("OnMouseUp", function(self) self._rotating = nil end)
			petModel:SetScript("OnUpdate", function(self)
				if self._rotating then
					local cx = select(1, GetCursorPosition())
					local dx = (cx - (self._lastX or cx)) * 0.015
					self._lastX = cx
					self._facing = (self._facing or 0) + dx
					self:SetFacing(self._facing)
				end
			end)
			petPanel.model = petModel

			-- Правая карточка с веткой талантов питомца
			local petTree = CreateFrame("Frame", nil, petPanel)
			petTree:SetPoint("TOPRIGHT", petPanel, "TOPRIGHT", 0, 0)
			petTree:SetSize(rightW, topH)
			petTree:SetTemplate("Default")
			petTree:SetBackdropColor(0.04, 0.04, 0.04, 0.96)
			petTree.nodes, petTree.lines, petTree.lineBgs, petTree.art, petTree.tree = {}, {}, {}, {}, 1
			petPanel.treeFrame = petTree

			local ptArtW = rightW - 2
			local ptArtH = topH - 37
			local ptLeftW = math.floor(ptArtW * 0.84)
			local ptRightW = ptArtW - ptLeftW
			local ptTopH = math.floor(ptArtH * 0.77)
			local ptBotH = ptArtH - ptTopH
			local function addPetArt(key, x, y, w, h, u, v)
				local art = petTree:CreateTexture(nil, "BORDER")
				art:SetPoint("TOPLEFT", petTree, "TOPLEFT", x, -y)
				art:SetSize(w, h)
				art:SetTexCoord(0, u, 0, v)
				art:SetVertexColor(0.92, 0.92, 0.92)
				petTree.art[key] = art
			end
			addPetArt("TopLeft",     1,            36,          ptLeftW,  ptTopH, 1,      1)
			addPetArt("TopRight",    1 + ptLeftW,  36,          ptRightW, ptTopH, 0.6875, 1)
			addPetArt("BottomLeft",  1,            36 + ptTopH, ptLeftW,  ptBotH, 1,      0.5859375)
			addPetArt("BottomRight", 1 + ptLeftW,  36 + ptTopH, ptRightW, ptBotH, 0.6875, 0.5859375)

			local ptCap = CreateFrame("Frame", nil, petTree)
			ptCap:SetPoint("TOPLEFT", 1, -1)
			ptCap:SetSize(rightW - 2, 35)
			ptCap:SetFrameLevel(petTree:GetFrameLevel() + 3)
			local ptCapBg = ptCap:CreateTexture(nil, "BACKGROUND")
			ptCapBg:SetAllPoints(ptCap)
			ptCapBg:SetTexture(blankTex)
			ptCapBg:SetVertexColor(0.06, 0.06, 0.06, 0.96)
			local ptCapLine = ptCap:CreateTexture(nil, "ARTWORK")
			ptCapLine:SetPoint("BOTTOMLEFT", 0, 0)
			ptCapLine:SetPoint("BOTTOMRIGHT", 0, 0)
			ptCapLine:SetHeight(1)
			ptCapLine:SetTexture(blankTex)
			ptCapLine:SetVertexColor(0.24, 0.24, 0.24, 0.95)

			local ptIconHolder = CreateFrame("Frame", nil, ptCap)
			ptIconHolder:SetSize(26, 26)
			ptIconHolder:SetPoint("LEFT", ptCap, "LEFT", 4, 0)
			ptIconHolder:SetTemplate("Default")
			petTree.icon = ptIconHolder:CreateTexture(nil, "ARTWORK")
			petTree.icon:SetPoint("TOPLEFT", 1, -1)
			petTree.icon:SetPoint("BOTTOMRIGHT", -1, 1)
			petTree.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

			petTree.roleIcon = ptCap:CreateTexture(nil, "OVERLAY")
			petTree.roleIcon:SetSize(13, 13)
			petTree.roleIcon:SetTexture(roleTex)
			petTree.roleIcon:SetPoint("RIGHT", ptCap, "RIGHT", -5, 0)

			petTree.points = ptCap:CreateFontString(nil, "OVERLAY")
			petTree.points:FontTemplate(nil, 13, "OUTLINE")
			petTree.points:SetTextColor(1, 1, 1)
			petTree.points:SetPoint("RIGHT", petTree.roleIcon, "LEFT", -6, 0)

			petTree.name = ptCap:CreateFontString(nil, "OVERLAY")
			petTree.name:FontTemplate(nil, 12, "OUTLINE")
			petTree.name:SetTextColor(1, 0.82, 0)
			petTree.name:SetPoint("LEFT", ptIconHolder, "RIGHT", 5, 0)
			petTree.name:SetPoint("RIGHT", petTree.points, "LEFT", -3, 0)
			petTree.name:SetJustifyH("LEFT")

			-- Нижний инфо-блок о талантах питомца (как на скрине)
			local petInfo = CreateFrame("Frame", nil, petPanel)
			petInfo:SetPoint("BOTTOMLEFT", petPanel, "BOTTOMLEFT", 0, 0)
			petInfo:SetPoint("BOTTOMRIGHT", petPanel, "BOTTOMRIGHT", 0, 0)
			petInfo:SetHeight(CH - topH - 10)
			petInfo:SetTemplate("Default")
			petInfo:SetBackdropColor(0.03, 0.03, 0.03, 0.95)
			petInfo:SetBackdropBorderColor(0.85, 0.68, 0.15, 0.9)

			local petInfoText = petInfo:CreateFontString(nil, "OVERLAY")
			petInfoText:FontTemplate(nil, 12, "OUTLINE")
			petInfoText:SetTextColor(0.95, 0.95, 0.95)
			petInfoText:SetPoint("TOPLEFT", petInfo, "TOPLEFT", 20, -10)
			petInfoText:SetPoint("BOTTOMRIGHT", petInfo, "BOTTOMRIGHT", -20, 10)
			petInfoText:SetJustifyH("CENTER")
			petInfoText:SetJustifyV("MIDDLE")
			if petInfoText.SetWordWrap then
				petInfoText:SetWordWrap(true)
			end
			petInfoText:SetText(tr(
				"Здесь представлена информация о талантах, которыми владеет ваш питомец. Изученные таланты доступны в книге заклинаний, вкладка «Питомец». Помните, первый талант для питомца вы получаете на 20 уровне вашего персонажа, затем каждые 4 уровня.",
				"Here you can view and spend talent points for your pet. Learned pet talents are available in your Spellbook under the Pet tab. Your pet earns its first talent point at level 20, and another every 4 levels thereafter."
			))

			book.shade = CreateFrame("Frame", nil, book)
			book.shade:SetPoint("TOPLEFT", book, "TOPLEFT", 12, -58)
			book.shade:SetSize(W - 24, CH)
			book.shade:SetFrameLevel(book:GetFrameLevel() + 6)
			book.shade:SetTemplate("Default")
			book.shade:SetBackdropColor(0.04, 0.04, 0.04, 0.96)
			book.shade:EnableMouse(true)
			book.shade:Hide()
		end

		local function syncSpecTabs()
			local idx = 0
			for i = 1, #book.specs do
				local b = book.specs[i]
				local src = getSource(b)
				if src and src:IsShown() and src.specIndex ~= "petspec1" and not (src.specIndex and tostring(src.specIndex):find("pet")) then
					idx = idx + 1
					local pic = src:GetNormalTexture()
					if src.usingPortraitTexture then
						SetPortraitTexture(b.pic, "player")
					else
						b.pic:SetTexture(pic and pic:GetTexture())
					end
					if src:GetChecked() then
						b:SetBackdropBorderColor(1, 0.82, 0)
					else
						b:SetBackdropBorderColor(unpack(E.media.bordercolor))
					end
					b:ClearAllPoints()
					b:SetPoint("TOPLEFT", book, "TOPRIGHT", 3, -32 - (idx - 1) * 36)
					b:Show()
				else
					b:Hide()
				end
			end
		end

		local function syncBottomTabs(activeKey)
			local hasPetTab = getPetSpecTab() ~= nil
			setBottomTabActive(book.talentsTab, activeKey == "talents")
			setBottomTabActive(book.petTab, activeKey == "pet")
			setBottomTabActive(book.glyphTab, activeKey == "glyphs")

			book.talentsTab:Show()
			local prev = book.talentsTab
			if hasPetTab then
				book.petTab:ClearAllPoints()
				book.petTab:SetPoint("LEFT", prev, "RIGHT", 6, 0)
				book.petTab:Show()
				prev = book.petTab
			else
				book.petTab:Hide()
			end

			local gSrc = getSource(book.glyphTab)
			if (gSrc and gSrc:IsShown()) or activeKey == "pet" then
				book.glyphTab:ClearAllPoints()
				book.glyphTab:SetPoint("LEFT", prev, "RIGHT", 6, 0)
				book.glyphTab:Show()
			else
				book.glyphTab:Hide()
			end
		end

		local function drawPetTalentsInBook()
			if not UnitExists("pet") or GetNumTalentTabs(false, true) < 1 then return false end
			if not GetCVarBool("previewTalents") then
				SetCVar("previewTalents", "1")
			end

			local group = GetActiveTalentGroup(false, true) or 1
			local name, icon, spent, bg, previewSpent = GetTalentTabInfo(1, false, true, group)
			local count = GetNumTalents(1, false, true)
			if not name or not bg or not count or count < 1 then return false end

			local totalSpent = (spent or 0) + (previewSpent or 0)
			local unspent = GetUnspentTalentPoints(false, true, group)
			if not unspent or unspent == 0 then
				local alt = GetUnspentTalentPoints(false, true)
				if alt and alt > 0 then unspent = alt end
			end
			local staged = (GetGroupPreviewTalentPointsSpent and GetGroupPreviewTalentPointsSpent(true, group)) or 0
			local available = math.max(0, (unspent or 0) - staged)

			local petPanel = book.petPanel
			local colFrame = petPanel.treeFrame

			SetPortraitTexture(petPanel.petPortrait, "pet")
			petPanel.petName:SetText(UnitName("pet") or tr("Питомец", "Pet"))
			petPanel.petLevel:SetText(string.format(tr("Уровень %d", "Level %d"), UnitLevel("pet") or 0))
			petPanel.petFamily:SetText(UnitCreatureFamily("pet") or "")
			if GetPetIcon then
				petPanel.petFamIcon:SetTexture(GetPetIcon())
			end
			if petPanel.model and petPanel.model.SetUnit then
				petPanel.model:SetUnit("pet")
				petPanel.model:SetFacing(petPanel.model._facing or 0.25)
			end

			if colFrame.bg ~= bg then
				local base = "Interface\\TalentFrame\\"..bg.."-"
				for key, art in pairs(colFrame.art) do
					art:SetTexture(base..key)
				end
				colFrame.bg = bg
			end
			colFrame.icon:SetTexture(icon)
			colFrame.name:SetText(name)
			colFrame.points:SetText(totalSpent)
			local roleKey = (bg and string.find(string.lower(bg), "tenacity", 1, true)) and "TANK" or "DAMAGER"
			colFrame.roleIcon:SetTexCoord(unpack(ROLE_COORDS[roleKey]))

			local grid, entries, maxDepth = {}, {}, 0
			for i = 1, count do
				local n, tex, row, col, rank, cap, _, met, stagedRank, canStage = GetTalentInfo(1, i, false, true, group)
				if n and tex and cap and row and col then
					local rVal = stagedRank or rank or 0
					local entry = { id = i, name = n, icon = tex, rank = rVal, cap = cap, tier = row, col = col, met = (canStage ~= nil) and canStage or met }
					grid[row * 10 + col] = entry
					entries[#entries + 1] = entry
					if row > maxDepth then maxDepth = row end
				end
			end

			local step = math.min(48, 256 / math.max(1, maxDepth - 1))
			local dim = math.min(34, math.floor(step - 6))
			local startY = 194 - (maxDepth - 1) * step / 2
			local colW = colFrame:GetWidth() or 210
			local pitchX = math.floor((colW - 28) / 4)
			local startX = math.floor((colW - pitchX * 3) / 2)

			for i = 1, #entries do
				local e = entries[i]
				e.x = startX + (e.col - 1) * pitchX
				e.y = startY + (e.tier - 1) * step
			end

			colFrame.usedLines = 0
			for i = 1, #entries do
				local e = entries[i]
				local b = getOrCreateNode(colFrame, i)
				b.entry = e
				b.group = group
				b.isPetNode = true
				b:ClearAllPoints()
				b:SetPoint("CENTER", colFrame, "TOPLEFT", e.x, -e.y)
				b:SetSize(dim, dim)
				b.pic:SetTexture(e.icon)

				b:SetScript("OnEnter", function(self)
					if not self.entry then return end
					GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
					GameTooltip:SetTalent(1, self.entry.id, false, true, self.group or 1, true)
				end)
				b:SetScript("OnClick", function(self, mouseButton)
					if not self.entry then return end
					local g = self.group or GetActiveTalentGroup(false, true) or 1
					if IsModifiedClick("CHATLINK") then
						if GetTalentLink and ChatEdit_InsertLink then
							local link = GetTalentLink(1, self.entry.id, false, true, g)
							if link then
								ChatEdit_InsertLink(link)
							end
						end
						return
					end
					if mouseButton == "RightButton" then
						if AddPreviewTalentPoints then
							AddPreviewTalentPoints(1, self.entry.id, -1, true, g)
						end
					else
						if AddPreviewTalentPoints then
							AddPreviewTalentPoints(1, self.entry.id, 1, true, g)
						else
							local src = native("Talent"..self.entry.id)
							if isBtnEnabled(src) then src:Click(mouseButton) end
						end
					end
					if PlayerTalentFrame_Refresh then PlayerTalentFrame_Refresh() end
					if paint then paint() end
				end)

				local open = e.met and ((e.tier - 1) * (PET_TALENTS_PER_TIER or 3) <= totalSpent)
				local hasRank = e.rank > 0
				local live = hasRank or (open and available > 0)

				local r, g, bl
				if not live then
					r, g, bl = 0.28, 0.28, 0.28
				elseif e.rank >= e.cap then
					r, g, bl = 1.0, 0.82, 0.0
				else
					r, g, bl = 0.20, 0.95, 0.25
				end

				b.pic:SetDesaturated(not live)
				b.pic:SetVertexColor(live and 1 or 0.65, live and 1 or 0.65, live and 1 or 0.65)
				b.rim:SetVertexColor(r, g, bl, 1)

				if live then
					b.rank:SetText(tostring(e.rank))
					b.rank:SetTextColor(r, g, bl)
					b.badge:Show()
				else
					b.badge:Hide()
				end

				connectPrereqs(colFrame, e, grid, GetTalentPrereqs(1, e.id, false, true, group))
				b:Show()
				if GameTooltip:IsOwned(b) then b:GetScript("OnEnter")(b) end
			end
			for i = #entries + 1, #colFrame.nodes do colFrame.nodes[i]:Hide() end
			for i = colFrame.usedLines + 1, #colFrame.lines do
				colFrame.lines[i]:Hide()
				if colFrame.lineBgs[i] then colFrame.lineBgs[i]:Hide() end
			end

			for i = 1, #book.columns do book.columns[i]:Hide() end
			book.shade:Hide()
			petPanel:Show()

			book.title:SetText(TALENTS or tr("Таланты", "Talents"))
			book.points:ClearAllPoints()
			book.points:SetPoint("TOP", book, "TOP", 0, -34)
			if available > 0 then
				book.points:SetText(string.format(tr("У вашего питомца |cff33ff33%d|r неизрасходованных очков талантов", "Your pet has |cff33ff33%d|r unspent talent points"), available))
			else
				book.points:SetText(tr("|cffaaaaaaУ вашего питомца нет свободных очков талантов|r", "|cffaaaaaaYour pet has no unspent talent points|r"))
			end
			book.status:SetText("")
			book.activate:Hide()
			if book.linkBtn then book.linkBtn:Hide() end
			if book.copyBtn then book.copyBtn:Hide() end

			local hasPending = staged > 0
			for _, btn in ipairs({ book.learn, book.reset }) do
				local fs = btn:GetFontString()
				if hasPending then
					btn:Enable()
					btn:SetAlpha(1)
					if fs then fs:SetTextColor(1, 0.82, 0) end
				else
					btn:Disable()
					btn:SetAlpha(0.55)
					if fs then fs:SetTextColor(0.5, 0.5, 0.5) end
				end
				btn:Show()
			end

			syncBottomTabs("pet")
			syncSpecTabs()
			setNativeHidden(true)
			book:Show()
			return true
		end

		local function showGlyphsInBook()
			if not (GlyphFrame and GlyphFrame:IsShown()) then return false end

			-- If WoW Prime's new Glyph Collection (PrimeUI_Core) is active (or already built when entering combat),
			-- keep its exact wheel + collection layout inside book.shade and lock only the right pane in combat!
			local pg = _G.PrimeUICore and _G.PrimeUICore.Glyphs
			local pgBuilt = _G.PrimeGlyphClassicEscape and _G.PrimeGlyphClassicEscape.GetParent and _G.PrimeGlyphClassicEscape:GetParent()
			if pg and type(pg.Eligible) == "function" and pg.Eligible() and type(pg.Standalone) == "function" and pg.Standalone()
				and (not InCombatLockdown() or pgBuilt)
			then
				restoreGlyphs()
				for i = 1, #book.columns do book.columns[i]:Hide() end
				hidePetPanel()
				book.shade:Show()
				book.learn:Hide()
				book.reset:Hide()
				if book.linkBtn then book.linkBtn:Hide() end
				if book.copyBtn then book.copyBtn:Hide() end
				syncBottomTabs("glyphs")
				local group = PlayerTalentFrame.talentGroup or 1
				local groupLabel = (GetNumTalentGroups and GetNumTalentGroups(false, false) > 1)
					and ((group == 1 and tr("Первый набор символов", "Primary Glyphs") or tr("Второй набор символов", "Secondary Glyphs")))
					or (GLYPHS or tr("Символы", "Glyphs"))
				book.title:SetText(groupLabel)
				book.points:SetText("")
				book.status:SetText("")
				syncControl(book.activate)
				syncSpecTabs()
				setNativeHidden(true)
				if GlyphFrame then GlyphFrame:SetAlpha(0) end
				book:Show()
				if _G.ElvUI_SyncPrimeGlyphLayout then
					_G.ElvUI_SyncPrimeGlyphLayout()
				end
				if _G.ElvUI_ShowGlyphCombatView then
					_G.ElvUI_ShowGlyphCombatView(book, InCombatLockdown())
				end
				return true
			end

			if GlyphFrame then GlyphFrame:SetAlpha(1) end
			local target = _G.GlyphFrameElvUIHolder or GlyphFrame
			if not book.glyphHome then
				local home = {
					target = target,
					strata = target:GetFrameStrata(),
					level  = target:GetFrameLevel(),
					scale  = target:GetScale(),
				}
				for i = 1, target:GetNumPoints() do
					home[i] = { target:GetPoint(i) }
				end
				book.glyphHome = home
			end

			local inCombat = InCombatLockdown()
			if inCombat then
				book.shade:ClearAllPoints()
				book.shade:SetPoint("TOPLEFT", book, "TOPLEFT", 8, -38)
				book.shade:SetSize(624, 372)
				if GlyphFrameTitleText then GlyphFrameTitleText:SetAlpha(0) end
			end
			local targetH = math.max(1, target:GetHeight() or 332)
			local parentScale = (target:GetParent() and target:GetParent():GetEffectiveScale()) or 1
			local maxH = inCombat and 310 or 470
			local factor = math.min(1.3, maxH / targetH) * book:GetEffectiveScale() / parentScale
			target:SetScale(factor)
			target:SetFrameStrata(book:GetFrameStrata() or "MEDIUM")
			target:SetFrameLevel(book.shade:GetFrameLevel() + 1)
			target:ClearAllPoints()
			if inCombat then
				target:SetPoint("LEFT", book.shade, "LEFT", 6, 0)
			else
				target:SetPoint("CENTER", book.shade, "CENTER", 0, 0)
			end

			for i = 1, 6 do
				local gBtn = _G["GlyphFrameGlyph"..i]
				if gBtn then
					gBtn:SetFrameLevel(target:GetFrameLevel() + 2)
				end
			end

			for i = 1, #book.columns do book.columns[i]:Hide() end
			hidePetPanel()
			book.shade:Show()
			book.learn:Hide()
			book.reset:Hide()
			if book.linkBtn then book.linkBtn:Hide() end
			if book.copyBtn then book.copyBtn:Hide() end
			syncBottomTabs("glyphs")
			local group = PlayerTalentFrame.talentGroup or 1
			local groupLabel = (GetNumTalentGroups and GetNumTalentGroups(false, false) > 1)
				and ((group == 1 and tr("Первый набор символов", "Primary Glyphs") or tr("Второй набор символов", "Secondary Glyphs")))
				or (GLYPHS or tr("Символы", "Glyphs"))
			book.title:SetText(groupLabel)
			book.points:SetText("")
			book.status:SetText("")
			syncControl(book.activate)
			syncSpecTabs()
			setNativeHidden(true)
			book:Show()
			if _G.ElvUI_ShowGlyphCombatView then
				_G.ElvUI_ShowGlyphCombatView(book, inCombat)
			end
			return true
		end

		local function updateWideBook()
			if not PlayerTalentFrame or not PlayerTalentFrame:IsVisible() then
				restoreGlyphs()
				if book then book:Hide() end
				setNativeHidden(false)
				return
			end

			local tab = selectedTab()
			if tab ~= 4 or PlayerTalentFrame.pet or PlayerTalentFrame.inspect then
				restoreGlyphs()
			end

			if PlayerTalentFrame.inspect then
				if book then book:Hide() end
				setNativeHidden(false)
				return
			end

			if not book then buildWideBook() end
			if not InCombatLockdown() and (PlayerTalentFrame:GetFrameLevel() or 0) > 70 then
				PlayerTalentFrame:SetFrameLevel(10)
				if PlayerTalentFrame.backdrop then
					PlayerTalentFrame.backdrop:SetFrameLevel(9)
				end
			end
			-- Always keep book & its columns strictly ordered so book's backdrop can NEVER cover columns!
			if book and PlayerTalentFrame then
				local bLvl = (PlayerTalentFrame:GetFrameLevel() or 1) + 3
				if book:GetFrameLevel() ~= bLvl then
					book:SetFrameLevel(bLvl)
				end
				if book.columns then
					for i = 1, #book.columns do
						local col = book.columns[i]
						if col and col:GetFrameLevel() <= bLvl then
							col:SetFrameLevel(bLvl + 1)
						end
					end
				end
			end

			if PlayerTalentFrame.pet then
				local rel = UIParent:GetEffectiveScale() / PlayerTalentFrame:GetEffectiveScale()
				local scale = math.min(1, (UIParent:GetWidth() - 60) * rel / W, (UIParent:GetHeight() - 60) * rel / HGT)
				book:SetScale(scale)
				if not drawPetTalentsInBook() then showSingleTree() end
				return
			end

			hidePetPanel()
			for i = 1, #book.columns do book.columns[i]:Show() end

			if not tab or tab < 1 or tab > 4 or GetNumTalentTabs(false, false) ~= 3 then
				if book then book:Hide() end
				setNativeHidden(false)
				return
			end

			if tab == 4 then
				local rel = UIParent:GetEffectiveScale() / PlayerTalentFrame:GetEffectiveScale()
				local scale = math.min(1, (UIParent:GetWidth() - 60) * rel / W, (UIParent:GetHeight() - 60) * rel / HGT)
				book:SetScale(scale)
				if not showGlyphsInBook() then showSingleTree() end
				return
			end

			book.lastTree = tab

			local rel = UIParent:GetEffectiveScale() / PlayerTalentFrame:GetEffectiveScale()
			local scale = math.min(1, (UIParent:GetWidth() - 60) * rel / W, (UIParent:GetHeight() - 60) * rel / HGT)
			book:SetScale(scale)

			-- Всегда включаем предпросмотр талантов по умолчанию
			if not GetCVarBool("previewTalents") then
				SetCVar("previewTalents", "1")
			end

			local group = PlayerTalentFrame.talentGroup or 1
			local preview = true
			local trees, depth = readTrees(group, preview)
			if not trees then
				showSingleTree()
				return
			end

			local staged = (GetGroupPreviewTalentPointsSpent and GetGroupPreviewTalentPointsSpent(false, group)) or 0
			local available = (GetUnspentTalentPoints(false, false, group) or 0) - staged
			local active = GetActiveTalentGroup(false, false) == group

			book.title:SetText(tr("Набор талантов ", "Talent Set ")..tostring(group))
			book.points:ClearAllPoints()
			book.points:SetPoint("LEFT", book, "TOPLEFT", 14, -40)
			if book.linkBtn then book.linkBtn:Show() end
			if book.copyBtn then book.copyBtn:Show() end

			if available > 0 then
				book.points:SetText((TALENT_POINTS or tr("Очки талантов", "Talent Points"))..": |cff33ff33"..tostring(available).."|r")
			else
				book.points:SetText("")
			end

			if not active then
				book.status:SetText(tr("Неактивный набор", "Inactive Spec"))
			else
				book.status:SetText("")
			end

			syncControl(book.activate)

			local hasPending = active and (staged > 0)
			local function setPendingBtn(btn, enabled)
				local fs = btn:GetFontString()
				if enabled then
					btn:Enable()
					btn:SetAlpha(1)
					if fs then fs:SetTextColor(1, 0.82, 0) end
				else
					btn:Disable()
					btn:SetAlpha(0.55)
					if fs then fs:SetTextColor(0.5, 0.5, 0.5) end
				end
				btn:Show()
			end
			setPendingBtn(book.learn, hasPending)
			setPendingBtn(book.reset, hasPending)

			syncBottomTabs("talents")

			-- Определяем основную ветку (с наибольшим числом очков)
			local primaryTree, maxSpent = 0, 0
			for i = 1, 3 do
				if (trees[i].spent or 0) > maxSpent then
					maxSpent = trees[i].spent or 0
					primaryTree = i
				end
			end

			syncSpecTabs()
			for i = 1, 3 do
				drawColumn(book.columns[i], trees[i], group, depth, available, active, i == primaryTree)
			end

			setNativeHidden(true)
			book:Show()
		end

		paint = function()
			local ok = pcall(updateWideBook)
			if not ok then
				showSingleTree()
			end
		end

		local deferFrame = CreateFrame("Frame")
		local function schedulePaint()
			if PlayerTalentFrame and PlayerTalentFrame:IsShown() then
				deferFrame:SetScript("OnUpdate", function(self)
					self:SetScript("OnUpdate", nil)
					paint()
				end)
			end
		end

		PlayerTalentFrame:HookScript("OnShow", function()
			if not InCombatLockdown() then
				local conflicts = { CharacterFrame, SpellBookFrame, LFDParentFrame, FriendsFrame, QuestLogFrame, InspectFrame, PVPParentFrame }
				for i = 1, #conflicts do
					local cf = conflicts[i]
					if cf and cf:IsShown() then
						HideUIPanel(cf)
					end
				end
			end
			schedulePaint()
		end)
		if not PlayerTalentFrame._elvCloseOnOtherPanel then
			PlayerTalentFrame._elvCloseOnOtherPanel = true
			hooksecurefunc("ShowUIPanel", function(frame)
				if not frame or frame == PlayerTalentFrame or frame == GameMenuFrame or InCombatLockdown() then return end
				if PlayerTalentFrame:IsShown() and book and book:IsShown() then
					local name = frame.GetName and frame:GetName()
					if name and _G.UIPanelWindows and _G.UIPanelWindows[name] and _G.UIPanelWindows[name].area ~= "center" then
						HideUIPanel(PlayerTalentFrame)
					end
				end
			end)
		end
		PlayerTalentFrame:HookScript("OnHide", function()
			restoreGlyphs()
			setNativeHidden(false)
			if book then
				book:Hide()
			end
		end)

		if type(_G.PlayerTalentFrame_Refresh) == "function" then
			hooksecurefunc("PlayerTalentFrame_Refresh", schedulePaint)
		end
		if type(_G.PlayerTalentFrame_Update) == "function" then
			hooksecurefunc("PlayerTalentFrame_Update", schedulePaint)
		end
		hooksecurefunc(PlayerTalentFrame, "SetPoint", function(_, anchor)
			if anchor == "TOPLEFT" and not useSingleTree then
				schedulePaint()
			end
		end)

		local ev = CreateFrame("Frame")
		ev:RegisterEvent("PLAYER_TALENT_UPDATE")
		ev:RegisterEvent("PET_TALENT_UPDATE")
		ev:RegisterEvent("UNIT_PET")
		ev:RegisterEvent("PREVIEW_TALENT_POINTS_CHANGED")
		ev:RegisterEvent("PREVIEW_PET_TALENT_POINTS_CHANGED")
		ev:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
		ev:RegisterEvent("GLYPH_ADDED")
		ev:RegisterEvent("GLYPH_REMOVED")
		ev:RegisterEvent("GLYPH_UPDATED")
		ev:RegisterEvent("PLAYER_REGEN_DISABLED")
		ev:RegisterEvent("PLAYER_REGEN_ENABLED")
		ev:RegisterEvent("UI_SCALE_CHANGED")
		ev:RegisterEvent("DISPLAY_SIZE_CHANGED")
		ev:SetScript("OnEvent", schedulePaint)

		if PlayerTalentFrame:IsShown() then
			schedulePaint()
		end
	end
end)