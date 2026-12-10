--!nonstrict
-- Workshop, Forge y Hangar: las mejoras de ese puesto con su nivel, que cambia en el proximo nivel
-- (el numero de antes y el de despues, sacados de Equipo.calcular) y "Buy" o "Need n more".
local Ui = require("../Ui")
local Tema = require("../Tema")
local Equipo = require("@game/ReplicatedStorage/Compartido/Buceo/Equipo")
local Partida = require("@game/ReplicatedStorage/Compartido/Buceo/Partida")
local Mejoras = require("@game/ReplicatedStorage/Compartido/Buceo/Datos/Mejoras")
local Comun = require("./Comun")

local PanelPuesto = {}

-- Que numero de Equipo cambia cada mejora, como se llama y su unidad.
local CAMPOS = {
	tanque = { campo = "oxigenoMax", nombre = "Air", unidad = " s" },
	aletas = { campo = "velocidad", nombre = "Speed", unidad = "" },
	mochila = { campo = "capacidad", nombre = "Slots", unidad = "" },
	linterna = { campo = "alcanceLuz", nombre = "Light", unidad = " studs" },
	arpon = { campo = "danio", nombre = "Damage", unidad = "" },
	red = { campo = "nivelRed", nombre = "Net level", unidad = "" },
	-- el Mini Sub (id `dron`) muestra dos lineas: lo que pega cada torpedo y cada cuanto sale
	dron = {
		{ campo = "danioTorpedo", nombre = "Torpedo damage", unidad = "" },
		{ campo = "cadenciaTorpedo", nombre = "Torpedo every", unidad = " s", dec = 100 },
	},
}

local function num(x, dec)
	if type(x) ~= "number" or x ~= x then
		return "0"
	end
	if dec then
		return tostring(math.floor(x * dec + 0.5) / dec)
	end
	if math.abs(x) >= 100 then
		return Comun.fmt(math.floor(x + 0.5))
	end
	return tostring(math.floor(x * 10 + 0.5) / 10)
end

-- "Air: 90 s → 100 s" (una linea por numero) para pasar de `nivel` a `nivel + 1`.
local function cambio(e, pases, mejora, nivel)
	local defs = CAMPOS[mejora.id]
	if not defs then
		return ""
	end
	if defs.campo then
		defs = { defs }
	end
	local antes = Equipo.calcular(e.mejoras, pases, e.boosts)
	local con = table.clone(e.mejoras)
	con[mejora.id] = nivel + 1
	local despues = Equipo.calcular(con, pases, e.boosts)
	local lineas = {}
	for _, def in defs do
		table.insert(lineas, def.nombre .. ": " .. num(antes[def.campo], def.dec) .. def.unidad .. " → "
			.. num(despues[def.campo], def.dec) .. def.unidad)
	end
	return table.concat(lineas, "\n")
end

function PanelPuesto.montar(c, raiz, idPuesto)
	local tarjetas = {}

	local function crear(mejora)
		local t = Comun.tarjeta(raiz)
		local o = { instancia = t, mejora = mejora }
		local cab = Instance.new("Frame")
		cab.BackgroundTransparency = 1
		cab.Size = UDim2.new(1, 0, 0, 26)
		cab.LayoutOrder = 1
		cab.Parent = t
		o.nombre = Ui.texto({ texto = mejora.nombre, tam = Tema.tam.grande, fuente = Tema.fuente.titulo, padre = cab, truncar = true })
		o.nombre.Size = UDim2.new(0.55, 0, 1, 0)
		o.nivel = Ui.texto({
			texto = "", fuente = Tema.fuente.numero, padre = cab, truncar = true, alinear = Enum.TextXAlignment.Right,
		})
		o.nivel.AnchorPoint = Vector2.new(1, 0)
		o.nivel.Position = UDim2.fromScale(1, 0)
		o.nivel.Size = UDim2.new(0.43, 0, 1, 0)
		o.desc = Ui.texto({ texto = mejora.descripcion or "", color = Tema.color.TextoSuave, padre = t })
		o.desc.LayoutOrder = 2
		o.cambio = Ui.texto({ texto = "", fuente = Tema.fuente.medio, padre = t })
		o.cambio.LayoutOrder = 3
		o.proxima = Ui.texto({ texto = "Next up", tam = Tema.tam.chico + 1, fuente = Tema.fuente.titulo, padre = t })
		Ui.acentuar(o.proxima, "TextColor3", false)
		o.proxima.LayoutOrder = 4
		o.boton = Ui.boton({
			texto = "", padre = t,
			alPulsar = function()
				Comun.pedir(c, "comprarMejora", nil, mejora.id)
			end,
		})
		o.boton.instancia.LayoutOrder = 5
		tarjetas[mejora.id] = o
		return o
	end

	for _, m in Mejoras.LISTA do
		if m.puesto == idPuesto then
			crear(m)
		end
	end

	local obj = {}
	function obj.actualizar()
		local e, pases = c.espejo.estado(), c.espejo.pases()
		if not e then
			return
		end
		local siguiente = Partida.proximaMejora(e, pases)
		for id, o in tarjetas do
			local nivel = e.mejoras[id] or 0
			local costo = Mejoras.costo(id, nivel)
			o.nivel.Text = if costo == nil then "Maxed ✓" else "Level " .. nivel
			o.cambio.Text = if costo == nil then "" else cambio(e, pases, o.mejora, nivel)
			o.cambio.Visible = costo ~= nil
			o.proxima.Visible = costo ~= nil and siguiente ~= nil and siguiente.id == id
			local alcanza = costo ~= nil and e.monedas >= costo
			if costo == nil then
				o.boton:fijarTexto("Maxed")
			elseif alcanza then
				o.boton:fijarTexto("Buy · " .. Comun.fmt(costo))
			else
				o.boton:fijarTexto("Need " .. Comun.fmt(costo - e.monedas) .. " more")
			end
			o.boton:fijarHabilitado(alcanza)
			o.boton:fijarResaltado(alcanza)
			Ui.resaltarTarjeta(o.instancia, alcanza)
		end
	end
	return obj
end

return PanelPuesto
