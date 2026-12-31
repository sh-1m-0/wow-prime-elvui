local E, L, V, P, G = unpack(select(2, ...))
local B = E:GetModule("Blizzard")

local _G = _G
local pairs, ipairs, type = pairs, ipairs, type
local floor = math.floor
local CreateFrame = CreateFrame
local InCombatLockdown = InCombatLockdown
local IsAltKeyDown = IsAltKeyDown
local GetMouseFocus = GetMouseFocus
local hooksecurefunc = hooksecurefunc

-- Standard Blizzard + WoW Prime top-level windows
local BASE_FRAMES = {
	"CharacterFrame",
	"SpellBookFrame",
	"QuestLogFrame",
	"QuestLogDetailFrame",
	"QuestFrame",
	"GossipFrame",
	"FriendsFrame",
	"LFDParentFrame",
	"LFRParentFrame",
	"PVPParentFrame",
	"MerchantFrame",
	"MailFrame",
	"OpenMailFrame",
	"DressUpFrame",
	"BankFrame",
	"TradeFrame",
	"TabardFrame",
	"GuildRegistrarFrame",
	"PetitionFrame",
	"TaxiFrame",
	"PetStableFrame",
	"LootFrame",
	"GameMenuFrame",
	"InterfaceOptionsFrame",
	"VideoOptionsFrame",
	"AudioOptionsFrame",
	"HelpFrame",
	"AddonList",
	"StaticPopup1",
	"StaticPopup2",
	"StaticPopup3",
	"StaticPopup4",
	"RaidInfoFrame",
	"ItemTextFrame",
	"ChannelFrame",
	"PrimeGuildFrame",
	"GuildFrame",
	"PrimeAuctionFrame",
	"PrimeWavesFrame",
	"PrimeChallengesFrame",
	"EncounterJournal",
	"StoreFrame",
}

-- Load-on-Demand Blizzard addon frames
local LOD_FRAMES = {
	Blizzard_AchievementUI = { "AchievementFrame" },
	Blizzard_AuctionUI = { "AuctionFrame" },
	Blizzard_BarberShopUI = { "BarberShopFrame" },
	Blizzard_BindingUI = { "KeyBindingFrame" },
	Blizzard_Calendar = { "CalendarFrame" },
	Blizzard_GMChatUI = { "GMChatFrame" },
	Blizzard_GMSurveyUI = { "GMSurveyFrame" },
	Blizzard_GuildBankUI = { "GuildBankFrame" },
	Blizzard_InspectUI = { "InspectFrame" },
	Blizzard_ItemSocketingUI = { "ItemSocketingFrame" },
	Blizzard_MacroUI = { "MacroFrame" },
	Blizzard_TalentUI = { "PlayerTalentFrame" },
	Blizzard_TimeManager = { "TimeManagerFrame" },
	Blizzard_TradeSkillUI = { "TradeSkillFrame" },
	Blizzard_TrainerUI = { "ClassTrainerFrame" },
}

-- Safe container object types that can act as Alt-drag handles
local DRAG_HANDLE_TYPES = {
	Frame = true,
	ScrollFrame = true,
	Model = true,
	PlayerModel = true,
	DressUpModel = true,
	TabardModel = true,
	MessageFrame = true,
	SimpleHTML = true,
}

-- HUD / non-window root frames that should never be moved by Alt-drag
local BLOCKED_ROOT_NAMES = {
	UIParent = true,
	WorldFrame = true,
	ElvUIParent = true,
	GameTooltip = true,
	ItemRefTooltip = true,
	ShoppingTooltip1 = true,
	ShoppingTooltip2 = true,
	MinimapCluster = true,
	Minimap = true,
	MainMenuBar = true,
	MultiBarLeft = true,
	MultiBarRight = true,
	MultiBarBottomLeft = true,
	MultiBarBottomRight = true,
	GeneralDockManager = true,
	BuffFrame = true,
	TemporaryEnchantFrame = true,
	WatchFrame = true,
	QuestWatchFrame = true,
	CastingBarFrame = true,
	PlayerFrame = true,
	TargetFrame = true,
	FocusFrame = true,
	ZoneTextFrame = true,
	SubZoneTextFrame = true,
	UIErrorsFrame = true,
	RaidWarningFrame = true,
	RaidBossEmoteFrame = true,
	LossOfControlFrame = true,
	SpellActivationOverlayFrame = true,
	WorldStateAlwaysUpFrame = true,
	VehicleSeatIndicator = true,
	DurabilityFrame = true,
	TicketStatusFrame = true,
	GhostFrame = true,
	BNToastFrame = true,
	BattlefieldMinimap = true,
}

local BLOCKED_PREFIXES = {
	"^ElvUI",
	"^ElvUF",
	"^ElvAB",
	"^ElvBar",
	"^ElvNP",
	"^LeftChat",
	"^RightChat",
	"^MMHolder",
	"^Minimap",
	"^DropDownList",
	"^UIDropDownMenu",
	"^ChatFrame",
	"^ChatBar",
	"^DetailsBaseFrame",
	"^WeakAuras",
	"^TellMeWhen",
	"^TMW",
	"^ActionButton",
	"^MultiBar",
	"^BuffButton",
	"^DebuffButton",
	"^MirrorTimer",
	"^PartyMemberFrame",
}

local hookedFrames = {}
local registeredRoots = {}
local origPoints = {}
local sessionPositions = {}
local hooksInstalled = false

local function IsEnabled()
	return E.db and E.db.general and E.db.general.moveBlizzFrames
end

local function ShouldRemember()
	return E.db and E.db.general and E.db.general.moveBlizzFramesRemember ~= false
end

local function GetSavedPositions(create)
	if not E.db or not E.db.general then return nil end
	if not E.db.general.movedFrames and create then
		E.db.general.movedFrames = {}
	end
	return E.db.general.movedFrames
end

local function CanMoveFrame(frame)
	if not frame or not frame.StartMoving or not frame.ClearAllPoints then return false end
	if InCombatLockdown() and frame.IsProtected and frame:IsProtected() then
		return false
	end
	return true
end

local function IsBlockedRoot(frame)
	if not frame or type(frame) ~= "table" or not frame.GetObjectType then return true end
	if frame == UIParent or frame == WorldFrame or frame == ElvUIParent then return true end

	local name = frame.GetName and frame:GetName()
	if name then
		if BLOCKED_ROOT_NAMES[name] then return true end
		for i = 1, #BLOCKED_PREFIXES do
			if name:find(BLOCKED_PREFIXES[i]) then
				return true
			end
		end
	end

	-- Don't drag fullscreen overlays (e.g. maximized WorldMapFrame)
	if frame.GetWidth and frame.GetHeight and UIParent and UIParent.GetWidth then
		local w, h = frame:GetWidth() or 0, frame:GetHeight() or 0
		local uw, uh = UIParent:GetWidth() or 1024, UIParent:GetHeight() or 768
		if w >= uw * 0.92 and h >= uh * 0.92 then
			return true
		end
	end

	return false
end

local function SaveOriginalPoint(frame)
	if origPoints[frame] or not frame.GetNumPoints then return end
	local n = frame:GetNumPoints()
	if n and n > 0 then
		local pts = {}
		local fallbackParent = (frame.GetParent and frame:GetParent()) or UIParent
		for i = 1, n do
			local p, rel, rp, x, y = frame:GetPoint(i)
			if p then
				pts[#pts + 1] = { p, rel or fallbackParent, rp or p, x or 0, y or 0 }
			end
		end
		if #pts > 0 then
			origPoints[frame] = pts
		end
	end
end

local function GetPositionRecord(frame)
	if not frame then return nil end
	local name = frame.GetName and frame:GetName()
	if ShouldRemember() and name then
		local saved = GetSavedPositions(false)
		if saved and saved[name] then
			return saved[name]
		end
	end
	return sessionPositions[frame]
end

local function StorePosition(frame)
	if not frame then return end
	local point, _, relPoint, x, y = frame:GetPoint(1)
	if not point then return end
	local rec = {
		point = point,
		relPoint = relPoint or point,
		x = floor((x or 0) + 0.5),
		y = floor((y or 0) + 0.5),
	}
	sessionPositions[frame] = rec
	local name = frame.GetName and frame:GetName()
	if ShouldRemember() and name then
		local saved = GetSavedPositions(true)
		if saved then
			saved[name] = rec
		end
	end
end

local function ApplyStoredPosition(frame)
	if not IsEnabled() or not CanMoveFrame(frame) then return end
	local rec = GetPositionRecord(frame)
	if not rec then return end
	SaveOriginalPoint(frame)
	frame:ClearAllPoints()
	frame:SetPoint(rec.point, UIParent, rec.relPoint, rec.x, rec.y)
end

local function RaiseFrameSafely(frame)
	if not frame or InCombatLockdown() then return end
	if frame.SetToplevel then frame:SetToplevel(true) end
	if frame.GetFrameStrata and frame:GetFrameStrata() == "MEDIUM" and (frame:GetFrameLevel() or 0) > 70 then
		frame:SetFrameLevel(10)
		if frame.backdrop then frame.backdrop:SetFrameLevel(9) end
	end
	if frame.Raise then frame:Raise() end
end

local function GetVisualRect(frame)
	if not frame or not frame.GetLeft then return nil end
	local l, r, t, b = frame:GetLeft(), frame:GetRight(), frame:GetTop(), frame:GetBottom()
	if not (l and r and t and b) then return nil end
	local bd = frame.backdrop
	if bd and bd.IsShown and bd:IsShown() and bd.GetLeft then
		local bl, br, bt, bb = bd:GetLeft(), bd:GetRight(), bd:GetTop(), bd:GetBottom()
		if bl and br and bt and bb then
			l, r, t, b = bl, br, bt, bb
		end
	end
	local name = frame.GetName and frame:GetName()
	if name == "GuildFrame" then
		r = r + 36
	end
	return l, r, t, b
end

local antiOverlapLock = false
local function SeparateOverlappingUIPanels(preferredFront)
	if antiOverlapLock or InCombatLockdown() then return end
	if not _G.UIPanelWindows or not UIParent or not UIParent.GetRight then return end

	local active = {}
	for frameName, info in pairs(_G.UIPanelWindows) do
		if info and (info.area == "left" or info.area == "center")
			and frameName ~= "WorldMapFrame"
			and frameName ~= "GameMenuFrame"
			and frameName ~= "DressUpFrame"
		then
			local f = _G[frameName]
			if f and f.IsShown and f:IsShown() and not GetPositionRecord(f) then
				local l, r, t, b = GetVisualRect(f)
				if l and r and (r - l) > 80 then
					active[#active + 1] = { frame = f, name = frameName, l = l, r = r, t = t, b = b, w = r - l }
				end
			end
		end
	end
	if #active < 2 then return end

	-- Put preferredFront (or narrower left-most panel) first so wide panels dock cleanly to its right
	table.sort(active, function(a, b)
		if a.frame == preferredFront then return true end
		if b.frame == preferredFront then return false end
		if math.abs(a.l - b.l) > 20 then return a.l < b.l end
		return a.w < b.w
	end)

	local screenRight = UIParent:GetRight() or 1280
	local screenTop = UIParent:GetTop() or 768
	antiOverlapLock = true

	local prev = active[1]
	for i = 2, #active do
		local cur = active[i]
		local overlapsX = (cur.l < prev.r - 4) and (cur.r > prev.l + 4)
		local overlapsY = (cur.b < prev.t - 4) and (cur.t > prev.b + 4)
		if overlapsX and overlapsY then
			local targetVisLeft = prev.r + 10
			if targetVisLeft + cur.w <= screenRight - 8 then
				local fl = cur.frame:GetLeft() or cur.l
				local ft = cur.frame:GetTop() or cur.t
				local insetL = cur.l - fl
				local insetT = ft - cur.t
				local newLeft = targetVisLeft - insetL
				local newTopOffset = (prev.t + insetT) - screenTop
				cur.frame:ClearAllPoints()
				cur.frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", floor(newLeft + 0.5), floor(newTopOffset + 0.5))
				cur.l, cur.r, cur.t, cur.b = GetVisualRect(cur.frame)
			end
		end
		if cur.r and prev.r and cur.r > prev.r then
			prev = cur
		end
	end

	antiOverlapLock = false
end

local function ResetSingleFrame(frame, silent)
	if not frame or not CanMoveFrame(frame) then return end
	local name = frame.GetName and frame:GetName()
	sessionPositions[frame] = nil
	if name then
		local saved = GetSavedPositions(false)
		if saved then
			saved[name] = nil
		end
	end
	if frame.SetUserPlaced then
		frame:SetUserPlaced(false)
	end

	local panelInfo = name and _G.UIPanelWindows and _G.UIPanelWindows[name]
	if frame == _G.GameMenuFrame or (panelInfo and panelInfo.area == "center") then
		frame:ClearAllPoints()
		frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	elseif panelInfo and _G.UpdateUIPanelPositions then
		if frame:IsShown() then
			_G.UpdateUIPanelPositions(frame)
			SeparateOverlappingUIPanels(frame)
		end
	elseif origPoints[frame] and #origPoints[frame] > 0 then
		local fallbackParent = (frame.GetParent and frame:GetParent()) or UIParent
		frame:ClearAllPoints()
		for _, pt in ipairs(origPoints[frame]) do
			frame:SetPoint(pt[1], pt[2] or fallbackParent, pt[3] or pt[1], pt[4] or 0, pt[5] or 0)
		end
	else
		frame:ClearAllPoints()
		frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	end

	if not silent then
		local msg = (GetLocale() == "ruRU")
			and "Позиция окна сброшена на стандартную."
			or "Window position reset to default."
		E:Print(msg)
	end
end

local function OnMouseDownHandler(handle, button)
	if not IsEnabled() or not IsAltKeyDown() then return end
	local target = handle._elvMoveTarget or handle
	if not CanMoveFrame(target) then return end

	if button == "LeftButton" then
		SaveOriginalPoint(target)
		target:SetMovable(true)
		target:SetClampedToScreen(true)
		target._elvAltMoving = true
		target:StartMoving()
	elseif button == "RightButton" then
		if target._elvAltMoving then
			target:StopMovingOrSizing()
			target._elvAltMoving = nil
		end
		ResetSingleFrame(target, false)
	end
end

local function OnMouseUpHandler(handle, button)
	local target = handle._elvMoveTarget or handle
	if not target or not target._elvAltMoving then return end
	if button == "LeftButton" then
		target:StopMovingOrSizing()
		target._elvAltMoving = nil
		if target.SetUserPlaced then
			target:SetUserPlaced(false)
		end
		StorePosition(target)
	end
end

local function OnHideHandler(target)
	if target and target._elvAltMoving then
		target:StopMovingOrSizing()
		target._elvAltMoving = nil
	end
end

local function AttachDragHandle(handle, root)
	if not handle or not root or hookedFrames[handle] then return end
	if not handle.HookScript then return end

	hookedFrames[handle] = true
	handle._elvMoveTarget = root

	if handle == root and handle.EnableMouse then
		handle:EnableMouse(true)
	end
	if root.SetMovable and CanMoveFrame(root) then
		root:SetMovable(true)
	end

	handle:HookScript("OnMouseDown", OnMouseDownHandler)
	handle:HookScript("OnMouseUp", OnMouseUpHandler)
end

local function HookSubtree(node, root, depth)
	if not node or not root or depth > 6 then return end
	local allowButtons = (root == _G.GameMenuFrame)
	local children = { node:GetChildren() }
	for i = 1, #children do
		local child = children[i]
		if child and child.GetObjectType then
			local objType = child:GetObjectType()
			if DRAG_HANDLE_TYPES[objType] or (allowButtons and objType == "Button") then
				if not hookedFrames[child] and child.IsMouseEnabled and child:IsMouseEnabled() then
					AttachDragHandle(child, root)
				end
				HookSubtree(child, root, depth + 1)
			end
		end
	end
end

local function RegisterMovableFrame(frame)
	if type(frame) == "string" then
		frame = _G[frame]
	end
	if IsBlockedRoot(frame) then return end

	if not registeredRoots[frame] then
		registeredRoots[frame] = true
		if frame.SetToplevel and not InCombatLockdown() then
			frame:SetToplevel(true)
		end
		AttachDragHandle(frame, frame)
		frame:HookScript("OnHide", OnHideHandler)
		frame:HookScript("OnShow", function(self)
			RaiseFrameSafely(self)
			if IsEnabled() then
				HookSubtree(self, self, 0)
				ApplyStoredPosition(self)
				E:Delay(0.05, function()
					if self:IsShown() and IsEnabled() then
						HookSubtree(self, self, 0)
					end
				end)
			end
			if not GetPositionRecord(self) then
				SeparateOverlappingUIPanels(self)
			end
		end)
	end

	HookSubtree(frame, frame, 0)
end

-- Walk up from the frame currently under the cursor to find its top-level window
local function FindTopLevelWindow(focus)
	if not focus or focus == WorldFrame or focus == UIParent or focus == ElvUIParent then
		return nil
	end
	local cur = focus
	local guard = 0
	while cur and guard < 20 do
		guard = guard + 1
		local parent = cur.GetParent and cur:GetParent()
		if not parent or parent == UIParent or parent == ElvUIParent then
			if IsBlockedRoot(cur) then return nil end
			local w = cur.GetWidth and cur:GetWidth() or 0
			local h = cur.GetHeight and cur:GetHeight() or 0
			if w >= 120 and h >= 70 and cur:IsShown() then
				return cur
			end
			return nil
		end
		cur = parent
	end
	return nil
end

function B:ResetMovedBlizzFrames()
	local saved = GetSavedPositions(false)
	if saved then
		for k in pairs(saved) do
			saved[k] = nil
		end
	end
	for frame in pairs(registeredRoots) do
		if sessionPositions[frame] or origPoints[frame] then
			ResetSingleFrame(frame, true)
		end
	end
	for k in pairs(sessionPositions) do
		sessionPositions[k] = nil
	end
	local msg = (GetLocale() == "ruRU")
		and "Позиции всех перемещённых окон сброшены."
		or "All moved window positions have been reset."
	E:Print(msg)
end

function B:ScanMovableFrames()
	for i = 1, #BASE_FRAMES do
		RegisterMovableFrame(BASE_FRAMES[i])
	end

	if _G.UIPanelWindows then
		for frameName in pairs(_G.UIPanelWindows) do
			RegisterMovableFrame(frameName)
		end
	end

	if _G.UISpecialFrames then
		for i = 1, #_G.UISpecialFrames do
			local frameName = _G.UISpecialFrames[i]
			if type(frameName) == "string" and frameName ~= "WorldMapFrame" then
				RegisterMovableFrame(frameName)
			end
		end
	end
end

function B:UpdateMoveFrames()
	if not IsEnabled() then return end
	self:ScanMovableFrames()
end

function B:InitializeMoveFrames()
	if not hooksInstalled then
		hooksInstalled = true

		if _G.ShowUIPanel then
			hooksecurefunc("ShowUIPanel", function(frame)
				if not frame then return end
				if IsEnabled() then
					RegisterMovableFrame(frame)
					ApplyStoredPosition(frame)
				end
				RaiseFrameSafely(frame)
				if not GetPositionRecord(frame) then
					SeparateOverlappingUIPanels(frame)
				end
			end)
		end

		if _G.UpdateUIPanelPositions then
			hooksecurefunc("UpdateUIPanelPositions", function(currentFrame)
				if IsEnabled() then
					for frame in pairs(registeredRoots) do
						if frame:IsShown() and GetPositionRecord(frame) then
							ApplyStoredPosition(frame)
						end
					end
				end
				SeparateOverlappingUIPanels(currentFrame)
			end)
		end

		local loader = CreateFrame("Frame")
		loader:RegisterEvent("ADDON_LOADED")
		loader:SetScript("OnEvent", function(_, _, addonName)
			local list = LOD_FRAMES[addonName]
			if list then
				for i = 1, #list do
					RegisterMovableFrame(list[i])
				end
			end
			if IsEnabled() then
				B:ScanMovableFrames()
			end
		end)

		-- Dynamic Alt-hover watcher: catches any custom/lazy-created window and deeply nested
		-- panels the moment the player holds Alt over them (zero work when Alt is not held).
		local lastFocus
		local watcher = CreateFrame("Frame")
		watcher:SetScript("OnUpdate", function()
			if not IsAltKeyDown() or not IsEnabled() then
				lastFocus = nil
				return
			end
			local focus = GetMouseFocus()
			if not focus or focus == lastFocus then return end
			lastFocus = focus

			local root = FindTopLevelWindow(focus)
			if not root then return end

			RegisterMovableFrame(root)
			if not hookedFrames[focus] and focus.GetObjectType and DRAG_HANDLE_TYPES[focus:GetObjectType()] then
				AttachDragHandle(focus, root)
			end
		end)
	end

	self:ScanMovableFrames()
end
