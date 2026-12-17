-- Announces tracked spell uses in party/raid chat.
--
-- Only raid leaders/assistants (party leader in a party) announce, plus members
-- who enabled /hck forceannounce (saved account-wide). In arenas rank does not
-- matter and everyone can announce. In battlegrounds, where strangers read the
-- chat, only the leader and members with /hck forceannounce announce.
-- HomeCheck clients exchange presence messages so that every client elects the
-- same announcer for a given cast: the caster if they are eligible and announce
-- that spell, otherwise the highest-ranked eligible client (ties broken by
-- name). Presence is repeated as a heartbeat, and peers not heard from for a
-- while are forgotten, so lost messages (e.g. during loading screens) and
-- players who left or went offline heal by themselves.
--
-- The elected announcer can be unable to announce in time: in a loading
-- screen, frozen, or out of reach of the cast. So the next eligible clients
-- act as backups. Each waits BACKUP_STEP seconds per client ahead of it and
-- announces unless the announcement has appeared in group chat by then. A
-- client that was frozen drops its overdue announcements instead of sending
-- them late.

local PRESENCE_PREFIX = "HCAnn"
local PRESENCE_VERSION = 2 -- 2: broadcasts the casts of spells whose cooldown starts when their effect ends
local HEARTBEAT_INTERVAL = 60
local PEER_EXPIRY = 150 -- tolerates one lost heartbeat
local COALESCE_DELAY = 0.3 -- one cast can fire several combat log events
local BACKUP_STEP = 2 -- seconds a backup waits for each announcer ahead of it
local MAX_BACKUPS = 3 -- clients behind the elected announcer that back it up
local STALE_AFTER = 2 -- an announcement this overdue is dropped: the client was frozen
local WORLD_GRACE = 3 -- no announcing right after a loading screen, when the events of casts made during it can arrive
local RECENT_ANNOUNCEMENT_AGE = 3 -- how long a chat announcement covers a cast we learn of after it; not above the shortest block window
local GUARDIAN_SPIRIT = 47788
local GUARDIAN_SPIRIT_DURATION = 12

local GetTime, pairs, ipairs, type, tonumber = GetTime, pairs, ipairs, type, tonumber

local lastGroupChannel -- channel of the group we last introduced ourselves to, false when solo
local presenceTimer
local presenceWantsReply = false

local presence = {}      -- player name -> { version = number, forced = bool, spells = { [settingsSpellID] = true }, fingerprint = number|nil, lastSeen = GetTime() }
local spellFingerprint
local pendingUses = {}   -- use key -> { spellID, playerName, target, due = GetTime() to announce at, timer = handle|nil }
local blockedUntil = {}  -- use key -> GetTime() until which repeats are ignored
local recentAnnouncements = {} -- { caster = name, rest = text, time = GetTime() } of the announcements just seen in group chat (see parseAnnouncement)
local inWorld = true     -- false during loading screens
local worldEnteredAt = 0 -- GetTime() of the last PLAYER_ENTERING_WORLD
local gsCasters = {}     -- Guardian Spirit target -> priest name
local gsCastTimes = {}   -- Guardian Spirit target -> GetTime() of the cast
local ranks = {}

local function getMyName(self)
    return self:normalizePlayerName(self.playerName or UnitName("player"))
end

-- Who may announce, besides forced announcers: "anyone" in arenas (only
-- teammates read party chat), "leader" in battlegrounds (strangers read
-- battleground chat, but rated battlegrounds have a real leader), otherwise
-- "rank" (leaders and assistants)
local function getAnnounceRule()
    local _, instanceType = IsInInstance()
    if instanceType == "arena" then
        return "anyone"
    elseif instanceType == "pvp" then
        return "leader"
    end
    return "rank"
end

-- Timers do not run during a loading screen, and the events of casts made
-- during it can arrive when it ends. Announcing those would be late by the
-- length of the loading screen; the backups have covered them.
local function canAnnounceNow()
    return inWorld and GetTime() - worldEnteredAt >= WORLD_GRACE
end

-- Seconds during which further reports of a use are the same cast
local function getBlockWindow(spell)
    -- Initial casts (Misdirection, Tricks) are followed by their parent's effect
    -- up to 30 seconds later, which must not be announced again.
    return spell.parent and 35 or math.max(3, math.min((spell.cd or 0) / 2, 30))
end

-- A line of group chat read as an announcement: { caster = name, rest = text
-- after " used " }, nil for other lines. The announcer wrote the caster's name
-- as their client names that player, which in a cross-realm battleground can
-- differ from ours, so name the caster the way this client does.
local function parseAnnouncement(self, text, author)
    local casterName, rest = text:match("^(.-) used (.*)$")
    if not casterName or casterName == "" then
        return
    end
    return {
        caster = self:normalizePlayerName(self:resolveRemoteName(casterName, author)),
        rest = rest
    }
end

-- Whether an announcement (see parseAnnouncement) is of a player's use of a
-- spell. Announcers can link the spell, link the trinket, or name the spell
-- in their own language, so compare IDs where the line has a link.
local function announcementMatches(self, announcement, playerName, spellID)
    if announcement.caster ~= playerName then
        return false
    end
    local rest = announcement.rest
    local settingsSpellID = self:getSettingsSpellID(spellID)

    local linkedSpellID = tonumber(rest:match("|Hspell:(%d+)"))
    if linkedSpellID then
        if linkedSpellID == spellID or self:getSettingsSpellID(linkedSpellID) == settingsSpellID then
            return true
        end
        -- Another rank or variant of the spell
        local linkedName = GetSpellInfo(linkedSpellID)
        return linkedName ~= nil and linkedName == GetSpellInfo(spellID)
    end

    local linkedItemID = tonumber(rest:match("|Hitem:(%d+)"))
    if linkedItemID then
        local trinketSpellIDs = self.trinketSpellIndex and self.trinketSpellIndex[linkedItemID]
        if trinketSpellIDs then
            for _, trinketSpellID in ipairs(trinketSpellIDs) do
                if self:getSettingsSpellID(trinketSpellID) == settingsSpellID then
                    return true
                end
            end
        end
        return self:getTrinketItemID(playerName, spellID) == linkedItemID
    end

    local spellName = GetSpellInfo(spellID)
    return spellName ~= nil and rest:sub(1, #spellName) == spellName
end

-- Whether the use was announced in group chat moments ago, before we learned
-- of the cast (a relayed cast can arrive after the announcement)
local function wasJustAnnounced(self, playerName, spellID)
    local now = GetTime()
    for i = #recentAnnouncements, 1, -1 do
        local announcement = recentAnnouncements[i]
        if now - announcement.time > RECENT_ANNOUNCEMENT_AGE then
            table.remove(recentAnnouncements, i)
        elseif announcementMatches(self, announcement, playerName, spellID) then
            return true
        end
    end
    return false
end

-- Online group members -> 2 leader, 1 assistant, 0 member
local function getGroupRanks(self)
    table.wipe(ranks)
    local numRaidMembers = GetNumRaidMembers()
    if numRaidMembers > 0 then
        for i = 1, numRaidMembers do
            local name, rank, _, _, _, _, _, online = GetRaidRosterInfo(i)
            if name and online then
                ranks[self:normalizePlayerName(name)] = rank
            end
        end
    else
        for i = 0, GetNumPartyMembers() do
            local unit = i == 0 and "player" or ("party" .. i)
            local name = self:UnitNameWithRealm(unit)
            if name and UnitIsConnected(unit) then
                ranks[self:normalizePlayerName(name)] = UnitIsPartyLeader(unit) and 2 or 0
            end
        end
    end
    return ranks
end

local function getParticipantRank(self, name, settingsSpellID, myName, rule)
    local rank = ranks[name]
    if not rank then
        return
    end

    local forced, enabled
    if name == myName then
        forced = self.db.global.forceAnnounce
        -- Nothing is announced in test mode, and our presence says so
        enabled = not self.db.global.testMode and self.db.profile.spells[settingsSpellID].announce
    else
        local info = presence[name]
        if not info or GetTime() - info.lastSeen > PEER_EXPIRY then
            return
        end
        forced = info.forced
        enabled = info.spells[settingsSpellID]
    end

    if enabled and (forced or rule == "anyone"
            or (rule == "rank" and rank > 0)
            or (rule == "leader" and rank == 2)) then
        return rank
    end
end

function HomeCheck:getSpellAnnouncer(settingsSpellID, casterName)
    local myName = getMyName(self)
    local rule = getAnnounceRule()
    getGroupRanks(self)

    if getParticipantRank(self, casterName, settingsSpellID, myName, rule) then
        return casterName
    end

    local best, bestRank
    for name in pairs(ranks) do
        local rank = getParticipantRank(self, name, settingsSpellID, myName, rule)
        if rank and (not bestRank or rank > bestRank or (rank == bestRank and name < best)) then
            best, bestRank = name, rank
        end
    end
    return best
end

-- Our place in the order in which clients announce a cast: 0 for the elected
-- announcer (see getSpellAnnouncer), 1 for its first backup and so on. nil
-- when we do not announce the spell.
function HomeCheck:getAnnouncePosition(settingsSpellID, casterName)
    local myName = getMyName(self)
    local rule = getAnnounceRule()
    getGroupRanks(self)

    local myRank = getParticipantRank(self, myName, settingsSpellID, myName, rule)
    if not myRank then
        return
    end
    if casterName == myName then
        return 0
    end

    local position = 0
    if getParticipantRank(self, casterName, settingsSpellID, myName, rule) then
        position = 1
    end
    for name in pairs(ranks) do
        if name ~= myName and name ~= casterName then
            local rank = getParticipantRank(self, name, settingsSpellID, myName, rule)
            if rank and (rank > myRank or (rank == myRank and name < myName)) then
                position = position + 1
            end
        end
    end
    return position
end

function HomeCheck:sendAnnouncement(settingsSpellID, casterName, message)
    local channel = self:getGroupChannel()
    if not channel or not canAnnounceNow() then
        return
    end

    if self:getSpellAnnouncer(settingsSpellID, casterName) ~= getMyName(self) then
        return
    end

    self:sendChatMessage(message, channel)
end

---@param spellID number
---@param playerName string
---@param target string|nil
---@param atCast boolean|nil true when called for the cast of a spell whose cooldown starts after its effect ends
function HomeCheck:noteSpellUse(spellID, playerName, target, atCast)
    local spell = self.spells[spellID]
    if not spell or not playerName or self.db.global.testMode then
        return
    end

    -- These are announced when cast, not when the cooldown starts
    if spell.startsCDafterEffectEnds and not atCast then
        return
    end

    if spell.notarget or (spell.noself and target == playerName) then
        target = nil
    end

    if spellID == GUARDIAN_SPIRIT and target then
        gsCasters[target] = playerName
        gsCastTimes[target] = GetTime()
    end

    local settingsSpellID = self:getSettingsSpellID(spellID)
    if not self.db.profile.spells[settingsSpellID].announce then
        return
    end

    local key = playerName .. ":" .. settingsSpellID
    local now = GetTime()
    if (blockedUntil[key] or 0) > now then
        return
    end

    local use = pendingUses[key]
    if use then
        use.target = use.target or target
        return
    end

    if not self:getGroupChannel() then
        return
    end

    if not canAnnounceNow() then
        blockedUntil[key] = now + getBlockWindow(spell)
        return
    end

    local position = self:getAnnouncePosition(settingsSpellID, playerName)
    if not position or position > MAX_BACKUPS then
        -- Not ours to announce. Block the repeats of this cast (a raid-wide
        -- buff reports it once per member) so they skip the roster scan above.
        blockedUntil[key] = now + getBlockWindow(spell)
        return
    end

    if wasJustAnnounced(self, playerName, spellID) then
        blockedUntil[key] = now + getBlockWindow(spell)
        return
    end

    local delay
    if position > 0 then
        -- A backup: give the announcers ahead of us time to be seen in chat
        delay = COALESCE_DELAY + position * BACKUP_STEP
    elseif target or spell.notarget then
        -- Nothing a later event of this cast could add
        delay = 0
    else
        delay = COALESCE_DELAY
    end

    use = { spellID = spellID, playerName = playerName, target = target, due = now + delay }
    pendingUses[key] = use
    if delay > 0 then
        use.timer = self:ScheduleTimer("flushSpellUse", delay, key)
    else
        self:flushSpellUse(key)
    end
end

function HomeCheck:flushSpellUse(key)
    local use = pendingUses[key]
    pendingUses[key] = nil
    if not use then
        return
    end

    local now = GetTime()
    blockedUntil[key] = now + getBlockWindow(self.spells[use.spellID])

    -- A timer that fires long after it was due means this client was frozen
    -- (loading screen, minimized). The backups announced the cast meanwhile.
    if now - use.due > STALE_AFTER or not canAnnounceNow() then
        return
    end

    local channel = self:getGroupChannel()
    -- The roster or the peers' settings may have changed while we waited
    if not channel or not self:getAnnouncePosition(self:getSettingsSpellID(use.spellID), use.playerName) then
        return
    end

    local spellText
    local itemID = self:getTrinketItemID(use.playerName, use.spellID)
    if itemID then
        spellText = select(2, GetItemInfo(itemID)) -- nil while the item is not cached
    end
    -- GetSpellInfo is nil for spell IDs this client does not know
    spellText = spellText or GetSpellLink(use.spellID) or GetSpellInfo(use.spellID) or tostring(use.spellID)
    local message = use.playerName .. " used " .. spellText
    if use.target then
        message = message .. " on " .. use.target
    end

    self:sendChatMessage(message, channel)
end

-- Group chat: an announcement made by another client covers the uses we hold
-- back as a backup, and those we have yet to learn of.
function HomeCheck:onGroupChatMessage(text, author)
    if type(text) ~= "string" or not text:find(" used ", 1, true) then
        return
    end

    local announcement = parseAnnouncement(self, text, author)
    if not announcement then
        return
    end

    local now = GetTime()
    for i = #recentAnnouncements, 1, -1 do
        if now - recentAnnouncements[i].time > RECENT_ANNOUNCEMENT_AGE then
            table.remove(recentAnnouncements, i)
        end
    end
    announcement.time = now
    recentAnnouncements[#recentAnnouncements + 1] = announcement

    for key, use in pairs(pendingUses) do
        if announcementMatches(self, announcement, use.playerName, use.spellID) then
            pendingUses[key] = nil
            if use.timer then
                self:CancelTimer(use.timer, true)
            end
            blockedUntil[key] = now + getBlockWindow(self.spells[use.spellID])
        end
    end
end

-- Readiness, Preparation and Cold Snap reset cooldowns, allowing an immediate recast
function HomeCheck:clearSpellUseBlock(spellID, playerName)
    if playerName then
        blockedUntil[playerName .. ":" .. self:getSettingsSpellID(spellID)] = nil
    end
end

function HomeCheck:noteGuardianSpiritProc(targetName)
    local priestName = targetName and gsCasters[targetName]
    if not priestName then
        return
    end

    local castTime = gsCastTimes[targetName]
    gsCasters[targetName] = nil
    gsCastTimes[targetName] = nil
    if GetTime() - castTime > GUARDIAN_SPIRIT_DURATION then
        return
    end

    if self.db.global.testMode or not self.db.profile.spells[GUARDIAN_SPIRIT].announce then
        return
    end

    local spellText = GetSpellLink(GUARDIAN_SPIRIT) or GetSpellInfo(GUARDIAN_SPIRIT)
    self:sendAnnouncement(GUARDIAN_SPIRIT, priestName, priestName .. "'s " .. spellText .. " saved " .. targetName)
end

function HomeCheck:getAnnouncedSpellIDs()
    local spellIDs = {}
    -- Nothing is announced in test mode. Peers must not elect us meanwhile.
    if self.db.global.testMode then
        return spellIDs
    end
    for spellID, spellConfig in pairs(self.spells) do
        if not spellConfig.parent and self.db.profile.spells[spellID].announce then
            spellIDs[#spellIDs + 1] = spellID
        end
    end
    return spellIDs
end

-- Checksum of the tracked spell IDs, sent with our presence. Peers with the same
-- checksum broadcast their own casts of exactly the spells we track.
local function getSpellFingerprint(self)
    if not spellFingerprint then
        local spellIDs = {}
        for spellID in pairs(self.spells) do
            spellIDs[#spellIDs + 1] = spellID
        end
        table.sort(spellIDs)

        local hash = 0
        for _, spellID in ipairs(spellIDs) do
            hash = (hash * 31 + spellID) % 2147483647
        end
        spellFingerprint = hash
    end
    return spellFingerprint
end

-- Whether a group member's HomeCheck broadcasts their own casts of every spell
-- we track. Older versions send no fingerprint, and their casts are relayed.
-- With atCast, the casts of spells whose cooldown starts when their effect
-- ends, which presence version 2 added.
function HomeCheck:broadcastsOwnCasts(name, atCast)
    local info = presence[name]
    return info ~= nil
        and GetTime() - info.lastSeen <= PEER_EXPIRY
        and info.fingerprint == getSpellFingerprint(self)
        and (not atCast or info.version >= 2)
end

function HomeCheck:sendAnnouncePresence(wantReply)
    local channel = self:getGroupChannel()
    if not channel then
        return
    end

    -- Older versions read the first four values only
    local message = self:Serialize(PRESENCE_VERSION, self.db.global.forceAnnounce, self:getAnnouncedSpellIDs(), wantReply,
        getSpellFingerprint(self))
    self:SendCommMessage(PRESENCE_PREFIX, message, channel)
end

function HomeCheck:flushAnnouncePresence()
    presenceTimer = nil
    local wantReply = presenceWantsReply
    presenceWantsReply = false
    self:sendAnnouncePresence(wantReply)
end

function HomeCheck:queueAnnouncePresence(wantReply, delay)
    presenceWantsReply = presenceWantsReply or wantReply or false
    if presenceTimer then
        return
    end
    presenceTimer = self:ScheduleTimer("flushAnnouncePresence", delay or 1)
end

function HomeCheck:OnAnnouncePresenceReceived(prefix, message, distribution, sender)
    sender = self:normalizePlayerName(sender)
    if not sender or sender == getMyName(self) then
        return
    end

    local success, version, forced, spellIDs, wantReply, fingerprint = self:Deserialize(message)
    if not success or type(version) ~= "number" or type(spellIDs) ~= "table" then
        return
    end

    local spells = {}
    for _, spellID in ipairs(spellIDs) do
        spellID = tonumber(spellID)
        if spellID then
            spells[spellID] = true
        end
    end

    local now = GetTime()
    local known = presence[sender]
    local isNew = not known or now - known.lastSeen > PEER_EXPIRY
    presence[sender] = {
        version = version,
        forced = forced and true or false,
        spells = spells,
        fingerprint = type(fingerprint) == "number" and fingerprint or nil,
        lastSeen = now
    }

    if wantReply or isNew then
        -- A peer we did not know probably missed our presence as well.
        -- Spread the replies of a full raid.
        self:queueAnnouncePresence(false, 1 + math.random() * 2)
    end
end

function HomeCheck:announceHeartbeat()
    local now = GetTime()
    for name, info in pairs(presence) do
        if now - info.lastSeen > PEER_EXPIRY then
            presence[name] = nil
        end
    end

    -- Drop entries that can no longer change an outcome; each check treats a
    -- missing entry as an expired one. An expired block ignores nothing.
    for key, blockEnd in pairs(blockedUntil) do
        if blockEnd <= now then
            blockedUntil[key] = nil
        end
    end
    -- A cast this old cannot be credited with a proc (see noteGuardianSpiritProc)
    for target, castTime in pairs(gsCastTimes) do
        if now - castTime > GUARDIAN_SPIRIT_DURATION then
            gsCasters[target] = nil
            gsCastTimes[target] = nil
        end
    end
    self:pruneSessionState()

    self:queueAnnouncePresence()
end

-- Called on roster changes and PLAYER_ENTERING_WORLD
function HomeCheck:updateAnnounceRoster()
    local grouped = GetNumRaidMembers() > 0 or GetNumPartyMembers() > 0
    local channel = grouped and self:getGroupChannel()
    if not grouped then
        table.wipe(presence)
    elseif channel ~= lastGroupChannel then
        -- Joined a group, logged in, reloaded, or the group changed kind (party
        -- converted to raid, battleground, arena): our earlier presence may not
        -- have reached everybody, so introduce ourselves and ask the others
        self:queueAnnouncePresence(true, 2)
    end
    lastGroupChannel = channel
end

function HomeCheck:toggleForceAnnounce()
    self.db.global.forceAnnounce = not self.db.global.forceAnnounce
    DEFAULT_CHAT_FRAME:AddMessage("HomeCheck forced announcing: " .. (self.db.global.forceAnnounce and "ON" or "OFF"))
    self:queueAnnouncePresence()
end

function HomeCheck:printAnnounceStatus()
    local now = GetTime()
    local myName = getMyName(self)
    getGroupRanks(self)

    DEFAULT_CHAT_FRAME:AddMessage(string.format("HomeCheck announce: channel %s, my rank %s, forced %s, %d spells",
        self:getGroupChannel() or "none", tostring(ranks[myName]), self.db.global.forceAnnounce and "ON" or "OFF", #self:getAnnouncedSpellIDs()))
    for name, info in pairs(presence) do
        local spellCount = 0
        for _ in pairs(info.spells) do
            spellCount = spellCount + 1
        end
        local age = now - info.lastSeen
        DEFAULT_CHAT_FRAME:AddMessage(string.format("  %s: rank %s, forced %s, %d spells, seen %ds ago%s, own casts %s",
            name, ranks[name] and tostring(ranks[name]) or "offline/not in group", info.forced and "ON" or "OFF",
            spellCount, age, age > PEER_EXPIRY and " (expired)" or "",
            self:broadcastsOwnCasts(name) and "self-broadcast" or "relayed"))
    end
end

-- A frame of its own keeps group chat out of the main event handler
local announceWatcher = CreateFrame("Frame")
local groupChatEvents = {
    "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER",
    "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_PARTY_GUIDE",
    "CHAT_MSG_BATTLEGROUND", "CHAT_MSG_BATTLEGROUND_LEADER",
}

function HomeCheck:initAnnounce()
    self:RegisterComm(PRESENCE_PREFIX, "OnAnnouncePresenceReceived")
    self:ScheduleRepeatingTimer("announceHeartbeat", HEARTBEAT_INTERVAL)

    for _, chatEvent in ipairs(groupChatEvents) do
        announceWatcher:RegisterEvent(chatEvent)
    end
    announceWatcher:RegisterEvent("PLAYER_LEAVING_WORLD")
    announceWatcher:RegisterEvent("PLAYER_ENTERING_WORLD")
    announceWatcher:SetScript("OnEvent", function(_, event, text, author)
        if event == "PLAYER_LEAVING_WORLD" then
            inWorld = false
        elseif event == "PLAYER_ENTERING_WORLD" then
            inWorld = true
            worldEnteredAt = GetTime()
        else
            HomeCheck:onGroupChatMessage(text, author)
        end
    end)
end
