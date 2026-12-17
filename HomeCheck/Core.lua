HomeCheck = CreateFrame("Frame")
local L = LibStub("AceLocale-3.0"):GetLocale("HomeCheck")

HomeCheck.LibGroupTalents = LibStub("LibGroupTalents-1.0")
HomeCheck.LibSharedMedia = LibStub("LibSharedMedia-3.0")
HomeCheck.LibRangeCheck = LibStub("LibRangeCheck-2.0")
HomeCheck.LibTalentQuery = LibStub("LibTalentQuery-1.0")

LibStub("AceTimer-3.0"):Embed(HomeCheck)
LibStub("AceComm-3.0"):Embed(HomeCheck)
LibStub("AceSerializer-3.0"):Embed(HomeCheck)
LibStub("AceConsole-3.0"):Embed(HomeCheck)

HomeCheck.groups = {}
HomeCheck.activeCooldownFrames = {}
HomeCheck.classSpellCache = {}
HomeCheck.localizedSpellNames = {}
HomeCheck.spellInfo = {}
HomeCheck.units = {}
HomeCheck.frameIndex = {}
HomeCheck.trinketSpellIndex = {}
HomeCheck.sharedCDTimer = nil
HomeCheck.unitsTimer = nil
HomeCheck.sortTimer = nil
HomeCheck.pendingSortGroups = {}
HomeCheck.playerName = nil
HomeCheck.db_ver = 7

HomeCheck.comms = {
    oRA = "oRA",
    oRA3 = "oRA3",
    BLT = "BLT Raid Cooldowns",
    CTRA = "CTRA",
    RCD2 = "RaidCooldowns",
    FRCD3 = "FatCooldowns",
    FRCD3S = "FatCooldowns (single report)",
    HomeCheck = "HomeCheck",
}

-- Other prefixes carrying the messages of a comm above, handled as that comm:
-- the FatCooldowns fork by Shekles sends the FatCooldowns formats on its own
local commAliases = {
    FRCD3Shekles20 = "FRCD3",
    FRCD3SShekles20 = "FRCD3S",
}

-- Casts of spells whose cooldown starts when their effect ends, sent only for
-- announcing them. Not one of the comms above, and older versions ignore it.
local CAST_PREFIX = "HCCast"

local playerInRaid = UnitInRaid("player")
local playerInBG = select(2, IsInInstance("player")) == "pvp"
local playerInArena = select(2, IsInInstance("player")) == "arena"
local playerFaction = UnitFactionGroup("player")

local numPartyMembers = GetNumPartyMembers()
local numRaidMembers = GetNumRaidMembers()

local clearedArenaPlayers = {}
local feignDebugState = {}
local feignDeathName

-- Unit tokens of the group members; target, focus and the like duplicate them
local groupUnitTokens = { player = true }
for i = 1, 4 do
    groupUnitTokens["party" .. i] = true
end
for i = 1, 40 do
    groupUnitTokens["raid" .. i] = true
end

local updateRaidRosterCooldown = 2
local updateRaidRosterTimestamp
local updateRaidRosterScheduleTimer

local ReadinessTimestamp = {}
local PreparationTimestamp = {}
local ColdSnapTimestamp = {}

local childSpells = {}
local framePool = {}

local groups = 10

local anchorHandleProportion = 4

local date, floor, GetTime, pairs, select, string, strsplit, table, time, tonumber, tostring, type, unpack = date, floor, GetTime, pairs, select, {
    find = string.find,
    gmatch = string.gmatch,
    match = string.match
}, strsplit, {
    insert = table.insert,
    remove = table.remove,
    wipe = table.wipe
}, time, tonumber, tostring, type, unpack

HomeCheck:RegisterEvent("ADDON_LOADED")

local pendingTalentRefreshes = {}
local talentRefreshTimer
-- Group members' UNIT_INVENTORY_CHANGED fires on trinket swaps and queues an
-- inspection, so the regular inspections are only a safety sweep for swaps
-- that go unseen, such as those made out of visibility range.
local trinketInspectInterval = 180
local readyCheckInspectAge = 10      -- seconds since their last inspection after which a ready check inspects a player
local trinketInspectTimes = {}       -- player -> GetTime() of their next regular inspection
local urgentTrinketInspects = {}     -- player -> GetTime() from which an event-triggered inspection can be queued
local lastTrinketInspects = {}       -- player -> GetTime() of their last completed inspection, by any addon
local urgentTrinketInspectRetry = 10 -- seconds before an event-triggered inspection that did not complete is queued again
local inspectEchoWindow = 5          -- seconds after an inspection during which its own inventory events are ignored
local trinketInspectCursor = 1

-- Group roster cache: rebuilt lazily after roster events so name normalization
-- and unit token lookups don't rescan the raid on every call.
local rosterTokens = {}     -- full name -> unit token ("player" for ourselves)
local rosterFullNames = {}  -- short name -> full name (first match, as before)
local rosterOrder = {}      -- full names in roster order
-- Full name without spaces -> full name. A realm name can carry its spaces in
-- one place and not in another, e.g. in names written by other clients.
local rosterSpacelessNames = {}
local rosterDirty = true
-- While members are still loading (UNKNOWN), retry the rebuild at most this
-- often. Joining a big raid can leave members unresolved for seconds, and a
-- rebuild on every name lookup made each lookup scan the whole raid.
local rosterHasUnknown = false
local rosterRetryAt = 0
local rosterUnknownRetryDelay = 0.5
local rosterScanNames = {}  -- copy of rosterOrder scanned by the units timer

-- The combat log names a pet as the caster of its spells. Pet GUIDs are mapped
-- to their owners from the group's pet units, rescanned after roster changes.
local petOwners = {}         -- pet GUID -> owner's full name
local petOwnersDirty = true
local petOwnersScanTime = 0  -- GetTime() of the last scan
local petRescanInterval = 1  -- seconds between rescans for a pet not in the map
local petRetryDelay = 1      -- seconds before looking again at a pet whose name had not loaded
local petRetryOwners = {}    -- owner -> true while a look at their pet is scheduled

local function rebuildRoster()
    table.wipe(rosterTokens)
    table.wipe(rosterFullNames)
    table.wipe(rosterOrder)
    table.wipe(rosterSpacelessNames)

    local numUnits = GetNumRaidMembers()
    local unitPrefix = "raid"
    if numUnits == 0 then
        numUnits = GetNumPartyMembers()
        unitPrefix = "party"
    end

    local sawUnknown = false
    for i = 1, numUnits do
        local unit = unitPrefix .. i
        local name, realm = UnitName(unit)
        if not name or name == UNKNOWN then
            sawUnknown = true
        else
            local fullName = (realm and realm ~= "") and (name .. "-" .. realm) or name
            if not rosterTokens[fullName] then
                rosterOrder[#rosterOrder + 1] = fullName
            end
            rosterTokens[fullName] = unit
            rosterFullNames[name] = rosterFullNames[name] or fullName
            if realm and realm ~= "" then
                rosterSpacelessNames[(fullName:gsub("%s", ""))] = fullName
            end
        end
    end

    local playerName = UnitName("player")
    if playerName then
        if not rosterTokens[playerName] then
            rosterOrder[#rosterOrder + 1] = playerName
        end
        rosterTokens[playerName] = "player"
        rosterFullNames[playerName] = rosterFullNames[playerName] or playerName
    end

    -- Members still loading show up as UNKNOWN; keep rebuilding until they
    -- resolve, but throttled (see rosterUnknownRetryDelay).
    rosterDirty = false
    rosterHasUnknown = sawUnknown
    rosterRetryAt = GetTime() + rosterUnknownRetryDelay
end

local function getRoster()
    if rosterDirty or (rosterHasUnknown and GetTime() >= rosterRetryAt) then
        rebuildRoster()
    end
    return rosterOrder, rosterTokens, rosterFullNames, rosterSpacelessNames
end

local function trinketListContains(trinketIDs, itemID)
    if not itemID then
        return false
    end

    if type(trinketIDs) == "table" then
        for _, trinketID in ipairs(trinketIDs) do
            if trinketID == itemID then
                return true
            end
        end
        return false
    end

    return trinketIDs == itemID
end

local function getEquippedTrinketItemID(playerUnit, trinketIDs)
    if trinketListContains(trinketIDs, playerUnit.trinket1) then
        return playerUnit.trinket1
    elseif trinketListContains(trinketIDs, playerUnit.trinket2) then
        return playerUnit.trinket2
    end
end

local function getFirstTrinketItemID(trinketIDs)
    if type(trinketIDs) == "table" then
        return trinketIDs[1]
    end
    return trinketIDs
end

-- Refresh a player's cooldown frames shortly, together with the others queued
-- (talent, glyph and pet changes)
local function queuePlayerRefresh(self, playerName)
    pendingTalentRefreshes[playerName] = true
    if talentRefreshTimer then
        return
    end

    talentRefreshTimer = self:ScheduleTimer(function()
        talentRefreshTimer = nil
        local playerNames = pendingTalentRefreshes
        pendingTalentRefreshes = {}

        for queuedPlayerName in pairs(playerNames) do
            self:refreshPlayerCooldowns(queuedPlayerName)
        end
        self:repositionFrames()
    end, 0.05)
end

local function queueTalentRefresh(self, ...)
    local unit = select(3, ...)
    local playerName = unit and self:normalizePlayerName(self:UnitNameWithRealm(unit))
    if not playerName or not self:isPlayerInGroup(playerName) then
        return
    end

    queuePlayerRefresh(self, playerName)
end

function HomeCheck:LibGroupTalents_Update(...)
    queueTalentRefresh(self, ...)
end

function HomeCheck:LibGroupTalents_RoleChange(...)
    queueTalentRefresh(self, ...)
end

function HomeCheck:LibGroupTalents_GlyphUpdate(...)
    queueTalentRefresh(self, ...)
end

-- Spells whose aura is applied again on every tick (Divine Hymn, Hymn of Hope,
-- Tranquility), and Intimidation. An aura applied within this many seconds of
-- the cast is not a new cast: longer than the channels, shorter than the cooldowns.
local AURA_TICK_WINDOW = 20
local auraTickSpells = { [64843] = true, [64901] = true, [48447] = true, [19577] = true }
local auraTickCastTimes = {} -- "player:spellID" -> GetTime() of the last cast seen in the combat log

HomeCheck:SetScript("OnEvent", function(self, event, ...)
    if event == "COMBAT_LOG_EVENT_UNFILTERED" then
        local _, combatEvent, sourceGUID, playerName, sourceFlags, _, targetName, _, spellID, spellName = ...
        local isDeathEvent = combatEvent == "UNIT_DIED" or combatEvent == "SPELL_INSTAKILL"
        local isTrackedSpellEvent = combatEvent == "SPELL_CAST_SUCCESS"
                or combatEvent == "SPELL_RESURRECT"
                or combatEvent == "SPELL_AURA_APPLIED"
                or combatEvent == "SPELL_AURA_REMOVED"
                or combatEvent == "SPELL_SUMMON"
        local isGuardianSpiritHeal = combatEvent == "SPELL_HEAL" and spellID == 48153

        if not isDeathEvent and not isTrackedSpellEvent and not isGuardianSpiritHeal then
            return
        end

        local originalSpellID = spellID
        if isTrackedSpellEvent and not self.spells[spellID] then
            spellID = self.localizedSpellNames[spellName]
            -- Nearly all aura events are for untracked spells. Drop them with
            -- these table lookups, before the name and group checks below.
            if not spellID then
                return
            end
        end

        if isDeathEvent then
            playerName = targetName
        elseif self.spells[spellID] and self.spells[spellID].pet then
            -- Cast by a pet: the cooldown is its owner's. Skip pets outside the
            -- group, such as enemy Felhunters, without looking them up.
            if bit.band(sourceFlags or 0, COMBATLOG_OBJECT_AFFILIATION_OUTSIDER) ~= 0 then
                return
            end
            playerName = self:getPetOwner(sourceGUID)
        end

        playerName = self:normalizePlayerName(playerName)
        if not self:isPlayerInGroup(playerName) then
            return
        end

        if isTrackedSpellEvent and spellID ~= originalSpellID
                and not self:canPlayerHaveSpell(spellID, playerName, true) then
            return
        end

        if isTrackedSpellEvent then
            -- Workaround for summon spells which do not have a SPELL_CAST_SUCCESS event
            if combatEvent == "SPELL_SUMMON" then
                local isSummonSpellWithoutCastSuccessEvent = (spellID == 1122 or spellID == 48087)
                if not isSummonSpellWithoutCastSuccessEvent then
                    return
                end
            end

            if combatEvent == "SPELL_AURA_APPLIED" then
                targetName = nil
                if auraTickSpells[spellID] then
                    -- workaround for Divine Hymn, Hymn of Hope and Tranquility ticks incorrectly updating timers.
                    -- The spell may have no frame (disabled, or our own with Ignore Self), so
                    -- check when we last saw the cast as well.
                    local lastCast = auraTickCastTimes[playerName .. ":" .. spellID]
                    if (lastCast and GetTime() - lastCast < AURA_TICK_WINDOW)
                            or self:getCDLeft(playerName, spellID) > 10 then
                        return
                    end
                end
            end

            local spell = self.spells[spellID]
            if combatEvent == "SPELL_AURA_REMOVED" then
                if (spell and not spell.startsCDafterEffectEnds) -- keep only spells that start their cooldown when the effect ends
                    or originalSpellID == 64701 -- filter out the Haste buff from Elemental Mastery
                then
                    return
                end
            elseif spell and spell.startsCDafterEffectEnds then -- filter out spells that start their cooldown when the effect ends
                self:noteSpellUse(spellID, playerName, targetName, true) -- but announce them when cast
                self:broadcastCast(spellID, playerName, targetName, true) -- also by announcers that miss the cast
                return
            end

            if auraTickSpells[spellID] then
                auraTickCastTimes[playerName .. ":" .. spellID] = GetTime()
            end
            self:setCooldown(spellID, playerName, true, targetName, nil, nil, true)

        elseif isGuardianSpiritHeal then
            -- Guardian Spirit proced
            self:noteGuardianSpiritProc(targetName)
            self:GSProc(targetName)
        elseif isDeathEvent then
            self:getUnit(playerName).dead = true
        end

    elseif event == "UNIT_SPELLCAST_SENT"
            or event == "UNIT_SPELLCAST_FAILED"
            or event == "UNIT_SPELLCAST_SUCCEEDED" then
        local unit, spellName, _, targetName = ...
        local spellID = self.localizedSpellNames[spellName]
        
        if spellID == 48477 then -- Used for detecting double Rebirth
            -- These events also fire for target/focus, which can be outside the
            -- group. Keep the realm: an enemy in a battleground can share a
            -- group member's name.
            local playerName = self:normalizePlayerName(self:UnitNameWithRealm(unit))
            if self:isPlayerInGroup(playerName) then
                self:Rebirth(event, playerName, targetName)
            end
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" and spellID == 17928 then
            local playerName = self:normalizePlayerName(self:UnitNameWithRealm(unit))

            if self:isPlayerInGroup(playerName) then
                self:setCooldown(spellID, playerName, true, nil, nil, nil, true) -- Certain spells don't have a proper combat log so we track them here
            end
        end
    elseif event == "UNIT_INVENTORY_CHANGED" then
        local unit = ...
        if not unit or not UnitExists(unit) then
            return
        end

        if UnitIsUnit(unit, "player") then
            self:updateTrinketEquipment(self:UnitNameWithRealm(unit), unit)
            return
        end

        if UnitAffectingCombat("player") then
            return
        end

        local talentQuery = self.LibTalentQuery
        local isInspectUnit = talentQuery.lastInspectUnit == unit
        -- target/focus/mouseover events duplicate the raid or party unit's event.
        if not isInspectUnit and not string.match(unit, "^raid%d+$") and not string.match(unit, "^party%d+$") then
            return
        end

        local playerName = self:normalizePlayerName(self:UnitNameWithRealm(unit))
        if playerName and self:isPlayerInGroup(playerName) then
            local lastInspectGUID = talentQuery.lastInspectGUID
            -- Verify the GUID because raid unit tokens can be reassigned while
            -- an inspection is pending.
            local isPendingInspect = (talentQuery.lastInspectPending or 0) > 0
                    and lastInspectGUID and UnitGUID(unit) == lastInspectGUID
            if isInspectUnit and isPendingInspect then
                -- NotifyInspect's inventory event is the earliest complete
                -- remote snapshot; its talent-ready event may arrive later.
                self:updateTrinketEquipment(playerName, unit)
            else
                self:observeTrinketEquipment(playerName, unit)

                -- Their equipment changed, e.g. an equipment set swap, which can
                -- include trinkets. Inspections fire this event too, so ignore
                -- it while one is pending or has just completed.
                if not isPendingInspect
                        and GetTime() - (lastTrinketInspects[playerName] or 0) >= inspectEchoWindow then
                    self:requestTrinketInspect(playerName)
                end
            end
        end
    elseif event == "UNIT_AURA" then
        local unit = ...
        if groupUnitTokens[unit] then
            local _, class = UnitClass(unit)
            if class == "HUNTER" then
                local playerName = self:normalizePlayerName(self:UnitNameWithRealm(unit))
                if playerName then
                    local state
                    if UnitIsFeignDeath then
                        state = not not UnitIsFeignDeath(unit)
                    else
                        -- Look the buff up by name rather than scanning every aura
                        feignDeathName = feignDeathName or GetSpellInfo(5384)
                        state = UnitBuff(unit, feignDeathName) ~= nil
                    end

                    local previousState = feignDebugState[playerName]
                    if previousState and not state then
                        self:getUnit(playerName).dead = UnitIsDeadOrGhost(unit)
                        self:setCooldown(5384, playerName, true, nil, nil, nil, true)
                    end

                    feignDebugState[playerName] = state
                end
            end
        end
    elseif event == "UNIT_PET" then
        local unit = ...
        if groupUnitTokens[unit] then
            self:updateUnitPet(unit)
        end
    elseif event == "RAID_ROSTER_UPDATE" then
        rosterDirty = true
        petOwnersDirty = true
        local instant
        local playerRaidIndexNr = UnitInRaid("player")
        numRaidMembers = GetNumRaidMembers();

        -- UnitInRaid returns our raid index, which changes when members ahead
        -- of us leave. Only a change between in and out of a raid matters.
        if (not playerInRaid) ~= (not playerRaidIndexNr) then
            -- current player joined/left raid
            if playerInRaid then
                -- player was in raid (left raid)
                numPartyMembers = GetNumPartyMembers();
                self:RegisterEvent("PARTY_MEMBERS_CHANGED")
                instant = true
            else
                -- player joined raid group
                self:UnregisterEvent("PARTY_MEMBERS_CHANGED")
                instant = true
            end
            -- updating raid status
            playerInRaid = playerRaidIndexNr
        end
        if playerInRaid then
            self:updateRaidRoster(instant)
        elseif instant then
            -- The raid roster update fires as we leave, but there may be no
            -- PARTY_MEMBERS_CHANGED event when we become solo. Prune frames
            -- for the former raid members immediately.
            self:updateRaidRoster(true)
        end
        
        if playerInArena then
            -- Check for newly appeared arena players and clear their cooldowns
            self:clearArenaPlayerCooldowns()
        end

        self:updateAnnounceRoster()
    elseif event == "PARTY_MEMBERS_CHANGED" then
        rosterDirty = true
        petOwnersDirty = true
        local instant
        if (numPartyMembers == 0) then
            -- player has joined a party
            instant = true
        end
        numPartyMembers = GetNumPartyMembers()

        if playerInArena then
            -- Arena teammates may not exist yet when PLAYER_ENTERING_WORLD fires.
            self:clearArenaPlayerCooldowns()
        end

        self:updateRaidRoster(instant)
        self:updateAnnounceRoster()
    elseif event == "PLAYER_ENTERING_WORLD" then
        rosterDirty = true
        petOwnersDirty = true

        -- The group state read when the file loaded can be stale after a login
        -- or /reload, and no roster event may follow to correct it
        local playerRaidIndexNr = UnitInRaid("player")
        if (not playerInRaid) ~= (not playerRaidIndexNr) then
            if playerRaidIndexNr then
                self:UnregisterEvent("PARTY_MEMBERS_CHANGED")
            else
                self:RegisterEvent("PARTY_MEMBERS_CHANGED")
            end
        end
        playerInRaid = playerRaidIndexNr
        numRaidMembers = GetNumRaidMembers()
        numPartyMembers = GetNumPartyMembers()

        self:cacheLocalizedSpellNames()

        playerInBG = select(2, IsInInstance("player")) == "pvp"
        playerInArena = select(2, IsInInstance("player")) == "arena"

        if playerInArena then
            -- Reset cleared arena players tracker when entering new arena
            table.wipe(clearedArenaPlayers)

            -- Clear all cooldowns for player
            local playerName = self:normalizePlayerName(UnitName("player"))
            self:resetPlayerCooldowns(playerName)
            clearedArenaPlayers[playerName] = true

            -- Clear any arena teammates already present. Later roster changes
            -- are handled by PARTY_MEMBERS_CHANGED.
            self:clearArenaPlayerCooldowns()
        end

        self:ScheduleTimer(function()
            self:queueRaidCooldownsRefresh()
        end, 2)
        self:ScheduleTimer(function()
            self:queueRaidCooldownsRefresh()
        end, 10)
        self:ScheduleTimer(function()
            self:queueRaidCooldownsRefresh()
        end, 30)

        -- Initialize test mode if it was enabled
        if self.db.global.testMode then
            self:setTestMode(true)
        end

        self:updateFramesVisibility();
        self:updateAnnounceRoster()
    elseif event == "PLAYER_LOGOUT" then
        -- Clean up all timers and event handlers
        if self.sharedCDTimer then
            self:CancelTimer(self.sharedCDTimer)
            self.sharedCDTimer = nil
        end
        if self.unitsTimer then
            self:CancelTimer(self.unitsTimer)
            self.unitsTimer = nil
        end
        if updateRaidRosterScheduleTimer then
            self:CancelTimer(updateRaidRosterScheduleTimer)
            updateRaidRosterScheduleTimer = nil
        end
        if talentRefreshTimer then
            self:CancelTimer(talentRefreshTimer)
            talentRefreshTimer = nil
        end
        table.wipe(pendingTalentRefreshes)
        table.wipe(trinketInspectTimes)
        table.wipe(urgentTrinketInspects)
        table.wipe(lastTrinketInspects)
        trinketInspectCursor = 1
    elseif event == "READY_CHECK" then
        -- A ready check usually comes right before a pull, when players swap
        -- trinkets. Inspect everyone once, unless they were just inspected.
        if self.trinketInventoryEventRegistered then
            local now = GetTime()
            local rosterNames = getRoster()
            for _, playerName in ipairs(rosterNames) do
                if now - (lastTrinketInspects[playerName] or 0) >= readyCheckInspectAge then
                    self:requestTrinketInspect(playerName)
                end
            end
        end
    elseif event == "ADDON_LOADED" then
        if (...) ~= "HomeCheck" then
            return
        end
        -- Saved variables are loaded by now; nil means a first install
        local isNewDB = HomeCheck_DB == nil
        self.db = LibStub("AceDB-3.0"):New("HomeCheck_DB", self.defaults, true)
        self.playerName = UnitName("player")

        self:upgradeDB(isNewDB)

        local currentTime = time()
        for playerName, spells in pairs(self.db.realm.CDs) do
            for spellID, cd in pairs(spells) do
                if not cd.timestamp or cd.timestamp < currentTime then
                    local spellEntry = self:getCooldownStorageEntry(playerName, spellID)
                    if spellEntry then
                        table.wipe(spellEntry)
                    end
                end
            end
        end

        self.trinketSpellIndex = {}
        for childSpellID, childSpellConfig in pairs(self.spells) do
            if childSpellConfig.parent then
                -- A parent can have several children (Blood Fury variants)
                childSpells[childSpellConfig.parent] = childSpells[childSpellConfig.parent] or {}
                table.insert(childSpells[childSpellConfig.parent], childSpellID)
            end

            local trackedTrinkets = childSpellConfig.trinket
            if type(trackedTrinkets) == "table" then
                for _, trinketID in ipairs(trackedTrinkets) do
                    self.trinketSpellIndex[trinketID] = self.trinketSpellIndex[trinketID] or {}
                    table.insert(self.trinketSpellIndex[trinketID], childSpellID)
                end
            elseif trackedTrinkets then
                self.trinketSpellIndex[trackedTrinkets] = self.trinketSpellIndex[trackedTrinkets] or {}
                table.insert(self.trinketSpellIndex[trackedTrinkets], childSpellID)
            end
        end

        for i = 1, groups do
            self:getGroup(i)
        end

        self.db.RegisterCallback(self, "OnProfileChanged", "loadProfile")
        self.db.RegisterCallback(self, "OnProfileCopied", "loadProfile")
        self.db.RegisterCallback(self, "OnProfileReset", "loadProfile")

        self:OptionsPanel()

        self:UnregisterEvent("ADDON_LOADED")
        self:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
        self:RegisterEvent("UNIT_SPELLCAST_SENT")
        self:RegisterEvent("UNIT_SPELLCAST_FAILED")
        self:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
        self:RegisterEvent("RAID_ROSTER_UPDATE")
        self:RegisterEvent("UNIT_PET")
        self:updateTrinketInventoryEventRegistration()
        self:updateFeignAuraEventRegistration()
        if not playerInRaid then
            self:RegisterEvent("PARTY_MEMBERS_CHANGED")
        end
        self:RegisterEvent("PLAYER_ENTERING_WORLD")
        self:RegisterEvent("PLAYER_LOGOUT")
        self:RegisterEvent("READY_CHECK")

        self.LibGroupTalents.RegisterCallback(self, "LibGroupTalents_Update")
        self.LibGroupTalents.RegisterCallback(self, "LibGroupTalents_RoleChange")
        self.LibGroupTalents.RegisterCallback(self, "LibGroupTalents_GlyphUpdate")
        self.LibTalentQuery.RegisterCallback(self, "TalentQuery_Ready")
        self.LibTalentQuery.RegisterCallback(self, "TalentQuery_Ready_Outsider")
        self.LibSharedMedia.RegisterCallback(self, "LibSharedMedia_Registered")

        for k, _ in pairs(self.comms) do
            if self.db.global.comms[k] then
                self:setCommEnabled(k, true)
            end
        end
        self:RegisterComm(CAST_PREFIX, "OnCastCommReceived")
        self:initAnnounce()

        self.unitsTimer = self:ScheduleRepeatingTimer(function()
            local needsSort = false
            local shouldCheckTrinkets = self.trinketInventoryEventRegistered
                    and not UnitAffectingCombat("player")
            local testMode = self.db.global.testMode
            local now = GetTime()
            for playerName, playerUnit in pairs(self.units) do
                -- Test units last while test mode is on, real ones while in the group
                local keep
                if playerUnit.testUnit then
                    keep = testMode
                else
                    keep = UnitInRaid(playerName) or UnitInParty(playerName)
                end
                if not keep then
                    self.units[playerName] = nil
                    trinketInspectTimes[playerName] = nil
                    urgentTrinketInspects[playerName] = nil
                    lastTrinketInspects[playerName] = nil
                end
            end

            -- Range is only used by the "Dim out" and "Ungroup" group options,
            -- so skip the range checks while no group enables either.
            local rangeDimout, rangeUngroup = self:getRangeOptionsInUse()
            local checkRange = rangeDimout or rangeUngroup
            for playerName, playerUnit in pairs(self.units) do
                -- Test units keep their random preview state
                if not playerUnit.testUnit then
                    if playerUnit.dead and not UnitIsDeadOrGhost(playerName) then
                        playerUnit.dead = nil
                    end

                    if checkRange then
                        local currentRange = self:UnitInRange(playerName) and 1 or 0
                        if playerUnit.range ~= currentRange then
                            playerUnit.range = currentRange
                            -- Only "Ungroup" sorts by range
                            if rangeUngroup then
                                needsSort = true
                            end
                        end
                    end
                end
            end

            if not testMode then
                -- Scan a copy: looking up a unit token can rebuild the roster,
                -- which refills the roster list in place mid-scan
                local rosterNames = rosterScanNames
                table.wipe(rosterNames)
                for i, playerName in ipairs((getRoster())) do
                    rosterNames[i] = playerName
                end
                local unitCount = #rosterNames
                if not shouldCheckTrinkets then
                    -- Trinket polling and inspection are paused; skip the roster scan.
                elseif unitCount > 0 then
                    -- Queue at most one inspection per tick: an event-triggered one
                    -- if any is ready, otherwise the next player due on the regular
                    -- schedule, in round-robin order.
                    local urgentToken, urgentName
                    local scheduledToken, scheduledName, scheduledIndex
                    local scanStart = ((trinketInspectCursor - 1) % unitCount) + 1
                    for offset = 0, unitCount - 1 do
                        local index = ((scanStart + offset - 1) % unitCount) + 1
                        local playerName = rosterNames[index]
                        local unitToken = playerName and self:getGroupUnitToken(playerName)
                        if unitToken == "player" then
                            -- After the first snapshot, UNIT_INVENTORY_CHANGED reports
                            -- our own equips, so only poll until trinkets are known.
                            if not self:getUnit(playerName).trinketsKnown then
                                self:updateTrinketEquipment(playerName, unitToken)
                            end
                        elseif unitToken then
                            -- Keep checking the cached inventory, as on master, so
                            -- an available item ID is picked up as soon as it lands.
                            -- Inspection and inventory polling are paused during combat.
                            self:observeTrinketEquipment(playerName, unitToken)

                            if not UnitIsConnected(unitToken) then
                                -- They can change equipment while offline, so inspect
                                -- them as soon as they are back.
                                urgentTrinketInspects[playerName] = 0
                            elseif not self:getUnit(playerName).trinketsKnown
                                    and not urgentTrinketInspects[playerName] then
                                -- Joined the group, or not inspected yet
                                urgentTrinketInspects[playerName] = 0
                            end

                            if not urgentToken then
                                local urgentAt = urgentTrinketInspects[playerName]
                                local isUrgent = urgentAt and urgentAt <= now
                                local isScheduled = not scheduledToken
                                        and (trinketInspectTimes[playerName] or 0) <= now
                                if (isUrgent or isScheduled)
                                        and CanInspect(unitToken) and CheckInteractDistance(unitToken, 4) then
                                    if isUrgent then
                                        urgentToken, urgentName = unitToken, playerName
                                    else
                                        scheduledToken, scheduledName, scheduledIndex = unitToken, playerName, index
                                    end
                                end
                            end
                        end
                    end

                    local inspectToken = urgentToken or scheduledToken
                    if inspectToken then
                        local inspectName = urgentName or scheduledName
                        -- LibTalentQuery serializes NotifyInspect calls and shares
                        -- its queue with LibGroupTalents and other addon users.
                        self.LibTalentQuery:Query(inspectToken)
                        trinketInspectTimes[inspectName] = now + trinketInspectInterval
                        if urgentToken then
                            -- Completing the inspection clears this; queue it again
                            -- if it does not complete.
                            urgentTrinketInspects[inspectName] = now + urgentTrinketInspectRetry
                        end
                    end

                    if scheduledIndex and not urgentToken then
                        trinketInspectCursor = (scheduledIndex % unitCount) + 1
                    else
                        trinketInspectCursor = (scanStart % unitCount) + 1
                    end
                else
                    trinketInspectCursor = 1
                end
            end

            for i = 1, #self.groups do
                local frameGroup = self.groups[i]
                for j = 1, #frameGroup.CooldownFrames do
                    local cooldownFrame = frameGroup.CooldownFrames[j]
                    self:setTimerColor(cooldownFrame)
                    self:setBarColor(cooldownFrame)
                end
            end

            if needsSort then
                self:queueSortFrames()
            end
        end, 1)

        ChatFrame1:AddMessage(L["HomeCheck Ultimate loaded! Type /hck to open the configuration menu."])
    end
end)

function HomeCheck:updateTrinketEquipment(playerName, unit)
    playerName = self:normalizePlayerName(playerName)
    if not playerName or not unit or not UnitExists(unit) or not UnitIsConnected(unit) then
        return
    end

    local playerUnit = self:getUnit(playerName)
    local trinket1 = GetInventoryItemID(unit, 13)
    local trinket2 = GetInventoryItemID(unit, 14)
    local isLocalPlayer = UnitIsUnit(unit, "player")
    local trinketsKnown = playerUnit.trinketsKnown
    local previousTrinket1 = playerUnit.trinket1
    local previousTrinket2 = playerUnit.trinket2

    -- This helper is called for the local player's inventory event or after a
    -- completed inspection, so nil is a real empty slot in this snapshot.
    playerUnit.trinket1 = trinket1
    playerUnit.trinket2 = trinket2
    playerUnit.trinketsKnown = true
    -- The snapshot is authoritative again, so drop the evidence from trinket uses
    playerUnit.usedTrinketSpells = nil

    if not isLocalPlayer then
        -- A completed inspection, ours or another addon's: the next regular
        -- inspection is due an interval from now.
        local now = GetTime()
        lastTrinketInspects[playerName] = now
        trinketInspectTimes[playerName] = now + trinketInspectInterval
        urgentTrinketInspects[playerName] = nil
    end

    local refresh = not trinketsKnown
        or previousTrinket1 ~= trinket1
        or previousTrinket2 ~= trinket2
    if not refresh then
        return
    end

    self:refreshPlayerCooldowns(playerName, nil, true)
    -- Trinket refreshes can remove cooldown frames without going through
    -- setCooldown(), so compact their groups.
    self:repositionTrinketFrames()

    -- The local inventory event gives us the actual equip time. A teammate's
    -- inspection only tells us that their equipment changed since the last
    -- snapshot, so do not infer a 30-second equip cooldown for them.
    if trinketsKnown and isLocalPlayer then
        if trinket1 and trinket1 ~= previousTrinket1 then
            self:startTrinketCooldown(playerName, trinket1, 30)
        end
        if trinket2 and trinket2 ~= previousTrinket2 then
            self:startTrinketCooldown(playerName, trinket2, 30)
        end
    end
end

function HomeCheck:observeTrinketEquipment(playerName, unit)
    playerName = self:normalizePlayerName(playerName)
    if not playerName or not unit or not UnitExists(unit) or not UnitIsConnected(unit) then
        return
    end

    local trinket1 = GetInventoryItemID(unit, 13)
    local trinket2 = GetInventoryItemID(unit, 14)
    -- A cached remote inventory can be incomplete. Its item IDs are useful for
    -- detecting equips, but only a completed inspect can confirm empty slots.
    if not trinket1 and not trinket2 then
        return
    end

    local playerUnit = self:getUnit(playerName)
    local previousTrinket1 = playerUnit.trinket1
    local previousTrinket2 = playerUnit.trinket2
    local refresh = false

    if trinket1 and previousTrinket1 ~= trinket1 then
        playerUnit.trinket1 = trinket1
        refresh = true
    end
    if trinket2 and previousTrinket2 ~= trinket2 then
        playerUnit.trinket2 = trinket2
        refresh = true
    end

    if not refresh then
        return
    end

    self:refreshPlayerCooldowns(playerName, nil, true)
    self:repositionTrinketFrames()

    -- Confirm the change with a complete snapshot: only an inspection shows
    -- whether the other slot was emptied.
    self:requestTrinketInspect(playerName)
end

-- Inspect a group member's trinkets at the next opportunity, ahead of the
-- regular schedule
function HomeCheck:requestTrinketInspect(playerName)
    -- Our own trinkets are reported by UNIT_INVENTORY_CHANGED
    if playerName and playerName ~= self.playerName then
        urgentTrinketInspects[playerName] = 0
    end
end

-- Using a trinket proves the player has it equipped, even when our last
-- snapshot of their trinkets says otherwise.
function HomeCheck:noteTrinketUse(spellID, playerName)
    if self:UnitTrinketEquipped(playerName, self.spells[spellID].trinket) then
        return
    end

    -- Keep showing its cooldown until an inspection gives us their current
    -- trinkets, and inspect them as soon as possible.
    local playerUnit = self:getUnit(playerName)
    playerUnit.usedTrinketSpells = playerUnit.usedTrinketSpells or {}
    playerUnit.usedTrinketSpells[spellID] = true
    self:requestTrinketInspect(playerName)
end

-- Textures and fonts can come from other addons. Until one is registered, the
-- bars use LibSharedMedia's default; when it is registered after the bars were
-- created, apply it to them.
local mediaSettings = {
    statusbar = { "statusbar" },
    font = { "fontPlayer", "fontTarget", "fontTimer" }
}

function HomeCheck:LibSharedMedia_Registered(event, mediaType, key)
    local settings = mediaSettings[mediaType]
    if not settings then
        return
    end

    for i = 1, #self.groups do
        local frames = self.groups[i].CooldownFrames
        local usesKey = false
        for _, setting in ipairs(settings) do
            if self:getIProp(i, setting) == key then
                usesKey = true
                break
            end
        end

        if usesKey then
            for j = 1, #frames do
                self:applyGroupSettings(frames[j])
                self:clampPlayerNameIfTooLong(frames[j])
            end
        end
    end
end

function HomeCheck:TalentQuery_Ready(event, name, realm, unit)
    -- LibTalentQuery is shared with other addons, so callbacks can arrive for
    -- inspections HomeCheck did not request. Only use those snapshots for
    -- trinket tracking, and defer them while the player is in combat.
    if not self.trinketInventoryEventRegistered or UnitAffectingCombat("player") then
        return
    end

    if not unit or not UnitExists(unit) or not UnitIsConnected(unit) then
        return
    end

    local playerName = self:normalizePlayerName(self:UnitNameWithRealm(unit))
    if playerName and (UnitIsUnit(unit, "player") or self:isPlayerInGroup(playerName)) then
        self:updateTrinketEquipment(playerName, unit)
    end
end

function HomeCheck:TalentQuery_Ready_Outsider(event, name, realm, unit)
    self:TalentQuery_Ready(event, name, realm, unit)
end

function HomeCheck:isPlayerInGroup(playerName)
    return playerName and (UnitInRaid(playerName) or UnitInParty(playerName))
end

function HomeCheck:getGroupUnitToken(playerName)
    playerName = self:normalizePlayerName(playerName)
    if not playerName then
        return
    end

    local _, tokens = getRoster()
    local unit = tokens[playerName]
    if unit == "player" then
        return unit
    end

    -- Raid tokens can be reassigned before the roster event reaches us.
    if not unit or self:UnitNameWithRealm(unit) ~= playerName then
        rebuildRoster()
        unit = tokens[playerName]
        if not unit or self:UnitNameWithRealm(unit) ~= playerName then
            return
        end
    end

    return unit
end

-- Pet unit token of a group member's unit token
local function getPetUnitToken(unit)
    if unit == "player" then
        return "pet"
    end
    local prefix, index = string.match(unit, "^(%a+)(%d+)$")
    return prefix and (prefix .. "pet" .. index)
end

-- Look at a group member's pet again shortly, once per owner at a time
local function retryUnitPet(self, ownerName)
    if petRetryOwners[ownerName] then
        return
    end

    petRetryOwners[ownerName] = true
    self:ScheduleTimer(function()
        petRetryOwners[ownerName] = nil
        local unit = self:getGroupUnitToken(ownerName)
        if unit then
            self:updateUnitPet(unit, ownerName)
        end
    end, petRetryDelay)
end

-- Note a group member's pet: map its GUID to them, and remember which pet they
-- have out. Another pet, or none, can have other pet spells, so refresh their frames.
function HomeCheck:updateUnitPet(unit, ownerName)
    ownerName = ownerName or self:normalizePlayerName(self:UnitNameWithRealm(unit))
    if not ownerName then
        return
    end

    local petUnit = getPetUnitToken(unit)
    local petGUID = petUnit and UnitGUID(petUnit)
    local petName
    if petGUID then
        petOwners[petGUID] = ownerName

        petName = UnitName(petUnit)
        if not petName or petName == UNKNOWN then
            -- Not loaded yet
            retryUnitPet(self, ownerName)
            return
        end
    end
    -- Without a pet out (stabled, dismissed, or the owner is mounted) its spells
    -- are unavailable. A cooldown left running is saved, and restored if the
    -- pet comes back.

    local playerUnit = self:getUnit(ownerName)
    local isSamePet = playerUnit.petName == petName
    -- The family can be unavailable while the pet is out of visibility range
    local petFamily = (petGUID and UnitCreatureFamily(petUnit)) or (isSamePet and playerUnit.petFamily) or nil
    if isSamePet and playerUnit.petFamily == petFamily then
        return
    end

    playerUnit.petName = petName
    playerUnit.petFamily = petFamily
    queuePlayerRefresh(self, ownerName)
end

function HomeCheck:scanGroupPets()
    table.wipe(petOwners)
    petOwnersDirty = false
    petOwnersScanTime = GetTime()

    -- Pass the names along: looking them up could rebuild the roster mid-loop
    local _, tokens = getRoster()
    for ownerName, unit in pairs(tokens) do
        self:updateUnitPet(unit, ownerName)
    end
end

-- Owner of a group member's pet, nil for other units
function HomeCheck:getPetOwner(petGUID)
    local ownerName = not petOwnersDirty and petOwners[petGUID]
    if not ownerName and (petOwnersDirty or GetTime() - petOwnersScanTime >= petRescanInterval) then
        -- The roster changed, or the pet was summoned since the last scan
        self:scanGroupPets()
        ownerName = petOwners[petGUID]
    end
    return ownerName
end

-- A use of a pet spell proves that the owner's pet has it
function HomeCheck:notePetSpellUse(spellID, ownerName)
    local spellConfig = self.spells[spellID]
    if spellConfig.talent then
        -- The owner's talents tell whether they have it
        return
    end

    if petOwnersDirty then
        self:scanGroupPets()
    end

    local playerUnit = self:getUnit(ownerName)
    local petName = playerUnit.petName
    if not petName then
        return
    end

    local petSpells = self.db.realm.petSpells
    petSpells[ownerName] = petSpells[ownerName] or {}
    petSpells[ownerName][petName] = petSpells[ownerName][petName] or {}
    petSpells[ownerName][petName][spellID] = true

    local petFamily = playerUnit.petFamily
    if spellConfig.petFamily and petFamily then
        local familySpells = self.db.global.petFamilySpells
        familySpells[spellID] = familySpells[spellID] or {}
        if not familySpells[spellID][petFamily] then
            familySpells[spellID][petFamily] = true
            -- The other pets of that family have it too
            for _, playerName in ipairs((getRoster())) do
                queuePlayerRefresh(self, playerName)
            end
        end
    end
end

-- Whether the pet a player has out has been seen using a pet spell
function HomeCheck:petHasSpell(ownerName, spellID)
    if petOwnersDirty then
        self:scanGroupPets()
    end

    local playerUnit = self:getUnit(ownerName)
    local petName = playerUnit.petName
    if not petName then
        return false
    end

    local familySpells = self.spells[spellID].petFamily and self.db.global.petFamilySpells[spellID]
    if familySpells and playerUnit.petFamily and familySpells[playerUnit.petFamily] then
        return true
    end

    local ownerPets = self.db.realm.petSpells[ownerName]
    local petSpells = ownerPets and ownerPets[petName]
    return petSpells and petSpells[spellID] or false
end

function HomeCheck:resetPlayerCooldowns(playerName)
    if not playerName then
        return
    end

    local normalizedPlayerName = self:normalizePlayerName(playerName) or playerName

    for i = 1, #self.groups do
        local frameGroup = self.groups[i]
        for j = #frameGroup.CooldownFrames, 1, -1 do
            local cooldownFrame = frameGroup.CooldownFrames[j]
            local framePlayerName = self:normalizePlayerName(cooldownFrame.playerName) or cooldownFrame.playerName
            if framePlayerName == normalizedPlayerName then
                self:setCooldown(cooldownFrame.spellID, cooldownFrame.playerName, 0)
            end
        end
    end

    -- A cooldown can be saved even when it has no visible frame. Clear saved
    -- entries too, or a later roster refresh can restore an old arena timer.
    for storedPlayerName, spells in pairs(self.db.realm.CDs) do
        local storedNormalizedName = self:normalizePlayerName(storedPlayerName) or storedPlayerName
        if storedNormalizedName == normalizedPlayerName then
            for _, storedCD in pairs(spells) do
                table.wipe(storedCD)
            end
        end
    end
end

function HomeCheck:clearArenaPlayerCooldowns()
    -- Keep name normalization in sync with the current arena party roster.
    numPartyMembers = GetNumPartyMembers()

    for i = 1, 4 do
        local arenaUnit = "party" .. i
        if UnitExists(arenaUnit) then
            local arenaPlayerName = self:normalizePlayerName(self:UnitNameWithRealm(arenaUnit))
            if arenaPlayerName and not clearedArenaPlayers[arenaPlayerName] then
                self:resetPlayerCooldowns(arenaPlayerName)
                clearedArenaPlayers[arenaPlayerName] = true
            end
        end
    end
end

-- Longest target name accepted from a message: a cross-realm player name, or a
-- pet or NPC name. Non-Latin names take two bytes per letter.
local MAX_REMOTE_TARGET_LENGTH = 64

-- Remote target names are shown on the bars and repeated in chat by pings and
-- announcements, so only accept text that can be a name. A "|" would let the
-- sender inject links, textures or colours, and can make SendChatMessage fail.
local function sanitizeRemoteTarget(target)
    -- Deserialized messages can carry any type, e.g. a table
    if type(target) ~= "string" then
        return nil
    end

    -- A target of spaces only would show as no target at all, and hide the
    -- one the bar has. Formats such as FatCooldowns' read it from the end of
    -- the message, which can be padding.
    target = string.match(target, "^%s*(.-)%s*$")
    if target == "" or #target > MAX_REMOTE_TARGET_LENGTH or string.find(target, "[%c|]") then
        return nil
    end
    return target
end

-- A group member can report the cast of another, which cannot be verified.
-- Our own casts, and those of a caster whose HomeCheck broadcasts them, reach
-- us first-hand, so a report of them by anyone else is ignored: at best it
-- repeats what we know, at worst it is made up. Reports about players without
-- HomeCheck have to be taken on trust.
local function isSecondHandCastReport(self, playerName, sender, atCast)
    if playerName == self:normalizePlayerName(sender) then
        return false
    end
    return playerName == self:normalizePlayerName(self.playerName)
        or self:broadcastsOwnCasts(playerName, atCast)
end

-- A message cannot report more than the spell's full cooldown. Allow the base
-- cooldown as well, in case we credit the player with a talent or glyph that
-- shortens it but they do not have.
local function clampRemoteCooldown(self, spellID, playerName, CDLeft)
    local maxCooldown = math.max(self.spells[spellID].cd, self:getPlayerSpellCooldown(spellID, playerName, CDLeft))
    if CDLeft > maxCooldown then
        return maxCooldown
    end
    return CDLeft
end

-- Spell numbers of the CTRA protocol (CT_RaidAssist and oRA2)
local ctraSpellIDs = {
    [1] = 48477, -- Rebirth
    [2] = 21169, -- Reincarnation
    [3] = 47883, -- Soulstone Resurrection
    [4] = 19752, -- Divine Intervention (oRA2 only, sent on the oRA prefix)
}

-- Listen to a comm or stop listening, on its own prefix and its aliases
function HomeCheck:setCommEnabled(prefix, enabled)
    local setRegistered = enabled and self.RegisterComm or self.UnregisterComm
    setRegistered(self, prefix)
    for aliasPrefix, commPrefix in pairs(commAliases) do
        if commPrefix == prefix then
            setRegistered(self, aliasPrefix)
        end
    end
end

function HomeCheck:OnCommReceived(...)
    local prefix, message, _, sender = ...
    prefix = commAliases[prefix] or prefix

    if not self.db.global.comms[prefix] then
        return
    end

    if sender == (UnitName("player")) then
        return
    end

    local success, messageType, spellID, spellName, playerName, CDLeft, target
    if prefix == "oRA3" then
        success, messageType, spellID, CDLeft, target = self:Deserialize(message)

        if not success then
            return
        end

        if type(messageType) ~= "string" or messageType ~= "Cooldown" then
            return
        end
    elseif prefix == "BLT" then
        if not string.find(message, ":") then
            return
        end

        messageType, message = strsplit(":", message)
        if messageType ~= "CD" then
            return
        end

        if not string.find(message, ";") then
            return
        end

        playerName, spellName, spellID, target = strsplit(";", message)
    elseif prefix == "oRA" or prefix == "CTRA" then
        -- CT_RaidAssist's protocol, which oRA2 also uses: a spell number and
        -- the cooldown in minutes
        local spellNumber, minutesLeft = select(3, message:find("CD (%d) (%d+)"))
        spellID = ctraSpellIDs[tonumber(spellNumber)]
        CDLeft = tonumber(minutesLeft)
        if CDLeft then
            CDLeft = CDLeft * 60
        end
    elseif prefix == "RCD2" then
        spellID, CDLeft = select(3, message:find("(%d+) (%d+)"))
    elseif prefix == "FRCD3S" then
        -- Names cannot contain digits. %a would miss the UTF-8 bytes of accented
        -- and Cyrillic names, and the hyphen of cross-realm names.
        spellID, playerName, CDLeft, target = select(3, message:find("(%d+)(%D+)(%d+)(%D*)"))
    elseif prefix == "FRCD3" then
        playerName = self:normalizePlayerName(sender)
        if not self:isPlayerInGroup(playerName) then
            return
        end

        for w in string.gmatch(message, "([^,]*),") do
            spellID, CDLeft = select(3, w:find("(%d+)-(%d+)"))
            spellID = tonumber(spellID)
            CDLeft = tonumber(CDLeft)

            -- Skip a malformed entry, but keep reading the others
            if spellID and CDLeft then
                local matchedByName = false
                if not self.spells[spellID] then
                    spellName = GetSpellInfo(spellID)
                    spellID = spellName and self.localizedSpellNames[spellName]
                    matchedByName = true
                end

                if spellID and (not matchedByName or self:canPlayerHaveSpell(spellID, playerName, true))
                        and (CDLeft > 0 or self:getSpellAlwaysShow(spellID)) then
                    CDLeft = clampRemoteCooldown(self, spellID, playerName, CDLeft)
                    self:setCooldown(spellID, playerName, CDLeft, nil, true, nil, true)
                end
            end
        end
        return
    elseif prefix == "HomeCheck" then
        success, spellID, playerName, target = self:Deserialize(message)
        if not success then
            return
        end
    end

    if not spellID then
        return
    end

    -- A name in the message is written as the sender's client names the player
    playerName = playerName and self:resolveRemoteName(playerName, sender) or sender
    playerName = self:normalizePlayerName(playerName)

    if not self:isPlayerInGroup(playerName) then
        return
    end

    spellID = tonumber(spellID)
    if not spellID then
        -- Malformed message
        return
    end

    if prefix == "BLT" then
        if spellID == 57934 then
            spellID = 59628
        elseif spellID == 34477 then
            spellID = 35079
        end
    end

    if not self.spells[spellID] then
        if not spellName then
            spellName = GetSpellInfo(spellID)
        end
        spellID = spellName and self.localizedSpellNames[spellName]
        if not spellID or not self:canPlayerHaveSpell(spellID, playerName, true) then
            return
        end
    end

    -- Check the settings of the tracked spell, now that the ID is mapped to it
    if CDLeft == nil then
        CDLeft = true
    else
        CDLeft = tonumber(CDLeft)
        -- AceSerializer can deliver NaN, which is not equal to itself and
        -- passes every comparison below
        if not CDLeft or CDLeft ~= CDLeft then
            -- Malformed message
            return
        end
        if CDLeft < 0 then
            CDLeft = 0
        end
        if CDLeft == 0 and not self:getSpellAlwaysShow(spellID) then
            return
        end
        CDLeft = clampRemoteCooldown(self, spellID, playerName, CDLeft)
    end

    if prefix == "RCD2" and CDLeft == 0 and not self:UnitHasAbility(playerName, spellID) then
        return
    end

    -- A cast, not a cooldown report. Feign Death's cooldown start is relayed
    -- for casters who broadcast their casts too (see broadcastCast).
    if CDLeft == true and spellID ~= 5384 and isSecondHandCastReport(self, playerName, sender) then
        return
    end

    target = self:resolveRemoteTarget(sanitizeRemoteTarget(target), sender)

    self:setCooldown(spellID, playerName, CDLeft, target, true, nil, true)
end

-- A cast of a spell whose cooldown starts when its effect ends, relayed so that
-- an announcer who missed it can announce it (broadcastCast with atCast)
function HomeCheck:OnCastCommReceived(prefix, message, distribution, sender)
    if sender == (UnitName("player")) then
        return
    end

    local success, spellID, playerName, target = self:Deserialize(message)
    if not success then
        return
    end

    spellID = tonumber(spellID)
    local spell = spellID and self.spells[spellID]
    if not spell or not spell.startsCDafterEffectEnds then
        return
    end

    playerName = self:normalizePlayerName(self:resolveRemoteName(playerName, sender))
    if not self:isPlayerInGroup(playerName) or not self:canPlayerHaveSpell(spellID, playerName) then
        return
    end

    if isSecondHandCastReport(self, playerName, sender, true) then
        return
    end

    self:noteSpellUse(spellID, playerName, self:resolveRemoteTarget(sanitizeRemoteTarget(target), sender), true)
end

-- Whether a player gets a frame for an enabled spell they have not cast: they
-- have it as far as we know, and the "Tanks only" setting allows it.
function HomeCheck:playerShowsSpell(playerName, spellID)
    if not self:isSpellEnabled(spellID) or not self:UnitHasAbility(playerName, spellID) then
        return false
    end
    if self:isSpellTanksOnly(spellID) then
        return self.LibGroupTalents:GetUnitRole(playerName) == "tank"
    end
    return true
end

-- Handles shared cooldowns for a given spell and player. CDLeft is true for a
-- cast, or the cooldown left that another addon reported for the spell.
function HomeCheck:handleSharedCooldowns(spellID, playerName, CDLeft)
    local spellConfig = self.spells[spellID]
    if not spellConfig or not spellConfig.sharedCooldowns then
        return
    end

    -- A report of a ready spell locks out nothing
    if CDLeft ~= true and not (type(CDLeft) == "number" and CDLeft > 0) then
        return
    end

    -- The cast spell may have no frame (disabled, or ready and not always shown)
    local cooldown = self:getPlayerSpellCooldown(spellID, playerName, self:getCDLeft(playerName, spellID))
    -- A reported cooldown started before now, and so did the lockouts of the
    -- same cast
    local elapsed = 0
    if CDLeft ~= true and CDLeft < cooldown then
        elapsed = cooldown - CDLeft
    end

    for _, shared in ipairs(spellConfig.sharedCooldowns) do
        if shared.id and self.spells[shared.id] then
            local lockoutLeft
            if shared.cd then
                lockoutLeft = shared.cd - elapsed
            elseif CDLeft == true then
                lockoutLeft = cooldown
            else
                -- Locked out for as long as the cast spell
                lockoutLeft = CDLeft
            end

            local sharedFrame = self:getCooldownFrame(playerName, shared.id)
            -- A ready spell has no frame unless it is always shown. Create one
            -- when the player has the spell, so the lockout is visible. A lockout
            -- does not shorten a longer cooldown of the spell's own.
            if lockoutLeft > 0
                    and (sharedFrame or self:playerShowsSpell(playerName, shared.id))
                    and (sharedFrame and sharedFrame.CDLeft or 0) < lockoutLeft then
                self:setCooldown(shared.id, playerName, lockoutLeft)
            end
        end
    end
end

local BROADCAST_COALESCE_WINDOW = 0.3 -- one cast can fire several events
local lastBroadcasts = {} -- "player:spellID" -> { time = GetTime(), target = target } of our last broadcast
-- Other players' casts of spells with a shorter base cooldown are not relayed.
-- Taunts and interrupts are cast constantly and every client that sees them
-- would relay them, while a missed cast leaves its bar wrong for seconds only.
local MIN_RELAY_COOLDOWN = 25

---@param atCast boolean|nil true for the cast of a spell whose cooldown starts after its effect ends
function HomeCheck:broadcastCast(spellID, playerName, target, atCast)
    if playerName ~= self.playerName and self.spells[spellID].cd < MIN_RELAY_COOLDOWN then
        return
    end

    -- A caster running a HomeCheck that tracks the same spells broadcasts their
    -- casts themselves. Feign Death's cooldown start is the exception: the
    -- caster's client only watches for it while they have it enabled.
    if playerName ~= self.playerName and (atCast or spellID ~= 5384)
            and self:broadcastsOwnCasts(playerName, atCast) then
        return
    end

    if atCast then
        -- These casts are only used for announcing. Send them when the client
        -- elected to announce the spell may have missed the cast, which is
        -- neither us nor the caster.
        local announcer = self:getSpellAnnouncer(self:getSettingsSpellID(spellID), playerName)
        if not announcer or announcer == self.playerName or announcer == playerName then
            return
        end
    end

    if self.spells[spellID].notarget then
        target = nil
    end

    -- SPELL_CAST_SUCCESS and SPELL_AURA_APPLIED (or the spellcast events for the
    -- player, target and focus units) report the same cast. Send it once, unless
    -- a later event adds the target. Receivers ignore the repeats anyway.
    local now = GetTime()
    local key = playerName .. ":" .. spellID .. (atCast and ":cast" or "")
    local last = lastBroadcasts[key]
    if last and now - last.time < BROADCAST_COALESCE_WINDOW and (not target or target == last.target) then
        return
    end

    if last then
        last.time, last.target = now, target
    else
        lastBroadcasts[key] = { time = now, target = target }
    end

    local channel = self:getGroupChannel()
    if not channel then
        -- Solo: nobody to tell
        return
    end

    local prefix = atCast and CAST_PREFIX or "HomeCheck"
    if target then
        self:SendCommMessage(prefix, self:Serialize(spellID, playerName, target), channel)
    else
        self:SendCommMessage(prefix, self:Serialize(spellID, playerName), channel)
    end
end

-- Timer text of a running cooldown: "1:05" for 65 seconds, "45" under a minute.
-- gsub also returns its number of replacements, so return only the string.
local function formatTimerText(seconds)
    local text = date("!%M:%S", seconds):gsub("^0+:?0?", "")
    return text
end

-- setCooldown ignores updates that repeat what a frame already shows. A frame
-- created for the ignored update never gets a timer, so remove it rather than
-- leave a blank bar that lasts until the spell is cast again.
local function discardIgnoredUpdate(self, frame)
    if not frame.initialized then
        self:removeCooldownFrames(frame.playerName, frame.spellID)
    end
end

-- A relayed cast can arrive long after the cast, when the relaying client was
-- frozen or its outgoing messages were queued. While a cooldown that we saw
-- start ourselves has been running for some seconds, a relayed cast of the
-- spell is a repeat of that cast. setCooldown ignores it altogether: it must
-- not restart the bar, be announced again, or reset other cooldowns again.
--
-- A cooldown known from messages only may be shorter than we think (talents
-- or glyphs we do not know of), so there a relayed cast is a repeat only while
-- the spell could not have been cast again: for a share of the shortest
-- cooldown it can have.
local LATE_RELAY_AGE = 5 -- seconds after a cast from which another report of it is late
local REPEAT_COOLDOWN_SHARE = 0.5

function HomeCheck:isLateRelayedCast(spellID, playerName)
    local frame = self:getCooldownFrame(playerName, spellID)
    if not frame or not frame.initialized or frame.testMode
            or not frame.CDReady or not frame.CD then
        return false
    end

    local left = frame.CDReady - GetTime()
    local elapsed = frame.CD - left
    if left <= 5 or elapsed <= LATE_RELAY_AGE then
        return false
    end
    if not frame.isRemote then
        return true
    end
    return elapsed < self:getMinSpellCooldown(spellID) * REPEAT_COOLDOWN_SHARE
end

local minSpellCooldowns = {} -- spell ID -> shortest cooldown the spell can have

-- Shortest cooldown a spell can have: with its glyph, and with each talent
-- that shortens it at the rank that shortens it most. A child spell (e.g.
-- Misdirection's initial cast) can be cast again as soon as its parent can.
function HomeCheck:getMinSpellCooldown(spellID)
    local minCooldown = minSpellCooldowns[spellID]
    if minCooldown then
        return minCooldown
    end

    local spellInfo = self.spells[spellID]
    minCooldown = spellInfo.cd
    if spellInfo.glyph and type(spellInfo.glyph.cdr) == "number" and spellInfo.glyph.cdr < 0 then
        minCooldown = minCooldown + spellInfo.glyph.cdr
    end
    if spellInfo.upgradeTalents then
        for _, talent in ipairs(spellInfo.upgradeTalents) do
            local shortest = minCooldown
            for _, cdModifier in ipairs(talent.cdr) do
                -- As in getPlayerSpellCooldown: a share of the cooldown, or seconds
                local cooldown
                if cdModifier > 0 and cdModifier < 1 then
                    cooldown = minCooldown * (1 - cdModifier)
                else
                    cooldown = minCooldown + cdModifier
                end
                if cooldown < shortest then
                    shortest = cooldown
                end
            end
            minCooldown = shortest
        end
    end
    if spellInfo.parent and self.spells[spellInfo.parent] then
        minCooldown = math.min(minCooldown, self:getMinSpellCooldown(spellInfo.parent))
    end

    minSpellCooldowns[spellID] = minCooldown
    return minCooldown
end

---@param spellID number
---@param playerName string
---@param CDLeft number|boolean|nil
---@param target string|nil
---@param isRemote boolean|nil
---@param testMode boolean|nil
---@param handleSharedCooldowns boolean|nil
function HomeCheck:setCooldown(spellID, playerName, CDLeft, target, isRemote, testMode, handleSharedCooldowns)
    local spellConfig = self.spells[spellID]
    if not spellConfig then
        return
    end

    -- Also covers casts relayed by clients that still match spells by name only
    if not self:canPlayerHaveSpell(spellID, playerName) then
        return
    end

    -- Trinket proc variants should all update their configured trinket frame,
    -- even when that frame is currently absent or ready.
    if spellConfig.parent then
        local parentConfig = self.spells[spellConfig.parent]
        if parentConfig and parentConfig.trinket then
            spellID = spellConfig.parent
            spellConfig = parentConfig
        end
    end

    -- A late repeat of a cast we already handled
    if isRemote and CDLeft == true and not testMode and self:isLateRelayedCast(spellID, playerName) then
        return
    end

    -- A use seen in the combat log or reported by another addon. Equip
    -- cooldowns (startTrinketCooldown) are local numbers and do not count.
    if spellConfig.trinket and not testMode
            and (CDLeft == true or (isRemote and type(CDLeft) == "number" and CDLeft > 0)) then
        self:noteTrinketUse(spellID, playerName)
    end

    if spellConfig.pet and not testMode
            and (CDLeft == true or (isRemote and type(CDLeft) == "number" and CDLeft > 0)) then
        self:notePetSpellUse(spellID, playerName)
    end

    if spellID == 23989 and CDLeft == true then
        -- Readiness
        self:Readiness(playerName, isRemote)
    end
    if spellID == 14185 and CDLeft == true then
        -- Preparation
        self:Preparation(playerName, isRemote)
    end
    if spellID == 11958 and CDLeft == true then
        -- Cold Snap
        self:ColdSnap(playerName, isRemote)
    end

    if CDLeft == true and not testMode then
        self:noteSpellUse(spellID, playerName, target)
    elseif CDLeft == 0 then
        self:clearSpellUseBlock(spellID, playerName)
    end

    if handleSharedCooldowns then
        self:handleSharedCooldowns(spellID, playerName, CDLeft)
    end

    -- Relay every cast we see, so group members out of the caster's range still
    -- get it. Broadcast before the selfIgnore check: hiding our own cooldowns
    -- locally must not hide them from the group.
    if not isRemote and CDLeft == true then
        self:broadcastCast(spellID, playerName, target)
    end

    if self.db.global.selfIgnore and playerName == (self.playerName or UnitName("player")) then
        return
    end

    if not self:isSpellEnabled(spellID) then
        return
    end

    -- "Tanks only" applies to casts as well as to the roster refresh. A role that
    -- is not known yet (nil, talents not received) does not hide the cooldown;
    -- the refresh on their role change removes it if they are not a tank.
    if self:isSpellTanksOnly(spellID) then
        local role = self.LibGroupTalents:GetUnitRole(playerName)
        if role and role ~= "tank" then
            return
        end
    end

    if spellConfig.parent then
        local parentFrame = self:getCooldownFrame(playerName, spellConfig.parent)
        if parentFrame then
            if parentFrame.CDLeft ~= 0 then
                self:setTarget(parentFrame, target)
                return
            else
                self:removeCooldownFrames(playerName, spellConfig.parent)
            end
        end
    end

    local frame = self:createCooldownFrame(playerName, spellID, testMode)

    if CDLeft == true then
        CDLeft = self:getSpellCooldown(frame)
    end

    -- Only messages from other addons pass isRemote; a restored cooldown sets it below
    local fromComms = isRemote
    local storedCD = not testMode and self:getCooldownStorageEntry(playerName, spellID)
    if not CDLeft and frame.CDLeft == 0 and storedCD and storedCD.timestamp and storedCD.timestamp > time() then
        -- restoring CD info from SV
        CDLeft = storedCD.timestamp - time()
        target = storedCD.target
        -- unknown data source and reliability, treat it as remote
        isRemote = true
    end

    -- A target from our own combat log is the player the spell was cast on.
    -- Another addon's report of the same cast can name someone else: BLT names
    -- the caster's target, not the player a mouseover macro cast the spell on.
    -- Keep our own target while the cooldown runs.
    if isRemote and frame.localTarget and frame.CDLeft > 0 then
        target = frame.target
    else
        local previousTarget = frame.target
        target = self:setTarget(frame, target)
        if target and (target ~= previousTarget or not isRemote) then
            frame.localTarget = not isRemote
        end
    end

    if type(CDLeft) == "number" then
        if frame.isRemote then
            if isRemote then
                if frame.CDLeft > 5 then
                    if CDLeft >= frame.CDLeft and CDLeft - frame.CDLeft < 5 then
                        return discardIgnoredUpdate(self, frame)
                    end
                end
            else
                frame.isRemote = false
            end
        else
            if isRemote then
                if frame.CDLeft > 5 then
                    return discardIgnoredUpdate(self, frame)
                end
                if CDLeft >= frame.CDLeft and CDLeft - frame.CDLeft < 5 then
                    return discardIgnoredUpdate(self, frame)
                end
            else
                if CDLeft >= frame.CDLeft and CDLeft - frame.CDLeft < 2 then
                    return discardIgnoredUpdate(self, frame)
                end
            end
        end

        -- A ready bar keeps showing the target of the last cast. A message that
        -- reports a new cast without its target must not show that old target
        -- next to the new timer.
        if fromComms and not target and frame.CDLeft <= 0 and CDLeft > 0 then
            self:clearTarget(frame)
        end

        frame.CDLeft = CDLeft
    elseif frame.initialized then
        return
    end

    if childSpells[spellID] then
        for _, childSpellID in ipairs(childSpells[spellID]) do
            if self:getCooldownFrame(playerName, childSpellID) then
                if not target then
                    target = self:setTarget(frame, self:getTarget(playerName, childSpellID))
                end
                self:removeCooldownFrames(playerName, childSpellID)
            end
        end
    end

    frame.CDLeft = CDLeft or frame.CDLeft
    frame.CDReady = GetTime() + frame.CDLeft
    frame.isRemote = isRemote
    frame.CD = self:getSpellCooldown(frame)
    if frame.CD < frame.CDLeft then
        frame.CD = frame.CDLeft
    end

    if not testMode then
        local storedCD = self:getCooldownStorageEntry(playerName, spellID)
        storedCD.timestamp = frame.CDLeft > 0 and (time() + frame.CDLeft) or nil
    end

    if frame.CDLeft > 0 then
        frame.timerFontString:SetText(formatTimerText(frame.CDLeft))
        self:trackActiveCooldownFrame(frame)

        -- use shared updater instead of per-frame timers
        self:ensureSharedCDTimer()
    elseif not self:getSpellAlwaysShow(spellID) then
        self:removeCooldownFrames(playerName, spellID, true)
        self:repositionFrames(self:getSpellGroup(spellID))
        return
    else
        frame.timerFontString:SetText("R")
    end

    self:updateCooldownBarProgress(frame)

    self:queueSortFrames(self:getSpellGroup(spellID))

    self:setTimerColor(frame)

    frame.initialized = true
end

function HomeCheck:getCooldownFrame(playerName, spellID)
    return self.frameIndex[playerName] and self.frameIndex[playerName][spellID]
end

function HomeCheck:hasChildCooldownFrame(playerName, spellID)
    if childSpells[spellID] then
        for _, childSpellID in ipairs(childSpells[spellID]) do
            if self:getCooldownFrame(playerName, childSpellID) then
                return true
            end
        end
    end
    return false
end

function HomeCheck:trackActiveCooldownFrame(frame)
    if not frame or frame._inSharedTimer then
        return
    end

    frame._inSharedTimer = true
    self.activeCooldownFrames[#self.activeCooldownFrames + 1] = frame
end

function HomeCheck:untrackActiveCooldownFrame(frame)
    if not frame or not frame._inSharedTimer then
        return
    end

    frame._inSharedTimer = nil
    for i = 1, #self.activeCooldownFrames do
        if self.activeCooldownFrames[i] == frame then
            table.remove(self.activeCooldownFrames, i)
            break
        end
    end
end

function HomeCheck:getCooldownStorageEntry(playerName, spellID)
    if not playerName or not spellID then
        return nil
    end

    local playerCDs = self.db and self.db.realm and self.db.realm.CDs and self.db.realm.CDs[playerName]
    if not playerCDs then
        self.db.realm.CDs[playerName] = {}
        playerCDs = self.db.realm.CDs[playerName]
    end

    if not playerCDs[spellID] then
        playerCDs[spellID] = {}
    end

    return playerCDs[spellID]
end

-- Whether a saved cooldown of a player's spell is still running. Uses rawget
-- so that, unlike getCooldownStorageEntry(), it does not create saved entries.
function HomeCheck:hasStoredCooldown(playerName, spellID)
    local playerCDs = rawget(self.db.realm.CDs, playerName)
    local storedCD = playerCDs and rawget(playerCDs, spellID)
    return (storedCD and storedCD.timestamp and storedCD.timestamp > time()) and true or false
end

function HomeCheck:getCDLeft(playerName, spellID)
    local frame = self:getCooldownFrame(playerName, spellID)
    return frame and frame.CDLeft or 0
end

function HomeCheck:getTarget(playerName, spellID)
    local frame = self:getCooldownFrame(playerName, spellID)
    return frame and frame.target
end

function HomeCheck:getFactionDisplayTrinketItemID(spellConfig)
    local factionDisplay = spellConfig and spellConfig.trinketDisplayByFaction
    return factionDisplay and factionDisplay[UnitFactionGroup("player")]
end

-- Item ID of the trinket a player uses for a trinket spell, nil for other spells
function HomeCheck:getTrinketItemID(playerName, spellID)
    local spellConfig = self.spells[spellID]
    local trinketIDs = spellConfig and spellConfig.trinket
    if trinketIDs then
        return getEquippedTrinketItemID(self:getUnit(playerName), trinketIDs)
            or self:getFactionDisplayTrinketItemID(spellConfig)
            or getFirstTrinketItemID(trinketIDs)
    end
end

function HomeCheck:updateCooldownFrameIcon(frame)
    local itemID = self:getTrinketItemID(frame.playerName, frame.spellID)

    frame.trinketItemID = itemID
    local iconTexture = itemID and GetItemIcon(itemID)
    if not iconTexture then
        iconTexture = select(3, GetSpellInfo(frame.spellID))
    end
    -- Every update of an existing frame comes here, repeated reports included.
    -- Only this function sets the icon, so skip setting the same texture again.
    if frame.iconTexture ~= iconTexture then
        frame.icon:SetTexture(iconTexture)
        frame.iconTexture = iconTexture
    end
end

function HomeCheck:createCooldownFrame(playerName, spellID, testMode)
    local frame = self:getCooldownFrame(playerName, spellID)

    if frame then
        self:updateCooldownFrameIcon(frame)
        return frame
    end

    local group = self:getGroup(self:getSpellGroup(spellID))
    frame = table.remove(framePool)
    if frame then
        frame:SetParent(group)
        frame:ClearAllPoints()
        frame:Show()
    else
        frame = CreateFrame("Frame", nil, group)

        frame.icon = frame:CreateTexture(nil, "OVERLAY")

        frame.bar = CreateFrame("Frame", nil, frame)

        frame.bar.active = frame.bar:CreateTexture(nil, "ARTWORK")
        frame.bar.active:SetPoint("LEFT")
        frame.bar.inactive = frame.bar:CreateTexture(nil, "ARTWORK")
        frame.bar.inactive:SetPoint("RIGHT", 1, 0)
        frame.bar.inactive:SetPoint("LEFT", frame.bar.active, "RIGHT")

        frame.playerNameFontString = frame.bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        frame.playerNameFontString:SetTextColor(1, 1, 1, 1)
        frame.playerNameFontString:SetJustifyH("LEFT")

        frame.targetFontString = frame.bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        frame.targetFontString:SetPoint("LEFT", frame.playerNameFontString, "RIGHT", 1, 0)

        frame.timerFontString = frame.bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    end

    frame.playerName = playerName
    frame.spellID = spellID
    frame.CDLeft = 0
    frame.CDReady = nil
    frame.target = nil
    frame.localTarget = nil
    frame.targetNameWidth = 0
    frame.isRemote = nil
    frame.initialized = nil
    frame.timerText = nil
    frame._inSharedTimer = nil
    frame.testMode = testMode
    frame.class = self:getFrameClass(frame)
    frame.CD = self:getSpellCooldown(frame)

    self:updateCooldownFrameIcon(frame)

    frame.playerNameFontString:SetText(frame.playerName)
    frame.targetFontString:SetText("")
    frame.timerFontString:SetText("")

    self:applyGroupSettings(frame)
    self:clampPlayerNameIfTooLong(frame)

    self.frameIndex[playerName] = self.frameIndex[playerName] or {}
    self.frameIndex[playerName][spellID] = frame

    self:setupCooldownPinging(frame)

    table.insert(group.CooldownFrames, frame)
    self:updateFramesVisibility(self:getSpellGroup(spellID))
    return frame
end

local function cooldownFrameOnMouseDown(frame, button)
    if button == "LeftButton" and (IsShiftKeyDown() or IsControlKeyDown()) then
        local link
        if frame.trinketItemID then
            local _, itemLink = GetItemInfo(frame.trinketItemID)
            link = itemLink
        end
        -- GetSpellLink returns nil for spells the client cannot link
        link = link or GetSpellLink(frame.spellID) or GetSpellInfo(frame.spellID) or tostring(frame.spellID)
        local message = frame.playerName .. " " .. link
        if frame.CDLeft == 0 then
            message = message .. " READY"
        else
            if frame.target then
                message = message .. " (" .. frame.target .. ")"
            end
            message = message .. " " .. date("!%M:%S", frame.CDLeft)
        end
        if IsShiftKeyDown() then
            local channel = HomeCheck:getGroupChannel()
            if channel then
                HomeCheck:sendChatMessage(message, channel)
            end
        elseif IsControlKeyDown() then
            HomeCheck:sendChatMessage(message, "WHISPER", frame.playerName)
        end
    end
end

-- Chat and addon channel of the current group, nil when solo. Battlegrounds
-- need their own channel: RAID does not reach a battleground raid.
function HomeCheck:getGroupChannel()
    local _, instanceType = IsInInstance()
    if instanceType == "pvp" then
        return "BATTLEGROUND"
    elseif instanceType == "arena" then
        return "PARTY"
    end
    if GetNumRaidMembers() > 0 then
        return "RAID"
    elseif GetNumPartyMembers() > 0 then
        return "PARTY"
    end
end

-- Chat output (pings, announcements) is time critical. ChatThrottleLib queues
-- by prefix+chattype+target, so sending it as "HomeCheck" would put it in the
-- same FIFO pipe as the cooldown comms AceComm sends to RAID, behind every
-- relayed cast. Use a pipe of its own and the ALERT priority, which gets its
-- share of bandwidth ahead of the NORMAL traffic of all addons.
function HomeCheck:sendChatMessage(message, chatType, target)
    ChatThrottleLib:SendChatMessage("ALERT", "HomeCheckChat", message, chatType, nil, target)
end

-- Cooldown frames take clicks (pings) only while Shift or Ctrl is held, and
-- are click-through otherwise. One listener switches all of them, and only
-- when that changes: every frame listening for itself ran a handler per
-- frame on each press and release of any modifier key.
local cooldownFramesClickable = false
local modifierListener = CreateFrame("Frame")
modifierListener:RegisterEvent("MODIFIER_STATE_CHANGED")
modifierListener:SetScript("OnEvent", function()
    local clickable = (IsShiftKeyDown() or IsControlKeyDown()) and true or false
    if clickable == cooldownFramesClickable then
        return
    end
    cooldownFramesClickable = clickable

    for i = 1, #HomeCheck.groups do
        local frames = HomeCheck.groups[i].CooldownFrames
        for j = 1, #frames do
            frames[j]:EnableMouse(clickable)
        end
    end
end)

function HomeCheck:setupCooldownPinging(frame)
    frame:SetScript("OnMouseDown", cooldownFrameOnMouseDown)
    frame:EnableMouse(cooldownFramesClickable)
end

--- called when group sizing changes (icon, padding, etc.), or titleBar is toggled, or cooldown frame is added or removed
function HomeCheck:repositionFrames(groupIndex)
    if not groupIndex then
        for i = 1, #self.groups do
            self:repositionFrames(i)
        end
    else
        local titleBarHeight = 0
        if self:getIProp(groupIndex, "showTitleBar") and self.groups[groupIndex].titleBar and self.groups[groupIndex].titleBar:IsShown() then
            titleBarHeight = self:getIProp(groupIndex, "titleBarHeight")
        end
        for j = 1, #self.groups[groupIndex].CooldownFrames do
            self.groups[groupIndex].CooldownFrames[j]:SetPoint("TOPLEFT", 0, -titleBarHeight - (self:getIProp(groupIndex, "iconSize") + self:getIProp(groupIndex, "padding")) * (j - 1))
        end
    end
end

function HomeCheck:repositionTrinketFrames()
    -- Joining a raid observes the trinkets of many members in the same tick;
    -- reposition once for all of them.
    if self.trinketRepositionTimer then
        return
    end
    self.trinketRepositionTimer = self:ScheduleTimer(function()
        self.trinketRepositionTimer = nil
        self:repositionTrinketFramesNow()
    end, 0.05)
end

function HomeCheck:repositionTrinketFramesNow()
    -- Only the groups holding trinket spells change on a trinket refresh.
    local repositioned = {}
    for _, spellIDs in pairs(self.trinketSpellIndex) do
        for _, spellID in ipairs(spellIDs) do
            local groupIndex = self:getSpellGroup(spellID) or 1
            if not repositioned[groupIndex] and self.groups[groupIndex] then
                repositioned[groupIndex] = true
                self:repositionFrames(groupIndex)
            end
        end
    end
end

function HomeCheck:loadProfile()
    self:updateFeignAuraEventRegistration()
    self:updateTrinketInventoryEventRegistration()

    for i = 1, #self.groups do
        self.groups[i].anchor:ClearAllPoints()
        self.groups[i].anchor:SetPoint(self.db.profile[i].pos.point, self.db.profile[i].pos.relativeTo, self.db.profile[i].pos.relativePoint, self.db.profile[i].pos.xOfs, self.db.profile[i].pos.yOfs)
        -- Moving one spell moves every player's frame for that spell, which
        -- mutates this group's list. Iterate a snapshot so those moves cannot
        -- invalidate the indices still being processed.
        local frames = {}
        for _, frame in pairs(self.groups[i].CooldownFrames) do
            frames[#frames + 1] = frame
        end
        for _, frame in ipairs(frames) do
            local spellID = frame.spellID
            local groupIndex = self:getSpellGroup(spellID)
            if not groupIndex then
                -- A frame can outlive the spell configuration that created it (for
                -- example, after an addon update). Drop it instead of failing while
                -- applying the newly selected profile.
                self:removeCooldownFrames(frame.playerName, spellID)
            elseif i ~= groupIndex then
                self:moveFrameToGroup(spellID, i, groupIndex)
            else
                self:applyGroupSettings(frame)
                self:clampPlayerNameIfTooLong(frame)
            end
        end
        
        local frameWidth = self:getIProp(i, "frameWidth")
        self:resizeAnchor(self.groups[i], frameWidth)

        local titleText = self:getIProp(i, "titleText")
        local displayText = titleText
        if displayText == nil then
            displayText = L["Group"] .. " " .. i
        end
        self.groups[i].titleBar.text:SetText(displayText)
        local font = self.groups[i].titleBar.text:GetFont()
        self.groups[i].titleBar.text:SetFont(font, self:getIProp(i, "titleFontSize"))        
        local titlePosition = self:getIProp(i, "titlePosition")
        self.groups[i].titleBar.text:SetJustifyH((titlePosition == "l" and "LEFT") 
                                                or (titlePosition == "r" and "RIGHT") 
                                                or "CENTER")

        self.groups[i].titleBar:SetHeight(self:getIProp(i, "titleBarHeight"))                                                
        self.groups[i].titleBar:SetWidth(frameWidth)

        if self:getIProp(i, "showTitleBar") then
            self:showTitleBar(self.groups[i], i)
        else
            self:hideTitleBar(self.groups[i], i)
        end
    end

    self:updateRaidCooldowns()

    -- If test mode is enabled, then we refresh the test frames to reflect the new spell config
    if self.db.global.testMode then
        self:setTestMode(true)
    end

    self:sortFrames()
    if self.refreshSpellCategoryCounts then
        self.refreshSpellCategoryCounts(true)
    end

    -- The announced spells are part of the profile
    self:queueAnnouncePresence()
end

function HomeCheck:removeCooldownFrames(playerName, spellID, onlyWhenReady, startGroup, startIndex, testMode)
    local endGroup = #self.groups
    if spellID then
        -- A spell's frames, its child spells' included, are all in its group.
        -- Search every group only when the spell has no group setting.
        startGroup = self:getSpellGroup(spellID)
        endGroup = startGroup or endGroup
    end
    for i = startGroup or 1, endGroup do
        for j = startIndex or 1, #self.groups[i].CooldownFrames do
            if (
                    self.groups[i].CooldownFrames[j].playerName == playerName
                            and (not spellID or self.groups[i].CooldownFrames[j].spellID == spellID)
                            and (not onlyWhenReady or self.groups[i].CooldownFrames[j].CDLeft <= 0)
            ) or (
                    testMode 
                    and self.groups[i].CooldownFrames[j].testMode
                    and (not spellID or self.groups[i].CooldownFrames[j].spellID == spellID)
            ) then
                local frame = table.remove(self.groups[i].CooldownFrames, j)
                frame:Hide()
                self:untrackActiveCooldownFrame(frame)
                frame:SetScript("OnMouseDown", nil)
                frame:EnableMouse(false)
                if self.frameIndex[frame.playerName] then
                    self.frameIndex[frame.playerName][frame.spellID] = nil
                    if not next(self.frameIndex[frame.playerName]) then
                        self.frameIndex[frame.playerName] = nil
                    end
                end
                framePool[#framePool + 1] = frame
                self:updateFramesVisibility(i)
                if spellID then
                    break
                end
                return self:removeCooldownFrames(playerName, spellID, onlyWhenReady, i, j, testMode)
            end
        end

        if startIndex then
            -- reset start frame index when we proceed to next frames group
            startIndex = nil
        end
    end
end

function HomeCheck:updateRaidRoster(instant)
    if not instant then
        if updateRaidRosterScheduleTimer then
            -- update is scheduled
            return
        end

        if updateRaidRosterTimestamp and time() - updateRaidRosterTimestamp < updateRaidRosterCooldown then
            -- update is on cooldown
            updateRaidRosterScheduleTimer = self:ScheduleTimer(function()
                updateRaidRosterScheduleTimer = nil
                self:updateRaidRoster()
            end, updateRaidRosterCooldown)
            return
        end
    end

    -- Find the players whose frames should go, checking each player once
    local checkedPlayers = {}
    local departedPlayers = {}
    for i = 1, #self.groups do
        local frames = self.groups[i].CooldownFrames
        for j = 1, #frames do
            local frame = frames[j]
            local playerName = frame.playerName
            if not frame.testMode and not checkedPlayers[playerName] then
                checkedPlayers[playerName] = true
                if not UnitInRaid(playerName) and not UnitInParty(playerName) or not UnitIsConnected(playerName) then
                    departedPlayers[#departedPlayers + 1] = playerName
                end
            end
        end
    end
    for _, playerName in ipairs(departedPlayers) do
        self:removeCooldownFrames(playerName)
    end

    self:queueRaidCooldownsRefresh()
    self:updateFramesVisibility()
    updateRaidRosterTimestamp = time()
end

-- Spread refresh of the whole roster: joining a big raid refreshes every
-- member, which creates most of the cooldown frames. Doing that in one frame
-- caused a visible hitch on slower PCs, so a few members are done per frame.
local rosterRefreshPerFrame = 5
local rosterRefreshQueue = {}   -- player names still to refresh
local rosterRefreshClasses = {} -- player name -> class token from the roster
local rosterRefreshIndex = 1
local rosterRefreshFrame = CreateFrame("Frame")
rosterRefreshFrame:Hide()

local function cancelSpreadRaidCooldowns()
    rosterRefreshFrame:Hide()
    table.wipe(rosterRefreshQueue)
    table.wipe(rosterRefreshClasses)
    rosterRefreshIndex = 1
end

rosterRefreshFrame:SetScript("OnUpdate", function()
    local self = HomeCheck
    local lastIndex = rosterRefreshIndex + rosterRefreshPerFrame - 1
    for i = rosterRefreshIndex, lastIndex do
        local playerName = rosterRefreshQueue[i]
        if not playerName then
            break
        end
        -- The roster can change while the refresh is spread out
        if self:isPlayerInGroup(playerName) and UnitIsConnected(playerName) then
            local playerUnit = self:getUnit(playerName)
            local isDead = UnitIsDeadOrGhost(playerName)
            if playerUnit.dead ~= isDead then
                playerUnit.dead = isDead
            end
            self:refreshPlayerCooldowns(playerName, rosterRefreshClasses[playerName])
        end
    end
    rosterRefreshIndex = lastIndex + 1

    if rosterRefreshIndex > #rosterRefreshQueue then
        cancelSpreadRaidCooldowns()
        self:repositionFrames()
        self:updateFramesVisibility()
    end
end)

-- Like updateRaidCooldowns(), but spread over several frames in a raid.
-- A request while one is running starts it over with the current roster.
function HomeCheck:queueRaidCooldownsRefresh()
    if numRaidMembers <= 0 then
        cancelSpreadRaidCooldowns()
        return self:updateRaidCooldowns()
    end

    cancelSpreadRaidCooldowns()
    for i = 1, 40 do
        local playerName, _, _, _, _, class, _, online = GetRaidRosterInfo(i)
        if playerName and online then
            playerName = self:normalizePlayerName(playerName) or playerName
            if rosterRefreshClasses[playerName] == nil then
                rosterRefreshQueue[#rosterRefreshQueue + 1] = playerName
            end
            rosterRefreshClasses[playerName] = class or false
        end
    end
    for playerName, class in pairs(rosterRefreshClasses) do
        if class == false then
            rosterRefreshClasses[playerName] = nil
        end
    end

    if #rosterRefreshQueue > 0 then
        rosterRefreshFrame:Show()
    else
        self:repositionFrames()
    end
end

function HomeCheck:updateRaidCooldowns()
    -- A full refresh covers any spread one still running
    cancelSpreadRaidCooldowns()
    if numRaidMembers > 0 then
        for i = 1, 40 do
            local playerName, _, _, _, _, class, _, online, isDead = GetRaidRosterInfo(i)
            if playerName and online then
                playerName = self:normalizePlayerName(playerName) or playerName
                local playerUnit = self:getUnit(playerName)
                if playerUnit.dead ~= isDead then
                    playerUnit.dead = isDead
                end
                self:refreshPlayerCooldowns(playerName, class)
            end
        end
    else
        local isDead = UnitIsDeadOrGhost("player")
        local playerName = self:UnitNameWithRealm("player")
        local playerUnit = self:getUnit(playerName)
        if playerUnit.dead ~= isDead then
            playerUnit.dead = isDead
        end
        self:refreshPlayerCooldowns(playerName)
        for i = 1, numPartyMembers do
            if UnitIsConnected("party" .. i) then
                playerName = self:UnitNameWithRealm("party" .. i)
                isDead = UnitIsDeadOrGhost("party" .. i)
                local playerUnit = self:getUnit(playerName)
                if playerUnit.dead ~= isDead then
                    playerUnit.dead = isDead
                end
                self:refreshPlayerCooldowns(playerName)
            end
        end
    end
    self:repositionFrames()
end

function HomeCheck:getRefreshSpellIDs(class, trinketsOnly, playerRace)
    if not playerRace then
        local _, raceToken = UnitRace("player")
        playerRace = raceToken
    end
    local cacheKey = (trinketsOnly and "trinket_" or "all_") .. tostring(class) .. "_" .. tostring(playerRace)
    local cached = self.classSpellCache[cacheKey]
    if cached then
        return cached
    end

    local spellIDs = {}
    for spellID, spellConfig in pairs(self.spells) do
        local abilityConfig = spellConfig.parent and self.spells[spellConfig.parent] or spellConfig
        if (not trinketsOnly or abilityConfig.trinket)
            and ((not spellConfig.class and not spellConfig.race) or (spellConfig.class and spellConfig.class == class) or (spellConfig.race and spellConfig.race == playerRace)) then
            spellIDs[#spellIDs + 1] = spellID
        end
    end

    self.classSpellCache[cacheKey] = spellIDs
    return spellIDs
end

function HomeCheck:refreshPlayerCooldowns(playerName, class, trinketsOnly)
    if not class then
        class = select(2, UnitClass(playerName))
    end

    local shouldIgnoreSelf = self.db.global.selfIgnore and playerName == self.playerName
    local role
    local roleChecked = false
    local _, playerRace = UnitRace(playerName)
    local spellIDs = self:getRefreshSpellIDs(class, trinketsOnly, playerRace)

    for _, spellID in ipairs(spellIDs) do
        local spellConfig = self.spells[spellID]
        local abilityConfig = spellConfig.parent and self.spells[spellConfig.parent] or spellConfig
        -- nil while it is not known yet: their trinkets or talents have not been seen
        local hasAbility
        if self.db.profile.spells[spellID] and self:isSpellEnabled(spellID) then
            hasAbility = self:UnitHasAbility(playerName, spellID)
        else
            hasAbility = false
        end

        if hasAbility and self:isSpellTanksOnly(spellID) then
            if not roleChecked then
                role = self.LibGroupTalents:GetUnitRole(playerName)
                roleChecked = true
            end
            -- The role of a class that can tank is nil until their talents are known
            if role == nil then
                hasAbility = nil
            else
                hasAbility = role == "tank"
            end
        end

        if hasAbility == nil and not shouldIgnoreSelf then
            -- Their trinkets or talents are not known yet. Keep the current frame,
            -- e.g. a cooldown seen used, until we can confirm whether they have it.
        elseif hasAbility and not shouldIgnoreSelf then
            if not spellConfig.parent then
                local frame = self:getCooldownFrame(playerName, spellID)
                if frame then
                    if abilityConfig.trinket then
                        self:updateCooldownFrameIcon(frame)
                    end
                    frame.CD = self:getSpellCooldown(frame)
                    self:updateCooldownBarProgress(frame)
                elseif not self:hasChildCooldownFrame(playerName, spellID)
                        and (self:getSpellAlwaysShow(spellID) or self:hasStoredCooldown(playerName, spellID)) then
                    -- A child frame (e.g. Misdirection's initial cast) stands in for
                    -- the parent; creating the parent frame would remove it.
                    -- A ready spell that is not always shown has no frame, so only
                    -- call setCooldown when it shows the spell or restores a saved
                    -- cooldown; otherwise it would create a frame and remove it at once.
                    self:setCooldown(spellID, playerName)
                end
            end
        elseif self:getCooldownFrame(playerName, spellID) then
            -- Only scan the frame list when this player actually has the frame.
            self:removeCooldownFrames(playerName, spellID)
        end
    end
end

-- Whether a player can have a spell, as far as we know. Spells matched by name
-- instead of ID can belong to another class or race (Death Knight and Warlock
-- Death Coil, the Berserking weapon enchant and Troll racial), or be a buff
-- sharing a trinket proc's name.
function HomeCheck:canPlayerHaveSpell(spellID, playerName, matchedByName)
    local spellConfig = self.spells[spellID]
    local abilityConfig = spellConfig.parent and self.spells[spellConfig.parent] or spellConfig

    -- Class and race are unknown for test frames and units not loaded yet
    local requiredClass = spellConfig.class or abilityConfig.class
    if requiredClass then
        local _, class = UnitClass(playerName)
        if class and class ~= requiredClass then
            return false
        end
    end

    local requiredRace = spellConfig.race or abilityConfig.race
    if requiredRace then
        local _, race = UnitRace(playerName)
        if race and race ~= requiredRace then
            return false
        end
    end

    -- A use reported by spell ID proves the trinket is equipped (noteTrinketUse),
    -- but a name match only counts when our snapshot of their trinkets allows it.
    if matchedByName and abilityConfig.trinket
            and self:UnitTrinketEquipped(playerName, abilityConfig.trinket) == false then
        return false
    end

    return true
end

function HomeCheck:UnitHasAbility(playerName, spellID)
    if self.spells[spellID].parent then
        spellID = self.spells[spellID].parent
    end

    if self.spells[spellID].trinket then
        -- trinket proc
        local usedTrinketSpells = self:getUnit(playerName).usedTrinketSpells
        if usedTrinketSpells and usedTrinketSpells[spellID] then
            -- Used since our last snapshot of their trinkets
            return true
        end
        return self:UnitTrinketEquipped(playerName, self.spells[spellID].trinket)
    end

    if self.spells[spellID].faction and playerFaction ~= self.spells[spellID].faction then
        return false
    end

    if self.spells[spellID].race then
        local _, playerRace = UnitRace(playerName)
        if playerRace ~= self.spells[spellID].race then
            return false
        end
    end

    if self.spells[spellID].levelLearned and UnitLevel(playerName) < self.spells[spellID].levelLearned then
        return false
    end

    local talent = self.spells[spellID].talent
    if talent then
        -- The spell is the talent, unless the spell ID of another talent is given
        local talentSpellID = type(talent) == "number" and talent or spellID
        if not self.spellInfo[talentSpellID] then
            self.spellInfo[talentSpellID] = GetSpellInfo(talentSpellID)
        end

        if self.LibGroupTalents:UnitHasTalent(playerName, self.spellInfo[talentSpellID]) then
            return true
        end
        -- UnitHasTalent is also nil while their talents have not been received.
        -- Return nil then, so a cooldown already seen used is kept.
        if not self.LibGroupTalents:GetUnitTalentSpec(playerName) then
            return nil
        end
        return false
    end

    if self.spells[spellID].pet then
        -- Pets can lack the spell: hunter pet talents, warlock demons other than Felhunters
        return self:petHasSpell(playerName, spellID)
    end

    -- Check for Improved Lay on Hands talent for Paladins
    if spellID == 48788 and self.db.profile.spells[spellID].improvedLoHOnly then
        -- Talent info is nil until LibGroupTalents knows the player's class
        return (select(5, self.LibGroupTalents:GetTalentInfo(
                        playerName,
                        self.spells[spellID].upgradeTalents[1].talentTab,
                        self.spells[spellID].upgradeTalents[1].talentIndex)
                    ) or 0) > 0
    end

    return true
end

function HomeCheck:saveFramePosition(groupIndex)
    local point, relativeTo, relativePoint, xOfs, yOfs = self.groups[groupIndex].anchor:GetPoint()
    self.db.profile[groupIndex].pos = {
        point = point,
        -- A dragged frame can report no relative frame (the screen). Restoring nil
        -- would anchor to the group frame, which is itself anchored to this anchor.
        relativeTo = relativeTo and relativeTo:GetName() or "UIParent",
        relativePoint = relativePoint,
        xOfs = xOfs,
        yOfs = yOfs
    }
end

function HomeCheck:stopGroupDragging(frameGroup, groupIndex)
    if not frameGroup.isBeingDragged then
        return
    end

    frameGroup.isBeingDragged = false
    frameGroup.anchor:StopMovingOrSizing()
    frameGroup:SetScript("OnUpdate", nil)
    self:saveFramePosition(groupIndex)
end

-- Whether a cast of a spell that resets other cooldowns (Readiness,
-- Preparation, Cold Snap) repeats the one we last handled. Their spell need
-- not be tracked, so there may be no bar to tell (see isLateRelayedCast). A
-- cast reported by a message can arrive long after the cast, and cannot be a
-- new one until the spell's own cooldown has run.
local function isRepeatedReset(self, timestamps, playerName, spellID, isRemote)
    local last = timestamps[playerName]
    if not last then
        return false
    end

    local elapsed = time() - last
    return elapsed < 100 or (isRemote and elapsed < self:getMinSpellCooldown(spellID) * 0.9) or false
end

function HomeCheck:Readiness(hunterName, isRemote)
    if isRepeatedReset(self, ReadinessTimestamp, hunterName, 23989, isRemote) then
        return
    end

    local refreshSpellIDs = {}
    for i = 1, #self.groups do
        for j = 1, #self.groups[i].CooldownFrames do
            -- Readiness resets hunter abilities only, not racials, trinkets or pet abilities
            if self.groups[i].CooldownFrames[j].playerName == hunterName
            and self.spells[self.groups[i].CooldownFrames[j].spellID].class == "HUNTER"
            and not self.spells[self.groups[i].CooldownFrames[j].spellID].pet
            and self.groups[i].CooldownFrames[j].spellID ~= 34477
            and self.groups[i].CooldownFrames[j].spellID ~= 23989
            and self.groups[i].CooldownFrames[j].spellID ~= 19574 then
                table.insert(refreshSpellIDs, self.groups[i].CooldownFrames[j].spellID)
            end
        end
    end

    for _, spellID in ipairs(refreshSpellIDs) do
        self:setCooldown(spellID, hunterName, 0)
    end

    ReadinessTimestamp[hunterName] = time()
end

function HomeCheck:Preparation(rogueName, isRemote)
    if isRepeatedReset(self, PreparationTimestamp, rogueName, 14185, isRemote) then
        return
    end

    local rogueHasPreparationGlyph = self:UnitHasGlyph(rogueName, 56819)
    local refreshSpellIDs = {}
    for i = 1, #self.groups do
        for j = 1, #self.groups[i].CooldownFrames do
            if self.groups[i].CooldownFrames[j].playerName == rogueName 
            and ((self.groups[i].CooldownFrames[j].spellID == 5277
                    or self.groups[i].CooldownFrames[j].spellID == 11305
                    or self.groups[i].CooldownFrames[j].spellID == 26889
                    or self.groups[i].CooldownFrames[j].spellID == 14177)
                or (rogueHasPreparationGlyph
                    and (self.groups[i].CooldownFrames[j].spellID == 1766
                        or self.groups[i].CooldownFrames[j].spellID == 51722
                        or self.groups[i].CooldownFrames[j].spellID == 13877))) then
                table.insert(refreshSpellIDs, self.groups[i].CooldownFrames[j].spellID)
            end
        end
    end

    for _, spellID in ipairs(refreshSpellIDs) do
        self:setCooldown(spellID, rogueName, 0)
    end

    PreparationTimestamp[rogueName] = time()
end

function HomeCheck:ColdSnap(mageName, isRemote)
    if isRepeatedReset(self, ColdSnapTimestamp, mageName, 11958, isRemote) then
        return
    end

    local refreshSpellIDs = {}
    for i = 1, #self.groups do
        for j = 1, #self.groups[i].CooldownFrames do
            if self.groups[i].CooldownFrames[j].playerName == mageName 
            and (self.groups[i].CooldownFrames[j].spellID == 42917
                    or self.groups[i].CooldownFrames[j].spellID == 43039
                    or self.groups[i].CooldownFrames[j].spellID == 44572
                    or self.groups[i].CooldownFrames[j].spellID == 12472
                    or self.groups[i].CooldownFrames[j].spellID == 31687
                    or self.groups[i].CooldownFrames[j].spellID == 45438
                    or self.groups[i].CooldownFrames[j].spellID == 43012) then
                table.insert(refreshSpellIDs, self.groups[i].CooldownFrames[j].spellID)
            end
        end
    end

    for _, spellID in ipairs(refreshSpellIDs) do
        self:setCooldown(spellID, mageName, 0)
    end

    ColdSnapTimestamp[mageName] = time()
end

-- Drop the entries of session state that can no longer change an outcome, so
-- the tables do not grow with every player seen (battlegrounds). Each check
-- treats a missing entry as it treats an expired one. Called every heartbeat.
local resetTimestamps = {
    [23989] = ReadinessTimestamp,
    [14185] = PreparationTimestamp,
    [11958] = ColdSnapTimestamp,
}

function HomeCheck:pruneSessionState()
    local now = GetTime()

    -- A cast this old is past the aura tick window (see the combat log handler)
    for key, castTime in pairs(auraTickCastTimes) do
        if now - castTime >= AURA_TICK_WINDOW then
            auraTickCastTimes[key] = nil
        end
    end

    -- A broadcast this old no longer coalesces a repeat (see broadcastCast)
    for key, last in pairs(lastBroadcasts) do
        if now - last.time >= BROADCAST_COALESCE_WINDOW then
            lastBroadcasts[key] = nil
        end
    end

    -- A reset this old is no longer a repeat, local or remote (see isRepeatedReset)
    local currentTime = time()
    for spellID, timestamps in pairs(resetTimestamps) do
        local repeatWindow = math.max(100, self:getMinSpellCooldown(spellID) * 0.9)
        for playerName, resetTime in pairs(timestamps) do
            if currentTime - resetTime >= repeatWindow then
                timestamps[playerName] = nil
            end
        end
    end

    -- Only a hunter seen in Feign Death needs their state kept
    for playerName, state in pairs(feignDebugState) do
        if not state then
            feignDebugState[playerName] = nil
        end
    end
end

function HomeCheck:GSProc(targetName)
    local spellGroup = self:getSpellGroup(47788)
    for i = #self.groups[spellGroup].CooldownFrames, 1, -1 do
        local frame = self.groups[spellGroup].CooldownFrames[i]
        if frame.spellID == 47788
                and frame.target == targetName
                and frame.CDLeft > 0 then
            -- The 3 minute cooldown runs from the cast, not from the proc. The frame
            -- started its (possibly glyph-shortened) cooldown at the cast, so the
            -- difference between its full and remaining cooldown is the time since.
            local elapsed = frame.CD - frame.CDLeft
            if elapsed < 0 then
                elapsed = 0
            end
            self:setCooldown(47788, frame.playerName, 180 - elapsed)
            break
        end
    end
end

function HomeCheck:queueSortFrames(groupIndex)
    if not self.pendingSortGroups then
        self.pendingSortGroups = {}
    end

    if groupIndex then
        self.pendingSortGroups[groupIndex] = true
    else
        for i = 1, #self.groups do
            self.pendingSortGroups[i] = true
        end
    end

    if self.sortTimer then
        return
    end

    self.sortTimer = self:ScheduleTimer(function()
        self.sortTimer = nil
        local pending = self.pendingSortGroups
        self.pendingSortGroups = {}

        for i in pairs(pending) do
            if self.groups[i] then
                self:sortFrames(i)
            end
        end
    end, 0.05)
end

function HomeCheck:sortFrames(groupIndex)
    if not groupIndex then
        for i = 1, #self.groups do
            self:sortFrames(i)
        end
        return
    end

    local frames = self.groups[groupIndex].CooldownFrames
    if #frames > 1 then
        _G.table.sort(frames, function(a, b)
            return self:cooldownSorter(a, b)
        end)
    end
    self:repositionFrames(groupIndex)
end

---cooldownSorter
---@param frame1 table cooldown frame to be moved
---@param frame2 table cooldown frame to compare against
---@return boolean true if frame1 should be above frame2
function HomeCheck:cooldownSorter(frame1, frame2)
    local groupIndex = self:getSpellGroup(frame1.spellID)
    local spellId1 = self.spells[frame1.spellID].parent or frame1.spellID
    local spellId2 = self.spells[frame2.spellID].parent or frame2.spellID
    if (self:getIProp(groupIndex, "rangeUngroup")) then 
        local range1 = self:getUnit(frame1.playerName).range or 0
        local range2 = self:getUnit(frame2.playerName).range or 0
        if range1 == 0 and range2 > 0 then
            return false
        elseif range1 > 0 and range2 == 0 then
            return true
        end
    end

    if self.db.profile.spells[spellId1].priority > self.db.profile.spells[spellId2].priority then
        return true
    elseif self.db.profile.spells[spellId1].priority < self.db.profile.spells[spellId2].priority then
        return false
    end

    if spellId1 == spellId2 then
        if frame1.playerName == frame2.playerName then
            return false
        end
        return frame1.playerName < frame2.playerName
    end

    if spellId1 > spellId2 then
        -- attempt to group spells by ID
        return true
    elseif spellId1 < spellId2 then
        return false
    end

    if frame1.playerName == frame2.playerName then
        return false
    end
    return frame1.playerName < frame2.playerName
end

function HomeCheck:resizeAnchor(frameGroup, width)
    frameGroup.anchor:SetWidth(width)
    frameGroup.anchor.dragHandle:SetWidth(width / anchorHandleProportion)
end

function HomeCheck:getGroup(i)
    i = i or 1
    if self.groups[i] then
        return self.groups[i]
    end
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:SetFrameStrata("LOW")
    frame:ClearAllPoints()

    frame.anchor = CreateFrame("Frame", nil, frame)
    frame.anchor:SetClampedToScreen(true)
    -- The width can be inherited from another group
    frame.anchor:SetSize(self:getIProp(i, "frameWidth"), 8)
    frame.anchor:SetPoint(self.db.profile[i].pos.point, self.db.profile[i].pos.relativeTo, self.db.profile[i].pos.relativePoint, self.db.profile[i].pos.xOfs, self.db.profile[i].pos.yOfs)
    frame.anchor:SetFrameStrata("MEDIUM")
    frame.anchor:SetMovable(true)
    
    frame.isBeingDragged = false
    local function stopDragging()
        self:stopGroupDragging(frame, i)
    end

    local function startDragging(movingFrame)
        frame.isBeingDragged = true
        movingFrame:StartMoving()
        frame:SetScript("OnUpdate", function()
            -- OnDragStop can be missed if another UI frame takes over while
            -- dragging. Stop as soon as the initiating mouse button is up.
            if not IsMouseButtonDown("LeftButton") then
                stopDragging()
            end
        end)
    end

    frame:SetScript("OnHide", stopDragging)
    frame.anchor:RegisterForDrag("LeftButton")
    frame.anchor:SetScript("OnDragStart", function(s)
        startDragging(s)
    end)
    frame.anchor:SetScript("OnDragStop", function()
        stopDragging()
    end)
    
    -- Create drag handle line in the center
    frame.anchor.dragHandle = frame.anchor:CreateTexture(nil, "OVERLAY")
    frame.anchor.dragHandle:SetHeight(1)
    frame.anchor.dragHandle:SetWidth(self:getIProp(i, "frameWidth") / anchorHandleProportion)
    frame.anchor.dragHandle:SetPoint("CENTER", frame.anchor, "CENTER", 1, 0)
    frame.anchor.dragHandle:SetTexture("Interface\\ChatFrame\\ChatFrameBackground")
    frame.anchor.dragHandle:SetVertexColor(1, 1, 1, 0.7)
    frame.anchor.dragHandle:Hide()
    
    -- Show/hide drag handle on hover
    frame.anchor:SetScript("OnEnter", function(s)
        s.dragHandle:Show()
    end)
    frame.anchor:SetScript("OnLeave", function(s)
        s.dragHandle:Hide()
    end)

    frame:SetAllPoints(frame.anchor)

    -- Create title bar
    frame.titleBar = CreateFrame("Frame", nil, frame)
    frame.titleBar:SetHeight(self:getIProp(i, "titleBarHeight"))
    frame.titleBar:SetWidth(self:getIProp(i, "frameWidth"))
    frame.titleBar:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, 0)

    -- Setup dragging on the title bar
    frame.titleBar:RegisterForDrag("LeftButton")
    frame.titleBar:SetScript("OnDragStart", function()
        startDragging(frame.anchor)
    end)
    frame.titleBar:SetScript("OnDragStop", function()
        stopDragging()
    end)

    self:updateSafeDragging(frame, i)

    -- Visual feedback when hovering over title bar
    frame.titleBar.groupIndex = i
    frame.titleBar:SetScript("OnEnter", function(titleBar)
        local groupIndex = titleBar.groupIndex
        local bgColor = self:getIProp(groupIndex, "titleBackgroundColor")
        titleBar.bg:SetVertexColor(bgColor[1] * 1.2, bgColor[2] * 1.2, bgColor[3] * 1.2, bgColor[4])
    end)
    frame.titleBar:SetScript("OnLeave", function(titleBar)
        local groupIndex = titleBar.groupIndex
        local bgColor = self:getIProp(groupIndex, "titleBackgroundColor")
        titleBar.bg:SetVertexColor(bgColor[1], bgColor[2], bgColor[3], bgColor[4])
    end)

    -- Title background (optional)
    frame.titleBar.bg = frame.titleBar:CreateTexture(nil, "BACKGROUND")
    frame.titleBar.bg:SetAllPoints(frame.titleBar)
    frame.titleBar.bg:SetTexture("Interface\\ChatFrame\\ChatFrameBackground")
    local bgColor = self:getIProp(i, "titleBackgroundColor")
    frame.titleBar.bg:SetVertexColor(bgColor[1], bgColor[2], bgColor[3], bgColor[4])
    -- Store color values on frame to avoid closure capture
    frame.titleBar.bgColorR = bgColor[1]
    frame.titleBar.bgColorG = bgColor[2]
    frame.titleBar.bgColorB = bgColor[3]
    frame.titleBar.bgColorA = bgColor[4]

    -- Title text
    frame.titleBar.text = frame.titleBar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.titleBar.text:SetPoint("LEFT", frame.titleBar, "LEFT", 2, 0)
    frame.titleBar.text:SetPoint("RIGHT", frame.titleBar, "RIGHT", -2, 0)
    local titleText = self:getIProp(i, "titleText")
    local displayText = titleText
    if displayText == nil then
        displayText =  L["Group"] .. " " .. i
    end
    frame.titleBar.text:SetText(displayText)
    frame.titleBar.text:SetTextColor(1, 1, 1, 1)
    local font = frame.titleBar.text:GetFont()
    frame.titleBar.text:SetFont(font, self:getIProp(i, "titleFontSize"))
    self:setTitlePosition(frame, i)

    -- Show/hide title bar based on settings
    if self:getIProp(i, "showTitleBar") then
        self:showTitleBar(frame, i)
    else
        self:hideTitleBar(frame, i)
    end

    frame.CooldownFrames = {}

    frame:Hide()

    table.insert(self.groups, frame)
    return frame
end

function HomeCheck:showTitleBar(frame, groupIndex)
    frame.anchor:Hide()
    frame.titleBar:Show()
end

function HomeCheck:hideTitleBar(frame, groupIndex)
    frame.titleBar:Hide()
    frame.anchor:Show()
end

function HomeCheck:updateSafeDragging(frameGroup, groupIndex)
    frameGroup.titleBar:UnregisterEvent("MODIFIER_STATE_CHANGED")
    frameGroup.titleBar:SetScript("OnEvent", nil)
    frameGroup.anchor:UnregisterEvent("MODIFIER_STATE_CHANGED")
    frameGroup.anchor:SetScript("OnEvent", nil)

    local isSafeDraggingEnabled = self.db.global.safeDragging
    if isSafeDraggingEnabled then
        frameGroup.titleBar:RegisterEvent("MODIFIER_STATE_CHANGED")
        frameGroup.titleBar:SetScript("OnEvent", function(frame, event)
            if event == "MODIFIER_STATE_CHANGED" then
                local shouldBeClickable = IsShiftKeyDown()
                -- If Shift is released while dragging, complete the drag gracefully
                if not shouldBeClickable and frameGroup.isBeingDragged then
                    self:stopGroupDragging(frameGroup, groupIndex)
                end
                frameGroup.titleBar:EnableMouse(shouldBeClickable)
            end
        end)
        frameGroup.anchor:RegisterEvent("MODIFIER_STATE_CHANGED")
        frameGroup.anchor:SetScript("OnEvent", function(frame, event)
            if event == "MODIFIER_STATE_CHANGED" then
                 local shouldBeClickable = IsShiftKeyDown()
                -- If Shift is released while dragging, complete the drag gracefully
                if not shouldBeClickable and frameGroup.isBeingDragged then
                    self:stopGroupDragging(frameGroup, groupIndex)
                end
                frameGroup.anchor:EnableMouse(shouldBeClickable)
            end
        end)
    end

    frameGroup.titleBar:EnableMouse(not isSafeDraggingEnabled)
    frameGroup.anchor:EnableMouse(not isSafeDraggingEnabled)
end

function HomeCheck:setTarget(frame, target)
    if not target or self.spells[frame.spellID].notarget then
        return
    end

    if target == frame.target then
        return target
    end

    if self.spells[frame.spellID].noself and target == frame.playerName then
        return
    end

    -- Make room for target name if the player name is too big
    if (frame.targetNameWidth and frame.targetNameWidth > 0) then
        frame.targetFontString:SetWidth(frame.targetNameWidth)
    end

    frame.target = target
    local storedCD = not frame.testMode and self:getCooldownStorageEntry(frame.playerName, frame.spellID)
    if storedCD then
        storedCD.target = target
    end
    frame.targetFontString:SetText(target)
    local class = select(2, UnitClass(target))
    local targetClassColor = class and RAID_CLASS_COLORS[class]
    if targetClassColor then
        frame.targetFontString:SetTextColor(targetClassColor.r, targetClassColor.g, targetClassColor.b, 1)
    else
        -- Pets and players outside the group have no class here. Reset the colour
        -- so a recycled frame does not keep the previous target's class colour.
        frame.targetFontString:SetTextColor(NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b, 1)
    end
    return target
end

function HomeCheck:clearTarget(frame)
    if not frame.target then
        return
    end

    frame.target = nil
    frame.localTarget = nil
    local storedCD = not frame.testMode and self:getCooldownStorageEntry(frame.playerName, frame.spellID)
    if storedCD then
        storedCD.target = nil
    end
    frame.targetFontString:SetText("")
    -- A clamped player name gives the target a fixed width; give it back
    self:clampPlayerNameIfTooLong(frame)
end

-- Class of a cooldown frame's player, nil while it cannot be looked up yet.
-- Trinkets and racials have no class of their own, so the player's is used.
function HomeCheck:getFrameClass(frame)
    local spellClass = self.spells[frame.spellID].class
    if spellClass then
        return spellClass
    end

    -- Our own name may not resolve as a unit yet while logging in
    if frame.testMode or frame.playerName == self.playerName then
        return (select(2, UnitClass("player")))
    end
    return (select(2, UnitClass(frame.playerName)))
end

function HomeCheck:setBarColor(frame)
    -- The class may have been unavailable when the frame was created; the units
    -- timer calls this every second, so the colour corrects itself.
    if not frame.class then
        frame.class = self:getFrameClass(frame)
    end

    local unit = self:getUnit(frame.playerName)
    local dimmed = unit.dead or (unit.range == 0 and self:getIPropBySpellId(frame.spellID, "rangeDimout"))
    local opacity = self:getIPropBySpellId(frame.spellID, "opacity")
    local red, green, blue

    if dimmed then
        red, green, blue = 0.5, 0.5, 0.5
    else
        local playerClassColor = frame.class and RAID_CLASS_COLORS[frame.class]
        if playerClassColor then
            red, green, blue = playerClassColor.r, playerClassColor.g, playerClassColor.b
        else
            -- A class may be unavailable while a roster member is offline or
            -- when a trinket cooldown has no class-specific spell metadata.
            red, green, blue = 1, 1, 1
        end
    end

    if frame.barColorRed ~= red or frame.barColorGreen ~= green
            or frame.barColorBlue ~= blue or frame.barColorOpacity ~= opacity then
        frame.bar.active:SetVertexColor(red, green, blue, opacity)
        frame.barColorRed, frame.barColorGreen, frame.barColorBlue, frame.barColorOpacity = red, green, blue, opacity
    end
end

function HomeCheck:setTimerColor(frame)
    local red, green, blue
    if self:getUnit(frame.playerName).dead then
        red, green, blue = 1, 0, 0
    elseif frame.CDLeft <= 0 then
        if not self:getSpellAlwaysShow(frame.spellID) then
            return
        end
        red, green, blue = 0, 1, 0
    else
        red, green, blue = 0.9, 0.7, 0
    end

    if frame.timerColorRed ~= red or frame.timerColorGreen ~= green or frame.timerColorBlue ~= blue then
        frame.timerFontString:SetTextColor(red, green, blue, 1)
        frame.timerColorRed, frame.timerColorGreen, frame.timerColorBlue = red, green, blue
    end
end

function HomeCheck:getSpellCooldown(frame)
    return self:getPlayerSpellCooldown(frame.spellID, frame.playerName, frame.CDLeft)
end

-- Full cooldown of a spell for a player, also usable when the player has no frame for it
function HomeCheck:getPlayerSpellCooldown(spellID, playerName, CDLeft)
    -- Guardian Spirit workaround
    if spellID == 47788 then
        if (CDLeft or 0) > self.spells[spellID].cd then
            return 180
        end
        if not self:UnitHasGlyph(playerName, 63231, true) then
            return 180
        end
    end

    local spellInfo = self.spells[spellID]
    local spellCooldown = spellInfo.cd

    -- Apply cdr from Glyphs
    if spellInfo.glyph and self:UnitHasGlyph(playerName, spellInfo.glyph.id) then
        spellCooldown = spellCooldown + spellInfo.glyph.cdr
    end

    -- Apply cdr from Talents
    if spellInfo.upgradeTalents then
        for i, talent in ipairs(spellInfo.upgradeTalents) do
            local talentPts = select(5, self.LibGroupTalents:GetTalentInfo(playerName, talent.talentTab, talent.talentIndex)) or 0
            if talentPts > 0 then
                local cdModifier = talent.cdr[talentPts] or 0
                if cdModifier > 0 and cdModifier < 1 then
                    spellCooldown = spellCooldown * (1 - cdModifier)
                else
                    spellCooldown = spellCooldown + cdModifier
                end
            end
        end
    end
    
    return spellCooldown
end

function HomeCheck:ensureSharedCDTimer()
    if self.sharedCDTimer then
        return
    end
    local tick = 0.1
    self.sharedCDTimer = self:ScheduleRepeatingTimer(function()
        local now = GetTime()
        local activeFrames = self.activeCooldownFrames
        local activeCount = #activeFrames
        if activeCount == 0 then
            self:CancelTimer(self.sharedCDTimer)
            self.sharedCDTimer = nil
            return
        end

        for i = activeCount, 1, -1 do
            local frame = activeFrames[i]
            if not frame or not frame.CDReady then
                self:untrackActiveCooldownFrame(frame)
            else
                frame.CDLeft = frame.CDReady - now
                if frame.CDLeft <= 0 then
                    local storedCD = not frame.testMode and self:getCooldownStorageEntry(frame.playerName, frame.spellID)
                    if storedCD then
                        table.wipe(storedCD)
                    end
                    self:untrackActiveCooldownFrame(frame)
                    if not self:getSpellAlwaysShow(frame.spellID) then
                        self:removeCooldownFrames(frame.playerName, frame.spellID)
                        self:repositionFrames(self:getSpellGroup(frame.spellID))
                    else
                        if frame.CDLeft < 0 then
                            frame.CDLeft = 0
                        end
                        if frame.timerFontString then
                            frame.timerFontString:SetText("R")
                        end
                        self:setTimerColor(frame)
                        self:updateCooldownBarProgress(frame)
                    end
                else
                    if frame.timerText ~= floor(frame.CDLeft) then
                        frame.timerText = floor(frame.CDLeft)
                        if frame.timerFontString then
                            frame.timerFontString:SetText(formatTimerText(frame.CDLeft))
                        end
                        self:setTimerColor(frame)
                    end
                    self:updateCooldownBarFill(frame)
                end
            end
        end

        if #self.activeCooldownFrames == 0 then
            self:CancelTimer(self.sharedCDTimer)
            self.sharedCDTimer = nil
        end
    end, tick)
end

function HomeCheck:cacheLocalizedSpellNames()
    self.localizedSpellNames = {};
    for spellID, _ in pairs(self.spells) do
        local spellName = GetSpellInfo(spellID)
        -- nil for spell IDs this client does not know
        if spellName then
            self.localizedSpellNames[spellName] = spellID
        end
    end
end

function HomeCheck:getSpellGroup(spellID)
    local spell = self.spells[spellID]
    if not spell then
        return nil
    end

    local settings = self.db.profile.spells[spell.parent or spellID]
    return type(settings) == "table" and settings.group or nil
end

function HomeCheck:applyGroupSettings(frame, groupIndex)
    groupIndex = groupIndex or self:getSpellGroup(frame.spellID)

    frame:SetParent(self:getGroup(groupIndex))

    self:setFrameHeight(frame, self:getIProp(groupIndex, "iconSize"))
    frame:SetWidth(self:getIProp(groupIndex, "frameWidth"))
    frame.playerNameFontString:SetFont(self.LibSharedMedia:Fetch("font", self:getIProp(groupIndex, "fontPlayer")), self:getIProp(groupIndex, "fontSize"))
    frame.targetFontString:SetFont(self.LibSharedMedia:Fetch("font", self:getIProp(groupIndex, "fontTarget")), self:getIProp(groupIndex, "fontSizeTarget"))
    frame.targetFontString:SetJustifyH(self:getIProp(groupIndex, "targetJustify") == "l" and "LEFT" or "RIGHT")
    self:setBarTexture(frame, self.LibSharedMedia:Fetch("statusbar", self:getIProp(groupIndex, "statusbar")))
    self:setBarColor(frame)
    frame.bar.inactive:SetVertexColor(unpack(self:getIProp(groupIndex, "background")))
    frame.timerFontString:SetFont(self.LibSharedMedia:Fetch("font", self:getIProp(groupIndex, "fontTimer")), self:getIProp(groupIndex, "fontSizeTimer"))
    self:setIconPosition(frame)
    self:setTimerPosition(frame)
end

-- If the player name is too long, we resize it to frame width to prevent overgrowth (the target string won't be displayed anyway)
function HomeCheck:clampPlayerNameIfTooLong(frame)
    local targetString = frame.targetFontString:GetText()
    local targetFontString = frame.targetFontString
    local playerFontString = frame.playerNameFontString
    local timerFontString = frame.timerFontString
    local icon = frame.icon

    local timerPosition = self:getIPropBySpellId(frame.spellID, "timerPosition")
    local iconPosition = self:getIPropBySpellId(frame.spellID, "iconPosition")
    local timerWidth = self:getIPropBySpellId(frame.spellID, "fontSizeTimer") 
    local maxTextSpace = self:getIProp(self:getSpellGroup(frame.spellID), "frameWidth") - frame.icon:GetWidth() - (timerWidth * 0.6) - 2
    local maxPlayerNameWidth = maxTextSpace

    if (not self.spells[frame.spellID].notarget) then
        maxPlayerNameWidth = maxPlayerNameWidth * 0.67;
    end
    -- The text's own width: GetWidth() is the anchored width once clamped
    if (playerFontString:GetStringWidth() > maxPlayerNameWidth) then
        targetFontString:ClearAllPoints()
        if (timerPosition == "r") then
            targetFontString:SetPoint("RIGHT", timerFontString, "LEFT", -1, 0)
        else
            if (iconPosition == "r") then
                targetFontString:SetPoint("RIGHT", icon, "LEFT", -1, 0)
            else
                targetFontString:SetPoint("RIGHT", frame, "RIGHT", -1, 0)
            end
        end
        playerFontString:SetPoint("RIGHT", targetFontString, "LEFT", -1, 0)

        frame.targetNameWidth = maxTextSpace - maxPlayerNameWidth
        -- if there is a target string, give it a fixed width so it's always visible, otherwise shrink to 0
        if (targetString and targetString ~= "") then
            targetFontString:SetWidth(frame.targetNameWidth)
        else
            targetFontString:SetWidth(0)
        end
    else
        -- reverse clamping when the frame width was increased and the player name now fits
        playerFontString:ClearAllPoints()
        if (timerPosition == "l") then
            playerFontString:SetPoint("LEFT", timerFontString, "RIGHT", 1, 0)
        else
            if (iconPosition == "l") then
                playerFontString:SetPoint("LEFT", icon, "RIGHT", 1, 0)
            else
                playerFontString:SetPoint("LEFT", frame, "LEFT", 1, 0)
            end
        end        
        targetFontString:SetPoint("LEFT", playerFontString, "RIGHT", 1, 0)
        -- No fixed width for the target name: it fills the space after the player name
        frame.targetNameWidth = 0
    end
end

function HomeCheck:setSpellGroupIndex(spellID, groupIndex)
    local sourceGroupIndex = self.db.profile.spells[spellID].group
    if sourceGroupIndex == groupIndex then
        return
    end
    -- Store the new group first: applying the group settings to the moved
    -- frames looks up the spell's group.
    self.db.profile.spells[spellID].group = groupIndex
    self:moveFrameToGroup(spellID, sourceGroupIndex, groupIndex)
    self:sortFrames(sourceGroupIndex)
    self:sortFrames(groupIndex)
end

function HomeCheck:moveFrameToGroup(spellID, sourceGroupIndex, destGroupIndex, startIndex)
    -- Child frames (e.g. Misdirection's initial cast) use their parent's group
    -- setting, so they move together with the parent's frames.
    local settingsSpellID = self:getSettingsSpellID(spellID)
    for i = startIndex or 1, #self.groups[sourceGroupIndex].CooldownFrames do
        if settingsSpellID == self:getSettingsSpellID(self.groups[sourceGroupIndex].CooldownFrames[i].spellID) then
            local frame = table.remove(self.groups[sourceGroupIndex].CooldownFrames, i)
            self:updateFramesVisibility(sourceGroupIndex)
            self:applyGroupSettings(frame, destGroupIndex)
            table.insert(self.groups[destGroupIndex].CooldownFrames, frame)
            self:updateFramesVisibility(destGroupIndex)
            return self:moveFrameToGroup(spellID, sourceGroupIndex, destGroupIndex, i)
        end
    end
end

function HomeCheck:UnitInRange(unit)
    return select(2, self.LibRangeCheck:GetRange(unit))
end

-- Whether any group uses "Dim out" and whether any uses "Ungroup"
function HomeCheck:getRangeOptionsInUse()
    local rangeDimout, rangeUngroup = false, false
    for i = 1, #self.groups do
        rangeDimout = rangeDimout or not not self:getIProp(i, "rangeDimout")
        rangeUngroup = rangeUngroup or not not self:getIProp(i, "rangeUngroup")
    end
    return rangeDimout, rangeUngroup
end

function HomeCheck:updateCooldownBarProgress(frame)
    -- Every change of the group settings, or of the frame's group, updates the
    -- bar through here, so cache the bar layout for updateCooldownBarFill().
    local groupIndex = self:getSpellGroup(frame.spellID)
    frame.barInvertColors = self:getIProp(groupIndex, "invertColors")
    frame.barWidth = self:getIProp(groupIndex, "frameWidth") - self:getIProp(groupIndex, "iconSize")
    self:updateCooldownBarFill(frame)
end

-- Bar update with the cached layout; the shared timer calls this 10 times a
-- second for every running cooldown. Every call sets the width: skipping
-- sub-pixel changes kept the bar at the near-zero width it gets right after a
-- cast for up to a second or more, which made it blink.
function HomeCheck:updateCooldownBarFill(frame)
    local barWidth = frame.barWidth
    if not barWidth then
        return self:updateCooldownBarProgress(frame)
    end
    local invertColors = frame.barInvertColors

    local pct = frame.CDLeft / frame.CD
    if pct < 0 then
        pct = 0
    elseif pct > 1 then
        pct = 1
    end
    
    if invertColors then
        if pct ~= 0 then
            if not frame.bar.active:IsShown() then
                frame.bar.active:Show()
                frame.bar.inactive:SetPoint("LEFT", frame.bar.active, "RIGHT")
            end
            frame.bar.active:SetWidth(barWidth * pct)
        elseif frame.bar.active:IsShown() then
            frame.bar.active:Hide()
            frame.bar.inactive:SetPoint("LEFT", frame.bar, "LEFT")
        end
    else
        if pct ~= 1 then
            if not frame.bar.active:IsShown() then
                frame.bar.active:Show()
                frame.bar.inactive:SetPoint("LEFT", frame.bar.active, "RIGHT")
            end
            frame.bar.active:SetWidth(barWidth * (1 - pct))
        elseif frame.bar.active:IsShown() then
            frame.bar.active:Hide()
            frame.bar.inactive:SetPoint("LEFT", frame.bar, "LEFT")
        end
    end
end

function HomeCheck:setIconPosition(frame)
    frame.icon:ClearAllPoints()
    frame.bar:ClearAllPoints()
    if self:getIPropBySpellId(frame.spellID, "iconPosition") == "r" then
        frame.icon:SetPoint("RIGHT", frame, "RIGHT", 1, 0)
        frame.bar:SetPoint("TOPRIGHT", frame.icon, "TOPLEFT")
        frame.bar:SetPoint("BOTTOMLEFT", 1, 0)
        if self:getIPropBySpellId(frame.spellID, "timerPosition") == "r" then
            frame.timerFontString:SetPoint("RIGHT", frame.icon, "LEFT", -1, 0)
            frame.playerNameFontString:SetPoint("LEFT", frame, "LEFT", 1, 0)
        else
            frame.timerFontString:SetPoint("LEFT", frame, "LEFT", 1, 0)
            frame.targetFontString:SetPoint("RIGHT", frame.icon, "LEFT", -1, 0)
        end
    else
        frame.icon:SetPoint("LEFT", frame, "LEFT", 1, 0)
        frame.bar:SetPoint("TOPLEFT", frame.icon, "TOPRIGHT")
        frame.bar:SetPoint("BOTTOMRIGHT")
        if self:getIPropBySpellId(frame.spellID, "timerPosition") == "r" then
            frame.timerFontString:SetPoint("RIGHT", frame, "RIGHT", -1, 0)
            frame.playerNameFontString:SetPoint("LEFT", frame.icon, "RIGHT", 1, 0)
        else
            frame.timerFontString:SetPoint("LEFT", frame.icon, "RIGHT", 1, 0)
            frame.targetFontString:SetPoint("RIGHT", frame, "RIGHT", -1, 0)
        end
    end
end

function HomeCheck:setTimerPosition(frame)
    frame.timerFontString:ClearAllPoints()
    if self:getIPropBySpellId(frame.spellID, "timerPosition") == "l" then
        frame.playerNameFontString:SetPoint("LEFT", frame.timerFontString, "RIGHT", 2, 0)
        if self:getIPropBySpellId(frame.spellID, "iconPosition") == "l" then
            frame.timerFontString:SetPoint("LEFT", frame.icon, "RIGHT", 1, 0)
            frame.targetFontString:SetPoint("RIGHT", frame, "RIGHT", -2, 0)
        else
            frame.timerFontString:SetPoint("LEFT", frame, "LEFT", 1, 0)
            frame.targetFontString:SetPoint("RIGHT", frame.icon, "LEFT", -1, 0)
        end
    else
        frame.targetFontString:SetPoint("RIGHT", frame.timerFontString, "LEFT", -1, 0)        
        if self:getIPropBySpellId(frame.spellID, "iconPosition") == "l" then
            frame.timerFontString:SetPoint("RIGHT", frame, "RIGHT", -2, 0)
            frame.playerNameFontString:SetPoint("LEFT", frame.icon, "RIGHT", 1, 0)
        else
            frame.timerFontString:SetPoint("RIGHT", frame.icon, "LEFT", -1, 0)
            frame.playerNameFontString:SetPoint("LEFT", frame, "LEFT", 1, 0)
        end
    end
end

function HomeCheck:setTitlePosition(frame, groupIndex)
    local value = self:getIProp(groupIndex, "titlePosition")
    frame.titleBar.text:SetJustifyH(value == "l" and "LEFT" 
                                    or value == "r" and "RIGHT" 
                                    or "CENTER")
end

-- Child spells share the settings of their parent spell
function HomeCheck:getSettingsSpellID(spellID)
    local spell = self.spells[spellID]
    return spell and spell.parent or spellID
end

function HomeCheck:getSpellSetting(spellID, setting)
    return self.db.profile.spells[self:getSettingsSpellID(spellID)][setting]
end

function HomeCheck:getSpellAlwaysShow(spellID)
    return self:getSpellSetting(spellID, "alwaysShow")
end

function HomeCheck:isSpellEnabled(spellID)
    return self:getSpellSetting(spellID, "enable")
end

function HomeCheck:updateFeignAuraEventRegistration()
    if self:isSpellEnabled(5384) then
        self:RegisterEvent("UNIT_AURA")
    else
        self:UnregisterEvent("UNIT_AURA")
        table.wipe(feignDebugState)
    end
end

function HomeCheck:updateTrinketInventoryEventRegistration()
    local shouldListen = false
    for spellID, spellConfig in pairs(self.spells) do
        local abilityConfig = spellConfig.parent and self.spells[spellConfig.parent] or spellConfig
        if abilityConfig.trinket and self:isSpellEnabled(spellID) then
            shouldListen = true
            break
        end
    end

    if shouldListen and not self.trinketInventoryEventRegistered then
        self:RegisterEvent("UNIT_INVENTORY_CHANGED")
        self.trinketInventoryEventRegistered = true
    elseif not shouldListen and self.trinketInventoryEventRegistered then
        self:UnregisterEvent("UNIT_INVENTORY_CHANGED")
        self.trinketInventoryEventRegistered = nil

        -- Our own equips go unseen while unregistered. Forget the snapshot so the
        -- poll takes a fresh one when tracking is re-enabled, without treating
        -- the difference as a new equip.
        local playerUnit = self.units[self:normalizePlayerName(self:UnitNameWithRealm("player"))]
        if playerUnit then
            playerUnit.trinketsKnown = nil
        end
    end
end

function HomeCheck:isSpellTanksOnly(spellID)
    return self:getSpellSetting(spellID, "tanksonly")
end

function HomeCheck:Rebirth(event, playerName, target)
    if event == "UNIT_SPELLCAST_SENT" then
        self:getUnit(playerName).rebirth = target
    elseif event == "UNIT_SPELLCAST_FAILED" then
        self:getUnit(playerName).rebirth = nil
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        self:setCooldown(48477, playerName, true, self:getUnit(playerName).rebirth)
        self:getUnit(playerName).rebirth = nil
    end
end

function HomeCheck:UnitHasGlyph(unit, glyphID, default)
    if self.LibGroupTalents:UnitHasGlyph(unit, glyphID) then
        return true
    end
    if not default then
        return false
    end
    local a, b, c, d, e, f = self.LibGroupTalents:GetUnitGlyphs(unit)
    if a or b or c or d or e or f then
        -- checking if any glyph info exists to make sure glyph info was actually fetched
        return false
    end
    -- assume player has glyph if glyph info is empty and default=true
    return true
end

function HomeCheck:setBarTexture(frame, texture)
    frame.bar.active:SetTexture(texture)
    frame.bar.inactive:SetTexture(texture)
end

function HomeCheck:setFrameHeight(frame, height)
    if not height then
        height = self:getIPropBySpellId(frame.spellID, "iconSize")
    end
    frame:SetHeight(height)
    frame.icon:SetSize(height, height)
    frame.bar.active:SetHeight(height)
    frame.bar.inactive:SetHeight(height)
    self:updateCooldownBarProgress(frame)
end

-- Title bar properties are never inherited - always use the specific group's settings
local titleBarProperties = {
    showTitleBar = true,
    titleText = true,
    titleBarHeight = true,
    titleFontSize = true,
    titlePosition = true,
    titleBackgroundColor = true
}

---getIProp
---@param frameId number frame group number
---@param propertyName string property name to get
function HomeCheck:getIProp(frameId, propertyName)
    if titleBarProperties[propertyName] then
        return self.db.profile[frameId][propertyName]
    end
    return self.db.profile[self:getSettingsGroupIndex(frameId)][propertyName]
end

-- The group whose settings a group displays, following chains of inheritance
-- (group 2 inherits group 3, which inherits group 1)
function HomeCheck:getSettingsGroupIndex(groupIndex)
    local settingsIndex = groupIndex
    -- A chain cannot be longer than the number of groups unless it loops
    for _ = 1, groups do
        local inherit = self.db.profile[settingsIndex].inherit
        if not inherit or inherit == settingsIndex then
            return settingsIndex
        end
        settingsIndex = inherit
    end
    -- Inheritance loop (e.g. from an imported profile): use the group's own settings
    return groupIndex
end

function HomeCheck:getIPropBySpellId(spellId, propertyName)
    return self:getIProp(self:getSpellGroup(spellId), propertyName)
end

function HomeCheck:updateFramesVisibility(groupIndex)
    local shouldShow
    if playerInArena then
        shouldShow = self.db.global.showWhenArena
    elseif playerInBG then
        shouldShow = self.db.global.showWhenBG
    elseif playerInRaid then
        shouldShow = self.db.global.showWhenRaid
    elseif numPartyMembers ~= 0 then
        shouldShow = self.db.global.showWhenParty
    else
        shouldShow = self.db.global.showWhenSolo
    end

    if groupIndex then
        local group = self.groups[groupIndex]
        if #group.CooldownFrames == 0 or not shouldShow then
            group:Hide()
        elseif not group:IsShown() then
            group:Show()
        end

        return
    end

    for i = 1, #self.groups do
        self:updateFramesVisibility(i)
    end
end

function HomeCheck:setTestMode(enable)
    self.db.global.testMode = enable
    -- Remove all test frames
    self:removeCooldownFrames(nil, nil, nil, nil, nil, true)
    if enable then
        for spellId, _ in pairs(self.db.profile.spells) do
            self:createTestCooldownFrame(spellId)
        end
    end

    self:repositionFrames()

    -- Test mode stops our announcing, which the other announcers must know
    self:queueAnnouncePresence()
end

function HomeCheck:createTestCooldownFrame(spellId)
    local spellConfig = self.spells[spellId]
    if spellConfig and not spellConfig.parent then
        local testCDLeft = random(1, 5) * 10
        self:setCooldown(spellId, "Testframe" .. random(1, 4), testCDLeft, "Target" .. random(1, 4), nil, true)
    end
end

function HomeCheck:getUnit(playerName)
    if not self.units[playerName] then
        if self.db.global.testMode and not self:isPlayerInGroup(playerName) then
            -- Test frames use made-up names. Random states preview the dead and
            -- out of range colors; real group members always get their real state.
            self.units[playerName] = {
                testUnit = true,
                dead = random(1, 100) > 80 and 1 or nil,
                range = random(1, 100) > 80 and 0 or 1
            }
        else
            -- Range is only read by the "Dim out" and "Ungroup" options; skip the
            -- range check otherwise (the units timer keeps it current when in use).
            -- Joining a raid creates every member's unit at once.
            local range = 1
            local rangeDimout, rangeUngroup = self:getRangeOptionsInUse()
            if rangeDimout or rangeUngroup then
                range = self:UnitInRange(playerName) and 1 or 0
            end
            self.units[playerName] = {
                dead = UnitIsDeadOrGhost(playerName),
                range = range
            }
        end
    end
    return self.units[playerName]
end

function HomeCheck:UnitNameWithRealm(unit)
    local name, realm = UnitName(unit)
    if not name then
        return
    end
    if realm and realm ~= "" then
        return name .. "-" .. realm
    end
    return name
end

-- Our realm, as names written by other clients can carry it. Realm names can
-- contain spaces, and a name may carry the realm with or without them.
local ownRealm, ownRealmNoSpaces
local function isOwnRealm(realm)
    if not ownRealm then
        ownRealm = GetRealmName()
        ownRealmNoSpaces = ownRealm and (ownRealm:gsub("%s", ""))
    end
    return realm == ownRealm or realm == ownRealmNoSpaces
end

function HomeCheck:normalizePlayerName(playerName)
    if not playerName then
        return
    end

    playerName = tostring(playerName)
    local name, realm = strsplit("-", playerName, 2)
    if realm and realm ~= "" then
        -- Our client names the players of our own realm without a realm
        if isOwnRealm(realm) then
            playerName = name
        else
            local _, tokens, _, spacelessNames = getRoster()
            if tokens[playerName] then
                return playerName
            end
            -- Combat log names of enemies come here too, so skip the gsub when
            -- there is no space to remove
            local spaceless = string.find(playerName, " ", 1, true) and (playerName:gsub("%s", "")) or playerName
            return spacelessNames[spaceless] or playerName
        end
    end

    -- A player of our realm, or a short name of a player of another realm
    local _, tokens, fullNames = getRoster()
    if tokens[playerName] then
        return playerName
    end
    return fullNames[playerName] or playerName
end

-- A player name as another client wrote it, named the way this client names
-- that player. A name without a realm is of the writer's realm: in a
-- cross-realm battleground, "Bob" from a client of RealmC is "Bob-RealmC" here,
-- and "Bob-OurRealm" is "Bob". Player names cannot contain hyphens, so the
-- first one separates the realm (which can contain one, e.g. Azjol-Nerub).
function HomeCheck:resolveRemoteName(playerName, writer)
    if not playerName then
        return
    end

    playerName = tostring(playerName)
    local name, realm = strsplit("-", playerName, 2)
    if not realm or realm == "" then
        realm = writer and select(2, strsplit("-", tostring(writer), 2))
    end
    if not realm or realm == "" or isOwnRealm(realm) then
        return name
    end
    return name .. "-" .. realm
end

-- A target name from another client. Unlike a caster, it can be a pet or an
-- NPC, whose name must not get the writer's realm; only group members do.
function HomeCheck:resolveRemoteTarget(target, writer)
    if not target then
        return
    end

    local resolved = self:normalizePlayerName(self:resolveRemoteName(target, writer))
    if resolved ~= target and self:isPlayerInGroup(resolved) then
        return resolved
    end
    return target
end

function HomeCheck:UnitTrinketEquipped(playerName, trinketId)
    local playerUnit = self:getUnit(playerName)
    if type(trinketId) == "table" then
        for _, id in ipairs(trinketId) do
            if playerUnit.trinket1 == id or playerUnit.trinket2 == id then
                return true
            end
        end
    elseif playerUnit.trinket1 == trinketId or playerUnit.trinket2 == trinketId then
        return true
    end

    if not playerUnit.trinketsKnown then
        return nil
    end

    return false
end

function HomeCheck:startTrinketCooldown(playerName, trinketID, cooldownLeft)
    local spellIDs = self.trinketSpellIndex[trinketID]
    cooldownLeft = cooldownLeft or 30
    if not spellIDs or cooldownLeft <= 0 then
        return
    end

    for _, spellID in ipairs(spellIDs) do
        if self:getCDLeft(playerName, spellID) < cooldownLeft then
            self:setCooldown(spellID, playerName, cooldownLeft)
        end
    end
end
