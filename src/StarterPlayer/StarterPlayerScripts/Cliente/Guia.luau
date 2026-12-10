--!nonstrict
-- La guia de la primera bajada: una frase corta arriba con "Skip" y una flecha en el mundo sobre el objetivo
-- (la luz mas cercana, la superficie, el Mercado o el Taller). Los pasos los decide C/Buceo/Guia (puro).
local Ui = require("./Ui")
local Tema = require("./Tema")
local Comun = require("./Paneles/Comun")
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local GuiaPasos = require("@game/ReplicatedStorage/Compartido/Buceo/Guia")

local Guia = {}

local TICK_SEG = 0.2
local ALTO_FLECHA = 14 -- studs sobre el puesto o la cabeza del jugador

local function posicionDe(jugador)
	local personaje = jugador.Character
	local raiz = personaje and personaje:FindFirstChild("HumanoidRootPart")
	return if raiz then raiz.Position else nil
end

-- La luz de Mar.Luces mas cercana a `desde`, o nil.
local function luzCercana(desde)
	local mar = workspace:FindFirstChild(Mapa.CARPETAS.raiz)
	local carpeta = mar and mar:FindFirstChild(Mapa.CARPETAS.luces)
	if not carpeta then
		return nil
	end
	local mejor, mejorD = nil, math.huge
	for _, luz in carpeta:GetChildren() do
		if luz:IsA("BasePart") then
			local d = (luz.Position - desde).Magnitude
			if d < mejorD then
				mejor, mejorD = luz.Position, d
			end
		end
	end
	return mejor
end

function Guia.nuevo(ctx)
	local gui = ctx.capas.hud
	local espejo = ctx.espejo

	-- Frase y "Skip".
	local panel = Instance.new("Frame")
	panel.Name = "Guia"
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.new(0.5, 0, 0, 78)
	panel.Size = UDim2.fromOffset(360, 52)
	panel.BackgroundColor3 = Tema.color.Panel
	panel.BackgroundTransparency = 0.2
	panel.BorderSizePixel = 0
	panel.Visible = false
	Ui.esquina(panel, Tema.radio.tarjeta)
	local borde = Ui.trazo(panel, Tema.color.Borde, 2)
	Ui.acentuar(borde, "Color", false)
	panel.Parent = gui
	local frase = Ui.texto({
		texto = "", tam = Tema.tam.normal, fuente = Tema.fuente.titulo, padre = panel, truncar = true,
	})
	frase.Position = UDim2.fromOffset(14, 0)
	frase.Size = UDim2.new(1, -108, 1, 0)
	frase.TextWrapped = true
	frase.TextTruncate = Enum.TextTruncate.None
	local saltear = Ui.boton({
		texto = "Skip", estilo = "secundario", ancho = 80, padre = panel,
		alPulsar = function()
			Comun.pedir(ctx, "saltearGuia", nil)
		end,
	})
	saltear.instancia.AnchorPoint = Vector2.new(1, 0.5)
	saltear.instancia.Position = UDim2.new(1, -6, 0.5, 0)

	-- Marca en el mundo: una pieza invisible y local con un cartel que se ve a traves de las paredes.
	local ancla = Instance.new("Part")
	ancla.Name = "GuiaMarca"
	ancla.Anchored = true
	ancla.CanCollide = false
	ancla.CanQuery = false
	ancla.CanTouch = false
	ancla.Transparency = 1
	ancla.Size = Vector3.one
	local cartel = Instance.new("BillboardGui")
	cartel.Size = UDim2.fromOffset(110, 80)
	cartel.AlwaysOnTop = true
	cartel.Enabled = false
	cartel.Adornee = ancla
	cartel.Parent = ancla
	local flecha = Ui.texto({
		texto = "▼", tam = 44, fuente = Tema.fuente.contador, padre = cartel, truncar = true,
		alinear = Enum.TextXAlignment.Center,
	})
	flecha.Size = UDim2.new(1, 0, 0, 48)
	Ui.acentuar(flecha, "TextColor3", false)
	local distancia = Ui.texto({
		texto = "", tam = Tema.tam.normal, fuente = Tema.fuente.titulo, padre = cartel, truncar = true,
		alinear = Enum.TextXAlignment.Center,
	})
	distancia.Position = UDim2.fromOffset(0, 50)
	distancia.TextStrokeTransparency = 0.4
	distancia.TextStrokeColor3 = Tema.color.Fondo
	ancla.Parent = workspace

	local pasoActual, pasoMax = nil, 0
	local function ocultar()
		panel.Visible = false
		cartel.Enabled = false
	end

	local function tick()
		local e = espejo.estado()
		local paso = if e then GuiaPasos.paso(e, espejo.vivo()) else nil
		if not paso then
			ocultar()
			return
		end
		-- La guia no retrocede (por ejemplo, despues de morir): se queda en el paso mas avanzado que se mostro.
		if paso.paso > pasoMax then
			pasoMax = paso.paso
		elseif paso.paso < pasoMax then
			paso = GuiaPasos.PASOS[pasoMax]
		end
		if paso ~= pasoActual then
			pasoActual = paso
			frase.Text = paso.texto
		end
		panel.Visible = true

		-- Hacia donde apunta la flecha.
		local yo = posicionDe(ctx.jugador)
		local objetivo, arriba = nil, false
		if paso.objetivo == "luz" then
			-- Sin ninguna luz cargada todavia, la guia espera (no muestra la frase).
			objetivo = if yo then luzCercana(yo) else nil
			if not objetivo then
				ocultar()
				return
			end
			objetivo += Vector3.new(0, 2.5, 0)
		elseif paso.objetivo == "superficie" then
			if yo and Mapa.metrosDeY(yo.Y) > 3 then
				objetivo, arriba = yo + Vector3.new(0, ALTO_FLECHA, 0), true
			end
		else
			local puesto = Mapa.PUESTOS[paso.objetivo]
			if puesto then
				objetivo = Vector3.new(puesto.pos.x, puesto.pos.y + ALTO_FLECHA, puesto.pos.z)
			end
		end
		if not objetivo then
			cartel.Enabled = false
			return
		end
		ancla.Position = objetivo
		flecha.Text = if arriba then "▲" else "▼"
		distancia.Text = if arriba then "Surface" else if yo then Comun.fmt(math.floor((objetivo - yo).Magnitude / Mapa.STUDS_POR_METRO)) .. " m" else ""
		cartel.Enabled = true
	end

	task.spawn(function()
		while gui.Parent do
			local ok = pcall(tick)
			if not ok then
				warn("[GoDeeper] guia-error")
			end
			task.wait(TICK_SEG)
		end
	end)

	return {}
end

return Guia
