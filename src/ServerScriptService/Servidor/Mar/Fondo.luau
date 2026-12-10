--!nonstrict
-- El fondo de cada zona: rocas, algas, corales, un ancla, un naufragio y cristales repartidos contra las paredes del
-- pozo y en las esquinas de cada compuerta (nunca dentro del ring ni en medio del nado). Semilla fija: igual siempre.
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Zonas = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Zonas")
local Piezas = require("./Piezas")

local Fondo = {}

local MAX_LUCES = 8 -- PointLight por zona (tope: cada luz cuesta)
local CIL, BOLA, NEON = Enum.PartType.Cylinder, Enum.PartType.Ball, Enum.Material.Neon
local RGB = Color3.fromRGB

-- Colores de los respaldos por zona.
local COL = {
	shallows = { roca = RGB(120, 136, 128), alga = RGB(76, 168, 96), coral = RGB(255, 128, 112), metal = RGB(88, 98, 104), luz = RGB(123, 244, 244) },
	twilight = { roca = RGB(62, 84, 118), alga = RGB(62, 118, 160), coral = RGB(123, 169, 244), metal = RGB(70, 80, 96), luz = RGB(123, 169, 244) },
	midnight = { roca = RGB(44, 38, 78), alga = RGB(90, 70, 160), coral = RGB(151, 123, 244), metal = RGB(50, 48, 70), luz = RGB(151, 123, 244) },
}

local function bloque(m, col, tam, cf, mat)
	Piezas.nueva(m, { nombre = "Pieza", tam = tam, color = col, material = mat or Enum.Material.Slate, cf = cf })
end

-- Respaldos: cada uno arma sus piezas desde `cf` (la base, apoyada en el piso o la pared) para un `lado` dado.
local RESPALDOS = {
	roca = function(lado, cf, m, c)
		bloque(m, c.roca, Vector3.new(lado, lado * 0.7, lado * 0.8), cf * CFrame.new(0, lado * 0.35, 0) * CFrame.Angles(0.1, 0.5, 0.08))
		bloque(m, c.roca:Lerp(RGB(255, 255, 255), 0.12), Vector3.new(lado * 0.6, lado * 0.5, lado * 0.55),
			cf * CFrame.new(lado * 0.25, lado * 0.8, 0) * CFrame.Angles(0.2, 1.1, 0))
	end,
	alga = function(lado, cf, m, c)
		for k = 1, 3 do
			local x = (k - 2) * lado * 0.18
			bloque(m, c.alga, Vector3.new(lado * 0.1, lado * (0.8 + 0.15 * k), lado * 0.06), cf * CFrame.new(x, lado * 0.45, 0)
				* CFrame.Angles(0, k, (k - 2) * 0.18), Enum.Material.SmoothPlastic)
		end
	end,
	coral = function(lado, cf, m, c)
		Piezas.nueva(m, { nombre = "Pieza", forma = CIL, tam = Vector3.new(lado * 0.7, lado * 0.25, lado * 0.25), color = c.coral:Lerp(RGB(0, 0, 0), 0.25),
			cf = cf * CFrame.new(0, lado * 0.35, 0) * CFrame.Angles(0, 0, math.pi / 2) })
		Piezas.nueva(m, { nombre = "Pieza", forma = BOLA, tam = Vector3.new(lado * 0.8, lado * 0.8, lado * 0.8), color = c.coral,
			cf = cf * CFrame.new(0, lado * 0.8, 0) })
	end,
	ancla = function(lado, cf, m, c)
		bloque(m, c.metal, Vector3.new(lado * 0.12, lado, lado * 0.12), cf * CFrame.new(0, lado / 2, 0) * CFrame.Angles(0.15, 0, 0.1), Enum.Material.Metal)
		bloque(m, c.metal, Vector3.new(lado * 0.6, lado * 0.1, lado * 0.1), cf * CFrame.new(0, lado * 0.8, 0) * CFrame.Angles(0.15, 0, 0.1), Enum.Material.Metal)
		bloque(m, c.metal, Vector3.new(lado * 0.7, lado * 0.12, lado * 0.12), cf * CFrame.new(0, lado * 0.08, 0), Enum.Material.Metal)
	end,
	naufragio = function(lado, cf, m, c)
		local madera = RGB(92, 66, 44):Lerp(c.roca, 0.25)
		bloque(m, madera, Vector3.new(lado, lado * 0.28, lado * 0.36), cf * CFrame.new(0, lado * 0.16, 0) * CFrame.Angles(0.12, 0, 0.2), Enum.Material.Wood)
		bloque(m, madera, Vector3.new(lado * 0.04, lado * 0.7, lado * 0.04), cf * CFrame.new(lado * 0.1, lado * 0.45, 0) * CFrame.Angles(0, 0, 0.35), Enum.Material.Wood)
		bloque(m, madera, Vector3.new(lado * 0.3, lado * 0.2, lado * 0.3), cf * CFrame.new(-lado * 0.38, lado * 0.32, 0) * CFrame.Angles(0.2, 0, 0.3), Enum.Material.Wood)
	end,
	cristal = function(lado, cf, m, c)
		Piezas.nueva(m, { nombre = "Cristal", tam = Vector3.new(lado * 0.4, lado * 1.4, lado * 0.4), color = c.luz, material = NEON, transp = 0.1,
			cf = cf * CFrame.new(0, lado * 0.7, 0) * CFrame.Angles(0.2, 0.6, 0.25) })
		Piezas.nueva(m, { nombre = "Cristal", tam = Vector3.new(lado * 0.3, lado * 0.9, lado * 0.3), color = c.luz, material = NEON, transp = 0.1,
			cf = cf * CFrame.new(lado * 0.3, lado * 0.45, 0) * CFrame.Angles(-0.1, 1.2, -0.45) })
	end,
}

-- Qué lleva cada zona: modelo (nombre del catalogo), respaldo, cuantos, lado base, donde (pared / suelo) y si choca.
local DATOS = {
	shallows = {
		{ "roca-1", "roca", 8, 14, "pared", true }, { "roca-2", "roca", 8, 14, "pared", true }, { "roca-3", "roca", 6, 14, "suelo", true },
		{ "alga-1", "alga", 10, 10, "pared" }, { "alga-2", "alga", 10, 10, "suelo" },
		{ "coral-1", "coral", 6, 6, "suelo" }, { "coral-2", "coral", 6, 6, "pared" }, { "coral-3", "coral", 6, 6, "suelo" },
		{ "ancla", "ancla", 2, 8, "suelo" },
	},
	twilight = {
		{ "roca-1", "roca", 8, 14, "pared", true }, { "roca-2", "roca", 8, 16, "pared", true }, { "roca-3", "roca", 6, 14, "suelo", true },
		{ "alga-1", "alga", 10, 10, "pared" }, { "alga-2", "alga", 8, 10, "suelo" },
		{ "coral-2", "coral", 6, 6, "suelo" }, { "naufragio", "naufragio", 1, 40, "suelo" },
	},
	midnight = {
		{ "roca-1", "roca", 10, 14, "pared", true }, { "roca-2", "roca", 8, 16, "pared", true }, { "roca-3", "roca", 6, 14, "suelo", true },
		{ "cristal", "cristal", 12, 6, "pared" }, { "cristal", "cristal", 8, 6, "suelo" },
		{ "alga-1", "alga", 6, 10, "suelo" },
	},
}
local ROCAS = { "roca-1", "roca-2", "roca-3" }

-- Un punto contra una de las 4 paredes del pozo, a altura `y`: devuelve la base y hacia donde mira (a la pared).
local function enPared(az, y, hueco)
	local lado = az:NextInteger(1, 4)
	local t = az:NextNumber(-72, 72)
	local d = Mapa.POZO_MEDIO - hueco
	local x, z = 0, 0
	if lado == 1 then x, z = -d, t elseif lado == 2 then x, z = d, t elseif lado == 3 then x, z = t, -d else x, z = t, d end
	return Vector3.new(x, y, z)
end

-- Un punto sobre la compuerta, en las esquinas (fuera del circulo del ring, de radio 70).
local function enSuelo(az, y)
	for _ = 1, 20 do
		local x, z = az:NextNumber(-76, 76), az:NextNumber(-76, 76)
		if x * x + z * z >= 76 * 76 then
			return Vector3.new(x, y, z)
		end
	end
	return Vector3.new(74, y, 74)
end

-- Arma el fondo de todas las zonas en `carpeta` (un Folder "Fondo").
function Fondo.construir(raiz)
	local carpeta = Instance.new("Folder")
	carpeta.Name = "Fondo"
	for i, z in Zonas.LISTA do
		local datos = DATOS[z.id]
		local col = COL[z.id]
		if datos and col then
			local az = Random.new(100 + i)
			local yTope = math.min(Mapa.yDeMetros(z.desde), Mapa.Y_SUPERFICIE - 24) - 10
			local yFondo = Mapa.yDeMetros(z.hasta) + 14
			local suelo = Mapa.yDeMetros(z.hasta) + 2 -- cara de arriba de la compuerta
			local luces = 0
			local sub = Instance.new("Folder")
			sub.Name = z.id
			-- lo apoyado en la compuerta se abre con ella (la esconde el cliente de quien vencio al jefe)
			local carpetaSuelo = sub
			if z.jefe then
				carpetaSuelo = Instance.new("Folder")
				carpetaSuelo.Name = "Suelo"
				carpetaSuelo:SetAttribute("Zona", i)
				carpetaSuelo.Parent = sub
			end
			for _, d in datos do
				local modelo, resp, n, base, donde, choca = d[1], d[2], d[3], d[4], d[5], d[6]
				for _ = 1, n do
					local lado = base * az:NextNumber(0.8, 1.5)
					local pos, cf
					if donde == "pared" then
						pos = enPared(az, az:NextNumber(yFondo, yTope), lado * 0.28)
						cf = CFrame.lookAt(pos, Vector3.new(0, pos.Y, 0)) * CFrame.Angles(0, az:NextNumber(-0.6, 0.6), 0)
					else
						pos = enSuelo(az, suelo)
						cf = CFrame.new(pos) * CFrame.Angles(0, az:NextNumber(0, 6.28), 0)
					end
					local inst = Piezas.colocar(modelo, { cf = cf, lado = lado, padre = if donde == "pared" then sub else carpetaSuelo, apoyar = true, colision = choca == true and donde == "pared",
						respaldo = function(l, c, m)
							RESPALDOS[resp](l, c, m, col)
						end })
					-- los cristales brillan con un PointLight; hay un tope por zona
					if inst and resp == "cristal" and luces < MAX_LUCES then
						local host = inst:IsA("Model") and inst:FindFirstChildWhichIsA("BasePart") or inst
						if host then
							local pl = Instance.new("PointLight")
							pl.Color = col.luz
							pl.Range = 22
							pl.Brightness = 1.4
							pl.Shadows = false
							pl.Parent = host
							luces += 1
						end
					end
				end
			end
			sub.Parent = carpeta
		end
	end
	-- zonas sin datos: unas rocas y nada mas (agregar una zona no rompe el mundo)
	for i, z in Zonas.LISTA do
		if not DATOS[z.id] then
			local az = Random.new(500 + i)
			local sub = Instance.new("Folder")
			sub.Name = z.id
			local carpetaSuelo = sub
			if z.jefe then
				carpetaSuelo = Instance.new("Folder")
				carpetaSuelo.Name = "Suelo"
				carpetaSuelo:SetAttribute("Zona", i)
				carpetaSuelo.Parent = sub
			end
			for _ = 1, 12 do
				local pos = enSuelo(az, Mapa.yDeMetros(z.hasta) + 2)
				Piezas.colocar(ROCAS[az:NextInteger(1, 3)], { cf = CFrame.new(pos), lado = 14, padre = carpetaSuelo, apoyar = true,
					respaldo = function(l, c, m)
						RESPALDOS.roca(l, c, m, COL.midnight)
					end })
			end
			sub.Parent = carpeta
		end
	end
	carpeta.Parent = raiz
	return carpeta
end

return table.freeze(Fondo)
