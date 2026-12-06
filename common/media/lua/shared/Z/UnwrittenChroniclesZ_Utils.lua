UnwrittenChroniclesZ = UnwrittenChroniclesZ or {}

function UnwrittenChroniclesZ.getPercent(value, min, max)
    if max == min then return 1 end
    local t = (value - min) / (max - min)
    if t < 0 then t = 0 end
    if t > 1 then t = 1 end
    return t
end

function UnwrittenChroniclesZ.getStrFromList(list)
    if not list or #list == 0 then return nil end
    return list[ZombRand(#list) + 1]
end

function UnwrittenChroniclesZ.echo(var, isClip)
	var = tostring(var)
	local pl = getPlayer() 
	if pl then
		pl:addLineChatElement(var)
	end
	if not getCore():getDebug() then return end

	print(var)
	if isClip then
		Clipboard.setClipboard(var);
	end
end

function UnwrittenChroniclesZ.roundN(v, n)
    local m = 10 ^ (n or 3)
    return math.floor(v * m + 0.5) / m
end

function UnwrittenChroniclesZ.getColor(z)
    if z.isBomb or z.isMine or z.isBlaze or z.isSprint or z.isKos or z.isRad then
        return 1,0,0,0.2
    end

    if z.isFrost or z.isCage or z.isBlocked then
        return 1,1,0,0.2
    end
    
    if z.isSafe or z.isPvE or z.isHunt or z.isNoCamp or z.isParty or z.isRally or z.isSpecial or z.isTrade or z.isNoFire then
        return 0,0,1,0.2
    end

    return 1,1,1,0.2
end

function UnwrittenChroniclesZ.isModActive(name)
    local target = tostring(name or ""):gsub("^%s*(.-)%s*$", "%1"):gsub("^%+", ""):lower()
    if target == "" then return false end

    local function contains(getter)
        if type(getter) ~= "function" then return false end
        local ok, entries = pcall(getter)
        if not ok or not entries then return false end
        if entries.size and entries.get then
            for i = 0, entries:size() - 1 do
                local value = tostring(entries:get(i) or ""):gsub("^%s*(.-)%s*$", "%1"):gsub("^%+", ""):lower()
                if value == target then return true end
            end
            return false
        end
        if type(entries) == "table" then
            for _, entry in pairs(entries) do
                local value = tostring(entry or ""):gsub("^%s*(.-)%s*$", "%1"):gsub("^%+", ""):lower()
                if value == target then return true end
            end
        end
        return false
    end

    return contains(getActivatedMods) or contains(getActivatedWorkshopItems) or contains(getActivatedWorkshopMods)
end

function UnwrittenChroniclesZ.checkDist(pl, sq)
    if not pl or not sq then return end
    local dx = pl:getX() - sq:getX()
    local dy = pl:getY() - sq:getY()
    return round(math.sqrt(dx * dx + dy * dy))
end

function UnwrittenChroniclesZ.isWithinRange(targ, sq, range)
	local dist = targ:DistTo(sq:getX(), sq:getY())
    return dist <= range
end

function UnwrittenChroniclesZ.isClosestPl(pl, zed)
	local plDist = UnwrittenChroniclesZ.checkDist(pl, zed)
	local compare = round(zed:distToNearestCamCharacter())
	if plDist == compare then
		return true
	end
	return false
end

function UnwrittenChroniclesZ.getSprName(obj)
    if not obj then return nil end
    local spr = UnwrittenChroniclesZ.getSpr(obj)
    local sprName = nil
    if spr and spr.getName then 
        sprName = spr:getName()         
    end
    return sprName
end

function UnwrittenChroniclesZ.getSpr(obj)
    if not obj then return nil end
    if not obj.getSprite then return nil end
    local spr = obj:getSprite()
    return spr
end


function UnwrittenChroniclesZ.doRoll(percent)
    percent = percent or 20
    if percent == 100 then return true end
    if percent == 0 then return false end
	return percent >= ZombRand(1, 101)
end

function UnwrittenChroniclesZ.fitText(text, maxWidth, font)
    text = tostring(text or "")
    if type(getTextManager) ~= "function" then return text end
    font = font or (UIFont and UIFont.Small)
    if not font then return text end
    local textManager = getTextManager()
    if not textManager then return text end
    maxWidth = tonumber(maxWidth) or 0
    if maxWidth <= 0 then return "" end
    if textManager:MeasureStringX(font, text) <= maxWidth then return text end
    while #text > 3 and textManager:MeasureStringX(font, string.sub(text, 1, #text - 1) .. "...") > maxWidth do
        text = string.sub(text, 1, #text - 1)
    end
    return string.sub(text, 1, #text - 1) .. "..."
end
