"""Grade dourada do portal do Olimpo (arte aprovada: arco s31) — modelo procedural (bpy 5.x) → GLB.
Uso: <python com bpy> portao_olimpo_blender.py <pasta_saida>
Medidas do vão na arte (portal_olimpo_camadas.py): 228 × 518 px → 1 unidade = 100 px da arte: W = 2,28, H = 5,18.
Feita de frente (plano XZ, frente = −Y); pivô no centro da base. A Godot a desenha numa SubViewport frontal e a
recorta pela máscara do vão (portao_olimpo.gd): ao subir, some por trás do arco.
Peças, como na pintura: 8 barras redondas de ouro com ponta de lança em cima e garfo de raio embaixo; duas faixas de
"raios" em zigue-zague (z 2,06 e 3,66) com uma ponta de seta em cada barra; travessa de base. Material só com nome
("Ouro", "OuroEscuro"); a Godot aplica a cor e o brilho."""
import bpy, bmesh, math, sys, os
from mathutils import Vector, Matrix
SAIDA = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else sys.argv[-1]
os.makedirs(SAIDA, exist_ok=True)
MATS = {}
def mat(n):
    if n not in MATS: MATS[n] = bpy.data.materials.new(n)
    return MATS[n]
def limpar():
    for o in list(bpy.data.objects): bpy.data.objects.remove(o, do_unlink=True)
def obj(bm, nome, m):
    me = bpy.data.meshes.new(nome); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(nome, me); bpy.context.collection.objects.link(o); me.materials.append(mat(m))
    for p in me.polygons: p.use_smooth = True
    return o
def cilindro(c, r, alt, m, r2=None, seg=16):
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r if r2 is None else r2, depth=alt)
    bmesh.ops.translate(bm, vec=Vector(c), verts=bm.verts); return obj(bm, "c", m)
def caixa(c, s, m, rot=0.0):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts: v.co = Vector((v.co.x * s[0], v.co.y * s[1], v.co.z * s[2]))
    bmesh.ops.transform(bm, matrix=Matrix.Rotation(rot, 4, 'Y'), verts=bm.verts)
    bmesh.ops.translate(bm, vec=Vector(c), verts=bm.verts); return obj(bm, "b", m)
def lanca(x, z, alt, larg, m, para_baixo=False):
    """Ponta achatada em losango (lâmina) — lê de frente como a ponta de seta da pintura."""
    bm = bmesh.new(); s = -1 if para_baixo else 1
    pts = [(0, 0), (larg / 2, alt * 0.35), (0, alt), (-larg / 2, alt * 0.35)]
    vs_f = [bm.verts.new((x + px, -0.025, z + s * pz)) for px, pz in pts]
    vs_t = [bm.verts.new((x + px, 0.025, z + s * pz)) for px, pz in pts]
    bm.faces.new(vs_f); bm.faces.new(list(reversed(vs_t)))
    for i in range(4):
        j = (i + 1) % 4; bm.faces.new([vs_f[i], vs_f[j], vs_t[j], vs_t[i]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); return obj(bm, "l", m)
def juntar(objs, nome):
    for o in bpy.context.selected_objects: o.select_set(False)
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.join(); objs[0].name = nome; return objs[0]
def grade_olimpo():
    limpar()
    W, H, n = 2.28, 5.18, 8
    o = []
    xs = [-W / 2 + W * (0.06 + 0.88 * i / (n - 1)) for i in range(n)]
    for x in xs:
        o.append(cilindro((x, 0, 0.35 + (H - 0.35) / 2), 0.045, H - 0.35, "Ouro"))         # barra
        o.append(cilindro((x, 0, 0.36), 0.07, 0.07, "OuroEscuro"))                         # colar de baixo
        o.append(lanca(x, 0.33, 0.33, 0.17, "Ouro", para_baixo=True))                      # garfo/ponta de baixo
        for s in (-1, 1):   # dentes laterais do garfo (raio que se abre)
            o.append(caixa((x + s * 0.07, 0, 0.2), (0.035, 0.04, 0.26), "Ouro", rot=s * 0.45))
    for zf in (2.06, 3.66):   # faixas de raios: zigue-zague entre as barras + ponta de seta sobre cada barra
        for i in range(n - 1):
            xa, xb = xs[i], xs[i + 1]; xm = (xa + xb) / 2
            for xx0, xx1, z0, z1 in ((xa, xm, zf - 0.12, zf + 0.12), (xm, xb, zf + 0.12, zf - 0.12)):
                cx, cz = (xx0 + xx1) / 2, (z0 + z1) / 2; comp = math.hypot(xx1 - xx0, z1 - z0); ang = math.atan2(z1 - z0, xx1 - xx0)
                o.append(caixa((cx, -0.02, cz), (comp + 0.03, 0.05, 0.055), "Ouro", rot=-ang))
        for x in xs: o.append(lanca(x, zf + 0.06, 0.3, 0.2, "Ouro"))
    o.append(caixa((0, 0.0, 0.48), (W + 0.04, 0.07, 0.07), "OuroEscuro"))                   # travessa de base
    o.append(caixa((0, 0.02, H - 0.25), (W + 0.04, 0.06, 0.06), "OuroEscuro"))              # travessa de cima (some no arco)
    juntar(o, "Grade")
    for ob in bpy.context.selected_objects: ob.select_set(False)
    bpy.ops.export_scene.gltf(filepath=os.path.join(SAIDA, "grade_olimpo.glb"), export_format='GLB', export_apply=True, export_yup=True, export_materials='EXPORT')
    print("exportado grade_olimpo.glb", [ob.name for ob in bpy.data.objects])
grade_olimpo()
