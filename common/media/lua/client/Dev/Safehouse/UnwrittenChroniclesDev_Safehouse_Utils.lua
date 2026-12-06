UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Safehouse = UnwrittenChroniclesDev.Safehouse or {}
UnwrittenChroniclesDev.Safehouse.residentialRooms = UnwrittenChroniclesDev.Safehouse.residentialRooms or {
    bathroom = true,
    bedroom = true,
    closet = true,
    fishingstorage = true,
    garage = true,
    hall = true,
    kidsbedroom = true,
    kitchen = true,
    laundry = true,
    livingroom = true,
    diningroom = true,
    sewingroom = true,
    office = true,
    emptyoutside = true,
    empty = true,
}

function UnwrittenChroniclesDev.Safehouse.getUsername(pl)
    if type(pl) == "string" then return pl end
    if not pl and getPlayer then pl = getPlayer() end
    if pl and pl.getUsername then return tostring(pl:getUsername()) end
    return nil
end

function UnwrittenChroniclesDev.Safehouse.getSquare(obj)
    if not obj then return nil end
    if obj.getCurrentSquare then return obj:getCurrentSquare() end
    if obj.getSquare then return obj:getSquare() end
    return obj
end

function UnwrittenChroniclesDev.Safehouse.getBuilding(obj)
    if obj and obj.getDef then return obj end
    local sq = UnwrittenChroniclesDev.Safehouse.getSquare(obj)
    if sq and sq.getBuilding then return sq:getBuilding() end
    return nil
end

function UnwrittenChroniclesDev.Safehouse.getRooms(obj)
    local building = UnwrittenChroniclesDev.Safehouse.getBuilding(obj)
    if not building then return nil end
    if building.getDef then
        local def = building:getDef()
        if def and def.getRooms then return def:getRooms() end
    end
    if building.getRooms then return building:getRooms() end
    return nil
end

function UnwrittenChroniclesDev.Safehouse.getRoomName(room)
    if room and room.getName then return string.lower(tostring(room:getName())) end
    return nil
end

function UnwrittenChroniclesDev.Safehouse.isResidential(obj)
    if not UnwrittenChroniclesDev.Safehouse.getBuilding(obj) then return false end
    local rooms = UnwrittenChroniclesDev.Safehouse.getRooms(obj)
    if not rooms or not rooms.size or not rooms.get then return false end
    local hasLivingSpace = false
    for index = 0, rooms:size() - 1 do
        local roomName = UnwrittenChroniclesDev.Safehouse.getRoomName(rooms:get(index))
        if not UnwrittenChroniclesDev.Safehouse.residentialRooms[roomName] then return false end
        if roomName == "bedroom" or roomName == "livingroom" then hasLivingSpace = true end
    end
    return hasLivingSpace
end

function UnwrittenChroniclesDev.Safehouse.isCommercial(obj)
    return UnwrittenChroniclesDev.Safehouse.getBuilding(obj) ~= nil and not UnwrittenChroniclesDev.Safehouse.isResidential(obj)
end

function UnwrittenChroniclesDev.Safehouse.getSafehouse(obj)
    if not SafeHouse or not SafeHouse.getSafeHouse then return nil end
    local sq = UnwrittenChroniclesDev.Safehouse.getSquare(obj)
    if not sq then return nil end
    return SafeHouse.getSafeHouse(sq)
end

function UnwrittenChroniclesDev.Safehouse.getOwner(obj)
    local safehouse = UnwrittenChroniclesDev.Safehouse.getSafehouse(obj)
    if safehouse and safehouse.getOwner then
        local user = safehouse:getOwner()
        if user then return tostring(user) end
    end
    return nil
end

function UnwrittenChroniclesDev.Safehouse.isOwnerOfSH(obj, pl)
    local user = UnwrittenChroniclesDev.Safehouse.getUsername(pl)
    local owner = UnwrittenChroniclesDev.Safehouse.getOwner(obj)
    return user and owner and owner == user or false
end

function UnwrittenChroniclesDev.Safehouse.isMemberOfSH(obj, pl)
    local user = UnwrittenChroniclesDev.Safehouse.getUsername(pl)
    local safehouse = UnwrittenChroniclesDev.Safehouse.getSafehouse(obj)
    if not user or not safehouse or not safehouse.getPlayers then return false end
    local players = safehouse:getPlayers()
    if not players then return false end
    if players.contains and players:contains(user) then return true end
    if not players.size or not players.get then return false end
    for index = 0, players:size() - 1 do
        if tostring(players:get(index)) == user then return true end
    end
    return false
end

function UnwrittenChroniclesDev.Safehouse.isPartOfSH(obj, pl)
    return UnwrittenChroniclesDev.Safehouse.isOwnerOfSH(obj, pl) or UnwrittenChroniclesDev.Safehouse.isMemberOfSH(obj, pl)
end

function UnwrittenChroniclesDev.Safehouse.hasSafehouse(pl)
    if not SafeHouse or not SafeHouse.hasSafehouse then return nil end
    local user = UnwrittenChroniclesDev.Safehouse.getUsername(pl)
    if not user then return nil end
    return SafeHouse.hasSafehouse(user)
end

function UnwrittenChroniclesDev.Safehouse.getOwnedSafehouse(pl)
    if not SafeHouse or not SafeHouse.getSafehouseByOwner then return nil end
    local user = UnwrittenChroniclesDev.Safehouse.getUsername(pl)
    if not user then return nil end
    return SafeHouse.getSafehouseByOwner(user)
end

function UnwrittenChroniclesDev.Safehouse.debugAdd(obj, pl)
    pl = pl or (getPlayer and getPlayer())
    local sq = UnwrittenChroniclesDev.Safehouse.getSquare(obj or pl)
    if not pl or not sq or not UnwrittenChroniclesDev.Safehouse.getBuilding(sq) then return nil end
    if not SafeHouse or not SafeHouse.addSafeHouse then return nil end
    return SafeHouse.addSafeHouse(sq, pl)
end
