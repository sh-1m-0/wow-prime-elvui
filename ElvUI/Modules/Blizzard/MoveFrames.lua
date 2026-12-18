local E, L, V, P, G = unpack(select(2, ...))
local B = E:GetModule("Blizzard")

local _G = _G
local pairs, ipairs, type = pairs, ipairs, type
local floor = math.floor
local CreateFrame = CreateFrame
local InCombatLockdown = InCombatLockdown
local IsAltKeyDown = IsAltKeyDown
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

-- Child containers that absorb mouse events and should drag their parent window
local SUB_FRAMES = {
	PaperDollFrame = "CharacterFrame",
	PetPaperDollFrame = "CharacterFrame",
	ReputationFrame = "CharacterFrame",
	SkillFrame = "CharacterFrame",
	TokenFrame = "CharacterFrame",
	LFDQueueFrame = "LFDParentFrame",
	LFRQueueFrame = "LFRParentFrame",
	LFRBrowseFrame = "LFRParentFrame",
	PVPFrame = "PVPParentFrame",
	PVPBattlegroundFrame = "PVPParentFrame",
	FriendsListFrame = "FriendsFrame",
	WhoFrame = "FriendsFrame",
	GuildFrame = "FriendsFrame",
	RaidFrame = "FriendsFrame",
	InboxFrame = "MailFrame",
	SendMailFrame = "MailFrame",
	AuctionFrameBrowse = "AuctionFrame",
	AuctionFrameBid = "AuctionFrame",
	AuctionFrameAuctions = "AuctionFrame",
	AchievementFrameHeader = "AchievementFrame",
	InspectPaperDollFrame = "InspectFrame",
	InspectPVPFrame = "InspectFrame",
	InspectTalentFrame = "InspectFrame",
	QuestLogScrollFrame = "QuestLogFrame",
	QuestLogDetailScrollFrame = "QuestLogFrame",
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

local function SaveOriginalPoint(frame)
	if origPoints[frame] or not frame.GetNumPoints then return end
	local n = frame:GetNumPoints()
	if n and n > 0 then
		local pts = {}
		for i = 1, n do
			local p, rel, rp, x, y = frame:GetPoint(i)
			pts[i] = { p, rel, rp, x, y }
		end
		origPoints[frame] = pts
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

	if name and _G.UIPanelWindows and _G.UIPanelWindows[name] and _G.UpdateUIPanelPositions then
		if frame:IsShown() then
			_G.UpdateUIPanelPositions(frame)
		end
	elseif origPoints[frame] then
		frame:ClearAllPoints()
		for _, pt in ipairs(origPoints[frame]) do
			frame:SetPoint(pt[1], pt[2], pt[3], pt[4], pt[5])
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

local function RegisterMovableFrame(frame)
	if type(frame) == "string" then
		frame = _G[frame]
	end
	if not frame or type(frame) ~= "table" or not frame.GetObjectType then return end
	if frame == UIParent or frame == WorldFrame or frame == ElvUIParent then return end

	-- Ignore ElvUI's own config/mover frames
	local name = frame.GetName and frame:GetName()
	if name and (name:find("^ElvUI") or name:find("^ElvUF") or name:find("^ElvAB")) then
		return
	end

	if not registeredRoots[frame] then
		registeredRoots[frame] = true
		AttachDragHandle(frame, frame)
		frame:HookScript("OnHide", OnHideHandler)
		frame:HookScript("OnShow", function(self)
			if IsEnabled() then
				ApplyStoredPosition(self)
			end
		end)
	end

	-- Attach mouse-enabled direct container children (never buttons/editboxes/sliders)
	local children = { frame:GetChildren() }
	for i = 1, #children do
		local child = children[i]
		if child and not hookedFrames[child] and child.GetObjectType and child:GetObjectType() == "Frame" then
			if child.IsMouseEnabled and child:IsMouseEnabled() then
				AttachDragHandle(child, frame)
			end
		end
	end

	-- Check known sub-frame mappings whose parent is this root
	if name then
		for subName, parentName in pairs(SUB_FRAMES) do
			if parentName == name then
				local sub = _G[subName]
				if sub and sub ~= frame and sub:GetParent() == frame and not hookedFrames[sub] then
					AttachDragHandle(sub, frame)
				end
			end
		end
	end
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

	for subName, parentName in pairs(SUB_FRAMES) do
		local parent = _G[parentName]
		local sub = _G[subName]
		if parent and sub then
			RegisterMovableFrame(parent)
			if sub:GetParent() == parent then
				AttachDragHandle(sub, parent)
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
				if not IsEnabled() or not frame then return end
				RegisterMovableFrame(frame)
				ApplyStoredPosition(frame)
			end)
		end

		if _G.UpdateUIPanelPositions then
			hooksecurefunc("UpdateUIPanelPositions", function()
				if not IsEnabled() then return end
				for frame in pairs(registeredRoots) do
					if frame:IsShown() and GetPositionRecord(frame) then
						ApplyStoredPosition(frame)
					end
				end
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
	end

	self:ScanMovableFrames()
end
