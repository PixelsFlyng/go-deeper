--!nonstrict
local Marco = require("./Marco")
local C = "../src/ReplicatedStorage/Compartido/"
local S = require(C .. "Sincro")
local Paleta = require(C .. "Paleta")
local t = Marco.nuevo("base_sincro")

t:prueba("copiar e igual en profundidad", function()
	local a = { x = { 1, 2, { y = "z" } }, n = 5 }
	local b = S.copiar(a)
	t:verdadero(a ~= b and a.x ~= b.x)
	t:verdadero(S.igual(a, b))
	b.x[3].y = "w"
	t:verdadero(not S.igual(a, b))
	t:verdadero(S.igual(1, 1))
	t:verdadero(not S.igual({}, 1))
	t:verdadero(not S.igual({ 1 }, { 1, 2 }))
	t:verdadero(not S.igual({ 1, 2 }, { 1 }))
	t:verdadero(S.igual({}, {}))
end)

t:prueba("diferencias: solo lo que cambio, y actualiza ultimo", function()
	local ultimo = {}
	local plano = { luz = "5e0", criaturas = { 1, 2 }, metros = 10 }
	local p1 = S.diferencias(ultimo, plano)
	t:igual(p1, plano)
	t:verdadero(p1 ~= plano and p1.criaturas ~= plano.criaturas, "es una copia")
	t:igual(S.diferencias(ultimo, plano), nil)
	plano.criaturas[2] = 3
	local p2 = S.diferencias(ultimo, plano)
	t:igual(p2, { criaturas = { 1, 3 } })
	t:igual(ultimo.criaturas, { 1, 3 })
	plano.criaturas[2] = 3
	t:igual(S.diferencias(ultimo, plano), nil)
	plano.criaturas = { 1 }
	t:igual(S.diferencias(ultimo, plano), { criaturas = { 1 } })
	plano.metros = nil
	local p3, q3 = S.diferencias(ultimo, plano)
	t:igual(p3, nil)
	t:igual(q3, { "metros" }, "una clave que desaparece del plano viaja en quitar")
	t:igual(ultimo.metros, nil)
	local p4, q4 = S.diferencias(ultimo, plano)
	t:igual(p4, nil)
	t:igual(q4, nil)
	local base = S.fusionar({ metros = 10, luz = "5e0" }, {}, q3)
	t:igual(base, { luz = "5e0" })
end)

t:prueba("ultimo no queda atado al plano", function()
	local ultimo = {}
	local plano = { a = { 1 } }
	S.diferencias(ultimo, plano)
	plano.a[1] = 9
	t:igual(ultimo.a, { 1 })
	t:igual(S.diferencias(ultimo, plano), { a = { 9 } })
end)

t:prueba("fusionar aplica el parche sobre una base", function()
	local base = { a = 1, b = { 1, 2 } }
	local parche = { b = { 3 }, c = "x" }
	local r = S.fusionar(base, parche)
	t:verdadero(r == base)
	t:igual(base, { a = 1, b = { 3 }, c = "x" })
	parche.b[1] = 99
	t:igual(base.b, { 3 }, "copia")
end)

t:prueba("recortarSucesos deja los mas nuevos", function()
	local l = { 1, 2, 3, 4, 5 }
	t:igual(S.recortarSucesos(l, 3), { 3, 4, 5 })
	t:igual(S.recortarSucesos(l, 5), l)
	t:igual(S.recortarSucesos(l, 9), l)
	t:igual(S.recortarSucesos({}, 3), {})
	t:igual(S.recortarSucesos(l, 0), {})
end)

t:prueba("Paleta", function()
	t:igual(Paleta.acento(180), { h = 0.5, s = 0.55, v = 1 })
	t:cerca(Paleta.acento(540).h, 0.5, 1e-9)
	t:cerca(Paleta.acento(-180).h, 0.5, 1e-9)
	t:igual(Paleta.acento(0 / 0).h, 0.5)
	local f = Paleta.acentoFuerte(90)
	t:verdadero(f.h == 0.25 and f.s > 0.55 and f.v < 1)
	t:igual(Paleta.estados(false).ok, "#6EF0B0")
	t:igual(Paleta.estados(false).peligro, "#FF8A98")
	t:verdadero(Paleta.estados(true).ok ~= Paleta.estados(false).ok)
	t:verdadero(Paleta.estados(true).aviso ~= Paleta.estados(false).aviso)
	t:verdadero(Paleta.estados(true).peligro ~= Paleta.estados(false).peligro)
	t:igual(Paleta.matizZona(1), 180)
	t:igual(Paleta.matizZona(2), 217)
	t:igual(Paleta.matizZona(10), (180 + 37 * 9) % 360)
end)

t:fin()
