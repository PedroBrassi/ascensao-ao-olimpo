"""Espelho da Galeria (Tripo 376f711d…, 26/11): separa a moldura (com vidro e pinos) da base fixa (garfo, base de
bronze e laje) e põe o pivô da moldura no eixo dos pinos. Malha do Tripo vem em ~160 ilhas de UV, então a separação
é espacial: a moldura é tudo acima de z 0,2 que está a menos de 0,045 do plano inclinado da moldura
(y = -0,10 + 0,24·(z - 0,40), medido nas vistas), com |x| < 0,30 (os pinos entram até os braços do garfo).
Saída: GLB com dois nós, "Base" (origem no chão) e "Moldura" (origem no centro dos pinos; girar em X), mais
renders de conferência. Uso: python -I espelho_v009_blender.py -- <entrada.glb> <saida.glb> <pasta_renders>"""
import bpy, bmesh, sys, math
import numpy as np
from mathutils import Vector, Matrix
ent, sai, pasta = sys.argv[-3:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=ent)
m = [o for o in bpy.data.objects if o.type == "MESH"][0]
bpy.ops.object.select_all(action="DESELECT"); m.select_set(True); bpy.context.view_layer.objects.active = m
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
def plano(z): return -0.10 + 0.24 * (z - 0.40)
me = m.data; bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table()
moldura = []
for f in bm.faces:
    c = f.calc_center_median()
    dentro = c.z > 0.2 and abs(c.y - plano(c.z)) < 0.045 and abs(c.x) < 0.30
    if dentro and abs(c.x) > 0.235: dentro = c.y < plano(c.z) + 0.01   # perto dos braços: só o que está à frente (pinos)
    f.select = dentro
    if dentro: moldura.append(f)
bm.to_mesh(me); bm.free()
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.separate(type="SELECTED"); bpy.ops.object.mode_set(mode="OBJECT")
partes = [o for o in bpy.data.objects if o.type == "MESH"]
mold = [o for o in partes if o != m][0]; base = m
base.name = "Base"; mold.name = "Moldura"
# eixo dos pinos: centro dos vértices da moldura com |x| > 0,23 (cada lado)
co = np.array([v.co[:] for v in mold.data.vertices])
esq = co[co[:, 0] < -0.23]; dir_ = co[co[:, 0] > 0.23]
ce, cd = esq.mean(0), dir_.mean(0); piv = (ce + cd) / 2.0
print("pinos", ce.round(3), cd.round(3), "pivô", piv.round(3), "faces moldura", len(mold.data.polygons), "base", len(base.data.polygons))
# origem da moldura no pivô (sem mexer na posição no mundo)
mold.data.transform(Matrix.Translation(-Vector(piv))); mold.location = Vector(piv)
# vidro também no verso (espelho de dupla face): no puzzle o 1º espelho fica quase deitado virado para cima e o 2º
# virado para baixo; com a câmera um pouco acima, o vidro do 2º só aparece se o verso também for espelho.
img = None
for nd in mold.active_material.node_tree.nodes:
    if nd.type == "TEX_IMAGE": img = nd.image; break
W, H = img.size; px = np.array(img.pixels[:], dtype=np.float32).reshape(H, W, img.channels)
uv = mold.data.uv_layers.active.data
nf = np.array([0.0, -1.0, 0.24]); nf /= np.linalg.norm(nf)   # normal da frente (vidro voltado para -Y)
bm = bmesh.new(); bm.from_mesh(mold.data); bm.faces.ensure_lookup_table(); uvl = bm.loops.layers.uv.active
vidro = []
prof = np.array([v.co[:] for v in bm.verts]) @ nf
for f in bm.faces:
    u = sum((l[uvl].uv for l in f.loops), Vector((0, 0))) / len(f.loops)
    c = px[int(np.clip(u.y, 0, 0.9999) * H), int(np.clip(u.x, 0, 0.9999) * W)]
    if c[2] > c[0] + 0.12 and c[2] > 0.45: vidro.append(f)
verso = prof.min() - 0.004   # um pouco atrás da face de trás da moldura
print("faces de vidro", len(vidro), "profundidade frente/verso", round(prof.max(), 3), round(prof.min(), 3))
nov = bmesh.ops.duplicate(bm, geom=vidro)["geom"]
fs = [g for g in nov if isinstance(g, bmesh.types.BMFace)]; vs = [g for g in nov if isinstance(g, bmesh.types.BMVert)]
for v in vs:
    d = Vector(v.co).dot(Vector(nf)); v.co = Vector(v.co) - Vector(nf) * (d - verso)   # achata no plano de trás
bmesh.ops.reverse_faces(bm, faces=fs)
bm.to_mesh(mold.data); bm.free()
for o in (mold, base):  # ~200 mil → ~50 mil faces (dois espelhos na tela; a textura carrega o detalhe)
    d = o.modifiers.new("dec", "DECIMATE"); d.ratio = 0.25
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier="dec")
print("faces finais", len(mold.data.polygons), len(base.data.polygons))
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=sai, export_format="GLB", use_selection=False)
# renders: pedestal parado, moldura girando pelo pino (vista lateral ¾, como no jogo)
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 12; sc.cycles.use_denoising = False
sc.render.resolution_x = 360; sc.render.resolution_y = 420; sc.render.film_transparent = True
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[1].default_value = 1.4
sol = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN")); sol.data.energy = 3.0; sol.rotation_euler = (math.radians(50), 0, math.radians(-40)); sc.collection.objects.link(sol)
cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; cam.ortho_scale = 1.2; co_ = bpy.data.objects.new("c", cam); sc.collection.objects.link(co_); sc.camera = co_
alvo = Vector((0, 0, 0.5)); dist = 3.0; yaw = math.radians(28); elev = math.radians(14)   # câmera quase ao longo do pino (eixo X), 28° de lado e 14° de cima: o vidro aparece
co_.location = alvo + Vector((math.cos(yaw) * math.cos(elev), -math.sin(yaw) * math.cos(elev), math.sin(elev))) * dist
co_.rotation_euler = (alvo - co_.location).to_track_quat("-Z", "Y").to_euler()
mold.rotation_mode = "XYZ"; r0 = mold.rotation_euler.copy()
for k, a in enumerate([0, 30, 60, 90, 120, 150]):
    mold.rotation_euler = (r0.x + math.radians(a), r0.y, r0.z)
    sc.render.filepath = f"{pasta}/giro_{k}_{a:+d}.png"; bpy.ops.render.render(write_still=True)
