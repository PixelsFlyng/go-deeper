--!nonstrict
-- Recibos de productos (puro): cada PurchaseId se acredita una sola vez.
-- Los ids ya acreditados viven en la partida (estado.tienda.recibos, los ultimos MAX_RECIBOS) y se
-- guardan en la misma escritura que lo que dieron.
local Estado = require("../../../ReplicatedStorage/Compartido/Estado")
local Config = require("../../../ReplicatedStorage/Compartido/Config")

local Recibos = {}

local MAX_LARGO_ID = 80
local MAX_LARGO_CRUDO = 200

-- Dos sumas polinomicas modulo un primo < 2^32: sin desbordar la precision de un double.
local function huella(s)
	local p = 4294967291
	local a, b = 7, 13
	for i = 1, #s do
		local c = string.byte(s, i)
		a = (a * 31 + c) % p
		b = (b * 131 + c) % p
	end
	return string.format("h%08x%08x", a, b)
end

-- El id que se guarda: el PurchaseId tal cual si cumple el formato de la partida; si no, una huella fija.
function Recibos.idDe(crudo)
	if type(crudo) == "number" and crudo == crudo and crudo % 1 == 0 and crudo >= 0 and crudo < 2 ^ 53 then
		crudo = string.format("%d", crudo)
	end
	if type(crudo) ~= "string" or #crudo == 0 or #crudo > MAX_LARGO_CRUDO then
		return nil
	end
	if #crudo <= MAX_LARGO_ID and string.match(crudo, "^[A-Za-z0-9_%-]+$") then
		return crudo
	end
	return huella(crudo)
end

-- recibo: { PurchaseId, ... } (el receiptInfo de Roblox o uno de prueba). productoClave: clave de Config.PRODUCTOS.
-- "otorgar" (ya quedo anotado: el que llama acredita y guarda), "repetido" o "invalido".
function Recibos.procesar(estado, recibo, productoClave)
	if type(recibo) ~= "table" or type(productoClave) ~= "string" or Config.PRODUCTOS[productoClave] == nil then
		return "invalido"
	end
	local id = Recibos.idDe(recibo.PurchaseId)
	if id == nil then
		return "invalido"
	end
	local lista = estado.tienda.recibos
	if table.find(lista, id) then
		return "repetido"
	end
	table.insert(lista, id)
	while #lista > Estado.MAX_RECIBOS do
		table.remove(lista, 1)
	end
	return "otorgar"
end

-- Deshace la anotacion (si acreditar fallo despues de "otorgar").
function Recibos.olvidar(estado, recibo)
	local id = Recibos.idDe(recibo and recibo.PurchaseId)
	local i = id and table.find(estado.tienda.recibos, id)
	if i then
		table.remove(estado.tienda.recibos, i)
	end
end

return table.freeze(Recibos)
