local L = LibStub("AceLocale-3.0"):GetLocale("HomeCheck")

-- Copy a saved value, merging a table into the table already there
local function tablecopy(t, copyto)
    if type(t) ~= "table" then
        return t
    end
    if type(copyto) ~= "table" then
        copyto = {}
    end
    for k, v in pairs(t) do
        if type(v) == "table" then
            copyto[k] = tablecopy(v, copyto[k])
        else
            copyto[k] = v
        end
    end
    return copyto
end

function HomeCheck:upgradeDB(isNewDB)
    if isNewDB then
        -- Nothing saved yet, so there is nothing to convert
        self.db.global.db_ver = self.db_ver
        return
    end

    local savedVersion = self.db.global.db_ver
    if type(savedVersion) == "number" and savedVersion > self.db_ver then
        -- Saved by a newer HomeCheck. Keep the settings rather than reset them;
        -- the defaults fill in anything this version is missing. Keep the saved
        -- version too, so going back to the newer HomeCheck does not run its
        -- upgrades again.
        DEFAULT_CHAT_FRAME:AddMessage(L["HomeCheck: these settings were saved by a newer version of the addon. Some of them may not work with this version."])
        return
    end

    if self.db.global.db_ver ~= self.db_ver then
        if self.db.global.db_ver == 1 then
            -- Version 1 saved everything account-wide. Move the settings that are
            -- now per profile, and leave the ones still saved account-wide.
            local globalDefaults = self.defaults.global
            for k, v in pairs(self.db.global) do
                if k ~= "db_ver" and k ~= "CDs" and k ~= "link" and globalDefaults[k] == nil then
                    self.db.profile[k], self.db.global[k] = tablecopy(v, self.db.profile[k]), nil
                end
            end
            -- Continue with the Guardian Spirit move below
            self.db.global.db_ver = 3
        end

        if self.db.global.db_ver == 2 then
            self.db.global.db_ver = 3
        end

        if self.db.global.db_ver == 3 then
            -- Guardian Spirit settings moved from 48153 to 47788, which may have no
            -- defaults of its own
            local guardianSpiritDefaults = self.defaults.profile.spells[47788] or {}
            local spellDefaults = self.defaults.profile.spells['**']
            local currentProfile = self.db:GetCurrentProfile()
            local profiles = self.db:GetProfiles()
            for _, profile in ipairs(profiles) do
                self.db:SetProfile(profile)
                for k, v in pairs(self.db.profile.spells[48153]) do
                    if (guardianSpiritDefaults[k] == nil or v ~= guardianSpiritDefaults[k])
                            and (spellDefaults[k] == nil or v ~= spellDefaults[k]) then
                        self.db.profile.spells[47788][k] = v
                    end
                end
                self.db.profile.spells[48153] = nil
            end
            self.db:SetProfile(currentProfile)
            self.db.global.db_ver = 4
        end

        if self.db.global.db_ver == 4 or self.db.global.db_ver == 5 then
            -- Groups without a saved showTitleBar already get false from the
            -- defaults, so there is nothing to convert.
            self.db.global.db_ver = 6
        end

        if self.db.global.db_ver == 6 then
            -- Saved cooldowns moved from the account-wide section to the realm
            -- section. They last half an hour at most, so drop them rather than guess
            -- which realm they belong to.
            self.db.global.CDs = nil
            self.db.global.db_ver = 7
        end

        if self.db.global.db_ver ~= self.db_ver then
            -- unknown db version, resetting db to defaults
            self.db:ResetDB("Default")
            self.db.global.db_ver = self.db_ver
        end
    end
end