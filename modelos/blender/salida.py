"""Salida de cada lote: material con la paleta, exportar a FBX y la hoja de vistas previas."""
import math

import bpy
from mathutils import Matrix


def material_paleta(lote, imagen):
    mat = bpy.data.materials.new("paleta-" + lote)
    mat.use_nodes = True
    nodos = mat.node_tree.nodes
    bsdf = nodos.get("Principled BSDF")
    tex = nodos.new("ShaderNodeTexImage")
    tex.image = imagen
    tex.interpolation = "Closest"
    mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.85
    return mat


def limpiar_escena():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)


def exportar_fbx(objetos, ruta):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objetos:
        o.select_set(True)
    bpy.ops.export_scene.fbx(
        filepath=ruta, use_selection=True, object_types={"MESH"}, apply_unit_scale=True,
        axis_forward="-Z", axis_up="Y", mesh_smooth_type="FACE", use_mesh_modifiers=True,
        add_leaf_bones=False, bake_anim=False, path_mode="COPY", embed_textures=True)


def render_vistas(objetos, ruta, columnas=6):
    """Hoja con todos los modelos del lote en grilla (vista 3/4 de frente), con su nombre."""
    escena = bpy.context.scene
    ocultos = [o for o in escena.objects if not o.hide_render]
    for o in ocultos:
        o.hide_render = True
    temporales = []
    celda = 2.0
    filas = math.ceil(len(objetos) / columnas)
    ancho = columnas * celda
    alto = filas * celda
    blanco = bpy.data.materials.new("texto-vista")
    blanco.diffuse_color = (0.9, 0.95, 1.0, 1.0)
    for i, o in enumerate(objetos):
        col, fila = i % columnas, i // columnas
        cx = -ancho / 2 + celda * (col + 0.5)
        cz = alto / 2 - celda * (fila + 0.5) + 0.2
        copia = o.copy()
        copia.hide_render = False
        bpy.context.scene.collection.objects.link(copia)
        k = 1.1 / max(o.dimensions)
        copia.matrix_world = (Matrix.Translation((cx, 0, cz)) @ Matrix.Rotation(math.radians(32), 4, "X")
                              @ Matrix.Rotation(math.radians(-35), 4, "Z") @ Matrix.Diagonal((k, k, k, 1)))
        temporales.append(copia)
        curva = bpy.data.curves.new("t-" + o.name, "FONT")
        curva.body = o.name
        curva.size = 0.16
        curva.align_x = "CENTER"
        texto = bpy.data.objects.new("t-" + o.name, curva)
        texto.data.materials.append(blanco)
        texto.location = (cx, -1.5, cz - 0.9)
        texto.rotation_euler = (math.radians(90), 0, 0)
        bpy.context.scene.collection.objects.link(texto)
        temporales.append(texto)
    cam = bpy.data.objects.new("cam-vista", bpy.data.cameras.new("cam-vista"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = max(ancho, alto)
    cam.location = (0, -30, 0)
    cam.rotation_euler = (math.radians(90), 0, 0)
    escena.collection.objects.link(cam)
    temporales.append(cam)
    escena.camera = cam
    escena.render.engine = "BLENDER_WORKBENCH"
    escena.display.shading.light = "STUDIO"
    escena.display.shading.color_type = "TEXTURE"
    escena.display.shading.show_shadows = False
    if escena.world is None:
        escena.world = bpy.data.worlds.new("mundo")
    escena.world.color = (0.03, 0.06, 0.1)
    escena.render.resolution_x = int(columnas * 300)
    escena.render.resolution_y = int(columnas * 300 * alto / ancho) if ancho >= alto else int(columnas * 300)
    escena.render.resolution_percentage = 100
    escena.render.image_settings.color_mode = "RGB"
    escena.render.image_settings.compression = 100
    escena.render.filepath = ruta
    bpy.ops.render.render(write_still=True)
    for t in temporales:
        bpy.data.objects.remove(t, do_unlink=True)
    for o in ocultos:
        o.hide_render = False
