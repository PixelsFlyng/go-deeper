--!nonstrict
-- Efectos que viajan a los clientes (arpon y torpedos) por el RemoteEvent Fx: solo servidor -> clientes.
-- El servidor nunca lo escucha. Se manda despues de decidir el dano; el cliente solo dibuja.
local Efectos = {}

local remoto = nil

function Efectos.iniciar(r)
	remoto = r
end

local function redondear(v)
	return math.floor(v * 10 + 0.5) / 10
end

-- msg = { k = "arpon" | "torpedo", u, zona, de = {x,y,z}, danio, t, impacto? }
function Efectos.enviar(msg)
	if remoto == nil or type(msg) ~= "table" then
		return
	end
	local de = msg.de
	if type(de) == "table" then
		msg.de = { x = redondear(de.x), y = redondear(de.y), z = redondear(de.z) }
	end
	local ok = pcall(remoto.FireAllClients, remoto, msg)
	if not ok then
		warn("[GoDeeper] fx-error")
	end
end

return Efectos
