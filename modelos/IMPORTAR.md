# Importar los modelos a Roblox (C50)

La tanda la hace el orquestador en Studio, con el mouse y el teclado del usuario y **con su OK en ese momento**, porque sube archivos a su cuenta. Son 5 archivos (uno por lote); unos 20 minutos.

## Antes
1. Desde `app/`: `python modelos/construir.py` y `python modelos/revisar.py` → `OK`. Los archivos a subir quedan en `app/modelos/salida/<lote>.fbx` (cada uno trae su textura `paleta-<lote>.png` adentro).
2. Abrir en Studio el lugar **publicado** (privado). Si se importa desde un lugar guardado o publicado con "Add to Workspace" prendido, ese juego queda con permiso para usar los assets; con el lugar sin publicar pueden aparecer `HTTP 403` al cargarlos.

## Por cada lote (empezar por `combate`, el que más importa)
1. `File > Import 3D` y elegir `salida/<lote>.fbx`.
2. En la configuración: **Upload to Roblox** prendido, **Anchored** prendido, **Scale Unit = Studs**, **Add to Workspace** prendido; lo demás por defecto (sin "Merge Meshes": cada modelo tiene que quedar como su propia `MeshPart`).
3. Import. Revisar que cada malla se vea **con sus colores** (si sale gris o blanca, la textura no subió: anotarlo y volver a importar ese lote).
4. En el Explorer, el `Model` importado (se llama como el lote) tiene una `MeshPart` por modelo con el nombre del catálogo (`jefe-cangrejo`, `submarino`, ...). Si los nombres no coinciden, anotarlo: `ids.py` lo avisa.
5. Clic derecho en el `Model` → **Save to File...** → guardar como `app/src/ReplicatedStorage/Modelos/<lote>.rbxmx` (formato XML `.rbxmx`, no `.rbxm`).
6. Borrar el `Model` del Workspace (no se guarda el lugar con él adentro: entra por `armar.py`).

## Con el primer lote: la orientación
Mirar `submarino` o `jefe-cangrejo` en el Workspace: el frente (la cúpula y la luz del submarino, las pinzas del cangrejo) tiene que mirar hacia el **-Z** de Roblox (el `LookVector`). Si queda girado, no reimportar: corregir `GIRO_BASE` en `src/ReplicatedStorage/Compartido/Modelos.luau` (en grados; por ejemplo `y = 180` si mira para atrás, `x = -90` si queda acostado) y seguir con los otros lotes.

## Después
1. `python modelos/ids.py` → `modelos: 55/55 con id` (si faltan, dice cuáles).
2. `python armar.py` → arma con los `.rbxmx` (si un archivo trae algo que no sea malla o textura, por ejemplo un script, el armado falla: S13).
3. `python tests/correr.py --solo base_modelos` en verde.
4. En Studio, abrir `build/GoDeeper.rbxlx` y Play: Output sin `[GoDeeper] malla-error`.
5. Prueba del respaldo (C50): sacar un `.rbxmx` de la carpeta, `python armar.py`, Play: esos modelos se ven de piezas, sin errores. Volver a ponerlo.
