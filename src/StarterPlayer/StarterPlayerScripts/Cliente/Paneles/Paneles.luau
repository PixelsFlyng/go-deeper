--!nonstrict
-- Las hojas del juego, una abierta a la vez: Market, Workshop, Forge, Hangar, Shop y Settings.
-- Arranque.client llama a Paneles.iniciar(ctx), que deja ctx.paneles = { abrir, cerrar, abierto }.
-- Las de puesto se cierran solas si el jugador se aleja a mas de 1,5 veces el radio del puesto.
local Ui = require("../Ui")
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Comun = require("./Comun")
local PanelMercado = require("./PanelMercado")
local PanelPuesto = require("./PanelPuesto")
local PanelTienda = require("./PanelTienda")
local PanelAjustes = require("./PanelAjustes")

local Paneles = {}

local TICK_SEG = 0.5
local DISTANCIA_CIERRE = Mapa.RADIO_PUESTO * 1.5

local function montarPuesto(id)
	return function(c, pagina)
		return PanelPuesto.montar(c, pagina, id)
	end
end

local DEFS = {
	mercado = { titulo = Mapa.PUESTOS.mercado.nombre, puesto = true, montar = PanelMercado.montar },
	taller = { titulo = Mapa.PUESTOS.taller.nombre, puesto = true, montar = montarPuesto("taller") },
	forja = { titulo = Mapa.PUESTOS.forja.nombre, puesto = true, montar = montarPuesto("forja") },
	hangar = { titulo = Mapa.PUESTOS.hangar.nombre, puesto = true, montar = montarPuesto("hangar") },
	tienda = { titulo = "Shop", puesto = false, montar = PanelTienda.montar },
	ajustes = { titulo = "Settings", puesto = false, montar = PanelAjustes.montar },
}

local function posicionDe(jugador)
	local personaje = jugador.Character
	local raiz = personaje and personaje:FindFirstChild("HumanoidRootPart")
	if not raiz then
		return nil
	end
	local p = raiz.Position
	return { x = p.X, y = p.Y, z = p.Z }
end

function Paneles.iniciar(ctx)
	local gui = ctx.capas.paneles
	local abierto = nil
	local hojas = {}
	local api = {}

	local function hoja(id)
		local h = hojas[id]
		if h then
			return h
		end
		local def = DEFS[id]
		h = {}
		h.hoja = Ui.hoja({
			titulo = def.titulo, padre = gui, bajo = def.puesto,
			alCerrar = function()
				if abierto == id then
					abierto = nil
				end
			end,
		})
		h.panel = def.montar(ctx, Comun.pagina(h.hoja.contenido))
		hojas[id] = h
		return h
	end

	local function actualizar()
		local h = abierto and hojas[abierto]
		if h and h.panel and h.panel.actualizar then
			h.panel.actualizar()
		end
	end

	function api.abrir(id)
		if not DEFS[id] or not ctx.espejo.listo() or abierto == id then
			return
		end
		if abierto then
			hoja(abierto).hoja:cerrar()
		end
		local h = hoja(id)
		abierto = id
		h.hoja:abrir()
		actualizar()
		ctx.sonido.reproducir("boton")
	end

	function api.cerrar()
		if abierto then
			hoja(abierto).hoja:cerrar()
		end
	end

	function api.abierto()
		return abierto
	end

	ctx.paneles = api

	-- Una compra o una venta se ve al instante, sin esperar al reloj.
	ctx.espejo.alCambiar(actualizar)

	task.spawn(function()
		while gui.Parent do
			if abierto then
				local ok = pcall(function()
					if DEFS[abierto].puesto then
						local pos = posicionDe(ctx.jugador)
						if pos and Mapa.distancia(pos, Mapa.PUESTOS[abierto].pos) > DISTANCIA_CIERRE then
							api.cerrar()
							return
						end
					end
					actualizar()
				end)
				if not ok then
					warn("[GoDeeper] paneles-error")
				end
			end
			task.wait(TICK_SEG)
		end
	end)

	return api
end

return Paneles
