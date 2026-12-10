--!nonstrict
-- Ambiente segun la hondura: luz, niebla y agua cambian (solo en este cliente) de zona en zona, cada vez mas oscuros.
-- Con Atmosphere local: bajo el agua el cielo no se ve. Las compuertas abiertas las maneja Compuertas.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Zonas = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Zonas")
local Compuertas = require("./Compuertas")

local Ambiente = {}

local CRUCE_M = 10 -- el cambio de una zona a la otra se reparte en estos metros alrededor de la compuerta
local FONDO_ZONA = 0.6 -- al fondo de cada zona la niebla queda en este 60 % de su valor
local ACTUALIZAR_SEG = 0.05
-- Afuera del agua (pueblo): dia claro.
local DIA = {
	ambiente = Color3.fromRGB(138, 148, 160), niebla = 100000, brillo = 2, hora = 14, colorNiebla = Color3.fromRGB(191, 225, 255),
}

local function color(c)
	return Color3.fromRGB(c.r or c[1] or 0, c.g or c[2] or 0, c.b or c[3] or 0)
end

local function suave(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Valores de la zona `i` a `m` metros: la niebla se cierra de a poco hacia el fondo de la zona.
local function valores(i, m)
	local z = Zonas.LISTA[i]
	local largo = math.max(z.hasta - z.desde, 1)
	local prog = math.clamp((m - z.desde) / largo, 0, 1)
	return {
		ambiente = color(z.ambiente), agua = color(z.agua), oscuridad = z.oscuridad or 0,
		niebla = z.niebla * (1 - (1 - FONDO_ZONA) * prog),
	}
end

local function mezcla(a, b, k)
	return {
		ambiente = a.ambiente:Lerp(b.ambiente, k), agua = a.agua:Lerp(b.agua, k),
		oscuridad = a.oscuridad + (b.oscuridad - a.oscuridad) * k, niebla = a.niebla + (b.niebla - a.niebla) * k,
	}
end

-- Los valores del agua a `m` metros, cruzando suave entre dos zonas junto a la compuerta.
local function enProfundidad(m)
	local debajo = Zonas.deMetros(m - CRUCE_M / 2)
	local encima = Zonas.deMetros(m + CRUCE_M / 2)
	if debajo == encima then
		return valores(debajo, m)
	end
	local borde = Zonas.LISTA[debajo].hasta
	return mezcla(valores(debajo, m), valores(encima, m), suave((m - (borde - CRUCE_M / 2)) / CRUCE_M))
end

function Ambiente.nuevo(ctx)
	local terreno = workspace.Terrain
	local acumulado = 0
	local dia -- Atmosphere del servidor, para volver a ella al salir del agua

	local function aplicar()
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local y = cam.CFrame.Position.Y
		local v = enProfundidad(Mapa.metrosDeY(y))
		-- el agua se ve igual desde arriba; la camara sumergida cambia toda la luz
		local dentro = math.clamp((Mapa.Y_SUPERFICIE - y) / 6, 0, 1)
		local oscuro = 1 - v.oscuridad
		local ambiente = DIA.ambiente:Lerp(v.ambiente, dentro)
		Lighting.Ambient = ambiente
		Lighting.OutdoorAmbient = ambiente
		Lighting.Brightness = DIA.brillo + (0.1 + 1.4 * oscuro - DIA.brillo) * dentro
		Lighting.FogColor = DIA.colorNiebla:Lerp(v.agua:Lerp(Color3.new(0, 0, 0), 0.5), dentro)
		Lighting.FogStart = 0
		Lighting.FogEnd = DIA.niebla + (v.niebla - DIA.niebla) * dentro
		Lighting.ClockTime = DIA.hora * (1 - dentro) + DIA.hora * oscuro * dentro
		local atm = Lighting:FindFirstChildOfClass("Atmosphere")
		if atm then
			if not dia then
				dia = { color = atm.Color, decay = atm.Decay, densidad = atm.Density, offset = atm.Offset, glare = atm.Glare, haze = atm.Haze }
			end
			local niebla = Lighting.FogColor
			atm.Color = dia.color:Lerp(niebla, dentro)
			atm.Decay = dia.decay:Lerp(niebla, dentro)
			atm.Density = dia.densidad + (0.6 - dia.densidad) * dentro
			atm.Offset = dia.offset + (1 - dia.offset) * dentro
			atm.Glare = dia.glare * (1 - dentro)
			atm.Haze = dia.haze + (8 - dia.haze) * dentro
		end
		terreno.WaterColor = enProfundidad(math.max(0, Mapa.metrosDeY(y))).agua
		terreno.WaterTransparency = 0.6 + 0.3 * v.oscuridad
	end

	-- Botes del pueblo (atributo `Mece` = fase): se mecen 2 grados cada 3 s, solo en este cliente.
	local botes = {}
	task.spawn(function()
		local mar = workspace:WaitForChild(Mapa.CARPETAS.raiz, 60)
		local pueblo = mar and mar:WaitForChild("Pueblo", 60)
		if pueblo then
			for _, b in pueblo:GetChildren() do
				local fase = b:GetAttribute("Mece")
				if fase and (b:IsA("Model") or b:IsA("BasePart")) then
					table.insert(botes, { inst = b, cf = b:GetPivot(), fase = fase })
				end
			end
		end
	end)

	RunService.RenderStepped:Connect(function(dt)
		local t = os.clock()
		for _, b in botes do
			if b.inst.Parent then
				local s = math.sin(t * 2 * math.pi / 3 + b.fase)
				b.inst:PivotTo(b.cf * CFrame.new(0, 0.25 * s, 0) * CFrame.Angles(0, 0, math.rad(2) * s))
			end
		end
		acumulado += dt
		if acumulado < ACTUALIZAR_SEG then
			return
		end
		acumulado = 0
		pcall(aplicar)
	end)

	Compuertas.nuevo(ctx)

	return {}
end

return Ambiente
