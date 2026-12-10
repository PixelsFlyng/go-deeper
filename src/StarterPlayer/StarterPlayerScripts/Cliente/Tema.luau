--!nonstrict
-- Colores, fuentes y medidas del juego (proceso/DISENO.md). Nada de colores sueltos en el resto del codigo.
local Paleta = require("@game/ReplicatedStorage/Compartido/Paleta")

local Tema = {}

local function hex(s)
	return Color3.fromHex(s)
end

Tema.color = {
	Fondo = hex("#050B14"),
	Panel = hex("#0C1A2B"),
	Panel2 = hex("#15293F"),
	Borde = hex("#2A4A68"),
	Texto = hex("#E8F5FB"),
	TextoSuave = hex("#A3BCCB"),
	TextoTenue = hex("#8CA7BA"),
	SobreAcento = hex("#04101A"),
	Luz = hex("#FFE08A"),
	Moneda = hex("#FFD36E"),
	Oxigeno = hex("#6EE7FF"),
	OxigenoBajo = hex("#FFB86B"),
	OxigenoCritico = hex("#FF6B7D"),
	Ok = hex("#6EF0B0"),
	Aviso = hex("#FFD36E"),
	Peligro = hex("#FF8A98"),
	Rareza = hex("#E7A3FF"),
	Robux = hex("#9DE8A8"),
}

-- Rarezas de las criaturas (1 a 4): el color va en el nombre, nunca solo.
Tema.rareza = {
	{ nombre = "Common", color = hex("#A3BCCB") },
	{ nombre = "Uncommon", color = hex("#7BF4B8") },
	{ nombre = "Rare", color = hex("#7BA9F4") },
	{ nombre = "Epic", color = hex("#E7A3FF") },
}

-- Matiz de la zona 1 (cian). El acento sale de un matiz H en grados; Paleta.matizZona da el de cada zona.
Tema.HUE_INICIAL = 180

function Tema.acento(h)
	local c = Paleta.acento(h)
	return Color3.fromHSV(c.h, c.s, c.v)
end

-- Brillos, particulas y luces; nunca texto.
function Tema.acentoFuerte(h)
	local c = Paleta.acentoFuerte(h)
	return Color3.fromHSV(c.h, c.s, c.v)
end

Tema.fuente = {
	titulo = Enum.Font.GothamBold,
	numero = Enum.Font.GothamBold,
	contador = Enum.Font.GothamBlack,
	texto = Enum.Font.Gotham,
	medio = Enum.Font.GothamMedium,
}

-- Tamanos de texto en px a 720 de alto (Ui los escala).
Tema.tam = { chico = 13, normal = 16, grande = 20, titulo = 28, contador = 40 }
Tema.radio = { boton = 22, tarjeta = 14 }
Tema.ALTO_TOQUE = 44 -- nada que se toque baja de esto
Tema.TEXTO_MIN = 14 -- ni de este tamano de texto (en botones)

return Tema
