while not game:IsLoaded() do
    task.wait(1)
end

print("Abysall Hub death farm for DOORS")

local Services = setmetatable({}, {
    __index = function(self, Key)
        return game:GetService(Key)
    end
})

local QueueTeleport = queue_on_teleport or queueonteleport
local TeleportCode = [==[
    loadstring(game:HttpGet("https://raw.githubusercontent.com/doorscool9293mddn/Doors-mnp-hub/refs/heads/main/Free-farm.luau"))()
]==]

local LocalPlayer = Services.Players.LocalPlayer
local RemotesFolder = Services.ReplicatedStorage:FindFirstChild("RemotesFolder")
local CurrentRooms = Services.Workspace:FindFirstChild("CurrentRooms")
local GameData = Services.ReplicatedStorage:FindFirstChild("GameData")

local function SendCaption(Text)
    if firesignal then
        firesignal(RemotesFolder.Caption.OnClientEvent, "[Farm] " .. Text)
    else
        RemotesFolder.CaptionClient:Fire("[Farm] " .. Text)
    end
end

-- ====== ПРОВЕРКИ LOBBY / PLACEID ======
if game.PlaceId == 6516141723 then
    SendCaption("Joining a run...")
    QueueTeleport(TeleportCode)
    RemotesFolder.CreateElevator:FireServer({
        Mods = {}, Settings = {}, Destination = "Hotel",
        FriendsOnly = false, MaxPlayers = "1"
    })
    return
end

if GameData and GameData.Floor.Value ~= "Hotel" then
    QueueTeleport([==[
        local RemotesFolder = game:GetService("ReplicatedStorage").RemotesFolder
        local function SendCaption(Text)
            if firesignal then
                firesignal(RemotesFolder.Caption.OnClientEvent, "[Farm] " .. Text)
            else
                RemotesFolder.CaptionClient:Fire("[Farm] " .. Text)
            end
        end
        local QueueTeleport = queue_on_teleport or queueonteleport
        QueueTeleport([=[loadstring(game:HttpGet("https://raw.githubusercontent.com/doorscool9293mddn/Doors-mnp-hub/refs/heads/main/Free-farm.luau"))()]=])
        SendCaption("Joining a run...")
        RemotesFolder.CreateElevator:FireServer({
            Mods = {}, Settings = {}, Destination = "Hotel",
            FriendsOnly = false, MaxPlayers = "1"
        })
    ]==])
    RemotesFolder.Lobby:FireServer()
    return
end

if game.PlaceId ~= 6839171747 then
    QueueTeleport([==[
        local RemotesFolder = game:GetService("ReplicatedStorage").RemotesFolder
        local function SendCaption(Text)
            if firesignal then
                firesignal(RemotesFolder.Caption.OnClientEvent, "[Farm] " .. Text)
            else
                RemotesFolder.CaptionClient:Fire("[Farm] " .. Text)
            end
        end
        local QueueTeleport = queue_on_teleport or queueonteleport
        QueueTeleport([=[loadstring(game:HttpGet("https://raw.githubusercontent.com/doorscool9293mddn/Doors-mnp-hub/refs/heads/main/Free-farm.luau"))()]=])
        SendCaption("Joining a run...")
        RemotesFolder.CreateElevator:FireServer({
            Mods = {}, Settings = {}, Destination = "Hotel",
            FriendsOnly = false, MaxPlayers = "1"
        })
    ]==])
    Services.TeleportService:Teleport(6516141723)
    return
end

if #CurrentRooms:GetChildren() > 1 or LocalPlayer.Character then
    SendCaption("Run has already started, joining a new run...")
    QueueTeleport(TeleportCode)
    RemotesFolder.PlayAgain:FireServer()
    return
end

while #CurrentRooms:GetChildren() < 1 or not LocalPlayer.Character do
    task.wait(1)
end

local MainUI = LocalPlayer.PlayerGui:WaitForChild("MainUI", 9e9)

if MainUI:FindFirstChild("ItemShop") then
    MainUI.ItemShop.Visible = false
    RemotesFolder.PreRunShop:FireServer({}, true)
end

task.wait(1)
fireproximityprompt(Services.Workspace:FindFirstChild("SkipPrompt", true))
Services.Workspace:FindFirstChild("Luggage_Cart_Crouch", true):Destroy()

-- ====== НАСТРОЙКИ ДВИЖЕНИЯ ======
local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
local Humanoid = Character:WaitForChild("Humanoid")
local RootPart = Character:WaitForChild("HumanoidRootPart")

local CONFIG = {
    DirectSpeed   = 20,
    NoclipSpeed   = 4,
    ApprochSpeed  = 6,
    SlowdownDist  = 10,
    ObstacleDist  = 6,
    ReachDist     = 4,
    MaxFlyTime    = 30,
    WaypointStep  = 8,
    MaxWaypoints  = 12,
}

local function SetNoclip(Enabled)
    for _, Part in ipairs(Character:GetDescendants()) do
        if Part:IsA("BasePart") and Part.CanCollide ~= not Enabled then
            Part.CanCollide = not Enabled
        end
    end
end

local function HasObstacle(FromPos, ToPos)
    local Direction = ToPos - FromPos
    if Direction.Magnitude < 0.1 then return false end
    local RayParams = RaycastParams.new()
    RayParams.FilterType = Enum.RaycastFilterType.Exclude
    RayParams.FilterDescendantsInstances = { Character }
    local Result = Services.Workspace:Raycast(FromPos, Direction.Unit * CONFIG.ObstacleDist, RayParams)
    return Result ~= nil
end

local function BuildPath(FromPos, TargetPos, Room)
    if not HasObstacle(FromPos, TargetPos) then
        return { TargetPos }
    end

    local Waypoints = {}
    local Direction = (TargetPos - FromPos)
    local Distance = Direction.Magnitude
    if Distance < CONFIG.WaypointStep then
        return { TargetPos }
    end

    local UnitDir = Direction.Unit
    local Perp = Vector3.new(-UnitDir.Z, 0, UnitDir.X)

    local Offsets = {
        Perp * CONFIG.WaypointStep,
        -Perp * CONFIG.WaypointStep,
        Perp * CONFIG.WaypointStep * 2,
        -Perp * CONFIG.WaypointStep * 2,
    }

    for _, Offset in ipairs(Offsets) do
        local Steps = math.ceil(Distance / CONFIG.WaypointStep)
        local Candidate = {}
        local Valid = true

        for S = 1, math.min(Steps, CONFIG.MaxWaypoints) do
            local T = S / Steps
            local Point = FromPos:Lerp(TargetPos, T) + Offset * math.sin(T * math.pi)
            local RayParams = RaycastParams.new()
            RayParams.FilterType = Enum.RaycastFilterType.Exclude
            RayParams.FilterDescendantsInstances = { Character }
            local Hit = Services.Workspace:Raycast(Point + Vector3.new(0, 5, 0), Vector3.new(0, -10, 0), RayParams)
            if Hit and Hit.Instance.CanCollide then
                Valid = false
                break
            end
            table.insert(Candidate, Point)
        end

        if Valid and #Candidate > 0 then
            table.insert(Candidate, TargetPos)
            return Candidate
        end
    end

    return { TargetPos }
end

local function FlyPath(Waypoints)
    local Index = 1
    local StartTime = tick()

    while Index <= #Waypoints do
        if not Character or not Character.Parent or Humanoid.Health <= 0 then
            return false
        end
        if tick() - StartTime > CONFIG.MaxFlyTime * #Waypoints then
            return false
        end

        local TargetPos = Waypoints[Index]
        local CurrentPos = RootPart.Position
        local Distance = (TargetPos - CurrentPos).Magnitude

        if Distance <= CONFIG.ReachDist then
            Index = Index + 1
            continue
        end

        local Obstacle = HasObstacle(CurrentPos, TargetPos)
        SetNoclip(Obstacle)

        local Speed
        if Obstacle then
            Speed = CONFIG.NoclipSpeed
        elseif Distance < CONFIG.SlowdownDist then
            Speed = CONFIG.ApprochSpeed
        else
            Speed = CONFIG.DirectSpeed
        end

        local Direction = (TargetPos - CurrentPos).Unit
        local Step = Direction * Speed * task.wait()

        RootPart.CFrame = RootPart.CFrame + Step
        RootPart.Velocity = Vector3.zero
        Humanoid.PlatformStand = true
    end

    SetNoclip(false)
    Humanoid.PlatformStand = false
    RootPart.Velocity = Vector3.zero
    return true
end

-- ====== ПРОХОЖДЕНИЕ 5 ДВЕРЕЙ ======
for i = 0, 4 do
    local RoomName = tostring(i)

    while not CurrentRooms:FindFirstChild(RoomName) do
        task.wait()
    end
    local Room = CurrentRooms[RoomName]

    local Assets = Room:FindFirstChild("Assets")
    if Assets then
        for _, Object in ipairs(Assets:GetChildren()) do
            if Object.Name == "Potted_Plant" and Object:FindFirstChild("Collision") then
                Object.Collision.CanCollide = false
            end
        end
    end

    SendCaption("Проходим дверь " .. (i + 1) .. " из 5...")

    -- 1. Ключ (если есть)
    local Key = Room:FindFirstChild("KeyObtain", true)
    if Key and Key:FindFirstChild("Hitbox") then
        if i == 0 then
            -- Комната 0: прямой полёт к ключу
            local StartTime = tick()
            while tick() - StartTime < CONFIG.MaxFlyTime do
                if not Character or not Character.Parent or Humanoid.Health <= 0 then break end
                local CurrentPos = RootPart.Position
                local Distance = (Key.Hitbox.Position - CurrentPos).Magnitude
                if Distance <= CONFIG.ReachDist then break end

                local Obstacle = HasObstacle(CurrentPos, Key.Hitbox.Position)
                SetNoclip(Obstacle)

                local Speed = Obstacle and CONFIG.NoclipSpeed
                    or (Distance < CONFIG.SlowdownDist and CONFIG.ApprochSpeed or CONFIG.DirectSpeed)
                local Direction = (Key.Hitbox.Position - CurrentPos).Unit
                RootPart.CFrame = RootPart.CFrame + Direction * Speed * task.wait()
                RootPart.Velocity = Vector3.zero
                Humanoid.PlatformStand = true
            end
            SetNoclip(false)
            Humanoid.PlatformStand = false
            RootPart.Velocity = Vector3.zero
        else
            local Path = BuildPath(RootPart.Position, Key.Hitbox.Position, Room)
            FlyPath(Path)
        end
        local Prompt = Key:FindFirstChild("ModulePrompt", true)
        if Prompt then fireproximityprompt(Prompt) end
    end

    -- 2. Дверь
    local Door = Room:FindFirstChild("Door")
    if Door and Door:FindFirstChild("Lock") then
        Door.Lock.CanCollide = false
        local Path = BuildPath(RootPart.Position, Door.Lock.Position, Room)
        FlyPath(Path)
        local UnlockPrompt = Door:FindFirstChild("UnlockPrompt", true)
        if UnlockPrompt then fireproximityprompt(UnlockPrompt) end
    end

    -- 3. Ждём следующую комнату
    if i < 4 then
        local NextRoom = tostring(i + 1)
        local Timeout = 0
        while not CurrentRooms:FindFirstChild(NextRoom) do
            task.wait(0.5)
            Timeout = Timeout + 0.5
            if Timeout > 30 then
                SendCaption("Не дождались комнаты " .. NextRoom .. ", продолжаем...")
                break
            end
        end
    end
end

SendCaption("Прошли 5 дверей, умираем...")
task.wait(1)

-- ====== СМЕРТЬ + ПЕРЕЗАПУСК ======
if replicatesignal then
    replicatesignal(LocalPlayer.Kill)
else
    SendCaption("Please wait around 20 seconds to die")
    RemotesFolder.Underwater:FireServer(true)
end

LocalPlayer:GetAttributeChangedSignal("Alive"):Wait()
SendCaption("Player has died, joining a new run...")

RemotesFolder.PlayAgain:FireServer()
QueueTeleport(TeleportCode)
