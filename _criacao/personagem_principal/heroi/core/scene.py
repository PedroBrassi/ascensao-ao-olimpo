import bpy


def clear_scene():
    """Remove objetos e dados órfãos sem depender de seleção/contexto."""
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    for dados in (bpy.data.meshes, bpy.data.materials, bpy.data.armatures,
                  bpy.data.actions, bpy.data.cameras, bpy.data.lights):
        for bloco in list(dados):
            if bloco.users == 0:
                dados.remove(bloco)


def setup_scene():
    scene = bpy.context.scene
    try:
        scene.render.engine = "BLENDER_EEVEE_NEXT"   # Blender 4.2 – 4.5
    except TypeError:
        scene.render.engine = "BLENDER_EEVEE"        # outras versões
    scene.render.film_transparent = True


def build_scene():
    clear_scene()
    setup_scene()
