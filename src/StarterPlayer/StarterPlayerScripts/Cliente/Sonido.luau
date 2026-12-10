--!nonstrict
-- Efectos de sonido. Usa Config.SONIDOS[nombre] y, si esta vacio, uno de los pocos sonidos que trae el
-- cliente de Roblox (rbxasset://sounds/...), cambiandole la velocidad. Reacciona solo a los sucesos del
-- espejo; los demas modulos piden el resto con reproducir(nombre). Sin nada que sonar, no rompe.
local SoundService = game:GetService("SoundService")

local Config = require("@game/ReplicatedStorage/Compartido/Config")

local Sonido = {}

-- Los unicos que existen en content/sounds: impact_water, impact_explosion_03, action_jump, action_jump_land,
-- action_swim y volume_slider. { archivo, velocidad, volumen }
local PROPIOS = {
	oxigenoBajo = { "impact_water.mp3", 0.3, 0.3 }, -- latido grave y suave (C62)
	aireCritico = { "impact_water.mp3", 0.5, 0.55 },
	torpedo = { "impact_explosion_03.mp3", 1.9, 0.3 },
	explosion = { "impact_explosion_03.mp3", 0.9, 0.5 },
	tesoro = { "volume_slider.ogg", 1.7, 0.7 },
	compuerta = { "impact_explosion_03.mp3", 0.35, 0.6 },
	jefeMuere = { "impact_explosion_03.mp3", 0.5, 0.7 },
	agarrar = { "volume_slider.ogg", 2.2, 0.6 },
	captura = { "action_jump.mp3", 2, 0.5 },
	vender = { "action_jump_land.mp3", 1.7, 0.5 },
	mejora = { "volume_slider.ogg", 1.3, 0.8 },
	jefeAviso = { "impact_explosion_03.mp3", 0.5, 0.45 },
	golpe = { "impact_explosion_03.mp3", 1.3, 0.4 },
	victoria = { "action_jump.mp3", 1.4, 0.6 },
	error = { "impact_water.mp3", 0.5, 0.4 },
	boton = { "volume_slider.ogg", 1, 0.5 },
	chapuzon = { "impact_water.mp3", 1, 0.6 },
}

local INTERVALO_MIN = 0.05
local COMBO_SEG = 2 -- luces seguidas dentro de este tiempo suben el tono, hasta 5
local COMBO_MAX = 5

function Sonido.nuevo(espejo)
	local grupo = Instance.new("SoundGroup")
	grupo.Name = "Efectos"
	grupo.Parent = SoundService
	local sonidos, ultimo = {}, {}
	local sonido = {}

	local function de(nombre)
		local s = sonidos[nombre]
		if s then
			return s
		end
		local id = Config.SONIDOS[nombre]
		local propio = PROPIOS[nombre]
		s = Instance.new("Sound")
		s.Name = nombre
		s.SoundGroup = grupo
		if type(id) == "string" and id ~= "" then
			s.SoundId = id
			s.Volume = 0.8
		elseif propio then
			s.SoundId = "rbxasset://sounds/" .. propio[1]
			s.Volume = propio[3]
		else
			return nil
		end
		s.Parent = grupo
		sonidos[nombre] = s
		return s
	end

	-- velocidad: multiplicador opcional (el tono sube con las luces seguidas).
	function sonido.reproducir(nombre, velocidad)
		if type(nombre) ~= "string" then
			return
		end
		local e = espejo.estado()
		if e and e.ajustes and e.ajustes.sonido == false then
			return
		end
		local ahora = os.clock()
		if ultimo[nombre] and ahora - ultimo[nombre] < INTERVALO_MIN then
			return
		end
		ultimo[nombre] = ahora
		local s = de(nombre)
		if not s then
			return
		end
		local propio = PROPIOS[nombre]
		local propioId = Config.SONIDOS[nombre]
		local base = if propio and (propioId == nil or propioId == "") then propio[2] else 1
		s.PlaybackSpeed = math.clamp(base * (velocidad or 1), 0.2, 4)
		s:Play()
	end

	-- Sucesos -> sonidos.
	local combo, ultimaLuz = 0, 0
	espejo.alSuceso(function(s)
		local tipo = s.tipo
		if tipo == "agarro" then
			local ahora = os.clock()
			combo = if ahora - ultimaLuz < COMBO_SEG then math.min(COMBO_MAX, combo + 1) else 0
			ultimaLuz = ahora
			sonido.reproducir("agarrar", 1 + 0.08 * combo)
		elseif tipo == "captura" then
			if s.estado == "ok" then
				sonido.reproducir("captura")
			elseif s.estado == "fallo" then
				sonido.reproducir("error")
			end
		elseif tipo == "vendio" then
			sonido.reproducir("vender")
		elseif tipo == "mejora" or tipo == "boost" or tipo == "pase" then
			sonido.reproducir("mejora")
		elseif tipo == "golpe" then
			sonido.reproducir("golpe")
		elseif tipo == "jefeVencido" then
			sonido.reproducir("victoria")
		elseif tipo == "mochilaLlena" or tipo == "sinAire" then
			sonido.reproducir("error")
		end
	end)

	-- Chapuzon: de la superficie al agua.
	local enAgua = false
	espejo.alVivo(function(v)
		local ahoraEnAgua = v.metros > 1
		if ahoraEnAgua and not enAgua then
			sonido.reproducir("chapuzon")
		end
		enAgua = ahoraEnAgua
	end)

	return sonido
end

return Sonido
