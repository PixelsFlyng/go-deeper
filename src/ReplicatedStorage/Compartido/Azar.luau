--!nonstrict
-- mulberry32 sobre estado.azar (uint32): cada llamada lo avanza. Mismo resultado que Hondo.

local Azar = {}

local M32 = 4294967296

-- Multiplicacion de 32 bits (modulo 2^32) sin perder precision: b en mitades de 16 bits.
local function mul32(a, b)
	local bh = bit32.rshift(b, 16)
	local bl = bit32.band(b, 0xFFFF)
	return (((a * bh) % 65536) * 65536 + a * bl) % M32
end

function Azar.azar(estado)
	local a = (estado.azar + 0x6D2B79F5) % M32
	if a == 0 then
		a = 1
	end
	estado.azar = a
	local t = mul32(bit32.bxor(a, bit32.rshift(a, 15)), bit32.bor(a, 1))
	t = bit32.bxor(t, (t + mul32(bit32.bxor(t, bit32.rshift(t, 7)), bit32.bor(t, 61))) % M32)
	return bit32.bxor(t, bit32.rshift(t, 14)) / M32
end

function Azar.azarEntre(estado, min, max)
	return min + Azar.azar(estado) * (max - min)
end

function Azar.azarEntero(estado, min, max)
	return min + math.floor(Azar.azar(estado) * (max - min + 1))
end

function Azar.azarElegir(estado, lista)
	return lista[math.floor(Azar.azar(estado) * #lista) + 1]
end

-- Devuelve el indice (1-based) elegido segun los pesos; los pesos <= 0 no cuentan.
function Azar.azarPonderado(estado, pesos)
	local total = 0
	for _, p in ipairs(pesos) do
		if p > 0 then
			total += p
		end
	end
	local r = Azar.azar(estado) * total
	if total <= 0 then
		return 1
	end
	local acum = 0
	for i, p in ipairs(pesos) do
		if p > 0 then
			acum += p
		end
		if r < acum then
			return i
		end
	end
	return #pesos
end

return table.freeze(Azar)
