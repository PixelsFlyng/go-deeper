--!nonstrict
-- Cielo del pueblo y horizonte: Sky, Atmosphere y nubes (una vez, en el servidor) y un anillo de islas lejos del pozo.
local Lighting = game:GetService("Lighting")
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Piezas = require("./Piezas")

local Cielo = {}

local ISLA = Color3.fromRGB(47, 111, 126) -- silueta de las islas (DISENO.md)
local ROCA = Color3.fromRGB(63, 125, 140)
local LEJOS = 700 -- el anillo de islas va de LEJOS a LEJOS + 200 studs del centro

-- Islas y acantilados en silueta: de respaldo, bloques escalonados (baja resolucion a proposito).
local function escalones(lado, cf, m, color, pisos, ancho)
	local alto = lado * 0.5 / pisos
	for k = 1, pisos do
		local f = 1 - (k - 1) / pisos * 0.7
		Piezas.nueva(m, { nombre = "Isla", tam = Vector3.new(ancho * f, alto, ancho * f * 0.8), color = color, material = Enum.Material.Slate,
			cf = cf * CFrame.new(0, alto * (k - 0.5), 0) * CFrame.Angles(0, k * 0.4, 0) })
	end
end

local FORMAS = {
	{ nombre = "isla-1", lado = 160, resp = function(lado, cf, m) escalones(lado, cf, m, ISLA, 4, lado) end },
	{ nombre = "isla-2", lado = 120, resp = function(lado, cf, m) escalones(lado, cf, m, ROCA, 3, lado) end },
	{ nombre = "acantilado", lado = 300, resp = function(lado, cf, m)
		Piezas.nueva(m, { nombre = "Acantilado", tam = Vector3.new(lado, 70, 60), color = ISLA, material = Enum.Material.Slate, cf = cf * CFrame.new(0, 35, 0) })
		Piezas.nueva(m, { nombre = "Acantilado", tam = Vector3.new(lado * 0.6, 45, 50), color = ROCA, material = Enum.Material.Slate, cf = cf * CFrame.new(lado * 0.1, 92, 0) })
	end },
}

local function faro(lado, cf, m)
	Piezas.nueva(m, { nombre = "Faro", forma = Enum.PartType.Cylinder, tam = Vector3.new(lado, 8, 8), color = Color3.fromRGB(232, 245, 251),
		cf = cf * CFrame.new(0, lado / 2, 0) * CFrame.Angles(0, 0, math.pi / 2) })
	Piezas.nueva(m, { nombre = "Farol", tam = Vector3.new(6, 4, 6), color = Color3.fromRGB(255, 224, 138), material = Enum.Material.Neon,
		cf = cf * CFrame.new(0, lado + 2, 0) })
end

-- Un anillo de 12 a 16 modelos repetidos y rotados, mirando al pueblo; sin colision.
local function horizonte(carpeta)
	local az = Random.new(7)
	local n = 14
	for i = 1, n do
		local ang = (i - 1) / n * 2 * math.pi + az:NextNumber(-0.12, 0.12)
		local r = LEJOS + az:NextNumber(0, 200)
		local pos = Vector3.new(math.cos(ang) * r, Mapa.Y_SUPERFICIE - 12, math.sin(ang) * r)
		local f = if i == 3 then { nombre = "faro", lado = 30, resp = faro } else FORMAS[(i % #FORMAS) + 1]
		local cf = CFrame.lookAt(pos, Vector3.new(0, pos.Y, 0)) * CFrame.Angles(0, az:NextNumber(-0.5, 0.5), 0)
		local inst = Piezas.colocar(f.nombre, { cf = cf, lado = f.lado * az:NextNumber(0.9, 1.3), padre = carpeta, apoyar = true,
			respaldo = function(lado, c, m) f.resp(lado, c, m) end })
		if inst then
			inst.Name = "Horizonte" .. i
		end
	end
end

-- Cielo, bruma y nubes de dia; el color del agua de la superficie.
function Cielo.construir(raiz)
	Lighting.ClockTime = 14
	Lighting.Brightness = 2
	for _, h in Lighting:GetChildren() do
		if h:IsA("Sky") or h:IsA("Atmosphere") then
			h:Destroy()
		end
	end
	local sky = Instance.new("Sky")
	sky.Name = "Cielo"
	sky.CelestialBodiesShown = true
	sky.StarCount = 0
	sky.SunAngularSize = 14
	sky.MoonAngularSize = 6
	sky.Parent = Lighting

	local atm = Instance.new("Atmosphere")
	atm.Name = "Atmosfera"
	atm.Color = Color3.fromRGB(212, 238, 245) -- horizonte
	atm.Decay = Color3.fromRGB(95, 168, 224) -- cenit
	atm.Density = 0.36
	atm.Offset = 0.25
	atm.Glare = 0.35
	atm.Haze = 2.2 -- se come el borde del agua lejana
	atm.Parent = Lighting

	local terreno = workspace.Terrain
	local nubes = terreno:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	nubes.Cover = 0.45
	nubes.Density = 0.5
	nubes.Color = Color3.fromRGB(255, 255, 255)
	nubes.Enabled = true
	nubes.Parent = terreno

	terreno.WaterColor = Color3.fromRGB(47, 184, 196)
	terreno.WaterTransparency = 0.6

	local carpeta = Instance.new("Folder")
	carpeta.Name = "Horizonte"
	horizonte(carpeta)
	carpeta.Parent = raiz
	return carpeta
end

return table.freeze(Cielo)
