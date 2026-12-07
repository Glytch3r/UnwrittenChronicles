if not isClient() then
    return
end


UCRulesClient = UCRulesClient or {}


local activePlayer = nil
local activePlayerNumber = 0
local waitingForServer = false
local lastRequestTime = 0
local requestAttempts = 0
local waitingForReview = false

local REQUEST_RETRY_MS = 5000

local function requestRules()
    if not activePlayer then
        return
    end

    waitingForServer = true
    requestAttempts = requestAttempts + 1
    lastRequestTime = getTimestampMs()

    sendClientCommand(
        activePlayer,
        UCServerRules.MODULE,
        UCServerRules.COMMAND_REQUEST,
        {}
    )
end

function UCRulesClient.requestReview()
    if not activePlayer or waitingForServer or waitingForReview or UCRulesUI.instance then
        return
    end

    waitingForReview = true
    sendClientCommand(
        activePlayer,
        UCServerRules.MODULE,
        UCServerRules.COMMAND_VIEW,
        {}
    )
end

local function onKeyPressed(key)
    if key ~= Keyboard.KEY_F2 then
        return
    end

    UCRulesClient.requestReview()
end

local function onCreatePlayer(playerNumber, player)
    activePlayerNumber = playerNumber or 0
    activePlayer = player
    requestAttempts = 0
    requestRules()
end

local function onServerCommand(module, command, arguments)
    if module ~= UCServerRules.MODULE then
        return
    end

    arguments = arguments or {}

    if command == UCServerRules.COMMAND_ALREADY_ACCEPTED then
        waitingForServer = false
        return
    end

    if command == UCServerRules.COMMAND_SHOW then
        waitingForServer = false
        waitingForReview = false
        UCRulesUI.OpenPanel(
            activePlayerNumber,
            activePlayer,
            arguments.title,
            arguments.subtitle,
            arguments.rules,
            arguments.reviewOnly == true
        )
        return
    end

    if command == UCServerRules.COMMAND_ACCEPTED then
        waitingForServer = false
        if UCRulesUI.instance then
            UCRulesUI.instance:destroy()
        end
        return
    end

    if command == UCServerRules.COMMAND_ERROR then
        if UCRulesUI.instance then
            waitingForServer = false
            waitingForReview = false
            UCRulesUI.instance:showError(arguments.message)
        elseif waitingForReview then
            waitingForReview = false
            print("[UCServerRules] " .. tostring(arguments.message or "Unknown server error."))
        else
            waitingForServer = true
            lastRequestTime = getTimestampMs()
            print("[UCServerRules] " .. tostring(arguments.message or "Unknown server error."))
        end
    end
end

local function onPlayerUpdate(player)
    if player ~= activePlayer then
        return
    end

    if UCRulesUI.instance then
        return
    end

    if not waitingForServer then
        return
    end

    if getTimestampMs() - lastRequestTime < REQUEST_RETRY_MS then
        return
    end

    if requestAttempts % 6 == 0 then
        print("[UCServerRules] Still waiting for the server to answer the rules request.")
    end

    requestRules()
end

Events.OnCreatePlayer.Remove(onCreatePlayer)
Events.OnCreatePlayer.Add(onCreatePlayer)
Events.OnServerCommand.Remove(onServerCommand)
Events.OnServerCommand.Add(onServerCommand)
Events.OnPlayerUpdate.Remove(onPlayerUpdate)
Events.OnPlayerUpdate.Add(onPlayerUpdate)
Events.OnKeyPressed.Remove(onKeyPressed)
Events.OnKeyPressed.Add(onKeyPressed)
