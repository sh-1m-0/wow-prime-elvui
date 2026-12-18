local E, L, V, P, G = unpack(select(2, ...)); --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local D = E:GetModule("Distributor")
local LibCompress = E.Libs.Compress
local LibDeflate = E.Libs.Deflate
local LibBase64 = E.Libs.Base64
local LSM = E.Libs.LSM

--Lua functions
local loadstring = loadstring
local pcall = pcall
local setfenv = setfenv
local tonumber = tonumber
local type, pairs, next = type, pairs, next
local floor, ldexp, huge, abs, max, min = math.floor, math.ldexp, math.huge, math.abs, math.max, math.min
local byte, format, gsub, len, lower, match, split, sub = string.byte, string.format, string.gsub, string.len, string.lower, string.match, string.split, string.sub
local tconcat = table.concat
--WoW API / Variables
local CreateFrame = CreateFrame
local GetNumRaidMembers, UnitInRaid = GetNumRaidMembers, UnitInRaid
local GetNumPartyMembers, UnitInParty = GetNumPartyMembers, UnitInParty
local ACCEPT, CANCEL, YES, NO = ACCEPT, CANCEL, YES, NO

----------------------------------
-- CONSTANTS
----------------------------------

local REQUEST_PREFIX = "ELVUI_REQUEST"
local REPLY_PREFIX = "ELVUI_REPLY"
local TRANSFER_PREFIX = "ELVUI_TRANSFER"
local TRANSFER_COMPLETE_PREFIX = "ELVUI_COMPLETE"

local ACECOMMPREFIXES = {
	[TRANSFER_PREFIX.."\001"] = true,
	[TRANSFER_PREFIX.."\002"] = true,
	[TRANSFER_PREFIX.."\003"] = true,
}

-- The active downloads
local Downloads = {}
local Uploads = {}

function D:Initialize()
	self.Initialized = true
	self:RegisterComm(REQUEST_PREFIX)
	self:RegisterEvent("CHAT_MSG_ADDON")

	self.statusBar = CreateFrame("StatusBar", "ElvUI_Download", E.UIParent)
	E:RegisterStatusBar(self.statusBar)
	self.statusBar:CreateBackdrop("Default")
	self.statusBar:SetStatusBarTexture(E.media.normTex)
	self.statusBar:SetStatusBarColor(0.95, 0.15, 0.15)
	self.statusBar:Size(250, 18)
	self.statusBar.text = self.statusBar:CreateFontString(nil, "OVERLAY")
	self.statusBar.text:FontTemplate()
	self.statusBar.text:Point("CENTER")
	self.statusBar:Hide()
end

-- Used to start uploads
function D:Distribute(target, otherServer, isGlobal)
	local profileKey, data
	if not isGlobal then
		if ElvDB.profileKeys then
			profileKey = ElvDB.profileKeys[E.myname.." - "..E.myrealm]
		end

		data = ElvDB.profiles[profileKey]
	else
		profileKey = "global"
		data = ElvDB.global
	end

	if not data or not profileKey then return end

	data = E:RemoveTableDuplicates(data, isGlobal and G or P)

	local serialData = self:Serialize(data)
	local length = len(serialData)
	local message = format("%s:%d:%s", profileKey, length, target)

	Uploads[profileKey] = {
		serialData = serialData,
		target = target,
	}

	if otherServer then
		local numParty, numRaid = GetNumPartyMembers(), GetNumRaidMembers()
		if numRaid > 0 and UnitInRaid("target") then
			self:SendCommMessage(REQUEST_PREFIX, message, "RAID")
		elseif numParty > 0 and UnitInParty("target") then
			self:SendCommMessage(REQUEST_PREFIX, message, "PARTY")
		else
			E:Print(L["Must be in group with the player if he isn't on the same server as you."])
			return
		end
	else
		self:SendCommMessage(REQUEST_PREFIX, message, "WHISPER", target)
	end
	self:RegisterComm(REPLY_PREFIX)
	E:StaticPopup_Show("DISTRIBUTOR_WAITING")
end

function D:CHAT_MSG_ADDON(_, prefix, message, _, sender)
	if not ACECOMMPREFIXES[prefix] or not Downloads[sender] then return end

	local cur = len(message)
	local max = Downloads[sender].length
	Downloads[sender].current = Downloads[sender].current + cur

	if Downloads[sender].current > max then
		Downloads[sender].current = max
	end

	self.statusBar:SetValue(Downloads[sender].current)
end

function D:UpdateSendProgress(sentBytes, totalBytes)
	self.statusBar:SetValue(sentBytes)

	if sentBytes == totalBytes then
		E:StaticPopupSpecial_Hide(self.statusBar)
	end
end

function D:OnCommReceived(prefix, msg, dist, sender)
	if prefix == REQUEST_PREFIX then
		local profile, length, sendTo = split(":", msg)

		if dist ~= "WHISPER" and sendTo ~= E.myname then
			return
		end

		if self.statusBar:IsShown() then
			self:SendCommMessage(REPLY_PREFIX, profile..":NO", dist, sender)
			return
		end

		local textString = format(L["%s is attempting to share the profile %s with you. Would you like to accept the request?"], sender, profile)
		if profile == "global" then
			textString = format(L["%s is attempting to share his filters with you. Would you like to accept the request?"], sender)
		end

		E.PopupDialogs.DISTRIBUTOR_RESPONSE = {
			text = textString,
			OnAccept = function()
				self.statusBar:SetMinMaxValues(0, length)
				self.statusBar:SetValue(0)
				self.statusBar.text:SetFormattedText(L["Data From: %s"], sender)
				E:StaticPopupSpecial_Show(self.statusBar)
				self:SendCommMessage(REPLY_PREFIX, profile..":YES", dist, sender)
			end,
			OnCancel = function()
				self:SendCommMessage(REPLY_PREFIX, profile..":NO", dist, sender)
			end,
			button1 = ACCEPT,
			button2 = CANCEL,
			timeout = 32,
			whileDead = 1,
			hideOnEscape = 1
		}
		E:StaticPopup_Show("DISTRIBUTOR_RESPONSE")

		Downloads[sender] = {
			current = 0,
			length = tonumber(length),
			profile = profile
		}

		self:RegisterComm(TRANSFER_PREFIX)
	elseif prefix == REPLY_PREFIX then
		self:UnregisterComm(REPLY_PREFIX)
		E:StaticPopup_Hide("DISTRIBUTOR_WAITING")

		local profileKey, response = split(":", msg)
		if response == "YES" then
			self.statusBar:SetMinMaxValues(0, len(Uploads[profileKey].serialData))
			self.statusBar:SetValue(0)
			self.statusBar.text:SetFormattedText(L["Data To: %s"], sender)
			E:StaticPopupSpecial_Show(self.statusBar)

			self:RegisterComm(TRANSFER_COMPLETE_PREFIX)
			self:SendCommMessage(TRANSFER_PREFIX, Uploads[profileKey].serialData, dist, Uploads[profileKey].target, "BULK", self.UpdateSendProgress, self)
			Uploads[profileKey] = nil
		else
			E:StaticPopup_Show("DISTRIBUTOR_REQUEST_DENIED")
			Uploads[profileKey] = nil
		end
	elseif prefix == TRANSFER_PREFIX then
		self:UnregisterComm(TRANSFER_PREFIX)
		E:StaticPopupSpecial_Hide(self.statusBar)

		local profileKey = Downloads[sender].profile
		local success, data = self:Deserialize(msg)

		if success then
			local textString = format(L["Profile download complete from %s, would you like to load the profile %s now?"], sender, profileKey)

			if profileKey == "global" then
				textString = format(L["Filter download complete from %s, would you like to apply changes now?"], sender)
			else
				if not ElvDB.profiles[profileKey] then
					ElvDB.profiles[profileKey] = data
				else
					textString = format(L["Profile download complete from %s, but the profile %s already exists. Change the name or else it will overwrite the existing profile."], sender, profileKey)
					E.PopupDialogs.DISTRIBUTOR_CONFIRM = {
						text = textString,
						button1 = ACCEPT,
						hasEditBox = 1,
						editBoxWidth = 350,
						maxLetters = 127,
						OnAccept = function(popup)
							ElvDB.profiles[popup.editBox:GetText()] = data
							E.Libs.AceAddon:GetAddon("ElvUI").data:SetProfile(popup.editBox:GetText())
							E:UpdateAll(true)
							Downloads[sender] = nil
							E:StaticPopup_Show("CONFIG_RL")
						end,
						OnShow = function(popup) popup.editBox:SetText(profileKey) popup.editBox:SetFocus() end,
						timeout = 0,
						exclusive = 1,
						whileDead = 1,
						hideOnEscape = 1,
						preferredIndex = 3
					}

					E:StaticPopup_Show("DISTRIBUTOR_CONFIRM")
					self:SendCommMessage(TRANSFER_COMPLETE_PREFIX, "COMPLETE", dist, sender)
					return
				end
			end

			E.PopupDialogs.DISTRIBUTOR_CONFIRM = {
				text = textString,
				OnAccept = function()
					if profileKey == "global" then
						E:CopyTable(ElvDB.global, data)
						E:UpdateAll(true)
					else
						E.Libs.AceAddon:GetAddon("ElvUI").data:SetProfile(profileKey)
					end
					Downloads[sender] = nil
				end,
				OnCancel = function()
					Downloads[sender] = nil
				end,
				button1 = YES,
				button2 = NO,
				whileDead = 1,
				hideOnEscape = 1
			}

			E:StaticPopup_Show("DISTRIBUTOR_CONFIRM")
			self:SendCommMessage(TRANSFER_COMPLETE_PREFIX, "COMPLETE", dist, sender)
		else
			E:StaticPopup_Show("DISTRIBUTOR_FAILED")
			self:SendCommMessage(TRANSFER_COMPLETE_PREFIX, "FAILED", dist, sender)
		end
	elseif prefix == TRANSFER_COMPLETE_PREFIX then
		self:UnregisterComm(TRANSFER_COMPLETE_PREFIX)
		if msg == "COMPLETE" then
			E:StaticPopup_Show("DISTRIBUTOR_SUCCESS")
		else
			E:StaticPopup_Show("DISTRIBUTOR_FAILED")
		end
	end
end

--Keys that should not be exported
local blacklistedKeys = {
	profile = {
		general = {
			numberPrefixStyle = true,
		}
	},
	private = {},
	global = {
		general = {
			UIScale = true,
			locale = true,
			eyefinity = true,
			ignoreScalePopup = true
		},
		chat = {
			classColorMentionExcludedNames = true
		},
		unitframe = {
			spellRangeCheck = true
		}
	}
}

local function GetProfileData(profileType)
	if not profileType or type(profileType) ~= "string" then
		E:Print("Bad argument #1 to 'GetProfileData' (string expected)")
		return
	end

	local profileKey
	local profileData = {}

	if profileType == "profile" then
		if ElvDB.profileKeys then
			profileKey = ElvDB.profileKeys[E.myname.." - "..E.myrealm]
		end

		--Copy current profile data
		profileData = E:CopyTable(profileData, ElvDB.profiles[profileKey])
		--This table will also hold all default values, not just the changed settings.
		--This makes the table huge, and will cause the WoW client to lock up for several seconds.
		--We compare against the default table and remove all duplicates from our table. The table is now much smaller.
		profileData = E:RemoveTableDuplicates(profileData, P)
		profileData = E:FilterTableFromBlacklist(profileData, blacklistedKeys.profile)
	elseif profileType == "private" then
		local privateProfileKey = E.myname.." - "..E.myrealm
		profileKey = "private"

		profileData = E:CopyTable(profileData, ElvPrivateDB.profiles[privateProfileKey])
		profileData = E:RemoveTableDuplicates(profileData, V)
		profileData = E:FilterTableFromBlacklist(profileData, blacklistedKeys.private)
	elseif profileType == "global" then
		profileKey = "global"

		profileData = E:CopyTable(profileData, ElvDB.global)
		profileData = E:RemoveTableDuplicates(profileData, G)
		profileData = E:FilterTableFromBlacklist(profileData, blacklistedKeys.global)
	elseif profileType == "filters" then
		profileKey = "filters"

		profileData.unitframe = {}
		profileData.unitframe.aurafilters = {}
		profileData.unitframe.aurafilters = E:CopyTable(profileData.unitframe.aurafilters, ElvDB.global.unitframe.aurafilters)
		profileData.unitframe.buffwatch = {}
		profileData.unitframe.buffwatch = E:CopyTable(profileData.unitframe.buffwatch, ElvDB.global.unitframe.buffwatch)
		profileData = E:RemoveTableDuplicates(profileData, G)
	elseif profileType == "styleFilters" then
		profileKey = "styleFilters"

		profileData.nameplates = {}
		profileData.nameplates.filters = {}
		profileData.nameplates.filters = E:CopyTable(profileData.nameplates.filters, ElvDB.global.nameplates.filters)
		profileData = E:RemoveTableDuplicates(profileData, G)
	end

	return profileKey, profileData
end

local function GetProfileExport(profileType, exportFormat)
	local profileExport, exportString
	local profileKey, profileData = GetProfileData(profileType)

	if not profileKey or not profileData or (profileData and type(profileData) ~= "table") then
		E:Print("Error getting data from 'GetProfileData'")
		return
	end

	if exportFormat == "text" then
		local serialData = D:Serialize(profileData)
		exportString = D:CreateProfileExport(serialData, profileType, profileKey)
		local compressedData = LibCompress:Compress(exportString)
		local encodedData = LibBase64:Encode(compressedData)
		profileExport = encodedData
	elseif exportFormat == "luaTable" then
		exportString = E:TableToLuaString(profileData)
		profileExport = D:CreateProfileExport(exportString, profileType, profileKey)
	elseif exportFormat == "luaPlugin" then
		profileExport = E:ProfileTableToPluginFormat(profileData, profileType)
	end

	return profileKey, profileExport
end

function D:CreateProfileExport(dataString, profileType, profileKey)
	local returnString

	if profileType == "profile" then
		returnString = format("%s::%s::%s", dataString, profileType, profileKey)
	else
		returnString = format("%s::%s", dataString, profileType)
	end

	return returnString
end

local VALID_PROFILE_TYPES = {
	profile = true,
	private = true,
	global = true,
	filters = true,
	styleFilters = true,
}

------------------------------------------------------------------------
-- Pure Lua 5.1 RFC 8949 CBOR Deserializer (for Retail ElvUI !E2! strings)
------------------------------------------------------------------------
local function DecodeCBOR(data)
	local pos = 1
	local dataLen = len(data)

	local function readBytes(n)
		if pos + n - 1 > dataLen then
			error("CBOR: unexpected end of data")
		end
		local s = sub(data, pos, pos + n - 1)
		pos = pos + n
		return s
	end

	local function readUInt(ai)
		if ai < 24 then
			return ai
		elseif ai == 24 then
			if pos > dataLen then error("CBOR: truncated uint8") end
			local v = byte(data, pos)
			pos = pos + 1
			return v
		elseif ai == 25 then
			if pos + 1 > dataLen then error("CBOR: truncated uint16") end
			local b1, b2 = byte(data, pos, pos + 1)
			pos = pos + 2
			return b1 * 256 + b2
		elseif ai == 26 then
			if pos + 3 > dataLen then error("CBOR: truncated uint32") end
			local b1, b2, b3, b4 = byte(data, pos, pos + 3)
			pos = pos + 4
			return ((b1 * 256 + b2) * 256 + b3) * 256 + b4
		elseif ai == 27 then
			if pos + 7 > dataLen then error("CBOR: truncated uint64") end
			local b1, b2, b3, b4, b5, b6, b7, b8 = byte(data, pos, pos + 7)
			pos = pos + 8
			return ((((((b1 * 256 + b2) * 256 + b3) * 256 + b4) * 256 + b5) * 256 + b6) * 256 + b7) * 256 + b8
		end
		error("CBOR: invalid additional info " .. ai)
	end

	local function decodeValue()
		if pos > dataLen then error("CBOR: unexpected EOF") end
		local initial = byte(data, pos)
		pos = pos + 1

		local major = floor(initial / 32)
		local ai = initial % 32

		if major == 0 then
			return readUInt(ai)
		elseif major == 1 then
			return -1 - readUInt(ai)
		elseif major == 2 or major == 3 then
			if ai == 31 then
				local parts = {}
				while pos <= dataLen and byte(data, pos) ~= 255 do
					parts[#parts + 1] = decodeValue()
				end
				pos = pos + 1
				return tconcat(parts)
			end
			return readBytes(readUInt(ai))
		elseif major == 4 then
			local arr = {}
			if ai == 31 then
				local idx = 1
				while pos <= dataLen and byte(data, pos) ~= 255 do
					arr[idx] = decodeValue()
					idx = idx + 1
				end
				pos = pos + 1
			else
				local count = readUInt(ai)
				for i = 1, count do
					arr[i] = decodeValue()
				end
			end
			return arr
		elseif major == 5 then
			local obj = {}
			if ai == 31 then
				while pos <= dataLen and byte(data, pos) ~= 255 do
					local k = decodeValue()
					local v = decodeValue()
					if k ~= nil and k == k then
						obj[k] = v
					end
				end
				pos = pos + 1
			else
				local count = readUInt(ai)
				for _ = 1, count do
					local k = decodeValue()
					local v = decodeValue()
					if k ~= nil and k == k then
						obj[k] = v
					end
				end
			end
			return obj
		elseif major == 6 then
			readUInt(ai) -- skip tag number
			return decodeValue()
		elseif major == 7 then
			if ai == 20 then
				return false
			elseif ai == 21 then
				return true
			elseif ai == 22 or ai == 23 then
				return nil
			elseif ai == 24 then
				local simple = byte(data, pos)
				pos = pos + 1
				return simple
			elseif ai == 25 then
				local b1, b2 = byte(data, pos, pos + 1)
				pos = pos + 2
				local sign = (b1 >= 128) and -1 or 1
				local exp = floor((b1 % 128) / 4)
				local mant = (b1 % 4) * 256 + b2
				if exp == 0 then
					return sign * ldexp(mant, -24)
				elseif exp == 31 then
					return (mant == 0) and (sign * huge) or (0 / 0)
				end
				return sign * ldexp(mant + 1024, exp - 25)
			elseif ai == 26 then
				local b1, b2, b3, b4 = byte(data, pos, pos + 3)
				pos = pos + 4
				local sign = (b1 >= 128) and -1 or 1
				local exp = (b1 % 128) * 2 + floor(b2 / 128)
				local mant = ((b2 % 128) * 65536) + (b3 * 256) + b4
				if exp == 0 then
					return sign * ldexp(mant, -149)
				elseif exp == 255 then
					return (mant == 0) and (sign * huge) or (0 / 0)
				end
				return sign * ldexp(mant + 8388608, exp - 150)
			elseif ai == 27 then
				local b1, b2, b3, b4, b5, b6, b7, b8 = byte(data, pos, pos + 7)
				pos = pos + 8
				local sign = (b1 >= 128) and -1 or 1
				local exp = (b1 % 128) * 16 + floor(b2 / 16)
				local mant = ((((((b2 % 16) * 256 + b3) * 256 + b4) * 256 + b5) * 256 + b6) * 256 + b7) * 256 + b8
				if exp == 0 then
					return sign * ldexp(mant, -1074)
				elseif exp == 2047 then
					return (mant == 0) and (sign * huge) or (0 / 0)
				end
				return sign * ldexp(mant + 4503599627370496, exp - 1075)
			end
		end
		error("CBOR: unsupported token major=" .. major .. " ai=" .. ai)
	end

	return decodeValue()
end

------------------------------------------------------------------------
-- Retail (Wago.io !E1! / !E2!) -> WoW Prime 3.3.5a Profile Adapter
------------------------------------------------------------------------
local RETAIL_MOVER_MAP = {
	ElvUF_Raid1Mover = "ElvUF_RaidMover",
	ElvUF_Raid3Mover = "ElvUF_Raid40Mover",
	ObjectiveFrameMover = "WatchFrameMover",
	QuestWatchFrameMover = "WatchFrameMover",
}

local KNOWN_335_MOVERS = {
	AlertFrameMover = true,
	ArenaHeaderMover = true,
	BNETMover = true,
	BossHeaderMover = true,
	BuffsMover = true,
	DebuffsMover = true,
	DurabilityFrameMover = true,
	ElvAB_1 = true, ElvAB_2 = true, ElvAB_3 = true, ElvAB_4 = true, ElvAB_5 = true, ElvAB_6 = true,
	ElvAB_7 = true, ElvAB_8 = true, ElvAB_9 = true, ElvAB_10 = true,
	ElvNP_PlayerMover = true,
	ElvUF_AssistMover = true,
	ElvUF_BodyGuardMover = true,
	ElvUF_FocusCastbarMover = true,
	ElvUF_FocusMover = true,
	ElvUF_FocusTargetMover = true,
	ElvUF_PartyMover = true,
	ElvUF_PetCastbarMover = true,
	ElvUF_PetMover = true,
	ElvUF_PetTargetMover = true,
	ElvUF_PlayerAuraMover = true,
	ElvUF_PlayerCastbarMover = true,
	ElvUF_PlayerMover = true,
	ElvUF_Raid40Mover = true,
	ElvUF_RaidMover = true,
	ElvUF_RaidpetMover = true,
	ElvUF_TankMover = true,
	ElvUF_TargetAuraMover = true,
	ElvUF_TargetCastbarMover = true,
	ElvUF_TargetMover = true,
	ElvUF_TargetTargetMover = true,
	ElvUF_TargetTargetTargetMover = true,
	ElvUIBagMover = true,
	ElvUIBankMover = true,
	ExperienceBarMover = true,
	GMMover = true,
	LeftChatMover = true,
	LootFrameMover = true,
	LossControlMover = true,
	MicrobarMover = true,
	MinimapMover = true,
	MirrorTimer1Mover = true,
	MirrorTimer2Mover = true,
	MirrorTimer3Mover = true,
	PetAB = true,
	PlayerPowerBarMover = true,
	PvPMover = true,
	RaidMarkerBarAnchor = true,
	RaidUtility_Mover = true,
	ReputationBarMover = true,
	RightChatMover = true,
	ShiftAB = true,
	TargetPowerBarMover = true,
	ThreatBarMover = true,
	TimeManagerFrameMover = true,
	TooltipMover = true,
	TotemBarMover = true,
	UIErrorsFrameMover = true,
	VehicleLeaveButton = true,
	VehicleSeatMover = true,
	WatchFrameMover = true,
}

local EXACT_TAG_ALIASES = {
	["classcolor"] = "[namecolor]",
	["group:raid"] = "[group]",
	["health:current:shortvalue"] = "[health:current]",
	["health:max:shortvalue"] = "[health:max]",
	["health:current-percent:shortvalue"] = "[health:current-percent]",
	["health:current-max:shortvalue"] = "[health:current-max]",
	["health:current-max-percent:shortvalue"] = "[health:current-max-percent]",
	["health:deficit:shortvalue"] = "[health:deficit]",
	["health:current-nostatus"] = "[health:current]",
	["health:current:shortvalue-nostatus"] = "[health:current]",
	["health:percent-nostatus"] = "[health:percent]",
	["health:current-percent-nostatus"] = "[health:current-percent]",
	["health:current-percent:shortvalue-nostatus"] = "[health:current-percent]",
	["health:max-nostatus"] = "[health:max]",
	["power:current:shortvalue"] = "[power:current]",
	["power:max:shortvalue"] = "[power:max]",
	["power:current-percent:shortvalue"] = "[power:current-percent]",
	["power:current-max:shortvalue"] = "[power:current-max]",
	["power:current-max-percent:shortvalue"] = "[power:current-max-percent]",
	["power:deficit:shortvalue"] = "[power:deficit]",
	["mana:current:shortvalue"] = "[mana:current]",
	["mana:max:shortvalue"] = "[mana:max]",
	["mana:current-percent:shortvalue"] = "[mana:current-percent]",
	["name:abbrev"] = "[name:medium]",
	["name:abbrev:veryshort"] = "[name:veryshort]",
	["name:abbrev:short"] = "[name:short]",
	["name:abbrev:medium"] = "[name:medium]",
	["name:abbrev:long"] = "[name:long]",
	["name:last"] = "[name:short]",
	["name:title"] = "[name]",
	["target:abbrev"] = "[target:short]",
	["target:last"] = "[target:short]",
	["level:smart"] = "[smartlevel]",
	["abs:shortvalue"] = "[absorbs]",
	["absorbs:shortvalue"] = "[absorbs]",
	["status:text"] = "[status]",
	["classification:icon"] = "[shortclassification]",
	["guild:name"] = "[guild]",
	["pvp:title"] = "[pvp]",
}

local VALID_NP_HEALTH_FORMATS = {
	[""] = true,
	["CURRENT"] = true,
	["CURRENT_MAX"] = true,
	["CURRENT_PERCENT"] = true,
	["CURRENT_MAX_PERCENT"] = true,
	["PERCENT"] = true,
	["DEFICIT"] = true,
}

local FONT_KEYS = { font = true, dmgfont = true, namefont = true, combatFont = true, countFont = true, timeFont = true }
local STATUSBAR_KEYS = { statusbar = true, normTex = true, glossTex = true }

local CUSTOM_TEXT_SCHEMA = {
	text_format = "",
	size = 12,
	font = "PT Sans Narrow",
	xOffset = 0,
	yOffset = 0,
	justifyH = "CENTER",
	fontOutline = "OUTLINE",
	attachTextTo = "Health",
	enable = true,
}

local function GetTagMethods()
	local oUF = E.oUF or _G.ElvUF
	return oUF and oUF.Tags and oUF.Tags.Methods
end

local function IsRegisteredTag(tagName)
	local methods = GetTagMethods()
	if not methods then return true end
	return methods[tagName] ~= nil
end

local function FormatTagWithAffixes(prefix, coreTag, suffix, colorTag)
	if not coreTag or coreTag == "" or not IsRegisteredTag(coreTag) then
		return ""
	end
	if prefix ~= "" or suffix ~= "" then
		local p = (prefix ~= "") and (prefix .. ">") or ""
		local s = (suffix ~= "") and ("<" .. suffix) or ""
		return "[" .. p .. coreTag .. s .. "]"
	end
	if colorTag and IsRegisteredTag(colorTag) then
		return "[" .. colorTag .. "][" .. coreTag .. "]"
	end
	return "[" .. coreTag .. "]"
end

local function TranslateUnknownTagCore(core, prefix, suffix)
	-- 1. Already a native registered tag in Prime 3.3.5a
	if IsRegisteredTag(core) then
		return FormatTagWithAffixes(prefix, core, suffix)
	end

	-- 2. Exact Retail alias match
	local exact = EXACT_TAG_ALIASES[core]
	if exact then
		local single = match(exact, "^%[([^%]]+)%]$")
		if single then
			return FormatTagWithAffixes(prefix, single, suffix)
		end
		return exact
	end

	-- 3. Strip plugin namespace prefix (e.g. luckyone:health:percent -> health:percent)
	local stripped = match(core, "^[^:]+:(.+)$")
	if stripped then
		if IsRegisteredTag(stripped) then
			return FormatTagWithAffixes(prefix, stripped, suffix)
		end
		local exactStripped = EXACT_TAG_ALIASES[stripped]
		if exactStripped then
			local single = match(exactStripped, "^%[([^%]]+)%]$")
			if single then
				return FormatTagWithAffixes(prefix, single, suffix)
			end
			return exactStripped
		end
	end

	-- 4. Semantic heuristic mapping for plugin/Retail tags (LuckyoneUI, ToxiUI, WindTools, Naowh, etc.)
	local lc = lower(core)
	local wantsNoColor = match(lc, "nocolor") ~= nil
	local wantsColor = (not wantsNoColor) and (match(lc, "classcolor") ~= nil or match(lc, "color") ~= nil)

	-- Target name tags (e.g. luckyone:target:last-classcolor)
	if match(lc, "target") and not match(lc, "health") and not match(lc, "power") and not match(lc, "mana") and not match(lc, "percent") then
		local tTag = "target:short"
		if match(lc, "veryshort") then
			tTag = "target:veryshort"
		elseif match(lc, "long") then
			tTag = "target:long"
		elseif match(lc, "medium") then
			tTag = "target:medium"
		end
		local cTag = wantsColor and (IsRegisteredTag("targetnamecolor") and "targetnamecolor" or "namecolor") or nil
		return FormatTagWithAffixes(prefix, tTag, suffix, cTag)
	end

	-- Pet name tags (e.g. luckyone:pet:name-and-happiness)
	if match(lc, "pet") and match(lc, "name") then
		local cTag = (not wantsNoColor) and "namecolor" or nil
		return FormatTagWithAffixes(prefix, "name:short", suffix, cTag)
	end

	-- Unit name tags (e.g. luckyone:name:last-classcolor, luckyone:name:veryshort-classcolor)
	if match(lc, "name") and not match(lc, "health") and not match(lc, "deficit") then
		local nTag = "name:medium"
		if match(lc, "veryshort") then
			nTag = "name:veryshort"
		elseif match(lc, "short") or match(lc, "last") or match(lc, "abbrev") then
			nTag = "name:short"
		elseif match(lc, "long") then
			nTag = "name:long"
		end
		local cTag = wantsColor and "namecolor" or nil
		return FormatTagWithAffixes(prefix, nTag, suffix, cTag)
	end

	-- Mana / healer mana tags (e.g. luckyone:healermana:percent)
	if match(lc, "mana") then
		local mTag = "mana:current"
		if match(lc, "current") and match(lc, "percent") then
			mTag = "mana:current-percent"
		elseif match(lc, "percent") then
			mTag = "mana:percent"
		elseif match(lc, "max") then
			mTag = "mana:max"
		end
		return FormatTagWithAffixes(prefix, mTag, suffix)
	end

	-- Power tags (e.g. luckyone:power:percent-color)
	if match(lc, "power") then
		local pTag = "power:current"
		if match(lc, "deficit") then
			pTag = "power:deficit"
		elseif match(lc, "current") and match(lc, "max") and match(lc, "percent") then
			pTag = "power:current-max-percent"
		elseif match(lc, "current") and match(lc, "percent") then
			pTag = "power:current-percent"
		elseif match(lc, "current") and match(lc, "max") then
			pTag = "power:current-max"
		elseif match(lc, "percent") then
			pTag = "power:percent"
		elseif match(lc, "max") then
			pTag = "power:max"
		end
		local cTag = wantsColor and "powercolor" or nil
		return FormatTagWithAffixes(prefix, pTag, suffix, cTag)
	end

	-- Health tags (e.g. luckyone:health:percent)
	if match(lc, "health") or match(lc, "curhp") or match(lc, "perhp") then
		local hTag = "health:current"
		if match(lc, "deficit") then
			hTag = "health:deficit"
		elseif match(lc, "current") and match(lc, "max") and match(lc, "percent") then
			hTag = "health:current-max-percent"
		elseif match(lc, "current") and match(lc, "percent") then
			hTag = "health:current-percent"
		elseif match(lc, "current") and match(lc, "max") then
			hTag = "health:current-max"
		elseif match(lc, "percent") or match(lc, "perhp") then
			hTag = "health:percent"
		elseif match(lc, "max") then
			hTag = "health:max"
		end
		local cTag = wantsColor and "healthcolor" or nil
		return FormatTagWithAffixes(prefix, hTag, suffix, cTag)
	end

	-- Level tags (e.g. luckyone:level)
	if match(lc, "level") or match(lc, "lvl") then
		local lTag = match(lc, "smart") and "smartlevel" or "level"
		local cTag = wantsColor and "difficultycolor" or nil
		return FormatTagWithAffixes(prefix, lTag, suffix, cTag)
	end

	-- Group / Class / Status / Absorb / Guild
	if match(lc, "group") then
		return FormatTagWithAffixes(prefix, "group", suffix)
	elseif match(lc, "classcolor") then
		return FormatTagWithAffixes(prefix, "namecolor", suffix)
	elseif match(lc, "spec") then
		return FormatTagWithAffixes(prefix, "specialization", suffix)
	elseif match(lc, "class") then
		return FormatTagWithAffixes(prefix, "smartclass", suffix)
	elseif match(lc, "absorb") then
		return FormatTagWithAffixes(prefix, "absorbs", suffix)
	elseif match(lc, "afk") then
		return FormatTagWithAffixes(prefix, "afk", suffix)
	elseif match(lc, "status") then
		return FormatTagWithAffixes(prefix, "status", suffix)
	elseif match(lc, "guild") then
		return FormatTagWithAffixes(prefix, "guild", suffix)
	end

	-- Unknown plugin-only tag with no 3.3.5a equivalent -> strip cleanly so raw [tag] never appears on screen
	return ""
end

local function AdaptTagString(str)
	if type(str) ~= "string" or str == "" then return str end

	local result = gsub(str, "%[([^%]]+)%]", function(inner)
		local prefix, core, suffix = "", inner, ""
		local p, rest = match(inner, "^(.-)>(.+)$")
		if p then
			prefix, core = p, rest
		end
		local c, s = match(core, "^([^<]+)<(.*)$")
		if c then
			core, suffix = c, s
		end

		-- Normalize double-escaped color codes (||c -> |c, ||r -> |r) inside affixes
		if prefix ~= "" then
			prefix = gsub(prefix, "||([cr])", "|%1")
		end
		if suffix ~= "" then
			suffix = gsub(suffix, "||([cr])", "|%1")
		end

		return TranslateUnknownTagCore(core, prefix, suffix)
	end)

	-- Clean up trailing/leading spaces or orphan color resets left behind if a tag was stripped
	result = gsub(result, "%s%s+", " ")
	result = gsub(result, "^%s+", "")
	result = gsub(result, "%s+$", "")
	if result == "|r" or result == "-" or result == "•" then
		result = ""
	end
	return result
end

local function CleanRetailVisibility(vis, fallback)
	if type(vis) ~= "string" then return vis end
	-- Strip Retail-only macro conditionals that break actionbars in 3.3.5a
	vis = gsub(vis, "%[petbattle%]%s*hide%s*;%s*", "")
	vis = gsub(vis, "%[overridebar%]%s*hide%s*;%s*", "")
	vis = gsub(vis, "%[possessbar%]%s*hide%s*;%s*", "")
	vis = gsub(vis, "%[extrabar%]%s*hide%s*;%s*", "")
	vis = gsub(vis, "%[shapeshift%]%s*hide%s*;%s*", "")
	vis = gsub(vis, "petbattle,", "")
	vis = gsub(vis, ",petbattle", "")
	vis = gsub(vis, "overridebar,", "")
	vis = gsub(vis, ",overridebar", "")
	vis = gsub(vis, "possessbar,", "")
	vis = gsub(vis, ",possessbar", "")
	vis = gsub(vis, "canexitvehicle,", "")
	vis = gsub(vis, ",canexitvehicle", "")
	vis = gsub(vis, "%[%s*%]", "")
	vis = gsub(vis, "^%s*;%s*", "")
	vis = gsub(vis, "^%s+", "")
	vis = gsub(vis, "%s+$", "")
	if vis == "" and type(fallback) == "string" then
		return fallback
	end
	return vis
end

local function ValidateMediaValue(key, val)
	if type(val) ~= "string" or not LSM then return val end
	if FONT_KEYS[key] then
		if not LSM:IsValid("font", val) then
			return (P.general and P.general.font) or "Expressway"
		end
	elseif STATUSBAR_KEYS[key] then
		if not LSM:IsValid("statusbar", val) then
			return "ElvUI Norm"
		end
	end
	return val
end

local function SanitizeCustomTexts(src)
	if type(src) ~= "table" then return nil end
	local out = {}
	local hasAny = false
	for name, entry in pairs(src) do
		if type(name) == "string" and type(entry) == "table" then
			local clean = {}
			for k, defVal in pairs(CUSTOM_TEXT_SCHEMA) do
				local v = entry[k]
				if v ~= nil and type(v) == type(defVal) then
					if k == "text_format" then
						v = AdaptTagString(v)
					elseif FONT_KEYS[k] then
						v = ValidateMediaValue(k, v)
					end
					clean[k] = v
				end
			end
			if clean.xOffset == nil then clean.xOffset = 0 end
			if clean.yOffset == nil then clean.yOffset = 0 end
			if clean.text_format == "" then
				clean.enable = false
			end
			if next(clean) then
				out[name] = clean
				hasAny = true
			end
		end
	end
	return hasAny and out or nil
end

local function SanitizeAgainstSchema(src, schema, keyName)
	if type(src) ~= "table" or type(schema) ~= "table" then return nil end

	local out = {}
	local hasAny = false

	for k, v in pairs(src) do
		if k == "customTexts" and type(v) == "table" then
			local ct = SanitizeCustomTexts(v)
			if ct then
				out.customTexts = ct
				hasAny = true
			end
		else
			local defVal = schema[k]
			-- Support ExtraActionBars (bar7..bar10) using bar1 schema when present in E.DF.profile
			if defVal == nil and keyName == "actionbar" and type(k) == "string" and match(k, "^bar[789]$") or (defVal == nil and keyName == "actionbar" and k == "bar10") then
				defVal = schema.bar1
			end

			if defVal ~= nil and type(v) == type(defVal) then
				if type(v) == "table" then
					if k == "movers" then
						-- Handled separately in AdaptRetailProfile
					elseif k == "filters" and keyName == "nameplates" then
						-- Only keep safe filter enable flags for filters that actually exist in Prime's global filters
						local knownFilters = (E.global and E.global.nameplates and E.global.nameplates.filters)
							or (G.nameplates and G.nameplates.filters)
						local nf = {}
						local nfAny = false
						for fname, fval in pairs(v) do
							if type(fname) == "string" and (not knownFilters or knownFilters[fname]) and type(fval) == "table" and type(fval.triggers) == "table" and type(fval.triggers.enable) == "boolean" then
								nf[fname] = { triggers = { enable = fval.triggers.enable } }
								nfAny = true
							end
						end
						if nfAny then
							out[k] = nf
							hasAny = true
						end
					elseif next(defVal) == nil then
						-- Empty schema table (e.g., color/user map) -> copy only primitive/flat values safely
						local sub = {}
						local subAny = false
						for sk, sv in pairs(v) do
							if type(sv) ~= "table" then
								sub[sk] = sv
								subAny = true
							end
						end
						if subAny then
							out[k] = sub
							hasAny = true
						end
					else
						local sub = SanitizeAgainstSchema(v, defVal, k)
						if sub then
							out[k] = sub
							hasAny = true
						end
					end
				else
					if type(v) == "string" then
						v = ValidateMediaValue(k, v)
						if k == "text_format" then
							v = AdaptTagString(v)
						elseif k == "visibility" then
							v = CleanRetailVisibility(v, defVal)
						end
					end
					out[k] = v
					hasAny = true
				end
			end
		end
	end

	return hasAny and out or nil
end

local function NormalizeRetailDataTextName(name)
	if type(name) ~= "string" then return nil end
	if name == "" then return "" end
	local DT = E:GetModule("DataTexts", true)
	if DT and DT.RegisteredDataTexts then
		if DT.RegisteredDataTexts[name] then
			return name
		end
		return ""
	end
	return name
end

local function AdaptRetailMovers(srcMovers)
	if type(srcMovers) ~= "table" then return nil end

	local parsed = {}
	local hasAny = false

	-- First pass: collect valid 3.3.5a movers and analyze source virtual canvas dimensions
	local maxLeftX, maxRightX, maxCenterX, maxY = 0, 0, 0, 0
	local playerLeftX, targetRightX = nil, nil
	local playerBottomY = nil

	for k, v in pairs(srcMovers) do
		if type(k) == "string" and type(v) == "string" then
			local targetKey = RETAIL_MOVER_MAP[k] or k
			local known = KNOWN_335_MOVERS[targetKey] or (E.CreatedMovers and E.CreatedMovers[targetKey])
			if known and not parsed[targetKey] then
				local norm = gsub(v, "\031", ",")
				local p1, rel, p2, xStr, yStr = split(",", norm)
				local x, y = tonumber(xStr), tonumber(yStr)
				if p1 and p2 and x and y then
					if not rel or rel == "" or rel == "UIParent" then
						rel = "ElvUIParent"
					end
					parsed[targetKey] = { p1 = p1, rel = rel, p2 = p2, x = x, y = y }
					hasAny = true

					if match(p2, "LEFT") then
						if x > maxLeftX then maxLeftX = x end
						if targetKey == "ElvUF_PlayerMover" and x > 0 then playerLeftX = x end
					elseif match(p2, "RIGHT") then
						if -x > maxRightX then maxRightX = -x end
						if targetKey == "ElvUF_TargetMover" and x < 0 then targetRightX = -x end
					else
						if abs(x) > maxCenterX then maxCenterX = abs(x) end
					end

					if abs(y) > maxY then maxY = abs(y) end
					if targetKey == "ElvUF_PlayerMover" and match(p2, "BOTTOM") and y > 0 then
						playerBottomY = y
					end
				end
			end
		end
	end

	if not hasAny then return nil end

	-- Determine current ElvUIParent virtual size and check if source movers exceed it
	local curW = (E.UIParent and E.UIParent:GetWidth()) or 1920
	local curH = (E.UIParent and E.UIParent:GetHeight()) or 1080
	if curW < 640 then curW = 1920 end
	if curH < 480 then curH = 1080 end

	local estW = curW
	local estH = curH

	local needW = max(maxLeftX * 1.25, maxRightX * 1.25, maxCenterX * 2.15)
	if playerLeftX and targetRightX then
		needW = max(needW, playerLeftX + targetRightX + 540)
	elseif maxLeftX > 300 and maxRightX > 300 then
		needW = max(needW, maxLeftX + maxRightX + 360)
	end

	local needH = maxY * 1.08
	if playerBottomY and playerBottomY > curH * 0.50 then
		needH = max(needH, playerBottomY / 0.44)
	end

	if needW > curW * 1.06 then
		estW = (needW > 2050) and 2560 or 1920
		if needW > estW then estW = needW end
	end
	if needH > curH * 1.06 then
		estH = (needH > 1150) and 1440 or 1080
		if needH > estH then estH = needH end
	end

	local scaleX = (estW > curW) and (curW / estW) or 1
	local scaleY = (estH > curH) and (curH / estH) or 1

	local movers = {}
	for key, m in pairs(parsed) do
		local x, y = m.x, m.y

		-- Scale large horizontal offsets when importing from a wider virtual screen (preserve tiny edge margins <= 24px)
		if scaleX < 0.96 and abs(x) > 24 then
			x = floor(x * scaleX + 0.5)
		end

		-- Scale large vertical offsets, while preserving tightly stacked bottom ActionBars (y <= 180)
		local isTightBottomBar = (match(key, "^ElvAB_%d+$") or key == "PetAB") and match(m.p2, "BOTTOM") and abs(y) <= 180
		if scaleY < 0.96 and abs(y) > 24 and not isTightBottomBar then
			y = floor(y * scaleY + 0.5)
		end

		-- Clamp safely inside current ElvUIParent bounds so nothing flies off-screen
		local maxSafeX = floor(curW - 40)
		local maxSafeY = floor(curH - 40)
		if match(m.p2, "LEFT") then
			if x > maxSafeX then x = maxSafeX elseif x < -40 then x = 4 end
		elseif match(m.p2, "RIGHT") then
			if x < -maxSafeX then x = -maxSafeX elseif x > 40 then x = -4 end
		else
			local halfW = floor(curW * 0.48)
			if x > halfW then x = halfW elseif x < -halfW then x = -halfW end
		end

		if match(m.p2, "BOTTOM") then
			if y > maxSafeY then y = maxSafeY elseif y < -20 then y = 4 end
		elseif match(m.p2, "TOP") then
			if y < -maxSafeY then y = -maxSafeY elseif y > 20 then y = -4 end
		else
			local halfH = floor(curH * 0.48)
			if y > halfH then y = halfH elseif y < -halfH then y = -halfH end
		end

		movers[key] = format("%s,%s,%s,%d,%d", m.p1, m.rel, m.p2, x, y)
	end

	-- Preserve WoW Prime custom movers from current profile if present
	local curMovers = E.db and E.db.movers
	if type(curMovers) == "table" then
		for _, primeMover in pairs({ "ElvUF_PrimeSkullMover", "ElvBar_PrimeSkull", "ElvUI_ParagonBarMover" }) do
			if not movers[primeMover] and type(curMovers[primeMover]) == "string" then
				movers[primeMover] = curMovers[primeMover]
			end
		end
	end

	return movers
end

local function AdaptRetailProfile(rawData)
	if type(rawData) ~= "table" then return rawData end

	-- Work on a deep copy so we never mutate caller refs
	local src = E:CopyTable({}, rawData)

	-- 1. ActionBars: fix Retail camelCase (buttonSize/buttonSpacing) -> 3.3.5a lowercase, transparency, paging
	if type(src.actionbar) == "table" then
		local ab = src.actionbar
		if ab.transparent == true then
			if ab.transparentButtons == nil then ab.transparentButtons = true end
			if ab.transparentBackdrops == nil then ab.transparentBackdrops = true end
		end
		for _, barName in pairs({ "bar1", "bar2", "bar3", "bar4", "bar5", "bar6", "bar7", "bar8", "bar9", "bar10", "barPet", "stanceBar", "barTotem" }) do
			local bar = ab[barName]
			if type(bar) == "table" then
				if type(bar.buttonSize) == "number" and bar.buttonsize == nil then
					bar.buttonsize = bar.buttonSize
				end
				if type(bar.buttonSpacing) == "number" and bar.buttonspacing == nil then
					bar.buttonspacing = bar.buttonSpacing
				end
				-- Drop Retail class paging (Dragonriding/Evoker/Monk/DH conditionals) to preserve 3.3.5a paging
				bar.paging = nil
			end
		end
		-- Promote per-bar bar1 macrotext/positions to global 3.3.5a actionbar settings if not set at top level
		if type(ab.bar1) == "table" then
			if ab.macrotext == nil and type(ab.bar1.macrotext) == "boolean" then
				ab.macrotext = ab.bar1.macrotext
			end
			if ab.hotkeyTextPosition == nil and type(ab.bar1.hotkeyTextPosition) == "string" then
				ab.hotkeyTextPosition = ab.bar1.hotkeyTextPosition
			end
			if ab.countTextPosition == nil and type(ab.bar1.countTextPosition) == "string" then
				ab.countTextPosition = ab.bar1.countTextPosition
			end
		end
	end

	-- 2. Auras: fix Retail countFontSize -> countFontsize and promote aura fonts/fadeThreshold
	if type(src.auras) == "table" then
		local au = src.auras
		for _, subName in pairs({ "buffs", "debuffs" }) do
			local sub = au[subName]
			if type(sub) == "table" then
				if type(sub.countFontSize) == "number" and sub.countFontsize == nil then
					sub.countFontsize = sub.countFontSize
				end
				if au.font == nil and type(sub.timeFont) == "string" then
					au.font = sub.timeFont
				elseif au.font == nil and type(sub.countFont) == "string" then
					au.font = sub.countFont
				end
				if au.fontOutline == nil and type(sub.timeFontOutline) == "string" then
					au.fontOutline = sub.timeFontOutline
				elseif au.fontOutline == nil and type(sub.countFontOutline) == "string" then
					au.fontOutline = sub.countFontOutline
				end
				if au.fadeThreshold == nil and type(sub.fadeThreshold) == "number" then
					au.fadeThreshold = sub.fadeThreshold
				end
			end
		end
	end

	-- 3. Chat: normalize Retail editBoxPosition values to 3.3.5a equivalents
	if type(src.chat) == "table" then
		local ch = src.chat
		if ch.editBoxPosition == "ABOVE_CHAT_INSIDE" then
			ch.editBoxPosition = "ABOVE_CHAT"
		elseif ch.editBoxPosition == "BELOW_CHAT_INSIDE" then
			ch.editBoxPosition = "BELOW_CHAT"
		end
	end

	-- 4. DataTexts: map Retail indexed panel slots [1]/[2]/[3] & enable flags to 3.3.5a layout
	if type(src.datatexts) == "table" and type(src.datatexts.panels) == "table" then
		local dt = src.datatexts
		local panels = dt.panels

		local function MapChatPanel(panelKey, enableKey)
			local p = panels[panelKey]
			if type(p) ~= "table" then return end
			if type(p.enable) == "boolean" and dt[enableKey] == nil then
				dt[enableKey] = p.enable
			end
			if type(p.panelTransparency) == "boolean" and dt.panelTransparency == nil then
				dt.panelTransparency = p.panelTransparency
			end
			if p[1] ~= nil and p.left == nil then p.left = NormalizeRetailDataTextName(p[1]) end
			if p[2] ~= nil and p.middle == nil then p.middle = NormalizeRetailDataTextName(p[2]) end
			if p[3] ~= nil and p.right == nil then p.right = NormalizeRetailDataTextName(p[3]) end
		end

		MapChatPanel("LeftChatDataPanel", "leftChatPanel")
		MapChatPanel("RightChatDataPanel", "rightChatPanel")

		if type(panels.MinimapPanel) == "table" then
			local mp = panels.MinimapPanel
			if type(mp.enable) == "boolean" and dt.minimapPanels == nil then
				dt.minimapPanels = mp.enable
			end
			if mp[1] ~= nil and panels.LeftMiniPanel == nil then
				panels.LeftMiniPanel = NormalizeRetailDataTextName(mp[1])
			end
			if mp[2] ~= nil and panels.RightMiniPanel == nil then
				panels.RightMiniPanel = NormalizeRetailDataTextName(mp[2])
			end
		end
	end

	-- 5. General: map Retail objectiveFrame* -> 3.3.5a watchFrame*
	if type(src.general) == "table" then
		local gen = src.general
		if type(gen.objectiveFrameHeight) == "number" and gen.watchFrameHeight == nil then
			gen.watchFrameHeight = gen.objectiveFrameHeight
		end
		if type(gen.objectiveFrameAutoHide) == "boolean" and gen.watchFrameAutoHide == nil then
			gen.watchFrameAutoHide = gen.objectiveFrameAutoHide
		end
	end

	-- 6. Tooltip: convert Retail itemCount table {bags=bool, bank=bool} to 3.3.5a string enum
	if type(src.tooltip) == "table" and type(src.tooltip.itemCount) == "table" then
		local ic = src.tooltip.itemCount
		local bags = (ic.bags ~= false)
		local bank = (ic.bank == true)
		if bags and bank then
			src.tooltip.itemCount = "BOTH"
		elseif bags then
			src.tooltip.itemCount = "BAGS_ONLY"
		elseif bank then
			src.tooltip.itemCount = "BANK_ONLY"
		else
			src.tooltip.itemCount = "NONE"
		end
	end

	-- 7. UnitFrames: map Retail raid1 -> raid, raid3 -> raid40
	if type(src.unitframe) == "table" and type(src.unitframe.units) == "table" then
		local units = src.unitframe.units
		if type(units.raid1) == "table" and type(units.raid) ~= "table" then
			units.raid = units.raid1
		elseif type(units.raid2) == "table" and type(units.raid) ~= "table" then
			units.raid = units.raid2
		end
		if type(units.raid3) == "table" and type(units.raid40) ~= "table" then
			units.raid40 = units.raid3
		end
	end

	-- 8. NamePlates: adapt Retail unit fields to Prime 3.3.5a equivalents
	if type(src.nameplates) == "table" and type(src.nameplates.units) == "table" then
		for _, unitType in pairs({ "ENEMY_NPC", "ENEMY_PLAYER", "FRIENDLY_NPC", "FRIENDLY_PLAYER" }) do
			local u = src.nameplates.units[unitType]
			if type(u) == "table" then
				if type(u.raidTargetIndicator) == "table" and type(u.raidIcon) ~= "table" then
					u.raidIcon = u.raidTargetIndicator
				end
				if type(u.health) == "table" and type(u.health.text) == "table" and type(u.health.text.format) == "string" then
					local fmt = u.health.text.format
					if not VALID_NP_HEALTH_FORMATS[fmt] then
						local hasPer = match(fmt, "percent") or match(fmt, "perhp")
						local hasCur = match(fmt, "current") or match(fmt, "curhp")
						local hasMax = match(fmt, "max")
						local hasDef = match(fmt, "deficit")
						if hasDef then
							u.health.text.format = "DEFICIT"
						elseif hasCur and hasMax and hasPer then
							u.health.text.format = "CURRENT_MAX_PERCENT"
						elseif hasCur and hasMax then
							u.health.text.format = "CURRENT_MAX"
						elseif hasCur and hasPer then
							u.health.text.format = "CURRENT_PERCENT"
						elseif hasPer then
							u.health.text.format = "PERCENT"
						elseif hasCur then
							u.health.text.format = "CURRENT"
						else
							u.health.text.format = ""
						end
					end
				end
			end
		end
	end

	-- 9. Schema-sanitize the entire profile against Prime's default profile P
	local clean = SanitizeAgainstSchema(src, P, "profile") or {}

	-- 10. Post-sanitize UnitFrames CustomTexts safety pass:
	-- In 3.3.5a GetObjectAnchorPoint falls back to frame.Health when Power/InfoPanel is hidden,
	-- which would dump disabled Power customTexts dead-center on top of Health!
	if type(clean.unitframe) == "table" and type(clean.unitframe.units) == "table" then
		for unitName, u in pairs(clean.unitframe.units) do
			if type(u) == "table" and type(u.customTexts) == "table" then
				local pUnit = P.unitframe and P.unitframe.units and P.unitframe.units[unitName]
				local powerEnabled = true
				if type(u.power) == "table" and u.power.enable ~= nil then
					powerEnabled = u.power.enable
				elseif type(pUnit) == "table" and type(pUnit.power) == "table" and pUnit.power.enable ~= nil then
					powerEnabled = pUnit.power.enable
				end

				local infoEnabled = false
				if type(u.infoPanel) == "table" and u.infoPanel.enable ~= nil then
					infoEnabled = u.infoPanel.enable
				elseif type(pUnit) == "table" and type(pUnit.infoPanel) == "table" and pUnit.infoPanel.enable ~= nil then
					infoEnabled = pUnit.infoPanel.enable
				end

				for _, ct in pairs(u.customTexts) do
					if type(ct) == "table" then
						if ct.attachTextTo == "Power" and not powerEnabled then
							ct.enable = false
						elseif ct.attachTextTo == "InfoPanel" and not infoEnabled then
							ct.enable = false
						end
					end
				end
			end
		end
	end

	-- 11. Adapt, resolution-normalize & clamp Movers safely
	local adaptedMovers = AdaptRetailMovers(src.movers)
	if adaptedMovers then
		clean.movers = adaptedMovers
	end

	return clean
end

local function ExtractExportMetadata(str)
	if type(str) ~= "string" then return nil end

	-- Standard ::type::key suffix
	local data, pType, pKey = match(str, "^(.+)::([^:]-)::(.-)$")
	if pType and VALID_PROFILE_TYPES[pType] then
		return data, pType, pKey
	end

	-- ::type suffix (no key, e.g. private/global/filters)
	local data2, pType2 = match(str, "^(.+)::([^:]-)$")
	if pType2 and VALID_PROFILE_TYPES[pType2] then
		return data2, pType2, nil
	end

	return nil
end

local function AutoDetectProfileType(tbl)
	if type(tbl) ~= "table" then return "profile", "Wago Import" end
	if tbl.unitframe and tbl.unitframe.filters and not tbl.movers and not tbl.actionbar and not tbl.general then
		return "filters", nil
	end
	if tbl.nameplates and tbl.nameplates.filters and not tbl.movers and not tbl.actionbar and not tbl.general and not tbl.unitframe then
		return "styleFilters", nil
	end
	return "profile", "Wago Import"
end

function D:GetImportStringType(dataString)
	if type(dataString) ~= "string" then return "" end
	local trimmed = gsub(dataString, "^%s+", "")
	if match(trimmed, "^!E2!") then
		return "DeflateCBOR"
	elseif match(trimmed, "^!E1!") then
		return "Deflate"
	elseif sub(trimmed, 1, 1) == "{" then
		return "Table"
	elseif LibBase64:IsBase64(trimmed) then
		return "Base64"
	end
	return ""
end

function D:Decode(dataString)
	if type(dataString) ~= "string" then return end
	dataString = gsub(gsub(dataString, "^%s+", ""), "%s+$", "")

	local profileInfo, profileType, profileKey, profileData
	local stringType = self:GetImportStringType(dataString)
	local isRetailFormat = false

	if stringType == "DeflateCBOR" then
		-- Retail ElvUI v16+ (!E2!): Base64 -> Raw Deflate -> CBOR (with optional ::type::key suffix)
		if not LibDeflate then
			E:Print("Error: LibDeflate library is not loaded.")
			return
		end

		local payload = sub(dataString, 5)
		local okB64, decodedData = pcall(LibBase64.Decode, LibBase64, payload)
		if not okB64 or not decodedData then
			E:Print("Error decoding !E2! Base64 data.")
			return
		end

		local decompressed = LibDeflate:DecompressDeflate(decodedData)
		if not decompressed then
			decompressed = LibDeflate:DecompressZlib(decodedData)
		end
		if not decompressed then
			E:Print("Error decompressing !E2! profile data.")
			return
		end

		local cborPart, metaType, metaKey = ExtractExportMetadata(decompressed)
		local okCBOR, parsed = pcall(DecodeCBOR, cborPart or decompressed)
		if not okCBOR or type(parsed) ~= "table" then
			E:Print("Error deserializing !E2! CBOR data:", parsed or "invalid table")
			return
		end

		profileData = parsed
		if metaType then
			profileType, profileKey = metaType, metaKey
		else
			profileType, profileKey = AutoDetectProfileType(profileData)
		end
		if profileType == "profile" and (not profileKey or profileKey == "") then
			profileKey = "Wago Import"
		end
		isRetailFormat = true

	elseif stringType == "Deflate" then
		-- Retail ElvUI v11-v15 / Classic (!E1!): LibDeflate:DecodeForPrint -> DecompressDeflate -> AceSerializer
		if not LibDeflate then
			E:Print("Error: LibDeflate library is not loaded.")
			return
		end

		local payload = sub(dataString, 5)
		local decodedData = LibDeflate:DecodeForPrint(payload)
		if not decodedData then
			E:Print("Error decoding !E1! data.")
			return
		end

		local decompressed = LibDeflate:DecompressDeflate(decodedData)
		if not decompressed then
			E:Print("Error decompressing !E1! profile data.")
			return
		end

		local serializedData, success
		serializedData, profileInfo = E:SplitString(decompressed, "^^::")
		if profileInfo then
			serializedData = format("%s%s", serializedData, "^^")
			profileType, profileKey = E:SplitString(profileInfo, "::")
		else
			local metaData, metaType, metaKey = ExtractExportMetadata(decompressed)
			if metaData then
				serializedData, profileType, profileKey = metaData, metaType, metaKey
			else
				serializedData = decompressed
			end
		end

		success, profileData = D:Deserialize(serializedData)
		if not success or type(profileData) ~= "table" then
			E:Print("Error deserializing !E1! data:", profileData)
			return
		end

		if not profileType or not VALID_PROFILE_TYPES[profileType] then
			profileType, profileKey = AutoDetectProfileType(profileData)
		end
		if profileType == "profile" and (not profileKey or profileKey == "") then
			profileKey = "Wago Import"
		end
		isRetailFormat = true

	elseif stringType == "Base64" then
		local okB64, decodedData = pcall(LibBase64.Decode, LibBase64, dataString)
		if not okB64 or not decodedData then
			E:Print("Error decoding Base64 data.")
			return
		end

		local decompressedData, decompressedMessage = LibCompress:Decompress(decodedData)
		if not decompressedData then
			E:Print("Error decompressing data:", decompressedMessage)
			return
		end

		local serializedData, success
		serializedData, profileInfo = E:SplitString(decompressedData, "^^::") -- "^^" indicates the end of the AceSerializer string

		if not profileInfo then
			E:Print("Error importing profile. String is invalid or corrupted!")
			return
		end

		serializedData = format("%s%s", serializedData, "^^") --Add back the AceSerializer terminator
		profileType, profileKey = E:SplitString(profileInfo, "::")
		success, profileData = D:Deserialize(serializedData)

		if not success then
			E:Print("Error deserializing:", profileData)
			return
		end
	elseif stringType == "Table" then
		local profileDataAsString
		profileDataAsString, profileInfo = E:SplitString(dataString, "}::") -- "}::" indicates the end of the table

		if not profileInfo then
			E:Print("Error extracting profile info. Invalid import string!")
			return
		end

		if not profileDataAsString then
			E:Print("Error extracting profile data. Invalid import string!")
			return
		end

		profileDataAsString = format("%s%s", profileDataAsString, "}") --Add back the missing "}"
		profileDataAsString = gsub(profileDataAsString, "\124\124", "\124") --Remove escape pipe characters
		profileType, profileKey = E:SplitString(profileInfo, "::")

		local func, err = loadstring(format("%s %s", "return", profileDataAsString))

		if func then
			setfenv(func, {}) -- execute code in an empty environment
			local success, res = pcall(func)

			if success then
				profileData = res
			else
				err = res
			end
		end

		if err then
			E:Print("Error converting lua string to table:", err)
			return
		end
	end

	-- Automatically adapt Retail / Wago profiles safely for WoW Prime 3.3.5a
	local wasRetail = false
	if profileData and type(profileData) == "table" and profileType == "profile" then
		local looksRetail = isRetailFormat
			or profileData.convertPages ~= nil
			or profileData.WT ~= nil
			or (type(profileData.unitframe) == "table" and type(profileData.unitframe.units) == "table" and profileData.unitframe.units.raid1 ~= nil)
		if looksRetail then
			profileData = AdaptRetailProfile(profileData)
			wasRetail = true
		end
	end

	return profileType, profileKey, profileData, wasRetail
end

local function SetImportedProfile(profileType, profileKey, profileData, force, requireReload)
	D.profileType = nil
	D.profileKey = nil
	D.profileData = nil
	D.requireReload = nil

	if profileType == "profile" then
		profileData = E:FilterTableFromBlacklist(profileData, blacklistedKeys.profile) --Remove unwanted options from import
		if not ElvDB.profiles[profileKey] or force then
			if force and E.data.keys.profile == profileKey then
				--Overwriting an active profile doesn't update when calling SetProfile
				--So make it look like we use a different profile
				local tempKey = profileKey.."_Temp"
				E.data.keys.profile = tempKey
			end
			ElvDB.profiles[profileKey] = profileData
			--Calling SetProfile will now update all settings correctly
			E.data:SetProfile(profileKey)
			if requireReload then
				E:StaticPopup_Show("IMPORT_RL")
			end
		else
			D.profileType = profileType
			D.profileKey = profileKey
			D.profileData = profileData
			D.requireReload = requireReload
			E:StaticPopup_Show("IMPORT_PROFILE_EXISTS")

			return
		end
	elseif profileType == "private" then
		profileData = E:FilterTableFromBlacklist(profileData, blacklistedKeys.private) --Remove unwanted options from import
		local pfKey = ElvPrivateDB.profileKeys[E.myname.." - "..E.myrealm]
		ElvPrivateDB.profiles[pfKey] = profileData
		E:StaticPopup_Show("IMPORT_RL")
	elseif profileType == "global" then
		profileData = E:FilterTableFromBlacklist(profileData, blacklistedKeys.global) --Remove unwanted options from import
		E:CopyTable(ElvDB.global, profileData)
		E:StaticPopup_Show("IMPORT_RL")
	elseif profileType == "filters" then
		E:CopyTable(ElvDB.global.unitframe, profileData.unitframe)
	elseif profileType == "styleFilters" then
		E:CopyTable(ElvDB.global.nameplates, profileData.nameplates)
	end

	--Update all ElvUI modules
	E:UpdateAll(true)
end

function D:ExportProfile(profileType, exportFormat)
	if not profileType or not exportFormat then
		E:Print("Bad argument to 'ExportProfile' (string expected)")
		return
	end

	local profileKey, profileExport = GetProfileExport(profileType, exportFormat)

	return profileKey, profileExport
end

function D:ImportProfile(dataString)
	local profileType, profileKey, profileData, wasRetail = self:Decode(dataString)

	if not profileData or type(profileData) ~= "table" then
		E:Print("Error: something went wrong when converting string to table!")
		return
	end

	if profileType and ((profileType == "profile" and profileKey) or profileType ~= "profile") then
		SetImportedProfile(profileType, profileKey, profileData, nil, wasRetail)
	end

	return true
end

E.PopupDialogs.DISTRIBUTOR_SUCCESS = {
	text = L["Your profile was successfully recieved by the player."],
	whileDead = 1,
	hideOnEscape = 1,
	button1 = OKAY
}

E.PopupDialogs.DISTRIBUTOR_WAITING = {
	text = L["Profile request sent. Waiting for response from player."],
	whileDead = 1,
	hideOnEscape = 1,
	timeout = 35
}

E.PopupDialogs.DISTRIBUTOR_REQUEST_DENIED = {
	text = L["Request was denied by user."],
	whileDead = 1,
	hideOnEscape = 1,
	button1 = OKAY
}

E.PopupDialogs.DISTRIBUTOR_FAILED = {
	text = L["Lord! It's a miracle! The download up and vanished like a fart in the wind! Try Again!"],
	whileDead = 1,
	hideOnEscape = 1,
	button1 = OKAY
}

E.PopupDialogs.DISTRIBUTOR_RESPONSE = {}
E.PopupDialogs.DISTRIBUTOR_CONFIRM = {}

E.PopupDialogs.IMPORT_PROFILE_EXISTS = {
	text = L["The profile you tried to import already exists. Choose a new name or accept to overwrite the existing profile."],
	button1 = ACCEPT,
	button2 = CANCEL,
	hasEditBox = 1,
	editBoxWidth = 350,
	maxLetters = 127,
	OnAccept = function(self)
		local profileType = D.profileType
		local profileKey = self.editBox:GetText()
		local profileData = D.profileData
		local requireReload = D.requireReload
		SetImportedProfile(profileType, profileKey, profileData, true, requireReload)
	end,
	EditBoxOnTextChanged = function(self)
		if self:GetText() == "" then
			self:GetParent().button1:Disable()
		else
			self:GetParent().button1:Enable()
		end
	end,
	OnShow = function(self) self.editBox:SetText(D.profileKey) self.editBox:SetFocus() end,
	whileDead = 1,
	hideOnEscape = true,
	preferredIndex = 3
}

E.PopupDialogs.IMPORT_RL = {
	text = L["You have imported settings which may require a UI reload to take effect. Reload now?"],
	button1 = ACCEPT,
	button2 = CANCEL,
	OnAccept = ReloadUI,
	whileDead = 1,
	hideOnEscape = false,
	preferredIndex = 3
}

local function InitializeCallback()
	D:Initialize()
end

E:RegisterModule(D:GetName(), InitializeCallback)