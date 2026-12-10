
UnwrittenChroniclesZ = UnwrittenChroniclesZ or {}
UnwrittenChroniclesRestore = UnwrittenChroniclesRestore or {}
UnwrittenChroniclesZ.rateOfFireTestMode = UnwrittenChroniclesZ.rateOfFireTestMode or "Disable"
-----------------------            ---------------------------

function UnwrittenChroniclesZ.coinFlip()
	return ZombRand(2) == 0
end

function UnwrittenChroniclesRestore.getRoleCapabilities(roleName)
    local roles = getRoles()
    local capabilities = getCapabilities()
    local role = nil
    local wanted = string.lower(tostring(roleName))

    for i = 0, roles:size() - 1 do
        local candidate = roles:get(i)
        if candidate and string.lower(tostring(candidate:getName())) == wanted then
            role = candidate
            break
        end
    end

    if not role then
        return "Role not found: " .. tostring(roleName)
    end

    local output = {}
    output[#output + 1] = "Role = " .. tostring(role:getName())
    output[#output + 1] = "Description = " .. tostring(role:getDescription())
    output[#output + 1] = ""

    for i = 0, capabilities:size() - 1 do
        local capability = capabilities:get(i)
        local name = capability.getName and capability:getName() or tostring(capability)
        local enabled = role:hasCapability(capability) == true
        output[#output + 1] = name .. " = " .. tostring(enabled)
    end

    return table.concat(output, "\n")
end
--Clipboard.setClipboard(UnwrittenChroniclesRestore.getRoleCapabilities("Staff"))

function UnwrittenChroniclesZ.zedRPM(zed)
    if UnwrittenChroniclesZ.rateOfFireTestMode == "Disable" then
        return
    end

	local md = zed:getModData()

    local now = getTimestampMs()

    if md.lastHit then
        local delta = now - md.lastHit
        if delta > 0 then
            if UnwrittenChroniclesZ.rateOfFireTestMode == "RPM" then
                md.rate = math.floor(60000 / delta)
                md.rateSuffix = " rpm"
            else
                md.rate = math.floor(1000 / delta)
                md.rateSuffix = " rps"
            end
        end
    end
    md.lastHit = now

    if md.rate and md.rate > 0 then
        if not md.highest or md.rate > md.highest then
            md.highest = md.rate
        end
        print("[UnwrittenChroniclesZ] highest rate: " .. tostring(md.highest) .. md.rateSuffix)
		zed:addLineChatElement(tostring(md.rate) .. md.rateSuffix)
    end
end
Events.OnHitZombie.Remove(UnwrittenChroniclesZ.zedRPM)
Events.OnHitZombie.Add(UnwrittenChroniclesZ.zedRPM)

function UnwrittenChroniclesZ.plRPM(pl)
    if UnwrittenChroniclesZ.rateOfFireTestMode == "Disable" then
        return
    end

    local md = ModData.getOrCreate("UnwrittenChroniclesZ_" .. pl:getOnlineID())
    if not md.shots then
        md.shots = {}
        md.lastAmmo = nil
    end

    local weapon = pl:getPrimaryHandItem()
    if weapon and instanceof(weapon, "HandWeapon") and weapon:isRanged() then
        local ammo = weapon:getCurrentAmmoCount()
        if md.lastAmmo ~= nil and ammo < md.lastAmmo then
            local fired = md.lastAmmo - ammo
            local now = getTimestampMs()
            for i = 1, fired do
                table.insert(md.shots, now)
            end
        end
        md.lastAmmo = ammo
    else
        md.lastAmmo = nil
    end

    local now = getTimestampMs()
    local cutoff = now - 1000
    local newShots = {}
    for _, t in ipairs(md.shots) do
        if t >= cutoff then
            table.insert(newShots, t)
        end
    end
    md.shots = newShots

    local rate = #md.shots
    local suffix = " rps"
    if UnwrittenChroniclesZ.rateOfFireTestMode == "RPM" then
        rate = rate * 60
        suffix = " rpm"
    end
    pl:setHaloNote(tostring(rate) .. suffix, 150, 250, 150, 900)
end
Events.OnPlayerUpdate.Remove(UnwrittenChroniclesZ.plRPM)
Events.OnPlayerUpdate.Add(UnwrittenChroniclesZ.plRPM)

function UnwrittenChroniclesZ.getRandOutfit()
	local maleOutfits = getAllOutfits(false)
	local femaleOutfits = getAllOutfits(true)

	local pool = {}

	for i=0, maleOutfits:size()-1 do
		local fit = maleOutfits:get(i)
		pool[#pool+1] = fit
	end

	for i=0, femaleOutfits:size()-1 do
		local fit = femaleOutfits:get(i)
		if not maleOutfits:contains(fit) then
			pool[#pool+1] = fit
		end
	end

	if #pool == 0 then return nil end

	local fit = pool[ZombRand(#pool) + 1]
	--UnwrittenChroniclesZ.echo(tostring(fit))
	--print(tostring(fit))
	return tostring(fit)
end

function UnwrittenChroniclesZ.spawnZedEvent(x, y, z, fit, pop)
	local pl = getPlayer()
	x = x or pl:getX()
	y = y or pl:getY()
	z = z or pl:getZ()
    pop = pop or 50
	local flip = UnwrittenChroniclesZ.coinFlip()
	for i=1, pop do
		local toSpawn = fit or UnwrittenChroniclesZ.getRandOutfit()

		SendCommandToServer(string.format(
			"/createhorde2 -x %d -y %d -z %d -count %d -radius %d -crawler %s -isFallOnFront %s -isFakeDead %s -knockedDown %s -health %s -outfit %s",
			x, y, z,
			1,
			1,
			tostring(false),
			tostring(flip),
			tostring(flip),
			tostring(flip),
			tostring(2),
			toSpawn
		))
	end
end
--  UnwrittenChroniclesZ.spawnZedEvent(x, y, z, fit, 1)

function UnwrittenChroniclesZ.killZeds(x, y, z, radius)
    radius = radius or 15
    local pl = getPlayer()
    x = x or pl:getX()
    y = y or pl:getY()
    z = z or pl:getZ()
    local cell = getCell()
    for xDelta = -radius, radius do
        for yDelta = -radius, radius do
            local sq = cell:getGridSquare(x + xDelta, y + yDelta, z)
            if sq then
                for i = sq:getMovingObjects():size(), 1, -1 do
                    local zed = sq:getMovingObjects():get(i - 1)
                    if zed and instanceof(zed, "IsoZombie") then
                        zed:setAttackedBy(cell:getFakeZombieForHit())
                        zed:setHealth(0)
                    end
                end
            end
        end
    end
end

function UnwrittenChroniclesZ.delZeds(x, y, z, radius)
	local pl = getPlayer()
	radius = radius or 15
	x = x or pl:getX()
	y = y or pl:getY()
	z = z or pl:getZ()

	local r = radius + 1

	if isClient() then
		sendClientCommand("WaveCaster", "ClearZombies", { x = x, y = y, z = z, radius = r })
		return
	end
	for sx = x - r, x + r do
		for sy = y - r, y + r do
			local sq = getCell():getGridSquare(sx, sy, z)
			if sq then
				for i = sq:getMovingObjects():size(), 1, -1 do
					local obj = sq:getMovingObjects():get(i - 1)
					if instanceof(obj, "IsoZombie") and not obj:isReanimatedPlayer() then
						obj:removeFromWorld()
						obj:removeFromSquare()
					end
				end
			end
		end
	end
end
function UnwrittenChroniclesZ.countZed(x, y, z, radius)
	local count = 0
    radius = radius or 15
    local pl = getPlayer()
    x = x or pl:getX()
    y = y or pl:getY()
    z = z or pl:getZ()
    for xDelta = -radius, radius do
        for yDelta = -radius, radius do
            local sq = getCell():getGridSquare(x + xDelta, y + yDelta, z)
            if sq then
                for i = sq:getMovingObjects():size(), 1, -1 do
                    local zed = sq:getMovingObjects():get(i - 1)
                    if zed and instanceof(zed, "IsoZombie") then
						count = count + 1							
                    end
                end
            end
        end
    end
	UnwrittenChroniclesZ.echo(tostring(count))
	return count
end
function UnwrittenChroniclesZ.countDead(x, y, z, radius)
	local pl = getPlayer()
	radius = radius or 15
	x = x or pl:getX()
	y = y or pl:getY()
	z = z or pl:getZ()

	local r = radius + 1
	local count = 0

	for sx = x - r, x + r + 1 do
		for sy = y - r, y + r + 1 do
			if IsoUtils.DistanceTo(x, y, sx + 0.5, sy + 0.5) <= r then
				local sq = getCell():getGridSquare(sx, sy, z)
				if sq then
					local list = sq:getStaticMovingObjects()
					for i = 0, list:size() - 1 do
						if instanceof(list:get(i), "IsoDeadBody") then
							count = count + 1
						end
					end
				end
			end
		end
	end
	UnwrittenChroniclesZ.echo('CorpseCount: '..tostring(count))
	return count
end
function UnwrittenChroniclesZ.delBodies(x, y, z, radius)
	local pl = getPlayer()
	radius = radius or 15
	x = x or pl:getX()
	y = y or pl:getY()
	z = z or pl:getZ()

	local r = radius + 1
	if isClient() then
		sendClientCommand("WaveCaster", "ClearCorpses", { x = x, y = y, z = z, radius = r })
		return
	end
	for sx = x - r, x + r + 1 do
		for sy = y - r, y + r + 1 do
			if IsoUtils.DistanceTo(x, y, sx + 0.5, sy + 0.5) <= r then
				local sq = getCell():getGridSquare(sx, sy, z)
				if sq then
					local list = sq:getStaticMovingObjects()
					local bodies = {}
					for i = 0, list:size() - 1 do
						local obj = list:get(i)
						if instanceof(obj, "IsoDeadBody") and not obj:isPlayer() then
							bodies[#bodies + 1] = obj
						end
					end
					for i = 1, #bodies do
						sq:removeCorpse(bodies[i], false)
					end
				end
			end
		end
	end
end

-----------------------            ---------------------------
--UnwrittenChroniclesZ.delay = nil
function UnwrittenChroniclesZ.delay(seconds, callback)
    local start = getTimestampMs()
    local duration = seconds * 1000
    local executed = false
    local function dTick()
        if executed then return end
        local now = getTimestampMs()
        if now - start >= duration then
            executed = true
            Events.OnTick.Remove(dTick)
            if callback then callback() end
        end
    end
    Events.OnTick.Add(dTick)
end

--UnwrittenChroniclesZ.runSpawnCycle = nil
function UnwrittenChroniclesZ.runSpawnCycle(x, y, z, duration, rest, population, rounds, rad)
    local pl = getPlayer()
    rad = rad or 15
    x = x or pl:getX()
    y = y or pl:getY()
    z = z or pl:getZ()
    local sq = getCell():getOrCreateGridSquare(x, y, z) 
    local sec = duration * 60    
    local wave = population / rounds
    local toSpawn = round(wave)
    local roundTime = sec/rounds
    local count = 0
    
    function UnwrittenChroniclesZ.runRound(i)
        if i > rounds then return end
        
        toSpawn = math.floor(toSpawn)
        local sq = getCell():getOrCreateGridSquare(x, y, z) 
        getSoundManager():PlayWorldSound('UnwrittenChroniclesZ_Event_Start', sq, 0, 5, 5, false)
        
        UnwrittenChroniclesZ.spawnZedEvent(x, y, z, nil, toSpawn)
        
        UnwrittenChroniclesZ.delay(roundTime, function()
            UnwrittenChroniclesZ.delZeds(x, y, z, rad)
            local corpse = UnwrittenChroniclesZ.countDead(x, y, z, rad)
            count = count + corpse
            UnwrittenChroniclesZ.echo('\nROUND:  '..i..' [ '..count..' / '..population..' ]\nSpawned: '..toSpawn..'\nCorpses: '..corpse)
            toSpawn = math.floor(wave + (toSpawn - corpse))
            
            UnwrittenChroniclesZ.delay(rest, function()
                UnwrittenChroniclesZ.delBodies(x, y, z, rad)
                getSoundManager():PlayWorldSound('UnwrittenChroniclesZ_Event_End', sq, 0, 5, 5, false)
                
                if i < rounds then
                    UnwrittenChroniclesZ.runRound(i + 1)
                end
            end)
        end)
    end
    
    UnwrittenChroniclesZ.runRound(1)
end


function UnwrittenChroniclesZ.getMidPoint(x1, y1, x2, y2)
    local midX = (x1 + x2) / 2
    local midY = (y1 + y2) / 2
    return midX, midY
end


-----------------------      tell*      ---------------------------
function UnwrittenChroniclesZ.TellAll(msg)
    sendClientCommand("UnwrittenChroniclesZ", "tellAll",  {msg = tostring(msg) })   
end

-----------------------            ---------------------------
--[[ 
function whereami()
	local pl = getPlayer(); if not pl then return end
	local whvarereVar = math.floor(pl:getX()) ..', '.. math.floor(pl:getY()) ..', '.. math.floor(pl:getZ());
	UnwrittenChroniclesZ.echo(var, true)
end
 ]]
-----------------------            ---------------------------

function UnwrittenChroniclesZ.CheckSafetyHook() 
    local pl = getPlayer() 
    if getCore():getDebug() then 
        local msg = 'Safety Hooked:' .. tostring(UnwrittenChroniclesZ.CheckSafetyHook)
		UnwrittenChroniclesZ.echo(msg, true)   
    end
end


function UnwrittenChroniclesZ.CheckSafety()
    local pl = getPlayer() 
    if getCore():getDebug() then 
        local isEnabled = pl:getSafety():isEnabled()
        local msg = tostring("Safety Toggled: "..tostring(isEnabled))
		UnwrittenChroniclesZ.echo(msg, true)   
    end
end

function UnwrittenChroniclesZ.CheckCanToggle()
    local pl = getPlayer() 
    if getCore():getDebug() then 
        local isCanToggle =  UnwrittenChroniclesZ.isCanToggle(pl)
        local msg = tostring("Can Toggle: "..tostring(isCanToggle))
		UnwrittenChroniclesZ.echo(msg, true)   
    end
end

function UnwrittenChroniclesZ.CheckLife()
    local pl = getPlayer() 
    if getCore():getDebug() then 	
		local msg = getPlayer():getModData()['LifePoints'] or 100
		UnwrittenChroniclesZ.echo(msg, true)   
    end
end

-----------------------            ---------------------------
function UnwrittenChroniclesZ.die()
	local pl = getPlayer() 
	if pl:isGodMod() then
		pl:setGodMod(false)
	end
	if isClient() then
		--sendClientCommand("UnwrittenChroniclesDevTP", "die", {})
		local user = pl:getUsername() 
		local coords = "Coordinates: ".. tostring(round(pl:getX()))..", "..  tostring(round(pl:getY()))..", ".. tostring(round(pl:getZ()))
		local logStr = tostring(user)..' used /die command '.. tostring(coords)
		-- sendClientCommand(pl, "Sentinel", "unAliveSelf", { logStr = logStr  })
		sendClientCommand("UnwrittenChroniclesDevTP", "die", {})
	else
		pl:getBodyDamage():ReduceGeneralHealth(110)
	end
end

function UnwrittenChroniclesZ.boom()
    local sq = UnwrittenChroniclesZ.getPointer()
    if not sq then return end
	local args = { x = sq:getX(), y = sq:getY(), z = sq:getZ() }
	sendClientCommand(getPlayer(), 'object', 'addExplosionOnSquare', args)
end



function UnwrittenChroniclesZ.setSprCursor(sprName)
	local pl = getPlayer()
	local cursor = ISBrushToolTileCursor:new(sprName, sprName, pl)
	getCell():setDrag(cursor, pl:getPlayerNum())
end


function UnwrittenChroniclesZ.addTempMarker(sq)
	local pl = getPlayer() 
	if not pl then return end
	sq = sq or pl:getSquare() 

	if sq == nil then 
		sq = pl:getSquare() 
	end
	if sq then	
		if not UnwrittenChroniclesZ.tempPointer then
			UnwrittenChroniclesZ.tempPointer = getWorldMarkers():addPlayerHomingPoint(pl, sq:getX(), sq:getY(), "arrow_triangle", 1, 1, 1, 1, true, 20);
			timer:Simple(5, function()
				UnwrittenChroniclesZ.tempPointer:remove()
				UnwrittenChroniclesZ.tempPointer = nil
			end)
		end
		if not UnwrittenChroniclesZ.tempMark1 then
			UnwrittenChroniclesZ.tempMark1  = getWorldMarkers():addGridSquareMarker("circle_center", "circle_only_highlight", sq, 1, 1, 1, true, 0.75);
			timer:Simple(5, function()
				UnwrittenChroniclesZ.tempMark1:remove()
				UnwrittenChroniclesZ.tempMark1 = nil
			end)
		end

		if not UnwrittenChroniclesZ.tempMark2 then
			UnwrittenChroniclesZ.tempMark2 = getWorldMarkers():addGridSquareMarker("circle_center", "circle_only_highlight", sq, 1, 1 , 1, true, 0.75);
			timer:Simple(3, function()
				UnwrittenChroniclesZ.tempMark2:remove()
				UnwrittenChroniclesZ.tempMark2 = nil
			end)
		end

		if not UnwrittenChroniclesZ.tempMark3 then
			UnwrittenChroniclesZ.tempMark3 = getWorldMarkers():addGridSquareMarker("circle_center", "circle_only_highlight", sq, 1, 1, 1, true, 0.75);
			timer:Simple(2, function()
				UnwrittenChroniclesZ.tempMark3:remove()
				UnwrittenChroniclesZ.tempMark3 = nil
			end)
		end
	end
end

function UnwrittenChroniclesZ.applyTestDmg(targ, dmg, pushedDir)
    if not targ then return end
    local md = targ:getModData()
    dmg = math.min(100, math.max(0, tonumber(dmg) or 15))
    md.LifePoints = math.max(0, (md.LifePoints or 100) - dmg)

    local pvp = SandboxVars and SandboxVars.UnwrittenChroniclesZpvp
    UnwrittenChroniclesDev.Flash.run({ 1, 0, 0 }, pvp and tonumber(pvp.HitFlashDecay) or 1.8, 0.4, targ)
    local percent = pvp and pvp.pvpStaggerChance or 34
    if UnwrittenChroniclesZ.doRoll(percent) then
		pushedDir = pushedDir or 'pushedbehind'
--[[         targ:setBumpType(pushedDir)
        targ:setVariable("BumpFall", true) ]]
        --targ:setVariable("BumpFallType", "pushedbehind")
		targ:fallenOnKnees()

    end

--[[     local recoverHP = dmg / 3
    for i = 2, 6, 2 do
        timer:Simple(i, function()
            md.LifePoints = math.min(100, md.LifePoints + recoverHP)
        end)
    end ]]
end

function UnwrittenChroniclesZ.testDmg(targ, dmg, pushedDir)
    targ = targ or getPlayer()
    if not targ then return end
    if isClient() then
        sendClientCommand("UnwrittenChroniclesDevDebug", "testDmg", { targId = targ:getOnlineID(), dmg = dmg, pushedDir = pushedDir })
        return
    end
    UnwrittenChroniclesZ.applyTestDmg(targ, dmg, pushedDir)
end

function UnwrittenChroniclesZ.onDebugServerCommand(module, command, args)
    if module ~= "UnwrittenChroniclesDevDebug" or command ~= "testDmg" then return end
    UnwrittenChroniclesZ.applyTestDmg(getPlayer(), args and args.dmg, args and args.pushedDir)
end

Events.OnServerCommand.Remove(UnwrittenChroniclesZ.onDebugServerCommand)
Events.OnServerCommand.Add(UnwrittenChroniclesZ.onDebugServerCommand)


function UnwrittenChroniclesZ.isTempMarkerActive()
	if UnwrittenChroniclesZ.isTempMarkerActive ~= nil or UnwrittenChroniclesZ.tempMark1 ~= nil then
		return true
	end
	return false
end
function UnwrittenChroniclesZ.getCar()
	local car = nil;
	local pl = getPlayer();
	if pl:getVehicle() then
		car = pl:getVehicle();
	elseif pl:getNearVehicle() then
		car = pl:getNearVehicle();
	elseif pl:getUseableVehicle() then
		car = pl:getUseableVehicle();
	end

	return car
end

function UnwrittenChroniclesZ.pickCar(sq)
	local car = IsoObjectPicker.Instance:PickVehicle(getMouseXScaled(), getMouseYScaled()) 
	if car ~= nil then return car end

	sq = sq or UnwrittenChroniclesZ.getPointer()
	if sq then car = sq:getVehicleContainer() end
	return car
end

function UnwrittenChroniclesZ.getPointer()
	if not isIngameState() then return nil end
	local sq = nil
	local zPos = getPlayer():getZ() or 0
	local mx, my = ISCoordConversion.ToWorld(getMouseXScaled(), getMouseYScaled(), zPos)
	if mx and my then
		local sq = getCell():getGridSquare(math.floor(mx), math.floor(my), zPos)
		--if sq and sq:getFloor() then sq:getFloor():setHighlighted(true); return sq end
		if not sq then return nil end
	--[[ 	local flr = sq:getFloor()
		if flr then
			flr:setHighlighted(true, true)
		end ]]
		return sq 
	end
	return nil
end

function UnwrittenChroniclesZ.pickBldg()
	if not isIngameState() then return nil end
	local sq = getPointer()
	local bldg = nil
	if sq then
		local x, y = sq:getX(), sq:getY()
		if x and y then
			bldg = getWorld():getMetaGrid():getAssociatedBuildingAt(x,y)	
		end
	end
	return bldg
end



