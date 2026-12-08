local mod = RegisterMod("Planetarium Tools", 1)
local game = Game()
local damageBonus = 0
local bridgeToken
local nextPoll = 0
local treasureTarget

local function say(message)
    Isaac.ConsoleOutput("[Planetarium Tools] " .. message .. "\n")
end

local function findRoom(roomType)
    local level = game:GetLevel()
    local rooms = level:GetRooms()
    for i = 0, rooms.Size - 1 do
        local room = rooms:Get(i)
        if room.Data and room.Data.Type == roomType then
            return room.SafeGridIndex
        end
    end
end

local function travelTo(index)
    if game:GetLevel():GetCurrentRoomIndex() ~= index then
        game:StartRoomTransition(index, Direction.NO_DIRECTION,
            RoomTransitionAnim.TELEPORT, Isaac.GetPlayer(0))
    end
end

local function goToPlanetarium()
    local index = findRoom(RoomType.ROOM_PLANETARIUM)
    if not index then
        say("No planetarium on this floor.")
        return false
    end
    travelTo(index)
    return true
end

local function upgradeTreasure()
    local config = Isaac.GetItemConfig()
    local pool = game:GetItemPool()
    local upgraded = false
    for _, entity in ipairs(Isaac.FindByType(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_COLLECTIBLE)) do
        if entity.SubType > 0 then
            local existing = config:GetCollectible(entity.SubType)
            if existing and existing.Quality >= 3 then
                upgraded = true
            else
                for _ = 1, 80 do
                    local id = pool:GetCollectible(ItemPoolType.POOL_TREASURE, false, Random() + 1)
                    local item = config:GetCollectible(id)
                    if item and item.Quality >= 3 then
                        entity:ToPickup():Morph(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_COLLECTIBLE, id, true, true)
                        upgraded = true
                        break
                    end
                end
            end
        end
    end
    return upgraded and "ok" or "no-pedestal"
end

local function refreshDamage(player)
    player:AddCacheFlags(CacheFlag.CACHE_DAMAGE)
    player:EvaluateItems()
end

mod:AddCallback(ModCallbacks.MC_EVALUATE_CACHE, function(_, player)
    if game:GetNumPlayers() == 1 then
        player.Damage = math.max(0.1, player.Damage + damageBonus)
    end
end, CacheFlag.CACHE_DAMAGE)

mod:AddCallback(ModCallbacks.MC_POST_GAME_STARTED, function(_, continued)
    damageBonus = 0
    local seed = tostring(game:GetSeeds():GetStartSeed())
    if continued and mod:HasData() then
        local savedSeed, savedBonus = mod:LoadData():match("^(%-?%d+):(.+)$")
        if savedSeed == seed then
            damageBonus = tonumber(savedBonus) or 0
        end
    end
    bridgeToken = nil
    nextPoll = 0
    treasureTarget = nil
    if game:GetNumPlayers() == 1 and Isaac.GetChallenge() == 0 then
        bridgeToken = seed .. "." .. tostring(Random())
        mod:SaveData("PT1 ready " .. bridgeToken .. " ready")
    end
    if game:GetNumPlayers() == 1 then
        refreshDamage(Isaac.GetPlayer(0))
    end
end)

mod:AddCallback(ModCallbacks.MC_PRE_GAME_EXIT, function(_, shouldSave)
    if shouldSave then
        mod:SaveData(tostring(game:GetSeeds():GetStartSeed()) .. ":" .. tostring(damageBonus))
    elseif bridgeToken then
        mod:SaveData("offline")
    end
    bridgeToken = nil
    treasureTarget = nil
end)

local batchFields = {
    item = {1, 2147483647, true},
    hp = {0, 24, true},
    soul = {0, 24, true},
    containers = {0, 12, true},
    coins = {0, 99, true},
    bombs = {0, 99, true},
    keys = {0, 99, true},
    damage = {-10000, 10000, false},
    planetarium = {1, 1, true},
    treasure = {1, 1, true},
    boss = {1, 1, true},
    catalog = {1, 1, true},
}

local function buildCatalog()
    local config = Isaac.GetItemConfig()
    local rows = {}
    for id = 1, config:GetCollectibles().Size - 1 do
        local item = config:GetCollectible(id)
        if item and item.Quality >= 1 and item.Quality <= 4 then
            local name = item.Name:gsub("[%c]", " ")
            rows[#rows + 1] = table.concat({id, item.Quality, name}, "\t")
        end
    end
    return "catalog\n" .. table.concat(rows, "\n")
end

local function applyBatch(player, params)
    local changes = {}
    for token in params:gmatch("%S+") do
        local key, rawValue = token:match("^(%a+)=(.+)$")
        local limits = batchFields[key]
        local value = tonumber(rawValue)
        if not limits or changes[key] ~= nil or not value or value ~= value
            or value < limits[1] or value > limits[2]
            or (limits[3] and not math.tointeger(value)) then
            say("Invalid batch field: " .. token)
            return "invalid"
        end
        changes[key] = value
    end
    if next(changes) == nil then
        say("No changes requested.")
        return "invalid"
    end
    if changes.item and not Isaac.GetItemConfig():GetCollectible(changes.item) then
        say("Unknown collectible ID. No changes applied.")
        return "item"
    end
    if changes.catalog then
        return buildCatalog()
    end
    if (changes.planetarium or 0) + (changes.treasure or 0) + (changes.boss or 0) > 1 then
        return "invalid"
    end

    if changes.item then player:AddCollectible(changes.item) end
    if changes.containers then player:AddMaxHearts(changes.containers * 2) end
    if changes.hp then player:AddHearts(changes.hp) end
    if changes.soul then player:AddSoulHearts(changes.soul) end
    if changes.coins then player:AddCoins(changes.coins) end
    if changes.bombs then player:AddBombs(changes.bombs) end
    if changes.keys then player:AddKeys(changes.keys) end
    if changes.damage then
        damageBonus = changes.damage
        refreshDamage(player)
    end
    if changes.planetarium and goToPlanetarium() == false then
        return "no-planetarium"
    end
    if changes.boss then
        local index = findRoom(RoomType.ROOM_BOSS)
        if not index then
            return "no-boss"
        end
        travelTo(index)
    end
    if changes.treasure then
        local index = findRoom(RoomType.ROOM_TREASURE)
        if not index then
            return "no-treasure"
        end
        if game:GetLevel():GetCurrentRoomIndex() == index then
            return upgradeTreasure()
        end
        treasureTarget = index
        travelTo(index)
        return "travel"
    end
    say("Changes applied.")
    return "ok"
end

mod:AddCallback(ModCallbacks.MC_POST_NEW_ROOM, function()
    if treasureTarget and game:GetLevel():GetCurrentRoomIndex() == treasureTarget then
        treasureTarget = nil
        local result = upgradeTreasure()
        if bridgeToken then
            mod:SaveData("PT1 ready " .. bridgeToken .. " " .. result)
        end
    end
end)

mod:AddCallback(ModCallbacks.MC_POST_UPDATE, function()
    if not bridgeToken or game:GetNumPlayers() ~= 1 or game:GetFrameCount() < nextPoll then
        return
    end
    nextPoll = game:GetFrameCount() + 15
    local token, payload = mod:LoadData():match("^PT1 request ([%d%.%-]+) (.+)$")
    if token ~= bridgeToken then
        return
    end
    -- Claim the request before changing game state so it cannot be replayed.
    mod:SaveData("PT1 busy " .. bridgeToken)
    local result = applyBatch(Isaac.GetPlayer(0), payload)
    if result ~= "travel" then
        mod:SaveData("PT1 ready " .. bridgeToken .. " " .. result)
    end
end)

mod:AddCallback(ModCallbacks.MC_EXECUTE_CMD, function(_, command, params)
    if command ~= "pt" then
        return
    end

    local action, value = (params or ""):match("^%s*(%S*)%s*(.-)%s*$")
    if action == "" or action == "help" then
        say("pt item <ID> | pt hp <hearts> | pt damage <bonus> | pt planetarium | pt back")
        return
    end
    if game:GetNumPlayers() ~= 1 then
        say("Start a solo run first.")
        return
    end

    local player = Isaac.GetPlayer(0)
    local amount = tonumber(value)
    if action == "apply" then
        applyBatch(player, value)
    elseif action == "item" then
        local id = amount and math.tointeger(amount)
        if not id or id < 1 or id > 2147483647 or not Isaac.GetItemConfig():GetCollectible(id) then
            say("Expected a valid collectible ID.")
            return
        end
        player:AddCollectible(id)
    elseif action == "hp" then
        local halves = amount and math.tointeger(amount * 2)
        if not halves or halves < 1 or halves > 24 then
            say("Expected 0.5 to 12 hearts, in steps of 0.5.")
            return
        end
        player:AddHearts(halves)
    elseif action == "damage" then
        if not amount or amount ~= amount or math.abs(amount) > 10000 then
            say("Expected a damage bonus from -10000 to 10000.")
            return
        end
        damageBonus = amount
        refreshDamage(player)
        say("Damage: " .. tostring(player.Damage))
    elseif action == "planetarium" then
        goToPlanetarium()
    elseif action == "back" then
        local level = game:GetLevel()
        local start = level:GetStartingRoomIndex()
        if start ~= level:GetCurrentRoomIndex() then
            game:StartRoomTransition(start, Direction.NO_DIRECTION, RoomTransitionAnim.TELEPORT, player)
        end
    else
        say("Unknown command. Use pt help.")
    end
end)
