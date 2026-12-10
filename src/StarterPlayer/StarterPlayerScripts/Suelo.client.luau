--!nonstrict
-- Cada vez que aparece el personaje, avisa al servidor cuando el mundo ya llego a este cliente: el pueblo, suelo
-- debajo de los pies y agua en el pozo. Hasta entonces el servidor lo tiene anclado en el muelle (Muelle, P2).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Protocolo = require("@game/ReplicatedStorage/Compartido/Protocolo")
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Zonas = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Zonas")

local REMOTO = "Suelo" -- Muelle.REMOTO en el servidor
local CADA_SEG = 0.25
local TOPE_SEG = 20 -- el servidor lo suelta igual a los 10 s
local ALCANCE_SUELO = 12 -- studs debajo del personaje

local jugador = Players.LocalPlayer
local remoto = ReplicatedStorage:WaitForChild(Protocolo.REMOTOS.Carpeta):WaitForChild(REMOTO)

-- Puntos del centro del pozo que tienen que ser agua: cerca de la superficie y la mitad de cada zona.
local PUNTOS = { Vector3.new(0, Mapa.yDeMetros(3), 0) }
for _, zona in Zonas.LISTA do
	table.insert(PUNTOS, Vector3.new(0, Mapa.yDeMetros((zona.desde + zona.hasta) / 2), 0))
end

local function hayAgua()
	local t = workspace.Terrain
	for _, p in PUNTOS do
		local region = Region3.new(p - Vector3.new(2, 2, 2), p + Vector3.new(2, 2, 2)):ExpandToGrid(4)
		local mats = t:ReadVoxels(region, 4)
		if mats[1][1][1] ~= Enum.Material.Water then
			return false
		end
	end
	return true
end

local function haySuelo(pj, raiz)
	local filtro = RaycastParams.new()
	filtro.FilterType = Enum.RaycastFilterType.Exclude
	filtro.FilterDescendantsInstances = { pj }
	filtro.IgnoreWater = true -- el agua del Terrain no es suelo
	return workspace:Raycast(raiz.Position, Vector3.new(0, -ALCANCE_SUELO, 0), filtro) ~= nil
end

local function alAparecer(pj)
	local raiz = pj:WaitForChild("HumanoidRootPart", 10)
	if raiz == nil then
		return
	end
	local inicio = os.clock()
	while pj.Parent and jugador.Character == pj and os.clock() - inicio < TOPE_SEG do
		local ok, listo = pcall(function()
			return workspace:FindFirstChild("Mar") ~= nil and haySuelo(pj, raiz) and hayAgua()
		end)
		if ok and listo then
			break
		end
		task.wait(CADA_SEG)
	end
	if jugador.Character == pj then
		remoto:FireServer()
	end
end

jugador.CharacterAdded:Connect(alAparecer)
if jugador.Character then
	task.spawn(alAparecer, jugador.Character)
end
