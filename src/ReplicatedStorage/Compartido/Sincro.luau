--!nonstrict
-- Sincronia servidor -> cliente por diferencias. Todo en forma plana (sin Num, sin metatablas).
local Sincro = {}

function Sincro.copiar(v)
	if type(v) ~= "table" then
		return v
	end
	local r = {}
	for k, x in pairs(v) do
		r[k] = Sincro.copiar(x)
	end
	return r
end

function Sincro.igual(a, b)
	if a == b then
		return true
	end
	if type(a) ~= "table" or type(b) ~= "table" then
		return false
	end
	for k, x in pairs(a) do
		if not Sincro.igual(x, b[k]) then
			return false
		end
	end
	for k in pairs(b) do
		if a[k] == nil then
			return false
		end
	end
	return true
end

-- plano = { [clave] = valor plano }; ultimo = copia de lo ultimo mandado (se actualiza).
-- Devuelve parche, quitar: las claves que cambiaron { [clave] = valor } y la lista de claves que
-- estaban en `ultimo` y ya no estan en `plano` (las borra de `ultimo`). Cada uno es nil si no hay nada.
function Sincro.diferencias(ultimo, plano)
	local parche, hay = {}, false
	for clave, valor in pairs(plano) do
		if not Sincro.igual(ultimo[clave], valor) then
			local copia = Sincro.copiar(valor)
			ultimo[clave] = copia
			parche[clave] = Sincro.copiar(valor)
			hay = true
		end
	end
	local quitar = nil
	for clave in pairs(ultimo) do
		if plano[clave] == nil then
			quitar = quitar or {}
			table.insert(quitar, clave)
		end
	end
	if quitar then
		for _, clave in ipairs(quitar) do
			ultimo[clave] = nil
		end
	end
	return if hay then parche else nil, quitar
end

-- Aplica un parche a una base plana y la devuelve; `quitar` (opcional) es una lista de claves a borrar.
function Sincro.fusionar(base, parche, quitar)
	for clave, valor in pairs(parche) do
		base[clave] = Sincro.copiar(valor)
	end
	if quitar then
		for _, clave in ipairs(quitar) do
			base[clave] = nil
		end
	end
	return base
end

-- Deja a lo sumo los `max` sucesos mas nuevos (los ultimos de la lista).
function Sincro.recortarSucesos(lista, max)
	local n = #lista
	if n <= max then
		return lista
	end
	local r = {}
	for i = n - max + 1, n do
		r[#r + 1] = lista[i]
	end
	return r
end

return table.freeze(Sincro)
