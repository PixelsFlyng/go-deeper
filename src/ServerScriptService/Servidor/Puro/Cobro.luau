--!nonstrict
-- El camino de un cobro (puro): de un recibo a la decision para Roblox.
-- Solo se dice "PurchaseGranted" con la partida (y el id del recibo) guardada de verdad.
local Config = require("../../../ReplicatedStorage/Compartido/Config")
local Recibos = require("./Recibos")

local Cobro = {}

Cobro.OTORGADO = "PurchaseGranted"
Cobro.PENDIENTE = "NotProcessedYet"

local function claveDe(lista, id)
	if type(id) ~= "number" or id ~= id or id <= 0 then
		return nil
	end
	for clave, c in pairs(lista) do
		if c.id == id then
			return clave
		end
	end
	return nil
end

-- ProductId -> clave de Config.PRODUCTOS (o nil). Un id 0 nunca corresponde a nada.
function Cobro.claveProducto(productId)
	return claveDe(Config.PRODUCTOS, productId)
end

-- Id de pase -> clave de Config.PASES (o nil).
function Cobro.clavePase(paseId)
	return claveDe(Config.PASES, paseId)
end

--[[ e = {
	cargado = bool,                  -- el jugador esta y su partida se cargo bien
	estado, recibo, clave,           -- la partida, el receiptInfo y la clave del producto
	otorgar = fn(clave) -> { ok },   -- juego:otorgarProducto
	guardar = fn() -> bool,          -- guarda en el acto
}
Devuelve (decision, motivo): motivo = "ausente" | "invalido" | "fallo" | "sin-guardar" | "otorgado" | "repetido". ]]
function Cobro.procesar(e)
	if not e.cargado or e.estado == nil then
		return Cobro.PENDIENTE, "ausente"
	end
	local r = Recibos.procesar(e.estado, e.recibo, e.clave)
	if r == "invalido" then
		return Cobro.PENDIENTE, "invalido"
	end
	if r == "otorgar" then
		local ok, res = pcall(e.otorgar, e.clave)
		if not ok or type(res) ~= "table" or res.ok ~= true then
			Recibos.olvidar(e.estado, e.recibo)
			return Cobro.PENDIENTE, "fallo"
		end
	end
	-- "repetido" tambien guarda: el intento anterior pudo haber acreditado sin llegar a guardar.
	local ok, guardado = pcall(e.guardar)
	if not ok or guardado ~= true then
		return Cobro.PENDIENTE, "sin-guardar"
	end
	return Cobro.OTORGADO, if r == "otorgar" then "otorgado" else "repetido"
end

return table.freeze(Cobro)
