----------------------------------------------------------------
-----  ▄▄▄   ▄    ▄   ▄  ▄▄▄▄▄   ▄▄▄   ▄   ▄   ▄▄▄    ▄▄▄  -----
----- █   ▀  █    █▄▄▄█    █    █   ▀  █▄▄▄█  ▀  ▄█  █ ▄▄▀ -----
----- █  ▀█  █      █      █    █   ▄  █   █  ▄   █  █   █ -----
-----  ▀▀▀▀  ▀▀▀▀   ▀      ▀     ▀▀▀   ▀   ▀   ▀▀▀   ▀   ▀ -----
----------------------------------------------------------------
--                                                            --
--   Project Zomboid Modding Commissions                      --
--   https://steamcommunity.com/id/glytch3r/myworkshopfiles   --
--                                                            --

--   ▫ Support  ꞉   https://ko-fi.com/glytch3r                --
--   ▫ Youtube  ꞉   https://www.youtube.com/@glytch3r         --
--   ▫ Github   ꞉   https://github.com/Glytch3r               --
--                                                            --
----------------------------------------------------------------
----- ▄   ▄   ▄▄▄   ▄   ▄   ▄▄▄     ▄      ▄   ▄▄▄▄  ▄▄▄▄  -----
----- █   █  █   ▀  █   █  ▀   █    █      █      █  █▄  █ -----
----- ▄▀▀ █  █▀  ▄  █▀▀▀█  ▄   █    █    █▀▀▀█    █  ▄   █ -----
-----  ▀▀▀    ▀▀▀   ▀   ▀   ▀▀▀   ▀▀▀▀▀  ▀   ▀    ▀   ▀▀▀  -----
----------------------------------------------------------------

UnwrittenChroniclesZ = UnwrittenChroniclesZ or {}

UnwrittenChroniclesZ.List = {
   ["UnwrittenChroniclesTiles_48"]=true,
   ["UnwrittenChroniclesTiles_49"]=true,
   ["UnwrittenChroniclesTiles_50"]=true,
   ["UnwrittenChroniclesTiles_51"]=true,
}

UnwrittenChroniclesZ.Frames = {  
   ["48"]="49",
   ["49"]="50",
   ["50"]="51",
   ["51"]="49",
}


function UnwrittenChroniclesZ.getRandFloat()
    return ZombRand(0, 101)/100
end


function UnwrittenChroniclesZ.getSpr(obj)
    if not obj or not obj.getSprite then return nil end
    return obj:getSprite()
end

function UnwrittenChroniclesZ.getSprName(obj)
    local spr = UnwrittenChroniclesZ.getSpr(obj)
    return spr and spr:getName() or nil
end

function UnwrittenChroniclesZ.getSprNum(sprName)
    if not sprName then return nil end
    local num = sprName:match("(%d+)$")
    return tonumber(num)
end

function UnwrittenChroniclesZ.isSpr(obj, prefix)
    local sprName = UnwrittenChroniclesZ.getSprName(obj)
    if not sprName then return false end
    return prefix and luautils.stringStarts(sprName, prefix) or false
end

function UnwrittenChroniclesZ.setSpr(obj, targSpr, visualOnly)
    local spr = obj:getSprite()
    if spr then
        local sprName = spr:getName()
        if sprName ~= targSpr then
            obj:setSprite(targSpr)
            obj:getSprite():setName(targSpr)
            obj:setSpriteFromName(targSpr)
            if not visualOnly then getPlayerLoot(0):refreshBackpacks() end
        end
    end
end


function UnwrittenChroniclesZ.getSprObj(sq, prefix)
    if not sq then return nil end
    for i = 0, sq:getObjects():size() - 1 do
        local obj = sq:getObjects():get(i)
        if UnwrittenChroniclesZ.isSpr(obj, prefix) then
            return obj
        end
    end
    return nil
end

-- Spread the existing discovery pass across updates. Never create world squares
-- for a decorative animation. Keep an independent cursor for each local player.
local cursors = setmetatable({}, { __mode = "k" })
function UnwrittenChroniclesZ.sprHandler(pl)
    pl = pl or getPlayer()
    if not pl or not pl:isLocalPlayer() then return end
    local cell = pl:getCell()
    if not cell then return end
    local px, py, pz = math.floor(pl:getX()), math.floor(pl:getY()), math.floor(pl:getZ())
    local cursor = cursors[pl] or 0
    -- 961 positions / 16 callbacks: 61 maximum lookups per callback instead of
    -- a single 961-position burst. Each position is visited once per 16 updates.
    local first = math.floor(cursor * 961 / 16)
    local last = math.floor((cursor + 1) * 961 / 16) - 1
    for index = first, last do
        local dx, dy = math.floor(index / 31) - 15, index % 31 - 15
        local sq = cell:getGridSquare(px + dx, py + dy, pz)
        if sq then
            local objects = sq:getObjects()
            for i = 0, objects:size() - 1 do
                local obj = objects:get(i)
                local name = UnwrittenChroniclesZ.getSprName(obj)
                if name and UnwrittenChroniclesZ.List[name] then
                    local target = "UnwrittenChroniclesTiles_48"
                    if obj.isActivated and obj:isActivated() then
                        local nextFrame = UnwrittenChroniclesZ.Frames[tostring(UnwrittenChroniclesZ.getSprNum(name))]
                        if nextFrame then target = "UnwrittenChroniclesTiles_" .. nextFrame end
                    end
                    if name ~= target then UnwrittenChroniclesZ.setSpr(obj, target, true) end
                end
            end
        end
    end
    cursors[pl] = (cursor + 1) % 16
end
Events.OnPlayerUpdate.Remove(UnwrittenChroniclesZ.sprHandler)
Events.OnPlayerUpdate.Add(UnwrittenChroniclesZ.sprHandler)
