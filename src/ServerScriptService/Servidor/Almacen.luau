--!nonstrict
-- El almacen de partidas: DataStore de verdad. Solo en Studio sin acceso a la API, uno en memoria
-- (con aviso "studio-sin-guardar"); fuera de Studio nunca: si DataStore no anda, la carga falla cerrada.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Config = require("@game/ReplicatedStorage/Compartido/Config")
local Sincro = require("@game/ReplicatedStorage/Compartido/Sincro")
local Datos = require("./Puro/Datos")

local Almacen = {}

local azar = Random.new()

-- Id al azar para la sesion en Studio y los recibos de prueba (no es un secreto).
function Almacen.idAleatorio(prefijo)
	return string.format("%s%08x%08x%08x", prefijo, azar:NextInteger(0, 0x7fffffff), azar:NextInteger(0, 0x7fffffff), azar:NextInteger(0, 0x7fffffff))
end

local function real(ds)
	return {
		actualizar = function(clave, transformar, userId)
			ds:UpdateAsync(clave, function(viejo)
				local nuevo = transformar(viejo)
				if nuevo == nil then
					return nil -- cancela la escritura
				end
				return nuevo, { userId }
			end)
			return true
		end,
		presupuesto = function()
			return DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.UpdateAsync)
		end,
	}
end

local function enMemoria()
	local datos = {}
	return {
		actualizar = function(clave, transformar)
			local nuevo = transformar(Sincro.copiar(datos[clave]))
			if nuevo ~= nil then
				datos[clave] = Sincro.copiar(nuevo)
			end
			return true
		end,
	}
end

local function roto()
	return {
		actualizar = function()
			error("datastore no disponible")
		end,
	}
end

-- Devuelve (datos, enMemoria): `datos` es un Datos listo para usar.
function Almacen.crear()
	local job = game.JobId
	if job == "" then
		job = Almacen.idAleatorio("studio-")
	end
	local ok, ds = pcall(DataStoreService.GetDataStore, DataStoreService, Config.DATASTORE)
	local fuente, memoria = nil, false
	if RunService:IsStudio() then
		-- Sin "Enable Studio Access to API Services" o sin publicar, DataStore tira error.
		if ok then
			ok = pcall(ds.GetAsync, ds, "sonda")
		end
		if ok then
			fuente = real(ds)
		else
			fuente, memoria = enMemoria(), true
			warn("[GoDeeper] studio-sin-guardar")
		end
	elseif ok then
		fuente = real(ds)
	else
		fuente = roto()
		warn("[GoDeeper] datastore-no-disponible")
	end
	local datos = Datos.nuevo({
		almacen = fuente,
		reloj = os.time,
		esperar = task.wait,
		job = job,
		ttl = Config.SESION_TTL_SEG,
		prefijo = Config.PREFIJO_CLAVE,
	})
	return datos, memoria
end

return Almacen
