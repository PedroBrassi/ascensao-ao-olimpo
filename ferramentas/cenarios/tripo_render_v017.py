"""Renderiza um GLB do Tripo como sprite 2D na câmera do jogo (ortográfica, de frente, levemente de cima).
Uso: python tripo_render_v017.py <entrada.glb> <saida.png> <largura_px> [elevacao_graus=12] [giro_graus=0] [amostras=24]
Saída: PNG com alfa recortado ao conteúdo + linha "META {...}" com a posição (em px do PNG) da quina frontal do topo
(centro), do topo do modelo e do eixo vertical do centro — usada para alinhar com a colisão no Godot."""
import bpy, sys, math, json
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view
a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
ent, sai, larg = a[0], a[1], int(a[2])
elev = float(a[3]) if len(a) > 3 else 12.0
giro = float(a[4]) if len(a) > 4 else 0.0
amostras = int(a[5]) if len(a) > 5 else 24
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=ent)
objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
bpy.context.view_layer.update()
# giro: a câmera gira em volta do modelo (giro 90 = olha a face +X); o enquadramento usa o bbox no referencial da câmera
from mathutils import Matrix
R = Matrix.Rotation(math.radians(-giro), 4, "Z")   # leva o modelo ao referencial em que a câmera olha de -Y
for o in objs:
    if o.parent is None: o.matrix_world = R @ o.matrix_world
for o in bpy.context.scene.objects:
    if o.type != "MESH" and o.parent is None: o.matrix_world = R @ o.matrix_world
bpy.context.view_layer.update()
pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
cen = (mn + mx) / 2; tam = mx - mn
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = amostras; sc.cycles.use_denoising = False
sc.render.film_transparent = True; sc.view_settings.view_transform = "Standard"
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[1].default_value = 1.3
sol = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN")); sol.data.energy = 2.6
sol.rotation_euler = (math.radians(50), 0, math.radians(-35)); sc.collection.objects.link(sol)
cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; co = bpy.data.objects.new("c", cam); sc.collection.objects.link(co); sc.camera = co
e = math.radians(elev); dist = 20.0
co.location = cen + Vector((0, -math.cos(e) * dist, math.sin(e) * dist))
co.rotation_euler = (math.radians(90) - e, 0, 0)
# enquadra: largura da cena = largura do modelo (+2%), altura proporcional ao que a câmera vê
alt_vis = tam.z * math.cos(e) + tam.y * math.sin(e)
cam.ortho_scale = max(tam.x, alt_vis) * 1.04
res_x = larg * 2; sc.render.resolution_x = res_x; sc.render.resolution_y = res_x; sc.render.resolution_percentage = 100
bpy.context.view_layer.update()
sc.render.filepath = sai; bpy.ops.render.render(write_still=True)
def px(p):
    v = world_to_camera_view(sc, co, p); return (v.x * res_x, (1 - v.y) * res_x)
quina = px(Vector((cen.x, mn.y, mx.z))); topo = px(Vector((cen.x, cen.y, mx.z))); eixo = px(Vector((cen.x, cen.y, mn.z)))
# recorta ao alfa e reduz à largura pedida
import numpy as np
img = bpy.data.images.load(sai); w_, h_ = img.size
arr = np.array(img.pixels[:]).reshape(h_, w_, 4)[::-1]
al = arr[..., 3] > 0.02; ys, xs = np.where(al); x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
from PIL import Image
im = Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8), "RGBA").crop((x0, y0, x1, y1))
k = larg / im.width; im = im.resize((larg, max(1, round(im.height * k))), Image.LANCZOS); im.save(sai)
f = lambda p: [round((p[0] - x0) * k, 1), round((p[1] - y0) * k, 1)]
print("META " + json.dumps({"tam": [im.width, im.height], "quina_frontal_topo": f(quina), "topo": f(topo), "base_centro": f(eixo), "dim_m": [round(tam.x, 3), round(tam.y, 3), round(tam.z, 3)]}))
