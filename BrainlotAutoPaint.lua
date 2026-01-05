local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer

local BRAINLOT_TAG = "Brainlot"
local PAINT_TOOL_NAME = "PaintballGun"

local FIRE_INTERVAL = 0.03
local FIRE_DURATION = 1.2
local COOLDOWN = 0.4
local MAX_DISTANCE = 600

local TOGGLE_KEY = Enum.KeyCode.RightShift

local enabled = true
local autoFiring = false
local lastFire = 0

local function getRoot(char)
	return char and char:FindFirstChild("HumanoidRootPart")
end

local function getPaintTool()
	local char = LocalPlayer.Character
	if not char then return nil end
	return char:FindFirstChild(PAINT_TOOL_NAME)
		or LocalPlayer.Backpack:FindFirstChild(PAINT_TOOL_NAME)
end

local function equip(tool)
	if tool and tool.Parent == LocalPlayer.Backpack then
		tool.Parent = LocalPlayer.Character
	end
end

local function fireAt(pos)
	local tool = getPaintTool()
	if not tool then return end
	equip(tool)

	local remote = tool:FindFirstChildWhichIsA("RemoteEvent", true)
	if remote then
		remote:FireServer(pos)
	else
		tool:Activate()
	end
end

local function startAutoFire(targetChar)
	if not enabled then return end
	if autoFiring then return end
	if tick() - lastFire < COOLDOWN then return end

	autoFiring = true
	lastFire = tick()

	local start = tick()
	local acc = 0
	local conn

	conn = RunService.Heartbeat:Connect(function(dt)
		if not enabled then
			autoFiring = false
			conn:Disconnect()
			return
		end

		if tick() - start > FIRE_DURATION then
			autoFiring = false
			conn:Disconnect()
			return
		end

		acc += dt
		if acc < FIRE_INTERVAL then return end
		acc = 0

		local myRoot = getRoot(LocalPlayer.Character)
		local tgtRoot = getRoot(targetChar)
		if not myRoot or not tgtRoot then return end

		if (myRoot.Position - tgtRoot.Position).Magnitude > MAX_DISTANCE then return end

		fireAt(tgtRoot.Position)
	end)
end

local function onBrainlotAdded(brainlot)
	local lastOwner = brainlot:GetAttribute("Owner")

	brainlot:GetAttributeChangedSignal("Owner"):Connect(function()
		if not enabled then return end

		local newOwner = brainlot:GetAttribute("Owner")
		if newOwner and newOwner ~= lastOwner then
			local targetPlayer = Players:FindFirstChild(newOwner)
			if targetPlayer and targetPlayer.Character then
				startAutoFire(targetPlayer.Character)
			end
		end
		lastOwner = newOwner
	end)
end

for _, b in ipairs(CollectionService:GetTagged(BRAINLOT_TAG)) do
	onBrainlotAdded(b)
end

CollectionService:GetInstanceAddedSignal(BRAINLOT_TAG):Connect(onBrainlotAdded)

UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == TOGGLE_KEY then
		enabled = not enabled
		autoFiring = false
	end
end)
