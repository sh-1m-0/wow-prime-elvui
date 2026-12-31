local E, L, V, P, G = unpack(ElvUI)
local S = E:GetModule("Skins")

local _G = _G
local pairs, ipairs, select, type, pcall = pairs, ipairs, select, type, pcall
local strfind, strlower, unpack, math_max, math_min, math_abs = string.find, string.lower, unpack, math.max, math.min, math.abs

local CLOSE_TEX = (E.Media and E.Media.Textures and E.Media.Textures.Close) or [[Interface\AddOns\ElvUI\Media\Textures\close]]

-- Spellbook / PrimeProfessions unified ElvUI palette (neutral warm graphite + gold accents)
local COL_HEADER_BG = { 0.09, 0.09, 0.09, 0.95 }
local COL_HEADER_LINE = { 0.28, 0.28, 0.28, 0.90 }
local COL_PANEL_BG = { 0.07, 0.07, 0.07, 0.78 }
local COL_CARD_BG = { 0.09, 0.09, 0.09, 0.74 }
local COL_BTN_BG = { 0.10, 0.10, 0.10, 0.88 }
local COL_BTN_HOVER = { 0.16, 0.16, 0.16, 0.92 }
local COL_ACTIVE_BG = { 0.15, 0.14, 0.10, 0.95 }
local COL_GOLD = { 1, 0.82, 0, 1 }
local COL_GOLD_LINE = { 0.85, 0.68, 0.22, 0.42 }
local COL_BAR_BG = { 0.03, 0.03, 0.03, 0.95 }

local function CreateHeaderStrip(parent, height)
	if not parent or parent._elvHeaderBg then return end
	local bg = parent:CreateTexture(nil, "BACKGROUND")
	bg._elvOwnTexture = true
	bg:SetTexture(E.media.blankTex)
	bg:SetVertexColor(unpack(COL_HEADER_BG))
	bg:SetPoint("TOPLEFT", parent, "TOPLEFT", 1, -1)
	bg:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -1, -1)
	bg:SetHeight(height)
	parent._elvHeaderBg = bg

	local line = parent:CreateTexture(nil, "ARTWORK")
	line._elvOwnTexture = true
	line:SetTexture(E.media.blankTex)
	line:SetVertexColor(unpack(COL_HEADER_LINE))
	line:SetHeight(1)
	line:SetPoint("TOPLEFT", bg, "BOTTOMLEFT", 0, 0)
	line:SetPoint("TOPRIGHT", bg, "BOTTOMRIGHT", 0, 0)
	parent._elvHeaderDivider = line
end

local function AddSectionGoldLine(obj)
	if not obj or obj._elvGoldLine then return end
	local line = obj:CreateTexture(nil, "OVERLAY")
	line._elvOwnTexture = true
	line:SetTexture(E.media.blankTex)
	line:SetVertexColor(unpack(COL_GOLD_LINE))
	line:SetHeight(1)
	line:SetPoint("BOTTOMLEFT", obj, "BOTTOMLEFT", 1, 1)
	line:SetPoint("BOTTOMRIGHT", obj, "BOTTOMRIGHT", -1, 1)
	obj._elvGoldLine = line
end

local function EnsureActiveBar(obj)
	if not obj or obj._elvActiveBar then return obj and obj._elvActiveBar end
	local bar = obj:CreateTexture(nil, "OVERLAY")
	bar._elvOwnTexture = true
	bar:SetTexture(E.media.blankTex)
	bar:SetVertexColor(unpack(COL_GOLD))
	bar:SetHeight(2)
	bar:SetPoint("BOTTOMLEFT", obj, "BOTTOMLEFT", 1, 1)
	bar:SetPoint("BOTTOMRIGHT", obj, "BOTTOMRIGHT", -1, 1)
	bar:Hide()
	obj._elvActiveBar = bar
	return bar
end

local FLAT_BACKDROP

local function GetFlatBackdrop()
	if not FLAT_BACKDROP then
		FLAT_BACKDROP = {
			bgFile = E.media.blankTex,
			edgeFile = E.media.blankTex,
			tile = false,
			tileSize = 0,
			edgeSize = E.mult,
			insets = { left = 0, right = 0, top = 0, bottom = 0 },
		}
	end
	return FLAT_BACKDROP
end

-- Текстуры контента, которые НЕЛЬЗЯ скрывать (иконки, галочки, портрет, монеты, стрелки)
local function IsContentTexture(texRegion, parent)
	if not texRegion or not texRegion.GetTexture then return false end
	if parent and parent.GetCheckedTexture and parent:GetCheckedTexture() == texRegion then
		return true
	end

	local path = texRegion:GetTexture()
	local w = texRegion.GetWidth and texRegion:GetWidth() or 0
	local h = texRegion.GetHeight and texRegion:GetHeight() or 0

	if type(path) == "string" then
		local low = strlower(path)
		-- Любая иконка из Interface\Icons\ (включая кольца INV_Jewelry_Ring_, рамки, кнопки и т.д.) — ВСЕГДА контент!
		if strfind(low, "icons\\", 1, true)
			or strfind(low, "icons/", 1, true)
			or strfind(low, "inv_", 1, true)
			or strfind(low, "spell_", 1, true)
			or strfind(low, "ability_", 1, true)
			or strfind(low, "achievement_", 1, true)
			or strfind(low, "trade_", 1, true)
			or strfind(low, "moneyframe", 1, true)
		then
			return true
		end
		if strfind(low, "coin", 1, true)
			or strfind(low, "gear", 1, true)
			or strfind(low, "cog", 1, true)
			or strfind(low, "setting", 1, true)
			or strfind(low, "option", 1, true)
			or strfind(low, "check", 1, true)
			or strfind(low, "readycheck", 1, true)
			or strfind(low, "portrait", 1, true)
			or strfind(low, "arrow", 1, true)
			or strfind(low, "dropdown", 1, true)
			or strfind(low, "chatframe\\ui-chaticon-scroll", 1, true)
		then
			if not strfind(low, "border", 1, true) and not strfind(low, "ring", 1, true) and not strfind(low, "frame", 1, true) then
				return true
			end
		end
	end

	-- Маленькая зелёная галочка (даже если путь нестандартный)
	if w > 4 and w <= 18 and h > 4 and h <= 18 and texRegion.GetVertexColor then
		local r, g, b = texRegion:GetVertexColor()
		if type(r) == "number" and type(g) == "number" and g > r + 0.18 and g > 0.45 then
			return true
		end
	end

	-- Квадратные слоты иконок предметов в строках хранилища (16..36px) — никогда не скрываем,
	-- даже если текстура предмета ещё подгружается с сервера (GetItemInfo)
	if w >= 16 and w <= 36 and h >= 16 and h <= 36 and math_abs(w - h) <= 4 then
		if type(path) ~= "string" then
			return true
		end
		local low = strlower(path)
		if not strfind(low, "border", 1, true)
			and not strfind(low, "dialog", 1, true)
			and not strfind(low, "tooltip", 1, true)
			and not strfind(low, "ui-panel-button", 1, true)
			and not strfind(low, "white", 1, true)
			and not strfind(low, "blank", 1, true)
			and not strfind(low, "solid", 1, true)
			and not strfind(low, "gradient", 1, true)
		then
			return true
		end
	end

	-- Круглый портрет Кладбоши (~40..64 квадрат)
	if w >= 36 and w <= 68 and h >= 36 and h <= 68 and math_abs(w - h) <= 4 and type(path) == "string" then
		local low = strlower(path)
		if not strfind(low, "border", 1, true) and not strfind(low, "ring", 1, true) and not strfind(low, "dialog", 1, true) and not strfind(low, "tooltip", 1, true) and not strfind(low, "white", 1, true) and not strfind(low, "blank", 1, true) then
			return true
		end
	end

	return false
end

local function HideTexturePermanently(tex)
	if not tex then return end
	tex:SetTexture(nil)
	tex:SetAlpha(0)
	tex:Hide()
end

local function CollectTexts(frame, out, depth)
	if not frame or depth > 1 then return end
	local otype = frame.GetObjectType and frame:GetObjectType()
	if otype == "ScrollingMessageFrame" or otype == "MessageFrame" then return end
	local n = frame.GetNumRegions and frame:GetNumRegions() or 0
	for i = 1, n do
		local r = select(i, frame:GetRegions())
		if r and r.GetObjectType and r:GetObjectType() == "FontString" then
			local t = r:GetText()
			if t and t ~= "" and #t < 64 then
				out[#out + 1] = t
			end
		end
	end
	if depth < 1 and frame.GetNumChildren then
		local nc = frame:GetNumChildren()
		for i = 1, nc do
			local c = select(i, frame:GetChildren())
			if c then CollectTexts(c, out, depth + 1) end
		end
	end
end

local function IdentifyKladboshaFrame(frame)
	if not frame then return nil end
	if frame == E.UIParent or frame == _G.ElvUIParent or frame == _G.WorldFrame then return nil end
	local fname = frame.GetName and frame:GetName()
	if type(fname) == "string" then
		if strfind(fname, "^Elv") or strfind(fname, "^ChatFrame") then
			return nil
		end
		if fname == "PrimePetLootFrame" then
			return "main", true
		elseif fname == "PrimePetLootSettingsFrame" then
			return "settings", true
		elseif strfind(fname, "^PrimePetLoot.*Rename") then
			return "rename", true
		end
	end

	local w = frame.GetWidth and frame:GetWidth() or 0
	local h = frame.GetHeight and frame:GetHeight() or 0
	if w < 220 or w > 1100 or h < 100 or h > 1200 then return nil end

	local texts = {}
	CollectTexts(frame, texts, 0)
	if #texts == 0 then return nil, false end

	local hasExactKladbosha, hasSubTitle, hasExactSettings, hasKladSettingsTitle, hasRenameTitle, hasGiveName, hasRestoreName = false, false, false, false, false, false, false
	local hasTalBuffer, hasTalTeleport, hasTalCities, hasTalBack = false, false, false, false
	for i = 1, #texts do
		local t = texts[i]
		if t == "Кладбоша" or t == "Кладбошник" then hasExactKladbosha = true end
		if t == "Спутник-сборщик добычи" or strfind(t, "Спутник-сборщик", 1, true) or strfind(t, "Тащит всё", 1, true) then hasSubTitle = true end
		if t == "Настройки" then hasExactSettings = true end
		if strfind(t, "Причуды Кладбоши", 1, true) or strfind(t, "Он же Кладбошник", 1, true) then hasKladSettingsTitle = true end
		if strfind(t, "Новое имя для спутника", 1, true) then hasRenameTitle = true end
		if t == "Дать имя" then hasGiveName = true end
		if t == "Вернуть прежнее" then hasRestoreName = true end
		if strfind(t, "Усиления Талориана", 1, true) or t == "Вернуть все обычные" then hasTalBuffer = true end
		if strfind(t, "Телепорт", 1, true) or strfind(t, "Талориан", 1, true) then hasTalTeleport = true end
		if t == "Города" then hasTalCities = true end
		if t == "Назад" then hasTalBack = true end
	end

	if hasRenameTitle or (hasGiveName and hasRestoreName) then
		return "rename", true
	elseif hasTalBuffer then
		return "talBuffer", true
	elseif hasTalTeleport and (hasTalCities or hasTalBack) and not hasSubTitle and fname ~= "TalorianFrame" then
		return "talTP", true
	elseif (hasKladSettingsTitle or (hasExactKladbosha and hasExactSettings)) and not hasSubTitle then
		return "settings", true
	elseif hasExactKladbosha and hasSubTitle then
		return "main", true
	end
	return nil, true
end

local function ApplyElvFont(fs)
	if not fs or fs._elvKladFontApplied then return end
	if not fs.GetFont or not fs.FontTemplate then return end
	local _, size, flags = fs:GetFont()
	if size and size > 0 then
		fs._elvKladFontApplied = true
		fs:FontTemplate(nil, math_max(10, math_min(15, math.floor(size + 0.5))), (flags and flags ~= "") and flags or "OUTLINE")
	end
	local t = fs.GetText and fs:GetText()
	if type(t) == "string" and (strfind(t, "Баланс:", 1, true) or strfind(t, "Бабло:", 1, true)) and not fs._elvBalanceShifted then
		fs._elvBalanceShifted = true
		local p, rel, rp, x, y = fs:GetPoint(1)
		if p and rel and rp then
			fs:ClearAllPoints()
			fs:SetPoint(p, rel, rp, (x or 0) - 24, y or 0)
		end
	end
end

local function ApplyFlatBackdrop(frame, bgR, bgG, bgB, bgA, brR, brG, brB, brA)
	if not frame.SetBackdrop then return end
	frame._elvInBackdropFix = true
	frame:SetBackdrop(GetFlatBackdrop())
	frame:SetBackdropColor(bgR, bgG, bgB, bgA or 0.92)
	frame:SetBackdropBorderColor(brR, brG, brB, brA or 1)
	frame._elvInBackdropFix = nil
end

local function HookElvHover(btn, isClose)
	if btn._elvKladHoverHooked then return end
	btn._elvKladHoverHooked = true

	btn:HookScript("OnEnter", function(self)
		if self.IsEnabled and not self:IsEnabled() then return end
		local vr, vg, vb = unpack(E.media.rgbvaluecolor)
		if isClose then
			if self._elvCloseIcon then
				self._elvCloseIcon:SetVertexColor(vr, vg, vb)
			end
			return
		end
		local target = self._elvHoverBox or self
		if target.SetBackdropColor and not self._elvActiveAccent and not self._elvHoverBox then
			target._elvInColorFix = true
			target:SetBackdropColor(unpack(COL_BTN_HOVER))
			target._elvInColorFix = nil
		end
		if target.SetBackdropBorderColor then
			target._elvInBorderFix = true
			target:SetBackdropBorderColor(vr, vg, vb, 1)
			target._elvInBorderFix = nil
		end
		if self._elvDropArrow then
			self._elvDropArrow:SetVertexColor(unpack(COL_GOLD))
		end
	end)
	btn:HookScript("OnLeave", function(self)
		if isClose then
			if self._elvCloseIcon then
				self._elvCloseIcon:SetVertexColor(1, 1, 1)
			end
			return
		end
		local target = self._elvHoverBox or self
		if target.SetBackdropColor and not self._elvHoverBox then
			target._elvInColorFix = true
			if self._elvActiveAccent then
				target:SetBackdropColor(unpack(COL_ACTIVE_BG))
			elseif self._elvBaseBg then
				target:SetBackdropColor(unpack(self._elvBaseBg))
			end
			target._elvInColorFix = nil
		end
		if target.SetBackdropBorderColor then
			target._elvInBorderFix = true
			if self._elvActiveAccent then
				target:SetBackdropBorderColor(unpack(COL_GOLD))
			else
				local br, bg, bb = unpack(E.media.bordercolor)
				target:SetBackdropBorderColor(br, bg, bb, 1)
			end
			target._elvInBorderFix = nil
		end
		if self._elvDropArrow then
			self._elvDropArrow:SetVertexColor(0.85, 0.85, 0.85, 1)
		end
	end)
end

local function LockElvBackdropColors(obj, bgR, bgG, bgB, bgA, allowAccentBorder)
	if obj._elvKladColorsLocked then return end
	obj._elvKladColorsLocked = true
	local br, bg, bb = unpack(E.media.bordercolor)
	local vr, vg, vb = unpack(E.media.rgbvaluecolor)

	if obj.SetBackdrop then
		hooksecurefunc(obj, "SetBackdrop", function(self, bd)
			if self._elvInBackdropFix then return end
			if bd and bd.edgeFile ~= E.media.blankTex then
				ApplyFlatBackdrop(self, bgR, bgG, bgB, bgA, self._elvActiveAccent and vr or br, self._elvActiveAccent and vg or bg, self._elvActiveAccent and vb or bb, 1)
			end
		end)
	end

	if obj.SetBackdropColor then
		hooksecurefunc(obj, "SetBackdropColor", function(self, nr, ng, nb)
			if self._elvInColorFix or self._elvInBackdropFix then return end
			self._elvInColorFix = true
			if allowAccentBorder and type(nr) == "number" and type(ng) == "number" and (ng > nr + 0.08 and ng > 0.18) then
				self:SetBackdropColor(unpack(COL_ACTIVE_BG))
				self._elvActiveAccent = true
				local bar = EnsureActiveBar(self)
				if bar then bar:Show() end
				if self.SetBackdropBorderColor and not self._elvInBorderFix then
					self._elvInBorderFix = true
					self:SetBackdropBorderColor(unpack(COL_GOLD))
					self._elvInBorderFix = nil
				end
			else
				self._elvActiveAccent = nil
				if self._elvActiveBar then self._elvActiveBar:Hide() end
				self:SetBackdropColor(bgR, bgG, bgB, bgA)
			end
			self._elvInColorFix = nil
		end)
	end

	if obj.SetBackdropBorderColor then
		hooksecurefunc(obj, "SetBackdropBorderColor", function(self, nr, ng, nb)
			if self._elvInBorderFix or self._elvInBackdropFix then return end
			self._elvInBorderFix = true
			if self:IsMouseOver() then
				self:SetBackdropBorderColor(vr, vg, vb, 1)
			elseif allowAccentBorder and ((type(nr) == "number" and type(ng) == "number" and (ng > nr + 0.08 and ng > 0.22)) or self._elvActiveAccent) then
				self:SetBackdropBorderColor(unpack(COL_GOLD))
				local bar = EnsureActiveBar(self)
				if bar then bar:Show() end
			else
				self:SetBackdropBorderColor(br, bg, bb, 1)
			end
			self._elvInBorderFix = nil
		end)
	end
end

local function IsCloseButton(btn, root)
	if not btn or not root then return false end
	local w = btn.GetWidth and btn:GetWidth() or 0
	local h = btn.GetHeight and btn:GetHeight() or 0
	if w < 14 or w > 42 or h < 14 or h > 42 or math_abs(w - h) > 8 then return false end

	local bname = btn.GetName and btn:GetName()
	if type(bname) == "string" and strfind(strlower(bname), "close", 1, true) then
		return true
	end

	local text = btn.GetText and btn:GetText()
	if text == "X" or text == "x" or text == "×" then return true end
	local n = btn.GetNumRegions and btn:GetNumRegions() or 0
	for i = 1, n do
		local r = select(i, btn:GetRegions())
		if r and r.GetObjectType and r:GetObjectType() == "FontString" then
			local t = r:GetText()
			if t == "X" or t == "x" or t == "×" then return true end
		end
	end

	local p, rel, rp, x, y = btn:GetPoint(1)
	if (p == "TOPRIGHT" or rp == "TOPRIGHT") and (rel == root or rel == btn:GetParent()) and (x or 0) >= -22 and (y or 0) >= -22 then
		return true
	end

	local bRight = btn.GetRight and btn:GetRight()
	local rRight = root.GetRight and root:GetRight()
	local bTop = btn.GetTop and btn:GetTop()
	local rTop = root.GetTop and root:GetTop()
	if bRight and rRight and bTop and rTop then
		if math_abs(rRight - bRight) <= 32 and math_abs(rTop - bTop) <= 36 then
			return true
		end
	end
	return false
end

local function IsHeaderIconButton(btn, root)
	if not btn or not root then return false end
	local w = btn.GetWidth and btn:GetWidth() or 0
	local h = btn.GetHeight and btn:GetHeight() or 0
	if w < 14 or w > 32 or h < 14 or h > 32 then return false end
	local bTop = btn.GetTop and btn:GetTop()
	local rTop = root.GetTop and root:GetTop()
	return bTop and rTop and math_abs(rTop - bTop) < 36
end

local function IsCheckboxRowButton(btn)
	if not btn or btn:GetObjectType() ~= "Button" then return false end
	local w = btn.GetWidth and btn:GetWidth() or 0
	local h = btn.GetHeight and btn:GetHeight() or 0
	if w < 28 or h < 12 or h > 32 then return false end

	if btn.GetNumChildren then
		local nc = btn:GetNumChildren()
		for i = 1, nc do
			local c = select(i, btn:GetChildren())
			if c then
				local cw = c.GetWidth and c:GetWidth() or 0
				local ch = c.GetHeight and c:GetHeight() or 0
				if cw >= 10 and cw <= 20 and ch >= 10 and ch <= 20 and math_abs(cw - ch) <= 3 then
					return true, c
				end
			end
		end
	end

	local hasLeftText, hasSmallTex = false, false
	local n = btn.GetNumRegions and btn:GetNumRegions() or 0
	for i = 1, n do
		local r = select(i, btn:GetRegions())
		if r and r.GetObjectType then
			local rt = r:GetObjectType()
			if rt == "FontString" then
				local j = r.GetJustifyH and r:GetJustifyH()
				if j == "LEFT" then hasLeftText = true end
			elseif rt == "Texture" then
				local tw = r.GetWidth and r:GetWidth() or 0
				local th = r.GetHeight and r:GetHeight() or 0
				if tw >= 8 and tw <= 20 and th >= 8 and th <= 20 and math_abs(tw - th) <= 4 then
					hasSmallTex = true
				end
			end
		end
	end
	if hasLeftText and hasSmallTex and not (btn.GetBackdrop and btn:GetBackdrop()) then
		return true, nil
	end
	return false, nil
end

local function StripChromeTextures(obj)
	local n = obj.GetNumRegions and obj:GetNumRegions() or 0
	for i = 1, n do
		local r = select(i, obj:GetRegions())
		if r and r.GetObjectType then
			local rt = r:GetObjectType()
			if rt == "FontString" then
				ApplyElvFont(r)
			elseif rt == "Texture" then
				if r._elvOwnTexture then
					-- наша текстура (например, крестик ElvUI)
				else
					local rw = r.GetWidth and r:GetWidth() or 0
					local rh = r.GetHeight and r:GetHeight() or 0
					if IsContentTexture(r, obj) then
						-- Заменяем жёлтую Blizzard-стрелку дропдауна на чистую ElvUI-стрелку
						local p = r.GetTexture and r:GetTexture()
						if type(p) == "string" and (strfind(strlower(p), "scrolldown", 1, true) or strfind(strlower(p), "ui-chaticon-scroll", 1, true)) then
							r:SetTexture(E.Media.Textures.ArrowUp)
							r:SetRotation(S.ArrowRotation.down)
							r:SetVertexColor(0.85, 0.85, 0.85, 1)
							r:SetSize(12, 12)
							r._elvOwnTexture = true
							obj._elvDropArrow = r
						end
					elseif (rh > 0 and rh <= 2.5 and rw > 20) or (rw > 0 and rw <= 2.5 and rh > 20) then
						r:SetTexture(E.media.blankTex)
						r:SetVertexColor(unpack(COL_HEADER_LINE))
					else
						HideTexturePermanently(r)
					end
				end
			end
		end
	end
end

local function SkinWidget(obj, root, depth, isRoot)
	if not obj or depth > 10 then return end

	local otype = obj.GetObjectType and obj:GetObjectType()
	if not otype then return end

	local br, bg, bb = unpack(E.media.bordercolor)
	local fr, fg, fb, fa = unpack(E.media.backdropfadecolor)
	local vr, vg, vb = unpack(E.media.rgbvaluecolor)

	if not obj._elvKladSkinned then
		if isRoot then
			obj._elvKladSkinned = true
			StripChromeTextures(obj)
			ApplyFlatBackdrop(obj, fr, fg, fb, fa, br, bg, bb, 1)
			LockElvBackdropColors(obj, fr, fg, fb, fa, false)
			CreateHeaderStrip(obj, 42)
		elseif otype == "Slider" then
			obj._elvKladSkinned = true
			StripChromeTextures(obj)
			ApplyFlatBackdrop(obj, COL_BAR_BG[1], COL_BAR_BG[2], COL_BAR_BG[3], COL_BAR_BG[4], br, bg, bb, 1)
			local thumb = obj.GetThumbTexture and obj:GetThumbTexture()
			if thumb then
				thumb:SetTexture(E.media.blankTex)
				thumb:SetVertexColor(unpack(COL_GOLD))
				thumb:SetSize(10, 14)
			end
		elseif otype == "EditBox" then
			obj._elvKladSkinned = true
			StripChromeTextures(obj)
			ApplyFlatBackdrop(obj, COL_BAR_BG[1], COL_BAR_BG[2], COL_BAR_BG[3], COL_BAR_BG[4], br, bg, bb, 1)
		elseif otype == "CheckButton" then
			obj._elvKladSkinned = true
			StripChromeTextures(obj)
			ApplyFlatBackdrop(obj, 0.05, 0.05, 0.05, 0.95, br, bg, bb, 1)
			LockElvBackdropColors(obj, 0.05, 0.05, 0.05, 0.95, false)
			HookElvHover(obj, false)
		elseif otype == "Button" then
			local w = obj.GetWidth and obj:GetWidth() or 0
			local h = obj.GetHeight and obj:GetHeight() or 0

			if IsCloseButton(obj, root) then
				obj._elvKladSkinned = true
				local n = obj.GetNumRegions and obj:GetNumRegions() or 0
				for i = 1, n do
					local r = select(i, obj:GetRegions())
					if r and r.GetObjectType then
						if r:GetObjectType() == "Texture" then
							HideTexturePermanently(r)
						elseif r:GetObjectType() == "FontString" then
							r:SetAlpha(0)
						end
					end
				end
				-- Скрываем возможные дочерние декоративные фреймы кнопки закрытия
				if obj.GetNumChildren then
					local cnc = obj:GetNumChildren()
					for ci = 1, cnc do
						local ch = select(ci, obj:GetChildren())
						if ch and not ch._elvCloseOverlay then
							ch._elvKladSkinned = true
							ch:Hide()
						end
					end
				end
				if obj.SetBackdrop then
					obj:SetBackdrop(nil)
					hooksecurefunc(obj, "SetBackdrop", function(self, bd)
						if bd ~= nil then self:SetBackdrop(nil) end
					end)
				end
				if obj.SetNormalTexture then obj:SetNormalTexture("") end
				if obj.SetPushedTexture then obj:SetPushedTexture("") end
				if obj.SetHighlightTexture then obj:SetHighlightTexture("") end
				local overlay = CreateFrame("Frame", nil, obj)
				overlay._elvKladSkinned = true
				overlay._elvCloseOverlay = true
				overlay:SetAllPoints(obj)
				overlay:SetFrameLevel(obj:GetFrameLevel() + 10)
				local xIcon = overlay:CreateTexture(nil, "OVERLAY")
				xIcon._elvOwnTexture = true
				xIcon:SetSize(12, 12)
				xIcon:SetPoint("CENTER", overlay, "CENTER", 0, 0)
				xIcon:SetTexture((E.Media and E.Media.Textures and E.Media.Textures.Close) or [[Interface\AddOns\ElvUI\Media\Textures\close]])
				xIcon:SetVertexColor(1, 1, 1)
				obj._elvCloseIcon = xIcon
				HookElvHover(obj, true)
				return
			elseif IsHeaderIconButton(obj, root) then
				obj._elvKladSkinned = true
				ApplyFlatBackdrop(obj, 0.10, 0.10, 0.10, 0.92, br, bg, bb, 1)
				LockElvBackdropColors(obj, 0.10, 0.10, 0.10, 0.92, false)
				HookElvHover(obj, false)
			elseif w >= 10 and w <= 22 and h >= 10 and h <= 22 then
				obj._elvKladSkinned = true
				StripChromeTextures(obj)
				ApplyFlatBackdrop(obj, 0.05, 0.05, 0.05, 0.95, br, bg, bb, 1)
				LockElvBackdropColors(obj, 0.05, 0.05, 0.05, 0.95, false)
				HookElvHover(obj, false)
			else
				local isCheckRow, checkBoxChild = IsCheckboxRowButton(obj)
				if isCheckRow then
					obj._elvKladSkinned = true
					StripChromeTextures(obj)
					if checkBoxChild then
						if not checkBoxChild._elvKladSkinned then
							checkBoxChild._elvKladSkinned = true
							StripChromeTextures(checkBoxChild)
							ApplyFlatBackdrop(checkBoxChild, 0.05, 0.05, 0.05, 0.95, br, bg, bb, 1)
							LockElvBackdropColors(checkBoxChild, 0.05, 0.05, 0.05, 0.95, false)
						end
						obj._elvHoverBox = checkBoxChild
					else
						local box = CreateFrame("Frame", nil, obj)
						box._elvKladSkinned = true
						box:SetSize(14, 14)
						box:SetPoint("LEFT", obj, "LEFT", 0, 0)
						box:SetFrameLevel(math_max(1, obj:GetFrameLevel() - 1))
						ApplyFlatBackdrop(box, 0.05, 0.05, 0.05, 0.95, br, bg, bb, 1)
						obj._elvHoverBox = box
					end
					HookElvHover(obj, false)
				elseif w >= 18 and w <= 40 and h >= 18 and h <= 40 and math_abs(w - h) <= 4 then
					-- Квадратный слот иконки предмета (без текста): не трогаем его текстуру и не заливаем непрозрачным фоном
					obj._elvKladSkinned = true
					local bd = obj.GetBackdrop and obj:GetBackdrop()
					if bd and (bd.edgeFile or bd.bgFile) then
						local qr, qg, qb = br, bg, bb
						if obj.GetBackdropBorderColor then
							local rr, rg, rb = obj:GetBackdropBorderColor()
							if type(rr) == "number" and type(rg) == "number" and type(rb) == "number" then
								qr, qg, qb = rr, rg, rb
							end
						end
						ApplyFlatBackdrop(obj, 0, 0, 0, 0, qr, qg, qb, 1)
					end
				elseif w >= 24 and h >= 14 and h <= 42 then
					obj._elvKladSkinned = true
					local isGreenActive = false
					if obj.GetBackdropColor then
						local r, g = obj:GetBackdropColor()
						if type(r) == "number" and type(g) == "number" and g > r + 0.08 and g > 0.18 then
							isGreenActive = true
						end
					end
					if not isGreenActive and obj.GetBackdropBorderColor then
						local r, g = obj:GetBackdropBorderColor()
						if type(r) == "number" and type(g) == "number" and g > r + 0.08 and g > 0.22 then
							isGreenActive = true
						end
					end

					StripChromeTextures(obj)
					local isHeaderBar = (w > 200 and h >= 18 and h <= 34)
					if isHeaderBar then
						obj._elvBaseBg = { 0.12, 0.12, 0.12, 0.88 }
						ApplyFlatBackdrop(obj, 0.12, 0.12, 0.12, 0.88, br, bg, bb, 0.95)
						LockElvBackdropColors(obj, 0.12, 0.12, 0.12, 0.88, false)
						AddSectionGoldLine(obj)
					elseif isGreenActive then
						obj._elvActiveAccent = true
						obj._elvBaseBg = COL_BTN_BG
						ApplyFlatBackdrop(obj, COL_ACTIVE_BG[1], COL_ACTIVE_BG[2], COL_ACTIVE_BG[3], COL_ACTIVE_BG[4], COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 1)
						LockElvBackdropColors(obj, COL_BTN_BG[1], COL_BTN_BG[2], COL_BTN_BG[3], COL_BTN_BG[4], true)
						local bar = EnsureActiveBar(obj)
						if bar then bar:Show() end
					else
						obj._elvBaseBg = COL_BTN_BG
						ApplyFlatBackdrop(obj, COL_BTN_BG[1], COL_BTN_BG[2], COL_BTN_BG[3], COL_BTN_BG[4], br, bg, bb, 1)
						LockElvBackdropColors(obj, COL_BTN_BG[1], COL_BTN_BG[2], COL_BTN_BG[3], COL_BTN_BG[4], true)
					end
					HookElvHover(obj, false)
				else
					obj._elvKladSkinned = true
					StripChromeTextures(obj)
					local bd = obj.GetBackdrop and obj:GetBackdrop()
					if bd and (bd.edgeFile or bd.bgFile) then
						obj._elvBaseBg = COL_CARD_BG
						ApplyFlatBackdrop(obj, COL_CARD_BG[1], COL_CARD_BG[2], COL_CARD_BG[3], COL_CARD_BG[4], br, bg, bb, 0.95)
						LockElvBackdropColors(obj, COL_CARD_BG[1], COL_CARD_BG[2], COL_CARD_BG[3], COL_CARD_BG[4], false)
						HookElvHover(obj, false)
					end
				end
			end
		elseif otype == "StatusBar" then
			obj._elvKladSkinned = true
			StripChromeTextures(obj)
			obj:SetStatusBarTexture(E.media.normTex)
			ApplyFlatBackdrop(obj, 0.05, 0.05, 0.05, 0.92, br, bg, bb, 1)
			elseif otype == "Frame" then
			obj._elvKladSkinned = true
			local w = obj.GetWidth and obj:GetWidth() or 0
			local h = obj.GetHeight and obj:GetHeight() or 0
			local bd = obj.GetBackdrop and obj:GetBackdrop()
			local hasAtlasHeader = (w >= 160 and h >= 18 and h <= 34)
			if hasAtlasHeader then
				hasAtlasHeader = false
				local nr = obj.GetNumRegions and obj:GetNumRegions() or 0
				for rIdx = 1, nr do
					local r = select(rIdx, obj:GetRegions())
					if r and r.GetObjectType and r:GetObjectType() == "Texture" then
						local p = r.GetTexture and r:GetTexture()
						if type(p) == "string" and strfind(strlower(p), "atlastexture", 1, true) then
							hasAtlasHeader = true
							break
						end
					end
				end
			end
			StripChromeTextures(obj)
			if hasAtlasHeader then
				ApplyFlatBackdrop(obj, 0.12, 0.12, 0.12, 0.88, br, bg, bb, 0.95)
				AddSectionGoldLine(obj)
			-- Не накладываем непрозрачный фон поверх квадратных слотов иконок предметов (20..36px)
			elseif bd and (bd.edgeFile or bd.bgFile) then
				local alpha = 0.72
				if obj.GetBackdropColor then
					local _, _, _, a = obj:GetBackdropColor()
					if type(a) == "number" and a < 0.08 then alpha = 0 end
				end
				local borderAlpha = 0.95
				if obj.GetBackdropBorderColor then
					local _, _, _, a = obj:GetBackdropBorderColor()
					if type(a) == "number" and a < 0.08 then borderAlpha = 0 end
				end
				if w >= 10 and w <= 20 and h >= 10 and h <= 20 then
					ApplyFlatBackdrop(obj, 0.05, 0.05, 0.05, 0.95, br, bg, bb, 1)
				elseif w >= 21 and w <= 36 and h >= 21 and h <= 36 and math_abs(w - h) <= 4 then
					-- Слот иконки предмета: прозрачный фон + сохраняем цвет качества рамки
					local qr, qg, qb = br, bg, bb
					if obj.GetBackdropBorderColor then
						local rr, rg, rb = obj:GetBackdropBorderColor()
						if type(rr) == "number" and type(rg) == "number" and type(rb) == "number" then
							qr, qg, qb = rr, rg, rb
						end
					end
					ApplyFlatBackdrop(obj, 0, 0, 0, 0, qr, qg, qb, 1)
				else
					ApplyFlatBackdrop(obj, COL_CARD_BG[1], COL_CARD_BG[2], COL_CARD_BG[3], alpha, br, bg, bb, borderAlpha)
				end
			end
		end
	end

	if obj.GetNumChildren then
		local nc = obj:GetNumChildren()
		for i = 1, nc do
			local child = select(i, obj:GetChildren())
			if child then
				SkinWidget(child, root, depth + 1, false)
			end
		end
	end
end

local skinnedMain, skinnedSettings, skinnedRename, skinnedTalBuffer, skinnedTalTP
local checkedNonKlad = setmetatable({}, { __mode = "k" })
local hookedPending = setmetatable({}, { __mode = "k" })

local function AllSkinned()
	return skinnedMain ~= nil and skinnedSettings ~= nil and skinnedRename ~= nil and skinnedTalBuffer ~= nil and skinnedTalTP ~= nil
end

local function IsAlreadySkinned(f)
	return f == skinnedMain or f == skinnedSettings or f == skinnedRename or f == skinnedTalBuffer or f == skinnedTalTP
end

local function SkinKladboshaFrame(frame, kind)
	if not frame then return end
	pcall(SkinWidget, frame, frame, 0, true)

	if not frame._elvKladShowHooked then
		frame._elvKladShowHooked = true
		frame:HookScript("OnShow", function(self)
			pcall(SkinWidget, self, self, 0, true)
		end)
	end

	if kind == "main" then
		skinnedMain = frame
	elseif kind == "settings" then
		skinnedSettings = frame
	elseif kind == "talBuffer" then
		skinnedTalBuffer = frame
	elseif kind == "talTP" then
		skinnedTalTP = frame
	elseif kind == "rename" then
		skinnedRename = frame
		if frame.GetNumChildren then
			for i = 1, frame:GetNumChildren() do
				local c = select(i, frame:GetChildren())
				if c and c.IsObjectType and c:IsObjectType("Button") then
					local fs = c.GetFontString and c:GetFontString()
					local txt = fs and fs:GetText()
					if not txt and c.GetNumRegions then
						for rIdx = 1, c:GetNumRegions() do
							local r = select(rIdx, c:GetRegions())
							if r and r.IsObjectType and r:IsObjectType("FontString") and r:GetText() then
								txt = r:GetText()
								break
							end
						end
					end
					if txt == "Вернуть прежнее" and (c:GetWidth() or 0) < 128 then
						c:SetWidth(128)
					end
				end
			end
		end
	end
end

local function InspectCandidate(f)
	if not f or checkedNonKlad[f] or IsAlreadySkinned(f) then
		return
	end
	if f == E.UIParent or f == _G.ElvUIParent or f == _G.WorldFrame then
		checkedNonKlad[f] = true
		return
	end
	local fname = f.GetName and f:GetName()
	if type(fname) == "string" and (strfind(fname, "^Elv") or strfind(fname, "^ChatFrame")) then
		checkedNonKlad[f] = true
		return
	end

	local kind, hasTexts = IdentifyKladboshaFrame(f)
	if kind then
		SkinKladboshaFrame(f, kind)
	elseif hasTexts then
		checkedNonKlad[f] = true
	elseif not hookedPending[f] and f.HookScript then
		-- Фрейм ещё пуст/скрыт: вешаем синхронный OnShow, чтобы заскинить ДО первого кадра отрисовки
		hookedPending[f] = true
		f:HookScript("OnShow", function(self)
			if checkedNonKlad[self] or IsAlreadySkinned(self) then return end
			local k, ht = IdentifyKladboshaFrame(self)
			if k then
				SkinKladboshaFrame(self, k)
			elseif ht then
				checkedNonKlad[self] = true
			end
		end)
	end
end

S:AddCallback("PrimeKladbosha", function()
	if E.private.skins.blizzard.enable ~= true then return end
	if E.private.skins.prime and (E.private.skins.prime.enable == false or E.private.skins.prime.primeKladbosha == false) then return end

	local lastCount = 0
	local function scanChildren(fullScan)
		if not skinnedMain and _G.PrimePetLootFrame then
			SkinKladboshaFrame(_G.PrimePetLootFrame, "main")
		end
		if not skinnedSettings and _G.PrimePetLootSettingsFrame then
			SkinKladboshaFrame(_G.PrimePetLootSettingsFrame, "settings")
		end
		if AllSkinned() then return true end
		local nc = UIParent:GetNumChildren()
		if not fullScan and nc == lastCount then return false end
		local startIdx = fullScan and 1 or (lastCount + 1)
		lastCount = nc
		for i = startIdx, nc do
			InspectCandidate(select(i, UIParent:GetChildren()))
		end
		return AllSkinned()
	end

	-- Первичный проход по уже созданным фреймам (включая скрытые)
	scanChildren(true)

	local watcher = CreateFrame("Frame")
	watcher:SetScript("OnUpdate", function(self)
		if AllSkinned() then
			self:SetScript("OnUpdate", nil)
			return
		end
		-- Один дешёвый вызов GetNumChildren() на кадр: если новых фреймов нет — мгновенный выход
		local nc = UIParent:GetNumChildren()
		if nc ~= lastCount then
			if nc < lastCount then lastCount = 0 end
			if scanChildren(false) then
				self:SetScript("OnUpdate", nil)
			end
		end
	end)
end)
