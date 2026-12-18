local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")

--Lua functions
local _G = _G
local pairs, ipairs, select, type, tostring, unpack = pairs, ipairs, select, type, tostring, unpack
local find, format, lower, match = string.find, string.format, string.lower, string.match
local abs = math.abs

--WoW API / Variables
local hooksecurefunc = hooksecurefunc
local UIParent = UIParent

local SKIP_ROOTS = {
	GuildBankFrame = true,
	GuildRegistrarFrame = true,
	FriendsFrame = true,
	ElvUI_StaticPopup1 = true,
}

local function IsProtectedTexturePath(tex)
	if type(tex) ~= "string" then return false end
	local lt = lower(tex)
	-- Never protect border/ring/background frames even if "tabard" or "emblem" is in their name
	if find(lt, "border", 1, true)
		or find(lt, "ring", 1, true)
		or find(lt, "tabardbackground", 1, true)
		or find(lt, "tabardframe", 1, true)
		or find(lt, "portrait", 1, true)
	then
		return false
	end
	if find(lt, "interface\\icons\\", 1, true)
		or find(lt, "icons-classes", 1, true)
		or find(lt, "ui-charactercreate-classes", 1, true)
		or find(lt, "guildemblem", 1, true)
		or find(lt, "emblem", 1, true)
		or find(lt, "raidtargeting", 1, true)
		or find(lt, "lfg-icon", 1, true)
		or find(lt, "coin", 1, true)
		or find(lt, "moneyframe", 1, true)
		or find(lt, "elvui", 1, true)
		or find(lt, "white8x8", 1, true)
		or find(lt, "highlight", 1, true)
		or find(lt, "ui-checkbox", 1, true)
		or find(lt, "checkmark", 1, true)
		or find(lt, "pvp-currency", 1, true)
		or find(lt, "pvp-horde", 1, true)
		or find(lt, "pvp-alliance", 1, true)
		or find(lt, "horde", 1, true)
		or find(lt, "alliance", 1, true)
		or find(lt, "faction", 1, true)
		or find(lt, "pvprankbadges", 1, true)
		or find(lt, "ui-group-loot", 1, true)
		or find(lt, "ui-microbutton", 1, true)
	then
		return true
	end
	return false
end

local function IsChromeTexturePath(tex)
	if type(tex) ~= "string" then return false end
	local lt = lower(tex)
	if IsProtectedTexturePath(tex) then return false end
	if find(lt, "framegeneral", 1, true)
		or find(lt, "ui-frame-", 1, true)
		or find(lt, "ui-background-", 1, true)
		or find(lt, "ui-dialogbox", 1, true)
		or find(lt, "paperdollinfoframe", 1, true)
		or find(lt, "friendsframe", 1, true)
		or find(lt, "guildframe", 1, true)
		or find(lt, "guildchallenges", 1, true)
		or find(lt, "guildroster", 1, true)
		or find(lt, "guildperks", 1, true)
		or find(lt, "guildrewards", 1, true)
		or find(lt, "guildnews", 1, true)
		or find(lt, "guildinfo", 1, true)
		or find(lt, "tabardbackground", 1, true)
		or find(lt, "tabardborder", 1, true)
		or find(lt, "spellbook", 1, true)
		or find(lt, "whoframe-columntabs", 1, true)
		or find(lt, "ui-panel-", 1, true)
		or find(lt, "common-border", 1, true)
		or find(lt, "parchment", 1, true)
		or find(lt, "rock", 1, true)
		or find(lt, "marble", 1, true)
		or find(lt, "portrait", 1, true)
		or find(lt, "ring", 1, true)
		or find(lt, "border", 1, true)
		or find(lt, "edge", 1, true)
		or find(lt, "corner", 1, true)
		or find(lt, "titlebg", 1, true)
		or find(lt, "topbg", 1, true)
		or find(lt, "popup", 1, true)
		or find(lt, "plaque", 1, true)
		or find(lt, "inset", 1, true)
	then
		return true
	end
	return false
end

local function IsElvUIBackdropFrame(obj)
	if not obj or not obj.template then return false end
	local parent = obj.GetParent and obj:GetParent()
	if parent and parent.backdrop == obj then
		return true
	end
	return false
end

local function StripChromeRegions(frame, aggressive)
	if not frame or not frame.GetNumRegions then return end
	for i = 1, frame:GetNumRegions() do
		local region = select(i, frame:GetRegions())
		if region and region:IsObjectType("Texture") then
			local layer = region:GetDrawLayer()
			local tex = region:GetTexture()
			if layer ~= "HIGHLIGHT" and not IsProtectedTexturePath(tex) then
				if aggressive or IsChromeTexturePath(tex) then
					region:SetTexture(nil)
					region:Hide()
				end
			end
		end
	end
end

local function IsDropDownFrame(frame)
	local name = frame:GetName()
	if not name then return false end
	local lname = lower(name)
	if find(lname, "dropdown", 1, true) and _G[name .. "Button"] and (_G[name .. "Left"] or _G[name .. "Middle"]) then
		return true
	end
	if _G[name .. "Left"] and _G[name .. "Middle"] and _G[name .. "Right"] and _G[name .. "Button"] then
		return true
	end
	return false
end

local function IsScrollBarSlider(frame)
	if not frame:IsObjectType("Slider") then return false end
	local name = frame:GetName()
	if name then
		if _G[name .. "ScrollUpButton"] or _G[name .. "ScrollDownButton"] or _G[name .. "UpButton"] or _G[name .. "DownButton"] then
			return true
		end
		if find(lower(name), "scrollbar", 1, true) or find(lower(name), "scroll", 1, true) then
			return true
		end
	end
	if frame.ScrollUpButton or frame.ScrollDownButton or frame.scrollUp or frame.scrollDown or frame.thumbTexture then
		return true
	end
	local parent = frame:GetParent()
	if parent and parent.IsObjectType and parent:IsObjectType("ScrollFrame") then
		return true
	end
	return false
end

local function SkinGuildScrollBar(sb)
	if not sb or sb._primeScrollSkinned then return end

	-- Ensure S:HandleScrollBar can find HybridScrollFrame up/down buttons
	local parent = sb:GetParent()
	if parent then
		if not parent.scrollUp and (sb.scrollUp or sb.ScrollUpButton) then
			parent.scrollUp = sb.scrollUp or sb.ScrollUpButton
		end
		if not parent.scrollDown and (sb.scrollDown or sb.ScrollDownButton) then
			parent.scrollDown = sb.scrollDown or sb.ScrollDownButton
		end
	end

	pcall(S.HandleScrollBar, S, sb)

	-- Fallback: skin any remaining Blizzard up/down child buttons directly on the scrollbar
	if sb.GetNumChildren then
		for i = 1, sb:GetNumChildren() do
			local child = select(i, sb:GetChildren())
			if child and child:IsObjectType("Button") and not child.backdrop and not child.isSkinned then
				local cname = lower(child:GetName() or "")
				local nt = child.GetNormalTexture and child:GetNormalTexture()
				local ntex = nt and lower(tostring(nt:GetTexture() or "")) or ""
				if find(cname, "up", 1, true) or find(ntex, "scrollup", 1, true) then
					pcall(S.HandleNextPrevButton, S, child, "up")
					child.isSkinned = true
				elseif find(cname, "down", 1, true) or find(ntex, "scrolldown", 1, true) then
					pcall(S.HandleNextPrevButton, S, child, "down")
					child.isSkinned = true
				end
			end
		end
	end

	-- Nudge scrollbar slightly down at the top if its Up button would collide with column headers
	if sb.GetNumPoints and sb:GetNumPoints() >= 2 then
		local p1, rel1, rp1, x1, y1 = sb:GetPoint(1)
		local p2, rel2, rp2, x2, y2 = sb:GetPoint(2)
		if p1 and p2 and find(tostring(p1), "TOP", 1, true) and y1 and y1 > -16 then
			sb:ClearAllPoints()
			sb:Point(p1, rel1, rp1, x1 or 0, -18)
			sb:Point(p2, rel2, rp2, x2 or 0, (y2 and y2 < 16) and 18 or (y2 or 18))
		end
	end

	sb._primeScrollSkinned = true
end

local function IsCloseButton(btn)
	local name = btn:GetName() or ""
	if find(lower(name), "closebutton", 1, true) or find(lower(name), "closebtn", 1, true) then
		return true
	end
	local nt = btn.GetNormalTexture and btn:GetNormalTexture()
	local tex = nt and nt:GetTexture()
	if type(tex) == "string" and find(lower(tex), "minimizebutton", 1, true) then
		return true
	end
	return false
end

local function IsColumnHeaderButton(btn)
	local name = btn:GetName() or ""
	local lname = lower(name)
	if find(lname, "columnbutton", 1, true) or find(lname, "columnheader", 1, true) or find(lname, "sortbutton", 1, true) then
		return true
	end
	for i = 1, btn:GetNumRegions() do
		local r = select(i, btn:GetRegions())
		if r and r:IsObjectType("Texture") then
			local tex = r:GetTexture()
			if type(tex) == "string" and find(lower(tex), "columntabs", 1, true) then
				return true
			end
		end
	end
	return false
end

local function IsBottomPanelTab(btn)
	local name = btn:GetName() or ""
	if find(lower(name), "tab%d+$") then
		if _G[name .. "Left"] and _G[name .. "Middle"] and _G[name .. "Right"] then
			return true
		end
		if btn.Left and btn.Middle and btn.Right then
			return true
		end
	end
	return false
end

local function IsSideIconTab(btn, rootFrame)
	if not btn:IsObjectType("Button") and not btn:IsObjectType("CheckButton") then return false end
	if IsCloseButton(btn) or IsBottomPanelTab(btn) then return false end

	local w = btn:GetWidth() or 0
	local h = btn:GetHeight() or 0
	if w < 20 or w > 64 or h < 20 or h > 64 then return false end

	-- 1. Geometric detection: right-edge tabs attached outside the right side of the Guild frame
	if rootFrame and rootFrame.GetRight and btn.GetLeft then
		local rRight = rootFrame:GetRight()
		local bLeft = btn:GetLeft()
		if rRight and bLeft and bLeft >= (rRight - 18) then
			return true
		end
	end

	-- 2. Texture/name detection for Blizzard side-tab backgrounds
	for i = 1, btn:GetNumRegions() do
		local r = select(i, btn:GetRegions())
		if r and r:IsObjectType("Texture") then
			local tex = r:GetTexture()
			if type(tex) == "string" then
				local lt = lower(tex)
				if find(lt, "spellbook-tab-background", 1, true)
					or find(lt, "skillline", 1, true)
					or find(lt, "tab-background", 1, true)
					or find(lt, "guildframe-tab", 1, true)
				then
					return true
				end
			end
		end
	end

	return false
end

local function IsUIPanelButton(btn)
	local name = btn:GetName()
	if name and _G[name .. "Left"] and _G[name .. "Right"] then
		return true
	end
	if btn.Left and btn.Middle and btn.Right then
		return true
	end
	local nt = btn.GetNormalTexture and btn:GetNormalTexture()
	local tex = nt and nt:GetTexture()
	if type(tex) == "string" then
		local lt = lower(tex)
		if find(lt, "ui-panel-button", 1, true) or find(lt, "ui-dialogbox-button", 1, true) then
			return true
		end
	end
	return false
end

local function IsTabFrameBgPath(tex)
	if type(tex) ~= "string" then return true end
	local lt = lower(tex)
	return find(lt, "tab-background", 1, true)
		or find(lt, "skillline", 1, true)
		or find(lt, "spellbook-tab", 1, true)
		or find(lt, "border", 1, true)
		or find(lt, "frame", 1, true)
		or find(lt, "highlight", 1, true)
		or find(lt, "checked", 1, true)
		or find(lt, "pushed", 1, true)
		or find(lt, "quickslot", 1, true)
end

local function SkinSideIconTab(tab)
	if tab._primeSideTabSkinned then return end

	local name = tab:GetName()
	local iconTex = tab.Icon or tab.icon or (name and (_G[name .. "Icon"] or _G[name .. "IconTexture"]))

	-- Try NormalTexture if it looks like an icon (not a frame/tab holder)
	local nt = tab.GetNormalTexture and tab:GetNormalTexture()
	if not iconTex and nt and nt:GetTexture() and not IsTabFrameBgPath(nt:GetTexture()) then
		iconTex = nt
	end

	-- Fallback: pick the best ARTWORK/OVERLAY texture region that isn't a tab border/background
	if not iconTex then
		for i = 1, tab:GetNumRegions() do
			local r = select(i, tab:GetRegions())
			if r and r:IsObjectType("Texture") then
				local tex = r:GetTexture()
				local layer = r:GetDrawLayer()
				if tex and layer ~= "HIGHLIGHT" and not IsTabFrameBgPath(tex) then
					iconTex = r
					break
				end
			end
		end
	end

	-- Hide all Blizzard tab-holder / gold-border textures, keeping only icon + highlight/checked
	local checkedTex = tab.GetCheckedTexture and tab:GetCheckedTexture()
	for i = 1, tab:GetNumRegions() do
		local r = select(i, tab:GetRegions())
		if r and r:IsObjectType("Texture") then
			local layer = r:GetDrawLayer()
			if r ~= iconTex and r ~= checkedTex and layer ~= "HIGHLIGHT" then
				r:SetTexture(nil)
				r:Hide()
			end
		end
	end

	tab:SetTemplate("Default")
	tab:StyleButton(nil, true)

	if iconTex then
		iconTex:SetDrawLayer("ARTWORK")
		iconTex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		iconTex:ClearAllPoints()
		iconTex:SetInside(tab, 2, 2)
		iconTex:Show()
	end

	tab._primeSideTabSkinned = true
end

local function CropChildIcons(frame)
	if not frame or not frame.GetNumRegions then return end
	for i = 1, frame:GetNumRegions() do
		local r = select(i, frame:GetRegions())
		if r and r:IsObjectType("Texture") and not r._primeIconCropped then
			local tex = r:GetTexture()
			if type(tex) == "string" and find(lower(tex), "interface\\icons\\", 1, true) then
				local w = r:GetWidth() or 0
				local h = r:GetHeight() or 0
				if w >= 16 and h >= 16 and abs(w - h) <= 4 then
					r:SetTexCoord(unpack(E.TexCoords))
					r._primeIconCropped = true
				end
			end
		end
	end
end

local function StripColorCodes(txt)
	if type(txt) ~= "string" then return "" end
	local s = string.gsub(txt, "|c%x%x%x%x%x%x%x%x", "")
	s = string.gsub(s, "|r", "")
	return s
end

local function SetFontSizeSafe(fs, newSize)
	if not fs or not fs.GetFont or not fs.SetFont then return end
	local font, size, flags = fs:GetFont()
	if font and size and size > newSize then
		fs:SetFont(font, newSize, flags)
	end
end

local function PlaceFactionBeforeTitle(factionFrame, titleFS, rootFrame)
	if not factionFrame or not rootFrame then return end

	local anchor = rootFrame._primeFactionAnchor
	if not anchor then
		anchor = CreateFrame("Frame", nil, rootFrame)
		anchor:Size(20, 20)
		anchor:SetFrameLevel(rootFrame:GetFrameLevel() + 3)
		rootFrame._primeFactionAnchor = anchor
	end

	anchor:ClearAllPoints()
	if titleFS and titleFS.GetStringWidth then
		local strW = titleFS:GetStringWidth() or 0
		if strW > 4 then
			local halfW = math.floor(strW * 0.5 + 0.5)
			anchor:Point("RIGHT", titleFS, "CENTER", -(halfW + 2), -9)
		else
			anchor:Point("RIGHT", titleFS, "LEFT", -2, -9)
		end
	else
		anchor:Point("TOPLEFT", rootFrame, "TOPLEFT", 58, -8)
	end

	-- Keep the visible emblem inside the medallion frame crisp (~20-22px) without over-shrinking padded containers
	local curW = factionFrame:GetWidth() or 28
	local scale = (curW > 28) and (28 / curW) or 0.85
	if scale < 0.72 then scale = 0.72 elseif scale > 0.9 then scale = 0.9 end
	factionFrame:SetScale(scale)
	if factionFrame.SetFrameLevel then
		factionFrame:SetFrameLevel(rootFrame:GetFrameLevel() + 4)
	end
	factionFrame:ClearAllPoints()
	factionFrame:Point("CENTER", anchor, "CENTER", 0, 0)
	factionFrame:Show()
end

local function CleanTopLeftEmblemChrome(rootFrame)
	if not rootFrame or rootFrame._primeEmblemCleaned then return end
	if not rootFrame:IsShown() then return end

	local rootTop = rootFrame.GetTop and rootFrame:GetTop()
	local rootLeft = rootFrame.GetLeft and rootFrame:GetLeft()
	local rootRight = rootFrame.GetRight and rootFrame:GetRight()
	if not rootTop or not rootLeft or not rootRight then return end
	local rootCenterX = (rootLeft + rootRight) * 0.5

	local emblemTex, levelFS, factionFrame, titleFS

	-- Pass 1: strip Blizzard circular rings/tabard chrome and discover emblem, level, overhanging faction medallion, and title
	local function scan(f, depth)
		if not f or depth > 4 or IsElvUIBackdropFrame(f) or f == rootFrame._primeEmblemBox or f == rootFrame._primeFactionAnchor then return end
		local fname = lower(f:GetName() or "")

		-- Exact match for the overhanging Horde/Alliance medallion child frame at top-left
		if depth > 0 and not factionFrame and f.GetTop and f:GetTop() and f:GetTop() > (rootTop + 1) then
			local fW = f:GetWidth() or 999
			local fH = f:GetHeight() or 999
			if (find(fname, "faction", 1, true) or find(fname, "portrait", 1, true) or (fW <= 44 and fH <= 44))
				and not find(fname, "close", 1, true)
				and not find(fname, "tab", 1, true)
			then
				factionFrame = f
				return -- preserve all internal faction medallion textures untouched!
			end
		end

		local isHeaderDecor = find(fname, "level", 1, true)
			or find(fname, "tabard", 1, true)
			or find(fname, "emblem", 1, true)
			or find(fname, "portrait", 1, true)

		if isHeaderDecor then
			StripChromeRegions(f, false)
		end

		if f.GetNumRegions then
			for i = 1, f:GetNumRegions() do
				local r = select(i, f:GetRegions())
				if r and r:IsObjectType("Texture") and r:IsShown() then
					local rawTex = r:GetTexture()
					local tex = lower(tostring(rawTex or ""))
					local isFactionTex = find(tex, "horde", 1, true)
						or find(tex, "alliance", 1, true)
						or find(tex, "faction", 1, true)
						or find(tex, "pvp", 1, true)

					if find(tex, "tabard", 1, true) and not find(tex, "emblem", 1, true) then
						r:SetTexture(nil)
						r:Hide()
					elseif (find(tex, "ring", 1, true) or find(tex, "circle", 1, true)) and not isFactionTex then
						r:SetTexture(nil)
						r:Hide()
					elseif find(tex, "emblem", 1, true) then
						emblemTex = emblemTex or r
					end
				elseif r and r:IsObjectType("FontString") then
					local rawTxt = r:GetText()
					if type(rawTxt) == "string" and rawTxt ~= "" then
						local cleanTxt = StripColorCodes(rawTxt)
						local rTop = r.GetTop and r:GetTop()
						local rLeft = r.GetLeft and r:GetLeft()
						local rRight = r.GetRight and r:GetRight()
						if match(cleanTxt, "^%s*%d+%s*$") and rTop and rTop > (rootTop - 75) and rLeft and rLeft < (rootLeft + 75) then
							levelFS = levelFS or r
						elseif rTop and rTop > (rootTop - 32) and rLeft and rRight then
							local rCenterX = (rLeft + rRight) * 0.5
							if abs(rCenterX - rootCenterX) < 70 and not find(cleanTxt, "Просмотр", 1, true) then
								titleFS = titleFS or r
							end
						end
					end
				end
			end
		end

		if f.GetNumChildren then
			for i = 1, f:GetNumChildren() do
				scan(select(i, f:GetChildren()), depth + 1)
			end
		end
	end

	scan(rootFrame, 0)

	-- Pass 2: Build crisp 42x42 ElvUI square emblem box in top-left corner with level number inside bottom-right
	if emblemTex or levelFS then
		local box = rootFrame._primeEmblemBox
		if not box then
			box = CreateFrame("Frame", nil, rootFrame)
			box:Size(42, 42)
			box:Point("TOPLEFT", rootFrame, "TOPLEFT", 10, -8)
			box:SetTemplate("Default")
			box:SetFrameLevel(rootFrame:GetFrameLevel() + 2)
			rootFrame._primeEmblemBox = box
		end

		if emblemTex then
			emblemTex:SetParent(box)
			emblemTex:SetDrawLayer("ARTWORK")
			emblemTex:Size(34, 34)
			emblemTex:ClearAllPoints()
			emblemTex:Point("CENTER", box, "CENTER", 0, 1)
			emblemTex:Show()
		end

		if levelFS then
			levelFS:SetParent(box)
			levelFS:SetDrawLayer("OVERLAY")
			local font, _, _ = levelFS:GetFont()
			if font then
				levelFS:SetFont(font, 11, "OUTLINE")
			end
			levelFS:ClearAllPoints()
			levelFS:Point("BOTTOMRIGHT", box, "BOTTOMRIGHT", -2, 2)
			levelFS:SetJustifyH("RIGHT")
			levelFS:Show()
		end
	end

	-- Pass 3: Place scaled faction medallion cleanly in the top header right before the guild title ("Wet Lips(22)")
	if factionFrame then
		PlaceFactionBeforeTitle(factionFrame, titleFS, rootFrame)

		if titleFS and not titleFS._primeTitleFactionHooked then
			titleFS._primeTitleFactionHooked = true
			if titleFS.SetText then
				hooksecurefunc(titleFS, "SetText", function(self)
					PlaceFactionBeforeTitle(factionFrame, self, rootFrame)
				end)
			end
		end
	end

	rootFrame._primeEmblemCleaned = true
end

local function ClampFontStringOverflow(r, rootFrame)
	if not r or not rootFrame or r._primeClamping then return end
	local rawTxt = r.GetText and r:GetText()
	if type(rawTxt) ~= "string" or rawTxt == "" then return end

	local rootRight = rootFrame.GetRight and rootFrame:GetRight()
	local rootLeft = rootFrame.GetLeft and rootFrame:GetLeft()
	if not rootRight then return end

	local cleanTxt = StripColorCodes(rawTxt)
	if find(cleanTxt, "Дневной лимит", 1, true) then
		r._primeClamping = true
		SetFontSizeSafe(r, 10)
		local rLeft = r.GetLeft and r:GetLeft()
		if rLeft then
			local avail = rootRight - rLeft - 14
			if avail > 120 and r.GetStringWidth and r:GetStringWidth() > avail then
				SetFontSizeSafe(r, 9)
			end
			if avail > 120 and r.GetStringWidth and r:GetStringWidth() > avail then
				r:SetWidth(avail)
				if r.SetWordWrap then r:SetWordWrap(true) end
			end
		end
		r._primeClamping = nil
		return
	end

	if r:IsShown() and r.GetLeft and r.GetRight and r.GetStringWidth then
		local rRight = r:GetRight()
		local rLeft = r:GetLeft()
		if rRight and rLeft and rLeft >= (rootLeft or 0) and rRight > (rootRight - 10) then
			local avail = rootRight - rLeft - 14
			if avail > 80 and r:GetStringWidth() > avail then
				r._primeClamping = true
				local font, size, flags = r:GetFont()
				if font and size and size > 9 then
					local targetSize = (size >= 12) and 10 or 9
					r:SetFont(font, targetSize, flags)
				end
				if r:GetStringWidth() > avail then
					r:SetWidth(avail)
				end
				r._primeClamping = nil
			end
		end
	end
end

local function HookFontStringOverflow(r, rootFrame)
	if not r or r._primeTextHooked then return end
	r._primeTextHooked = true
	if r.SetText then
		hooksecurefunc(r, "SetText", function(self)
			ClampFontStringOverflow(self, rootFrame)
		end)
	end
	if r.SetFormattedText then
		hooksecurefunc(r, "SetFormattedText", function(self)
			ClampFontStringOverflow(self, rootFrame)
		end)
	end
end

local function FixBottomRosterOverlap(rootFrame)
	if not rootFrame then return end

	local offlineCheck, offlineLabel, onlineLabel, onlineCount

	local function scan(f, depth)
		if not f or depth > 6 or IsElvUIBackdropFrame(f) then return end
		if f.GetNumRegions then
			for i = 1, f:GetNumRegions() do
				local r = select(i, f:GetRegions())
				if r and r:IsObjectType("FontString") then
					HookFontStringOverflow(r, rootFrame)
					local rawTxt = r:GetText()
					if type(rawTxt) == "string" and rawTxt ~= "" then
						local cleanTxt = StripColorCodes(rawTxt)
						if find(cleanTxt, "Участников в сети", 1, true) or find(cleanTxt, "Members Online", 1, true) then
							onlineLabel = r
						elseif match(cleanTxt, "^%s*%d+%s*/%s*%d+%s*$") then
							-- Match "2 / 46" online counter (exclude big XP numbers like "1 236 109 / 17 800 000")
							onlineCount = r
						elseif find(cleanTxt, "Показывать отсутствующих", 1, true) or find(cleanTxt, "Show Offline", 1, true) then
							offlineLabel = r
							if f:IsObjectType("CheckButton") then
								offlineCheck = f
							end
						else
							ClampFontStringOverflow(r, rootFrame)
						end
					end
				end
			end
		end
		if f.GetNumChildren then
			for i = 1, f:GetNumChildren() do
				scan(select(i, f:GetChildren()), depth + 1)
			end
		end
	end

	scan(rootFrame, 0)

	-- Fix bottom-left "Показывать отсутствующих" checkbox + label
	if offlineCheck then
		offlineLabel = offlineLabel or offlineCheck.text or (offlineCheck:GetName() and _G[offlineCheck:GetName() .. "Text"])
		if not offlineCheck._primePosFixed then
			local p1, rel, p2, x, y = offlineCheck:GetPoint(1)
			if p1 and rel and p2 then
				offlineCheck:ClearAllPoints()
				offlineCheck:Point("BOTTOMLEFT", rel, "BOTTOMLEFT", 6, (y and y >= 0 and y <= 20) and y or 5)
			end
			offlineCheck._primePosFixed = true
		end
	end

	if offlineLabel then
		SetFontSizeSafe(offlineLabel, 9)
		if offlineCheck then
			offlineLabel:ClearAllPoints()
			offlineLabel:Point("LEFT", offlineCheck, "RIGHT", 2, 0)
		end
	end

	-- Fix bottom-right "Участников в сети: 2 / 46"
	if onlineLabel or onlineCount then
		local anchorParent = (offlineCheck and offlineCheck:GetParent()) or rootFrame
		SetFontSizeSafe(onlineCount, 9)
		SetFontSizeSafe(onlineLabel, 9)

		if onlineCount and onlineLabel and onlineCount ~= onlineLabel then
			onlineCount:ClearAllPoints()
			onlineCount:Point("BOTTOMRIGHT", anchorParent, "BOTTOMRIGHT", -10, 10)
			onlineCount:SetJustifyH("RIGHT")

			onlineLabel:ClearAllPoints()
			onlineLabel:Point("RIGHT", onlineCount, "LEFT", -6, 0)
			onlineLabel:SetJustifyH("RIGHT")
		elseif onlineLabel then
			onlineLabel:ClearAllPoints()
			onlineLabel:Point("BOTTOMRIGHT", anchorParent, "BOTTOMRIGHT", -10, 10)
			onlineLabel:SetJustifyH("RIGHT")
		end

		-- If both sides are still tight on narrow windows, cap offlineLabel width cleanly
		if offlineLabel and onlineLabel and offlineLabel.GetLeft and onlineLabel.GetLeft then
			local oL = offlineLabel:GetLeft()
			local rL = onlineLabel:GetLeft()
			if oL and rL and (rL - oL) > 60 then
				local maxW = rL - oL - 6
				if offlineLabel:GetStringWidth() > maxW then
					offlineLabel:SetWidth(maxW)
					if offlineLabel.SetWordWrap then offlineLabel:SetWordWrap(false) end
				end
			end
		end
	end
end

local SkinGuildTree, SkinGuildRoot, IsSideDetailPopup

local function ScheduleGuildRefresh(target, rootFrame, depth)
	local function run()
		if rootFrame and rootFrame:IsShown() then
			SkinGuildTree(target, rootFrame, depth, {})
			FixBottomRosterOverlap(rootFrame)
		end
	end
	E:Delay(0.03, run)
	E:Delay(0.25, run)
	E:Delay(0.6, run)
end

local function HookPanelOnShow(panel, rootFrame)
	if not panel or panel._primeGuildShowHooked then return end
	panel._primeGuildShowHooked = true
	panel:HookScript("OnShow", function(self)
		ScheduleGuildRefresh(self, rootFrame, 1)
	end)
end

SkinGuildTree = function(obj, rootFrame, depth, seen)
	if not obj or seen[obj] or depth > 6 then return end
	seen[obj] = true

	-- Skip ONLY ElvUI-generated backdrop child frames, never real UI containers/panels!
	if IsElvUIBackdropFrame(obj) then
		return
	end

	local otype = obj:GetObjectType()
	local name = obj:GetName() or ""
	local lname = lower(name)

	if depth > 0 then
		if otype == "CheckButton" then
			if IsSideIconTab(obj, rootFrame) then
				SkinSideIconTab(obj)
				if not obj._primeTabClickHooked then
					obj._primeTabClickHooked = true
					obj:HookScript("OnClick", function()
						ScheduleGuildRefresh(rootFrame, rootFrame, 0)
					end)
				end
				return
			elseif not obj.isSkinned and not obj.backdrop then
				S:HandleCheckBox(obj)
			end
			return
		elseif otype == "EditBox" then
			if not obj.backdrop then
				S:HandleEditBox(obj)
			end
			return
		elseif otype == "StatusBar" then
			if not obj.backdrop then
				obj:StripTextures()
				obj:SetStatusBarTexture(E.media.normTex)
				obj:CreateBackdrop("Default")
			end
			return
		elseif otype == "Slider" then
			if IsScrollBarSlider(obj) then
				SkinGuildScrollBar(obj)
			elseif not obj.backdrop then
				pcall(S.HandleSliderFrame, S, obj)
			end
			return
		elseif otype == "Button" then
			if IsCloseButton(obj) then
				if not obj.isSkinned and not obj.backdrop then
					S:HandleCloseButton(obj)
					obj.isSkinned = true
				end
				return
			elseif IsSideIconTab(obj, rootFrame) then
				SkinSideIconTab(obj)
				if not obj._primeTabClickHooked then
					obj._primeTabClickHooked = true
					obj:HookScript("OnClick", function()
						ScheduleGuildRefresh(rootFrame, rootFrame, 0)
					end)
				end
				return
			elseif IsBottomPanelTab(obj) then
				if not obj.backdrop then
					S:HandleTab(obj)
				end
				return
			elseif IsColumnHeaderButton(obj) then
				if not obj.isPrimeGuildSkinned then
					obj:StripTextures()
					obj:SetTemplate("Default", true)
					obj:StyleButton()
					local fs = obj.GetFontString and obj:GetFontString()
					if fs then
						SetFontSizeSafe(fs, 10)
						fs:ClearAllPoints()
						fs:Point("CENTER", obj, "CENTER", 0, 0)
						fs:SetJustifyH("CENTER")
					end
					obj.isPrimeGuildSkinned = true
				end
				return
			elseif IsUIPanelButton(obj) then
				if not obj.isSkinned and not obj.backdrop then
					S:HandleButton(obj, true)
					obj.isSkinned = true
				end
				return
			else
				CropChildIcons(obj)
				if find(lname, "button%d+$") or find(lname, "perk", 1, true) or find(lname, "reward", 1, true) then
					StripChromeRegions(obj, false)
				end
			end
		elseif otype == "Frame" or otype == "ScrollFrame" then
			if IsDropDownFrame(obj) then
				if not obj.backdrop then
					S:HandleDropDownBox(obj)
				end
				return
			end

			if find(lname, "inset", 1, true) or find(lname, "bg", 1, true) or find(lname, "container", 1, true) or otype == "ScrollFrame" then
				StripChromeRegions(obj, false)
				-- Avoid double nested borders when parent Inset already has a backdrop
				local parent = obj:GetParent()
				local parentHasBackdrop = parent and parent ~= rootFrame and (parent.backdrop ~= nil or parent.template ~= nil)
				if not parentHasBackdrop and (find(lname, "inset", 1, true) or (otype == "ScrollFrame" and (obj:GetWidth() or 0) > 150 and (obj:GetHeight() or 0) > 120)) and not obj.backdrop and not obj.template then
					obj:CreateBackdrop("Transparent")
				end
			elseif find(lname, "frame", 1, true) or find(lname, "panel", 1, true) then
				if IsSideDetailPopup(obj) then
					SkinGuildRoot(obj)
					return
				end
				StripChromeRegions(obj, false)
				HookPanelOnShow(obj, rootFrame)
			else
				StripChromeRegions(obj, false)
			end

			CropChildIcons(obj)
		end
	end

	if obj.GetNumChildren then
		for i = 1, obj:GetNumChildren() do
			local child = select(i, obj:GetChildren())
			if child then
				SkinGuildTree(child, rootFrame, depth + 1, seen)
			end
		end
	end
end

local function AdjustSidePopupLayout(frame)
	if not frame or not frame:IsShown() then return end

	-- 1. If popup is attached to the right edge of GuildFrame, shift it right by +38px so it never covers the 4 side tabs
	local p1, rel, p2, x, y = frame:GetPoint(1)
	if p1 and rel and p2 and find(tostring(p2), "RIGHT", 1, true) and find(tostring(p1), "LEFT", 1, true) then
		local rName = lower((rel.GetName and rel:GetName()) or "")
		if find(rName, "guild", 1, true) and (not x or x < 34) then
			frame:ClearAllPoints()
			frame:Point(p1, rel, p2, 38, y or 0)
		end
	end

	-- 2. Extend popup backdrop downward if WoW Prime adds extra content below the base frame (e.g. "Вклад в опыт гильдии")
	local fBottom = frame.GetBottom and frame:GetBottom()
	if not fBottom or not frame.backdrop then return end

	local minBottom = fBottom
	local function scanBottom(f, depth)
		if not f or depth > 5 or IsElvUIBackdropFrame(f) then return end
		if f.GetNumRegions then
			for i = 1, f:GetNumRegions() do
				local r = select(i, f:GetRegions())
				if r and r:IsShown() and r:IsObjectType("FontString") then
					local txt = r:GetText()
					local rb = r.GetBottom and r:GetBottom()
					if type(txt) == "string" and txt ~= "" and rb and rb < minBottom then
						minBottom = rb
					end
				end
			end
		end
		if f.GetNumChildren then
			for i = 1, f:GetNumChildren() do
				local c = select(i, f:GetChildren())
				if c and c:IsShown() then
					scanBottom(c, depth + 1)
				end
			end
		end
	end

	scanBottom(frame, 0)

	local extraDown = 0
	if minBottom < fBottom then
		extraDown = (fBottom - minBottom) + 12
	end
	frame.backdrop:ClearAllPoints()
	frame.backdrop:Point("TOPLEFT", frame, "TOPLEFT", 0, 0)
	frame.backdrop:Point("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, -extraDown)
end

IsSideDetailPopup = function(frame)
	local name = lower((frame and frame.GetName and frame:GetName()) or "")
	return find(name, "detail", 1, true)
		or find(name, "member", 1, true)
		or find(name, "edit", 1, true)
		or find(name, "log", 1, true)
		or find(name, "filter", 1, true)
end

SkinGuildRoot = function(frame)
	if not frame or type(frame) ~= "table" or not frame.GetObjectType then return end
	local name = frame:GetName() or ""
	if SKIP_ROOTS[name] then return end
	if frame:GetParent() == _G.FriendsFrame then return end

	local isSidePopup = IsSideDetailPopup(frame)

	if not frame._primeGuildRootSkinned then
		if frame.NineSlice then
			frame.NineSlice:Hide()
		end
		for _, key in ipairs({
			"Bg", "TitleBg", "TopTileStreaks", "PortraitFrame",
			"TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner",
			"TopBorder", "BottomBorder", "LeftBorder", "RightBorder",
			"BtnCornerLeft", "BtnCornerRight", "ButtonBottomBorder",
			"InsetBg", "InsetBorderTop", "InsetBorderBottom", "InsetBorderLeft", "InsetBorderRight",
			"InsetBorderTopLeft", "InsetBorderTopRight", "InsetBorderBottomLeft", "InsetBorderBottomRight",
			"TabardBackground", "TabardBorder",
		}) do
			local r = frame[key] or (name ~= "" and _G[name .. key])
			if r and r.Hide then
				if r.SetTexture then r:SetTexture(nil) end
				r:Hide()
			end
		end

		StripChromeRegions(frame, false)
		if isSidePopup then
			-- Use a dedicated backdrop on side popups so we can cleanly extend it downward around Prime's XP contribution block
			if frame.SetBackdrop then frame:SetBackdrop(nil) end
			if not frame.backdrop then
				frame:CreateBackdrop("Transparent")
			end
		else
			frame:SetTemplate("Transparent")
		end

		local inset = frame.Inset or (name ~= "" and _G[name .. "Inset"])
		if inset then
			StripChromeRegions(inset, true)
			if not inset.template and not inset.backdrop then
				inset:CreateBackdrop("Transparent")
			end
		end

		frame._primeGuildRootSkinned = true

		frame:HookScript("OnShow", function(self)
			local function refresh()
				if not self:IsShown() then return end
				if isSidePopup then
					SkinGuildTree(self, self, 0, {})
					AdjustSidePopupLayout(self)
				else
					CleanTopLeftEmblemChrome(self)
					SkinGuildTree(self, self, 0, {})
					FixBottomRosterOverlap(self)
				end
			end
			E:Delay(0.03, refresh)
			E:Delay(0.25, refresh)
		end)
	end

	if isSidePopup then
		SkinGuildTree(frame, frame, 0, {})
		AdjustSidePopupLayout(frame)
	else
		CleanTopLeftEmblemChrome(frame)
		SkinGuildTree(frame, frame, 0, {})
		FixBottomRosterOverlap(frame)
	end
end

local function DiscoverAndSkinGuildFrames()
	if E.private.skins.blizzard.enable ~= true or E.private.skins.blizzard.friends ~= true then return end

	for _, fname in ipairs({
		"GuildFrame",
		"PrimeGuildFrame",
		"GuildMemberDetailFrame",
		"GuildTextEditFrame",
		"GuildLogFrame",
		"GuildInfoEditFrame",
		"GuildControlUI",
		"GuildInviteFrame",
		"GuildNewsFiltersFrame",
		"GuildRankFrame",
	}) do
		local f = _G[fname]
		if f and type(f) == "table" and f.GetObjectType and f:GetObjectType() == "Frame" then
			SkinGuildRoot(f)
		end
	end

	for i = 1, UIParent:GetNumChildren() do
		local c = select(i, UIParent:GetChildren())
		if c and c:IsShown() and c:IsObjectType("Frame") then
			local cn = c:GetName() or ""
			if cn ~= "" and not SKIP_ROOTS[cn] and find(lower(cn), "guild", 1, true) then
				SkinGuildRoot(c)
			end
		end
	end
end

local function LoadSkin()
	if E.private.skins.blizzard.enable ~= true or E.private.skins.blizzard.friends ~= true then return end

	-- Skip if legacy 3.3.5a Blizzard GuildFrame inside FriendsFrame is active
	if _G.GuildFrameButton1 then return end

	DiscoverAndSkinGuildFrames()

	if _G.GuildMicroButton and not _G.GuildMicroButton._primeGuildSkinHooked then
		_G.GuildMicroButton._primeGuildSkinHooked = true
		_G.GuildMicroButton:HookScript("OnClick", function()
			E:Delay(0.05, DiscoverAndSkinGuildFrames)
		end)
	end

	if type(_G.ToggleGuildFrame) == "function" then
		hooksecurefunc("ToggleGuildFrame", function()
			E:Delay(0.05, DiscoverAndSkinGuildFrames)
		end)
	end

	hooksecurefunc("ShowUIPanel", function(frame)
		if frame and frame.GetName then
			local fn = frame:GetName()
			if fn and not SKIP_ROOTS[fn] and find(lower(fn), "guild", 1, true) then
				E:Delay(0.03, function()
					SkinGuildRoot(frame)
				end)
			end
		end
	end)
end

S:AddCallback("PrimeGuild", LoadSkin)
S:AddCallbackForAddon("Blizzard_GuildUI", "PrimeGuildUI", DiscoverAndSkinGuildFrames)
