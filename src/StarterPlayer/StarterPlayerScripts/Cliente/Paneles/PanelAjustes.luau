--!nonstrict
-- Settings: sonido, musica, reducir movimiento y tamano de texto. Cada ajuste se guarda en el servidor por la red.
local Ui = require("../Ui")
local Tema = require("../Tema")
local Config = require("@game/ReplicatedStorage/Compartido/Config")
local Comun = require("./Comun")

local PanelAjustes = {}

function PanelAjustes.montar(c, raiz)
	local function fijar(clave, valor)
		Comun.pedir(c, "fijarAjuste", nil, clave, valor)
	end

	local function interruptor(texto, clave)
		local o = Ui.interruptor({
			texto = texto, valor = false, padre = raiz,
			alCambiar = function(v)
				fijar(clave, v)
			end,
		})
		Comun.poner(raiz, o.instancia)
		return o
	end

	local sonido = interruptor("Sound effects", "sonido")
	local hayMusica = next(Config.MUSICA) ~= nil
	local musica = if hayMusica then interruptor("Music", "musica") else nil
	local movimiento = interruptor("Reduce motion", "movimiento")
	Comun.nota(raiz, "Text size")
	local texto = Ui.segmentos({
		opciones = { { id = 1, texto = "A" }, { id = 2, texto = "A+" }, { id = 3, texto = "A++" } },
		valor = 1, padre = raiz,
		alCambiar = function(v)
			fijar("texto", v)
		end,
	})
	Comun.poner(raiz, texto.instancia)
	Comun.nota(raiz, "Your progress saves automatically.", Tema.color.TextoTenue)
	Comun.nota(raiz, "Version " .. Config.VERSION_JUEGO, Tema.color.TextoTenue)

	local obj = {}
	function obj.actualizar()
		local e = c.espejo.estado()
		if not e then
			return
		end
		local a = e.ajustes
		sonido:fijar(a.sonido)
		if musica then
			musica:fijar(a.musica)
		end
		movimiento:fijar(a.movimiento)
		texto:fijar(a.texto)
	end
	return obj
end

return PanelAjustes
