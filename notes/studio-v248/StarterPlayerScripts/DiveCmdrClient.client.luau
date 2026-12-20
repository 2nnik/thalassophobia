-- Cmdr console on F2, enabled only for admins (the server sets the CmdrAdmin attribute).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Cmdr = require(ReplicatedStorage:WaitForChild("CmdrClient"))
local player = Players.LocalPlayer

Cmdr:SetActivationKeys({Enum.KeyCode.F2})
local function refresh() Cmdr:SetEnabled(player:GetAttribute("CmdrAdmin") == true) end
player:GetAttributeChangedSignal("CmdrAdmin"):Connect(refresh)
refresh()
