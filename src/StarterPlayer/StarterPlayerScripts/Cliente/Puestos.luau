--!nonstrict
-- Los puestos del pueblo: el ProximityPrompt de cada uno abre su panel, y sobre el Taller, la Forja y el Hangar
-- un cartel con la proxima mejora de ese puesto y cuanto falta ("Tank Lv 3 · 12 coins to go").
local Ui = require("./Ui")
local Tema = require("./Tema")
local Comun = require("./Paneles/Comun")
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Mejoras = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Mejoras")

local Puestos = {}

local ABRE = { mercado = true, taller = true, forja = true, hangar = true }
local CON_CARTEL = { taller = true, forja = true, hangar = true }
local DISTANCIA_CARTEL = 80

-- La mejora mas barata que queda en ese puesto: { nombre, nivel (el que se compra), costo } o nil si esta todo al maximo.
local function proxima(estado, idPuesto)
	local mejor = nil
	for _, m in Mejoras.LISTA do
		if m.puesto == idPuesto then
			local nivel = estado.mejoras[m.id] or 0
			local costo = Mejoras.costo(m.id, nivel)
			if costo and (mejor == nil or costo < mejor.costo) then
				mejor = { nombre = m.nombre, nivel = nivel + 1, costo = costo }
			end
		end
	end
	return mejor
end

function Puestos.textoCartel(estado, idPuesto)
	local p = proxima(estado, idPuesto)
	if not p then
		return "All maxed!"
	end
	local falta = p.costo - estado.monedas
	return p.nombre .. " Lv " .. p.nivel .. " · " .. (if falta > 0 then Comun.fmt(falta) .. " coins to go" else "Ready to buy!")
end

function Puestos.nuevo(ctx)
	local carteles = {} -- id -> TextLabel
	local conectados = {}

	local function pintarCarteles()
		local e = ctx.espejo.estado()
		if not e then
			return
		end
		for id, etiqueta in carteles do
			etiqueta.Text = Puestos.textoCartel(e, id)
		end
	end

	local function armarCartel(modelo, id)
		local base = modelo.PrimaryPart or modelo:FindFirstChildWhichIsA("BasePart", true)
		if not base then
			return
		end
		local cartel = Instance.new("BillboardGui")
		cartel.Name = "Mejora"
		cartel.Adornee = base
		cartel.Size = UDim2.fromOffset(280, 34)
		cartel.StudsOffset = Vector3.new(0, modelo:GetExtentsSize().Y / 2 + 6, 0)
		cartel.MaxDistance = DISTANCIA_CARTEL
		cartel.Parent = base
		local etiqueta = Ui.texto({
			texto = "", tam = Tema.tam.grande, fuente = Tema.fuente.titulo, padre = cartel, truncar = true,
			alinear = Enum.TextXAlignment.Center,
		})
		etiqueta.Size = UDim2.fromScale(1, 1)
		etiqueta.TextStrokeTransparency = 0.3
		etiqueta.TextStrokeColor3 = Tema.color.Fondo
		carteles[id] = etiqueta
		pintarCarteles()
	end

	local function conectar(modelo)
		if not modelo:IsA("Model") or conectados[modelo] then
			return
		end
		conectados[modelo] = true
		local id = modelo:GetAttribute("Puesto") or modelo.Name
		if type(id) ~= "string" or not Mapa.PUESTOS[id] then
			return
		end
		task.spawn(function()
			local prompt = nil
			for _ = 1, 20 do
				prompt = modelo:FindFirstChildWhichIsA("ProximityPrompt", true)
				if prompt then
					break
				end
				task.wait(0.5)
			end
			if prompt and ABRE[id] then
				prompt.Triggered:Connect(function(quien)
					if quien == ctx.jugador and ctx.paneles then
						ctx.paneles.abrir(id)
					end
				end)
			end
			if CON_CARTEL[id] then
				armarCartel(modelo, id)
			end
		end)
	end

	task.spawn(function()
		local mar = workspace:WaitForChild(Mapa.CARPETAS.raiz, 30)
		local carpeta = mar and mar:WaitForChild(Mapa.CARPETAS.puestos, 30)
		if not carpeta then
			warn("[GoDeeper] puestos-no-encontrados")
			return
		end
		carpeta.ChildAdded:Connect(conectar)
		for _, hijo in carpeta:GetChildren() do
			conectar(hijo)
		end
	end)

	ctx.espejo.alCambiar(pintarCarteles)
	return {}
end

return Puestos
