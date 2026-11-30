while not game:IsLoaded() do
    task.wait(1)
end

print("Abysall Hub death farm for DOORS, created by FireBacon (bocaj111004)")
print("dsc.gg/abysallhub")

local Services = setmetatable({}, {
    __index = function(self, Key)
        return game:GetService(Key)
    end
})

local QueueTeleport = queue_on_teleport or queueonteleport
local TeleportCode = [==[
    loadstring(game:HttpGet("https://raw.githubusercontent.com/bocaj111004/Abysall/refs/heads/main/Scripts/DeathFarm.luau"))()
]==]

local LocalPlayer = Services.Players.LocalPlayer
local RemotesFolder = Services.ReplicatedStorage:FindFirstChild("RemotesFolder")
local CurrentRooms = Services.Workspace:FindFirstChild("CurrentRooms")
local GameData = Services.ReplicatedStorage:FindFirstChild("GameData")

local function SendCaption(Text)
    if firesignal then
        firesignal(RemotesFolder.Caption.OnClientEvent, "[Abysall Hub] " .. Text)
    else
        RemotesFolder.CaptionClient:Fire("[Abysall Hub] " .. Text)
    end
end

-- ====== ПРОВЕРКИ LOBBY / PLACEID (как в оригинале) ======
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
                firesignal(RemotesFolder.Caption.OnClientEvent, "[Abysall Hub] " .. Text)
            else
                RemotesFolder.CaptionClient:Fire("[Abysall Hub] " .. Text)
            end
        end
        local QueueTeleport = queue_on_teleport or queueonteleport
        QueueTeleport([=[loadstring(game:HttpGet("https://raw.githubusercontent.com/bocaj111004/Abysall/refs/heads/main/Scripts/DeathFarm.luau"))()]=])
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
                firesignal(RemotesFolder.Caption.OnClientEvent, "[Abysall Hub] " .. Text)
            else
                RemotesFolder.CaptionClient:Fire("[Abysall Hub] " .. Text)
            end
        end
        local QueueTeleport = queue_on_teleport or queueonteleport
        QueueTeleport([=[loadstring(game:HttpGet("https://raw.githubusercontent.com/bocaj111004/Abysall/refs/heads/main/Scripts/DeathFarm.luau"))()]=])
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

-- ====== НОВАЯ СИСТЕМА ДВИЖЕНИЯ (FLY + NOCLIP + ОБХОД) ======
local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
local Humanoid = Character:WaitForChild("Humanoid")
local RootPart = Character:WaitForChild("HumanoidRootPart")

local FLY_SPEED = 20            -- обычная скорость полёта
local SLOW_SPEED = 8            -- скорость при препятствии
local OBSTACLE_DIST = 6         -- дистанция проверки препятствия
local DOOR_REACH_DIST = 4       -- дистанция, на которой считаем, что у двери
local MAX_FLY_TIME = 30         -- таймаут на одну цель (сек)

-- Включаем noclip на персонаже (локально)
local function SetNoclip(Enabled)
    for _, Part in ipairs(Character:GetDescendants()) do
        if Part:IsA("BasePart") and Part.CanCollide ~= not Enabled then
            Part.CanCollide = not Enabled
        end
    end
end

-- Проверка: есть ли препятствие на пути к цели
local function HasObstacle(TargetPos)
    local Origin = RootPart.Position
    local Direction = (TargetPos - Origin)
    if Direction.Magnitude < 0.1 then return false end
    local RayParams = RaycastParams.new()
    RayParams.FilterType = Enum.RaycastFilterType.Exclude
    RayParams.FilterDescendantsInstances = { Character }
    local Result = Services.Workspace:Raycast(Origin, Direction.Unit * OBSTACLE_DIST, RayParams)
    return Result ~= nil
end

-- Плавный полёт к позиции с обходом препятствий
local function FlyTo(TargetPos)
    local StartTime = tick()
    while tick() - StartTime < MAX_FLY_TIME do
        if not Character or not Character.Parent or Humanoid.Health <= 0 then
            return false
        end

        local CurrentPos = RootPart.Position
        local Distance = (TargetPos - CurrentPos).Magnitude
        if Distance <= DOOR_REACH_DIST then
            return true
        end

        -- Проверяем препятствие и включаем noclip при необходимости
        local Obstacle = HasObstacle(TargetPos)
        SetNoclip(Obstacle)

        local Speed = Obstacle and SLOW_SPEED or FLY_SPEED
        local Direction = (TargetPos - CurrentPos).Unit
        local Step = Direction * Speed * task.wait()

        -- Плавное перемещение (без телепорта)
        RootPart.CFrame = RootPart.CFrame + Step
        -- Держим персонажа в воздухе (чтобы не падал)
        RootPart.Velocity = Vector3.zero
        Humanoid.PlatformStand = true
    end
    return false
end

-- Отключаем noclip и platform stand после прибытия
local function StopFly()
    SetNoclip(false)
    Humanoid.PlatformStand = false
    RootPart.Velocity = Vector3.zero
end

-- ====== ПРОХОЖДЕНИЕ 5 ДВЕРЕЙ ======
for i = 0, 4 do
    local RoomName = tostring(i)

    -- Ждём появления комнаты
    while not CurrentRooms:FindFirstChild(RoomName) do
        task.wait()
    end
    local Room = CurrentRooms[RoomName]

    -- Убираем коллизию у растений
    local Assets = Room:FindFirstChild("Assets")
    if Assets then
        for _, Object in ipairs(Assets:GetChildren()) do
            if Object.Name == "Potted_Plant" and Object:FindFirstChild("Collision") then
                Object.Collision.CanCollide = false
            end
        end
    end

    SendCaption("Проходим дверь " .. (i + 1) .. " из 5...")

    -- Ищем ключ (если есть) и летим к нему
    local Key = Room:FindFirstChild("KeyObtain", true)
    if Key and Key:FindFirstChild("Hitbox") then
        FlyTo(Key.Hitbox.Position)
        StopFly()
        local Prompt = Key:FindFirstChild("ModulePrompt", true)
        if Prompt then fireproximityprompt(Prompt) end
    end

    -- Летим к двери
    local Door = Room:FindFirstChild("Door")
    if Door and Door:FindFirstChild("Lock") then
        Door.Lock.CanCollide = false
        FlyTo(Door.Lock.Position)
        StopFly()
        local UnlockPrompt = Door:FindFirstChild("UnlockPrompt", true)
        if UnlockPrompt then fireproximityprompt(UnlockPrompt) end
    end

    -- Ждём следующую комнату (кроме последней)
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
