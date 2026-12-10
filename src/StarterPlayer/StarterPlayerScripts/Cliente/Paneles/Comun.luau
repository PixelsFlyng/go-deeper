--!nonstrict
-- Piezas que comparten los paneles: textos con formato, pedidos al servidor, paginas, titulos y tarjetas.
local Ui = require("../Ui")
local Tema = require("../Tema")
local Formato = require("@game/ReplicatedStorage/Compartido/Formato")

local Comun = {}

-- Numero corto: 1,250 hasta 9,999; despues 12.5K, 3.4M...
function Comun.fmt(x)
	if type(x) ~= "number" or x ~= x or x == math.huge or x == -math.huge then
		return "0"
	end
	if math.abs(x) < 10000 and x == math.floor(x) then
		return Formato.formatearEntero(x)
	end
	return Formato.formatear(math.max(0, x))
end

-- Manda una accion al servidor; avisa si falla. Devuelve true si salio bien.
function Comun.pedir(ctx, accion, okTexto, ...)
	local ok, motivo = ctx.red.pedir(accion, ...)
	if ok then
		if okTexto then
			ctx.avisos.toast(okTexto, "ok")
		end
		return true
	end
	ctx.sonido.reproducir("error")
	ctx.avisos.toast(if type(motivo) == "string" and motivo ~= "" then motivo else "Not right now.", "error")
	return false
end

-- Todas las piezas toman el LayoutOrder que les toca en su padre.
function Comun.orden(padre)
	local n = (padre:GetAttribute("n") or 0) + 1
	padre:SetAttribute("n", n)
	return n
end

function Comun.poner(padre, inst)
	inst.LayoutOrder = Comun.orden(padre)
	return inst
end

local function relleno(padre, arriba, lados)
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, arriba)
	p.PaddingBottom = UDim.new(0, arriba)
	p.PaddingLeft = UDim.new(0, lados)
	p.PaddingRight = UDim.new(0, lados)
	p.Parent = padre
	return p
end

-- Pagina con scroll y las piezas una debajo de otra.
function Comun.pagina(padre)
	local l = Ui.lista({ padre = padre, espacio = 10 })
	local p = Instance.new("UIPadding")
	p.PaddingRight = UDim.new(0, 8)
	p.PaddingBottom = UDim.new(0, 12)
	p.Parent = l
	return l
end

function Comun.titulo(padre, texto)
	return Comun.poner(padre, Ui.texto({
		texto = texto, tam = Tema.tam.grande, fuente = Tema.fuente.titulo, padre = padre,
	}))
end

function Comun.nota(padre, texto, color)
	return Comun.poner(padre, Ui.texto({
		texto = texto or "", tam = Tema.tam.chico + 1, color = color or Tema.color.TextoSuave, padre = padre,
	}))
end

function Comun.tarjeta(padre)
	local t = Comun.poner(padre, Ui.tarjeta({ padre = padre }))
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, 6)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = t
	relleno(t, 12, 12)
	return t
end

-- Fila con un texto a la izquierda y otro (numero) a la derecha. Devuelve { izq, der, instancia }.
function Comun.fila(padre, izq, der)
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Size = UDim2.new(1, 0, 0, 24)
	Comun.poner(padre, f)
	f.Parent = padre
	local a = Ui.texto({ texto = izq, padre = f, truncar = true })
	a.Size = UDim2.new(0.6, 0, 1, 0)
	local b = Ui.texto({
		texto = der or "", padre = f, truncar = true, alinear = Enum.TextXAlignment.Right,
		fuente = Tema.fuente.numero,
	})
	b.AnchorPoint = Vector2.new(1, 0)
	b.Position = UDim2.fromScale(1, 0)
	b.Size = UDim2.new(0.4, 0, 1, 0)
	return { izq = a, der = b, instancia = f }
end

return Comun
