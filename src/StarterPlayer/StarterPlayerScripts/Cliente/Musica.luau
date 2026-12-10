--!nonstrict
-- Musica ambiente: Config.MUSICA (ids con licencia, una por zona o menos) en bucle y a volumen bajo; la zona
-- elige la pista. Sin ids, no suena nada y no rompe.
local SoundService = game:GetService("SoundService")

local Config = require("@game/ReplicatedStorage/Compartido/Config")

local Musica = {}

local VOLUMEN = 0.2

function Musica.nuevo()
	local musica = {}
	local pista = nil
	local actual = ""
	local zona, encendida = 1, true

	local function aplicar()
		local ids = Config.MUSICA
		local id = if type(ids) == "table" and #ids > 0 then ids[math.min(#ids, zona)] else nil
		if type(id) ~= "string" or id == "" then
			if pista then
				pista:Stop()
			end
			return
		end
		if not pista then
			pista = Instance.new("Sound")
			pista.Name = "Musica"
			pista.Looped = true
			pista.Volume = VOLUMEN
			pista.Parent = SoundService
		end
		if id ~= actual then
			actual = id
			pista.SoundId = id
		end
		if encendida then
			if not pista.IsPlaying then
				pista:Play()
			end
		else
			pista:Pause()
		end
	end

	-- Indice de la zona donde esta el jugador (1 a n).
	function musica.fijarZona(z)
		zona = math.max(1, math.floor(tonumber(z) or 1))
		aplicar()
	end

	-- Ajustes del jugador: { musica }.
	function musica.aplicarAjustes(a)
		if type(a) ~= "table" then
			return
		end
		encendida = a.musica ~= false
		aplicar()
	end

	return musica
end

return Musica
