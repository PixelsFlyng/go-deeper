--!nonstrict
-- Torpedos en el servidor: cada participante de una pelea dispara con su equipo (sin remoto, S12), el efecto
-- sale a los clientes al disparar y el dano se aplica al llegar, si el jefe sigue vivo y la pelea es la misma.
local Mapa = require("@game/ReplicatedStorage/Compartido/Mapa")
local Jefe = require("@game/ReplicatedStorage/Compartido/Buceo/Jefe")
local Torpedo = require("@game/ReplicatedStorage/Compartido/Buceo/Torpedo")

local Torpedos = {}

local function origen(posSub, reg, i)
	if posSub then
		local ok, p = pcall(posSub, reg, i)
		if ok and type(p) == "table" and type(p.x) == "number" and type(p.y) == "number" and type(p.z) == "number" then
			return p
		end
	end
	return reg.pos
end

-- e = { zona, def, j, anillo, medio, torpedos = Torpedo.nuevo() }; porId[userId] = reg de cada participante.
function Torpedos.paso(e, participantes, porId, ahora, posSub, fx)
	for _, v in Torpedo.vencidos(e.torpedos, ahora) do
		Jefe.golpear(e.j, e.def, v.userId, v.danio, ahora)
	end
	if e.j.vida <= 0 then
		return
	end
	for _, u in participantes do
		local reg = porId[u]
		local distancia = math.max(0, Mapa.distancia(reg.pos, e.anillo.centro) - e.medio)
		for _, s in Torpedo.disparos(e.torpedos, u, reg.partida:equipo(), distancia, ahora) do
			fx({
				k = "torpedo", u = u, zona = e.zona, de = origen(posSub, reg, s.sub),
				danio = s.danio, t = ahora, impacto = s.impacto,
			})
		end
	end
end

-- Termino la pelea (vencido o reinicio): lo que estaba en el aire no le pega a la proxima.
function Torpedos.limpiar(e)
	Torpedo.limpiar(e.torpedos)
end

function Torpedos.quitar(e, userId)
	Torpedo.olvidar(e.torpedos, userId)
end

return Torpedos
