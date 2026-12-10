--!nonstrict
-- El cliente habla con el servidor solo asi: pedir (acciones con respuesta), accion (red y arpon, sin respuesta)
-- y, en Studio, simularCompra. Nunca manda montos ni ids de compra: el servidor decide todo.
local Protocolo = require("@game/ReplicatedStorage/Compartido/Protocolo")

local Red = {}

local ACCIONES_POR_SEG = 8

-- remotos: la carpeta ReplicatedStorage.Remotos; espejo: para aplicar el parche de cada respuesta.
function Red.nuevo(remotos, espejo)
	local pedirRemoto = remotos:WaitForChild(Protocolo.REMOTOS.Pedir, 10)
	local accionRemoto = remotos:WaitForChild(Protocolo.REMOTOS.Accion, 10)
	local red = {}
	local ventanaDesde, enVentana = 0, 0

	-- Devuelve (ok, motivo). Espera la respuesta; cualquier falla de red es un "no".
	function red.pedir(accion, ...)
		if not pedirRemoto then
			return false, "not available"
		end
		local ok, r = pcall(pedirRemoto.InvokeServer, pedirRemoto, accion, ...)
		if not ok or type(r) ~= "table" then
			return false, "try again"
		end
		if type(r.parche) == "table" then
			local p = r.parche
			-- Acepta { claves, quitar?, pases?, vivo?, sucesos? } o directamente el mapa de claves.
			espejo.recibir({
				t = "parche",
				claves = if type(p.claves) == "table" then p.claves else p,
				quitar = p.quitar,
				pases = p.pases,
				vivo = p.vivo,
				sucesos = p.sucesos,
			})
		end
		if r.ok == true then
			return true, nil
		end
		return false, if type(r.motivo) == "string" then string.sub(r.motivo, 1, 60) else "not now"
	end

	-- tipo = "red" (id de una criatura) | "arpon" (indice de zona). A lo sumo 8 por segundo: el resto se descarta.
	function red.accion(tipo, arg)
		if not accionRemoto or not Protocolo.validarAccion(tipo, arg) then
			return false
		end
		local ahora = os.clock()
		if ahora - ventanaDesde >= 1 then
			ventanaDesde, enVentana = ahora, 0
		end
		if enVentana >= ACCIONES_POR_SEG then
			return false
		end
		enVentana += 1
		accionRemoto:FireServer(tipo, arg)
		return true
	end

	function red.haySimulador()
		return remotos:FindFirstChild(Protocolo.REMOTOS.SimularCompra) ~= nil
	end

	function red.simularCompra(tipo, clave)
		local r = remotos:FindFirstChild(Protocolo.REMOTOS.SimularCompra)
		if not r then
			return false
		end
		local ok, res = pcall(r.InvokeServer, r, tipo, clave)
		return ok and (res == true or (type(res) == "table" and res.ok == true))
	end

	return red
end

return Red
