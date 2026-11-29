"""Tridente da reforma (Tripo v001): afina os três dentes, reduz o brilho contínuo do cristal e gira o modelo em torno
do cabo para os dentes ficarem de frente para a câmera quando Poseidon ergue a arma.
Uso: python tridente_afinar.py -- <entrada.glb> <saida.glb> [afinar=0.55] [brilho=0.55] [giro_graus=90]
- afinar: fator de largura de cada dente (em torno do centro do próprio dente, fatia por fatia ao longo do cabo)
- brilho: multiplica a luminância dos pixels ciano saturados da textura (cristal) e a emissão do material
O comprimento e o ponto de empunhadura não mudam (o cabo fica intacto)."""
import bpy, sys, math
import numpy as np
from mathutils import Matrix
a = sys.argv[sys.argv.index("--") + 1:]
ent, sai = a[0], a[1]
afinar = float(a[2]) if len(a) > 2 else 0.55
brilho = float(a[3]) if len(a) > 3 else 0.55
giro = float(a[4]) if len(a) > 4 else 90.0
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=ent)
m = next(o for o in bpy.context.scene.objects if o.type == "MESH")
for o in bpy.context.scene.objects: o.select_set(False)
mw = m.matrix_world.copy(); m.parent = None; m.matrix_world = mw
bpy.context.view_layer.objects.active = m; m.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
V = np.array([v.co[:] for v in m.data.vertices])
# eixo longo = maior extensão; os dois eixos transversais
ext = V.max(0) - V.min(0); eL = int(np.argmax(ext)); tr = [i for i in range(3) if i != eL]
L = V[:, eL]; t = (L - L.min()) / (L.max() - L.min())
# a cabeça fica do lado mais largo
larg = lambda sel: np.abs(V[sel][:, tr] - V[sel][:, tr].mean(0)).mean()
cab_alto = larg(t > 0.8) > larg(t < 0.2)
tc = t if cab_alto else 1.0 - t
cab = tc > 0.72                      # região dos dentes (acima da guarda dourada)
H = V[cab]
eixo_plano = tr[int(np.argmax(H[:, tr].max(0) - H[:, tr].min(0)))]   # eixo em que os três dentes se espalham
eixo_esp = [i for i in tr if i != eixo_plano][0]                       # espessura dos dentes
c0 = V[~cab][:, tr].mean(0)          # centro do cabo
idx = np.where(cab)[0]
bins = np.linspace(0.72, 1.0, 29)
for b0, b1 in zip(bins[:-1], bins[1:]):
    s = idx[(tc[idx] >= b0) & (tc[idx] < b1 + 1e-9)]
    if len(s) < 6: continue
    x = V[s, eixo_plano]
    # 3 grupos (dentes) por k-médias 1D; se a fatia é estreita (base da cabeça), um grupo só
    if x.max() - x.min() < 0.25 * (H[:, eixo_plano].max() - H[:, eixo_plano].min()):
        cent = np.array([x.mean()]); lab = np.zeros(len(x), int)
    else:
        cent = np.percentile(x, [10, 50, 90]).astype(float)
        for _ in range(12):
            lab = np.argmin(np.abs(x[:, None] - cent[None, :]), 1)
            cent = np.array([x[lab == k].mean() if (lab == k).any() else cent[k] for k in range(3)])
    V[s, eixo_plano] = cent[lab] + (x - cent[lab]) * afinar
    V[s, eixo_esp] = c0[tr.index(eixo_esp)] + (V[s, eixo_esp] - c0[tr.index(eixo_esp)]) * afinar
for i, v in enumerate(m.data.vertices): v.co = V[i]
# giro em torno do cabo (dados da malha: o render ignora a transformação do objeto)
ax = "XYZ"[eL]
m.data.transform(Matrix.Rotation(math.radians(giro), 4, ax))
# brilho do cristal: textura (ciano saturado e claro) e emissão
for mat in m.data.materials:
    if not mat or not mat.use_nodes: continue
    for n in mat.node_tree.nodes:
        if n.type == "BSDF_PRINCIPLED":
            if "Emission Strength" in n.inputs: n.inputs["Emission Strength"].default_value *= brilho
        if n.type == "TEX_IMAGE" and n.image:
            img = n.image; w, h = img.size
            px = np.array(img.pixels[:]).reshape(h, w, 4)
            r, g, b = px[..., 0], px[..., 1], px[..., 2]
            mx = px[..., :3].max(-1); mn = px[..., :3].min(-1); sat = (mx - mn) / np.maximum(mx, 1e-4)
            ciano = (b > r + 0.12) & (g > r + 0.08) & (sat > 0.35) & (mx > 0.45)
            k = np.where(ciano, brilho, 1.0)[..., None]
            cinza = px[..., :3].mean(-1, keepdims=True)
            novo = (px[..., :3] * k) * 0.8 + cinza * k * 0.2
            px[..., :3] = np.where(ciano[..., None], novo, px[..., :3])
            img.pixels[:] = px.ravel()
            img.pack()
            print("textura", img.name, "pixels ciano", int(ciano.sum()), "de", w * h)
bpy.ops.object.select_all(action="DESELECT"); m.select_set(True)
bpy.ops.export_scene.gltf(filepath=sai, export_format="GLB", use_selection=True)
print("TRIDENTE", "eixo longo", "XYZ"[eL], "plano dos dentes", "XYZ"[eixo_plano], "afinar", afinar, "brilho", brilho, "giro", giro)
