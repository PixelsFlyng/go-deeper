--!nonstrict
-- Balde de fichas (puro): `tasa` fichas por segundo, hasta `rafaga` guardadas. Arranca lleno.
local Limite = {}
Limite.__index = Limite

function Limite.nuevo(tasa, rafaga)
	return setmetatable({ tasa = tasa, rafaga = rafaga, fichas = rafaga, t = nil }, Limite)
end

-- Pide n fichas (1 por defecto) en el instante `ahora` (segundos). Devuelve cuantas da (0..n).
function Limite:tomar(ahora, n)
	n = n or 1
	if type(n) ~= "number" or n ~= n or n < 1 then
		return 0
	end
	n = math.floor(n)
	if self.t ~= nil and ahora > self.t then
		self.fichas = math.min(self.rafaga, self.fichas + (ahora - self.t) * self.tasa)
	end
	if self.t == nil or ahora > self.t then
		self.t = ahora
	end
	local dadas = math.min(n, math.floor(self.fichas))
	self.fichas -= dadas
	return dadas
end

return Limite
