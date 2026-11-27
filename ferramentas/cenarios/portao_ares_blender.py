"""Portão de Ares e parede da antecâmara — modelos procedurais (bpy 5.x), exportados em GLB com as peças separadas.

Uso: <python com bpy> portao_ares_blender.py <pasta_saida>
Saídas: portao_ares.glb (Estrutura, Interior, Grade, Trava_E, Trava_D, Tambor_E, Tambor_D)
        antecamara_parede.glb (Parede, Interior, Grade, Engrenagem, Polia_A, Polia_B)
Escala: metros. Frente do modelo = −Y no Blender (= +Z na Godot). Chão em z = 0.
Materiais só com nome (Pedra, Ferro, Bronze, Interior, Fresta): a Godot aplica texturas e cores (portao_ares_3d.gd).
"""
import bpy, bmesh, math, random, sys, os
from mathutils import Vector, Matrix

SAIDA = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else sys.argv[-1]
os.makedirs(SAIDA, exist_ok=True)
MATS = {}


def mat(nome):
    if nome not in MATS:
        m = bpy.data.materials.new(nome); MATS[nome] = m
    return MATS[nome]


def limpar():
    for o in list(bpy.data.objects): bpy.data.objects.remove(o, do_unlink=True)
    for me in list(bpy.data.meshes): bpy.data.meshes.remove(me)


def caixa(c, s, m, bevel=0.0, nome="b"):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts: v.co = Vector((v.co.x * s[0], v.co.y * s[1], v.co.z * s[2])) + Vector(c)
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2, affect='EDGES', profile=0.5)
    me = bpy.data.meshes.new(nome); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(nome, me); bpy.context.collection.objects.link(o)
    me.materials.append(mat(m)); tingir(o, m); return o


TOM = random.Random(3)


def tingir(o, m):
    """Cor por vértice (variação de tom bloco a bloco; a Godot multiplica pela textura)."""
    me = o.data
    if "Col" not in me.color_attributes: me.color_attributes.new("Col", 'FLOAT_COLOR', 'POINT')
    k = TOM.uniform(0.62, 1.08) if m == "Pedra" else 1.0
    q = TOM.uniform(-0.04, 0.04) if m == "Pedra" else 0.0
    for d in me.color_attributes["Col"].data: d.color = (k + q, k, k - q, 1.0)


def cilindro(c, r, prof, m, eixo='Y', seg=24, nome="c", r2=None):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r if r2 is None else r2, depth=prof)
    rot = {'Y': Matrix.Rotation(math.pi / 2, 4, 'X'), 'X': Matrix.Rotation(math.pi / 2, 4, 'Y'), 'Z': Matrix.Identity(4)}[eixo]
    bmesh.ops.transform(bm, matrix=rot, verts=bm.verts)
    bmesh.ops.translate(bm, vec=Vector(c), verts=bm.verts)
    me = bpy.data.meshes.new(nome); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(nome, me); bpy.context.collection.objects.link(o)
    me.materials.append(mat(m)); tingir(o, m); return o


def piramide(c, larg, alt, m, nome="p"):  # ponta da barra (para baixo)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=4, radius1=larg * 0.72, radius2=0.0, depth=alt)
    bmesh.ops.transform(bm, matrix=Matrix.Rotation(math.pi, 4, 'X') @ Matrix.Rotation(math.pi / 4, 4, 'Z'), verts=bm.verts)
    bmesh.ops.translate(bm, vec=Vector(c), verts=bm.verts)
    me = bpy.data.meshes.new(nome); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(nome, me); bpy.context.collection.objects.link(o)
    me.materials.append(mat(m)); tingir(o, m); return o


def prisma(pontos, y0, y1, m, nome="r"):  # polígono no plano XZ extrudado em Y (relevos)
    bm = bmesh.new()
    vs = [bm.verts.new((x, y0, z)) for x, z in pontos]
    f = bm.faces.new(vs)
    ext = bmesh.ops.extrude_face_region(bm, geom=[f])
    for v in [e for e in ext["geom"] if isinstance(e, bmesh.types.BMVert)]: v.co.y = y1
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(nome); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(nome, me); bpy.context.collection.objects.link(o)
    me.materials.append(mat(m)); tingir(o, m); return o


def juntar(objs, nome, origem=(0, 0, 0)):
    for o in bpy.context.selected_objects: o.select_set(False)
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = nome; o.data.name = nome
    # origem (pivô) no ponto pedido
    off = Vector(origem)
    o.data.transform(Matrix.Translation(-off)); o.location = off
    for p in o.data.polygons: p.use_smooth = False
    return o


def blocos_pilar(x0, x1, z0, z1, y_frente, prof, rnd, alt_fiada=0.62):
    """Pilar de pedra em fiadas, com juntas (blocos um pouco menores que a grade) e leve irregularidade."""
    out = []; z = z0; fi = 0
    while z < z1 - 0.05:
        h = min(alt_fiada * rnd.uniform(0.9, 1.1), z1 - z)
        corte = x0 + (x1 - x0) * (0.45 if fi % 2 else 0.6)
        for a, b in ((x0, corte), (corte, x1)):
            sai = rnd.uniform(-0.01, 0.02)
            out.append(caixa(((a + b) / 2, y_frente + prof / 2 - sai, z + h / 2), (b - a - 0.035, prof, h - 0.035), "Pedra", 0.025))
        z += h; fi += 1
    return out


def grade(larg, alt, n_barras, rnd, nome="Grade"):
    """Grade levadiça: barras quadradas com pontas, faixas de bronze rebitadas e olhais para as correntes.
    Pivô no centro da base (z = 0 = pontas no chão)."""
    o = []
    passo = larg / (n_barras - 1)
    for i in range(n_barras):
        x = -larg / 2 + i * passo
        o.append(caixa((x, 0, 0.18 + (alt - 0.18) / 2), (0.085, 0.085, alt - 0.18), "Ferro", 0.012))
        o.append(piramide((x, 0, 0.18 - 0.09), 0.085, 0.2, "Ferro"))
    for zf in (0.75, 1.65, 2.55, alt - 0.08):
        bronze = zf != alt - 0.08
        o.append(caixa((0, 0, zf), (larg + 0.16, 0.12, 0.13 if bronze else 0.16), "Bronze" if bronze else "Ferro", 0.015))
        if bronze:
            for i in range(n_barras):
                x = -larg / 2 + i * passo
                o.append(cilindro((x, -0.065, zf), 0.022, 0.03, "Bronze", seg=8))
    for sx in (-1, 1):  # olhais na travessa do topo (onde as correntes prendem)
        o.append(cilindro((sx * (larg / 2 - 0.25), -0.1, alt + 0.02), 0.075, 0.05, "Ferro", seg=16))
    return juntar(o, nome)


def emblema(cx, cz, y, r):
    """Emblema de Ares em relevo: medalhão de bronze com elmo coríntio de perfil e lança atrás."""
    o = [cilindro((cx, y - 0.04, cz), r, 0.08, "Bronze", seg=40),
         cilindro((cx, y - 0.085, cz), r * 0.86, 0.02, "Bronze", seg=40, r2=r * 0.86)]
    s = r * 0.62
    # lança diagonal (haste + ponta)
    a = math.radians(-35)
    d = Vector((math.cos(a), 0, math.sin(a)))
    haste = [(cx + (-1.35 * s) * d.x - 0.03 * d.z, cz + (-1.35 * s) * d.z + 0.03 * d.x), (cx + 1.0 * s * d.x - 0.03 * d.z, cz + 1.0 * s * d.z + 0.03 * d.x),
             (cx + 1.0 * s * d.x + 0.03 * d.z, cz + 1.0 * s * d.z - 0.03 * d.x), (cx + (-1.35 * s) * d.x + 0.03 * d.z, cz + (-1.35 * s) * d.z - 0.03 * d.x)]
    o.append(prisma(haste[::-1], y - 0.095, y - 0.13, "Bronze"))
    p = Vector((cx, 0, cz)) + d * 1.0 * s
    ponta = [(p.x - 0.07 * d.z, p.z + 0.07 * d.x), (p.x + 0.32 * s * d.x, p.z + 0.32 * s * d.z), (p.x + 0.07 * d.z, p.z - 0.07 * d.x)]
    o.append(prisma(ponta[::-1], y - 0.095, y - 0.13, "Bronze"))
    # elmo de perfil (olhando para a esquerda), com crista
    el = [(-0.55, -0.55), (-0.62, -0.1), (-0.5, 0.3), (-0.2, 0.55), (0.25, 0.55), (0.5, 0.3), (0.58, -0.1), (0.5, -0.6),
          (0.15, -0.62), (0.12, -0.25), (-0.12, -0.25), (-0.2, -0.05), (-0.38, -0.05), (-0.32, -0.55)]
    o.append(prisma([(cx + x * s, cz + z * s) for x, z in el][::-1], y - 0.095, y - 0.2, "Bronze"))
    crista = [(-0.45, 0.45), (-0.2, 0.92), (0.35, 1.0), (0.75, 0.7), (0.6, 0.35), (0.2, 0.62)]
    o.append(prisma([(cx + x * s, cz + z * s) for x, z in crista][::-1], y - 0.095, y - 0.19, "Ferro"))
    return o


def portao():
    limpar(); rnd = random.Random(7)
    L, H = 2.0, 3.3            # vão
    PIL = 0.8                  # largura de cada pilar
    TOPO = 6.4                 # altura total da estrutura
    est = []
    # pilares e lintel
    est += blocos_pilar(-L / 2 - PIL, -L / 2, 0, TOPO - 0.9, -0.55, 1.2, rnd)
    est += blocos_pilar(L / 2, L / 2 + PIL, 0, TOPO - 0.9, -0.55, 1.2, rnd)
    for i, (a, b) in enumerate(((-L / 2 - 0.25, -0.35), (-0.35, 0.35), (0.35, L / 2 + 0.25))):  # lintel em 3 aduelas
        est.append(caixa(((a + b) / 2, -0.62, H + 0.48), (b - a - 0.03, 1.3, 0.95), "Pedra", 0.03))
    est += blocos_pilar(-L / 2, L / 2, H + 0.95, TOPO - 0.9, -0.5, 1.1, rnd, 0.68)   # parede acima do lintel
    # arco de descarga em aduelas sobre o lintel (tímpano recuado com o emblema)
    cx, cz, R = 0.0, H + 0.95, 1.32
    est.append(caixa((0, -1.12, cz + 0.6), (2 * R - 0.5, 0.06, 1.2), "Interior"))
    n_ad = 9
    for i in range(n_ad):
        a0 = math.pi * (i + 0.5) / n_ad
        chave = i == n_ad // 2
        d = caixa((0, 0, 0), (0.5 if not chave else 0.62, 1.3, 2 * R * math.sin(math.pi / (2 * n_ad)) * 1.02 - 0.04), "Pedra", 0.03)
        d.rotation_euler = (0, -(a0), 0)
        d.location = (cx + math.cos(a0) * (R + 0.02), -0.66 - (0.06 if chave else 0.0), cz + math.sin(a0) * (R + 0.02))
        bpy.context.view_layer.update(); d.data.transform(d.matrix_world); d.matrix_world = Matrix.Identity(4)
        est.append(d)
    # cornija e ameias
    est.append(caixa((0, -0.68, TOPO - 0.82), (L + 2 * PIL + 0.3, 1.45, 0.18), "Pedra", 0.03))
    for i in range(5):
        x = -L / 2 - PIL + 0.3 + i * (L + 2 * PIL - 0.6) / 4
        est.append(caixa((x, -0.6, TOPO - 0.45), (0.55, 1.2, 0.6), "Pedra", 0.03))
    # mísulas e eixos dos tambores
    for sx in (-1, 1):  # mísulas que avançam da parede e seguram os eixos dos tambores
        est.append(caixa((sx * (L / 2 + 0.3), -1.5, 5.62), (0.55, 0.75, 0.2), "Pedra", 0.02))
        est.append(caixa((sx * (L / 2 + 0.3), -1.78, 5.95), (0.62, 0.08, 0.08), "Ferro", 0.01))
    # trilhos de ferro dos dois lados do vão (a grade corre dentro deles)
    for sx in (-1, 1):
        est.append(caixa((sx * (L / 2 + 0.03), -1.4, 2.85), (0.13, 0.22, 5.7), "Ferro", 0.012))
        for zf in (0.5, 1.5, 2.5, 3.5, 4.5, 5.4):
            est.append(cilindro((sx * (L / 2 + 0.03), -1.53, zf), 0.028, 0.04, "Bronze", seg=8))
    # faixa de bronze no lintel + emblema na pedra-chave
    est.append(caixa((0, -1.28, H + 0.08), (L + 0.6, 0.05, 0.1), "Bronze", 0.01))
    est += emblema(0, H + 0.95 + 0.62, -1.18, 0.5)
    # soleira
    est.append(caixa((0, -0.55, 0.04), (L + 0.2, 1.2, 0.08), "Pedra", 0.02))
    juntar(est, "Estrutura")
    # interior (túnel escuro) e a fresta de luz da antecâmara ao fundo
    inte = [caixa((-L / 2 - 0.05, 0.6, H / 2), (0.1, 1.6, H), "Interior"), caixa((L / 2 + 0.05, 0.6, H / 2), (0.1, 1.6, H), "Interior"),
            caixa((0, 0.6, H + 0.05), (L + 0.2, 1.6, 0.1), "Interior"), caixa((0, 0.6, 0.0), (L + 0.2, 1.6, 0.02), "Interior")]
    juntar(inte, "Interior")
    luz = caixa((0, 1.35, H / 2), (L, 0.02, H), "Fresta"); luz.name = "Fresta"
    # grade (pivô no centro da base)
    g = grade(L - 0.05, H + 0.15, 8, rnd); g.location = (0, -1.42, 0)
    # travas: ferrolhos de bronze que entram na grade pelos lados
    for sx, nome in ((-1, "Trava_E"), (1, "Trava_D")):
        t = [caixa((sx * (L / 2 + 0.02), -1.6, 0.95), (0.42, 0.14, 0.16), "Bronze", 0.02),
             caixa((sx * (L / 2 + 0.26), -1.62, 0.95), (0.08, 0.2, 0.32), "Ferro", 0.01)]
        juntar(t, nome, (sx * (L / 2 + 0.02), -1.6, 0.95))
    # tambores do guincho (giram quando a corrente enrola)
    for sx, nome in ((-1, "Tambor_E"), (1, "Tambor_D")):
        c = (sx * (L / 2 + 0.3), -1.78, 5.95)
        t = [cilindro(c, 0.2, 0.5, "Bronze", eixo='X', seg=20),
             cilindro((c[0] - 0.28, c[1], c[2]), 0.27, 0.06, "Ferro", eixo='X', seg=20),
             cilindro((c[0] + 0.28, c[1], c[2]), 0.27, 0.06, "Ferro", eixo='X', seg=20)]
        for k in range(6):  # raios para o giro aparecer
            a = k * math.pi / 3
            t.append(caixa((c[0] + sx * 0.32, c[1] + 0.22 * math.cos(a), c[2] + 0.22 * math.sin(a)), (0.05, 0.06, 0.06), "Ferro"))
        juntar(t, nome, c)
    exportar("portao_ares.glb")


def engrenagem(c, r, dentes, nome):
    """Engrenagem de bronze vista de frente (eixo Y), com dentes, cubo e lança gravada no cubo. Pivô no eixo."""
    o = [cilindro(c, r * 0.86, 0.16, "Bronze", seg=48), cilindro((c[0], c[1] - 0.1, c[2]), r * 0.3, 0.06, "Bronze", seg=24),
         cilindro((c[0], c[1] - 0.14, c[2]), 0.06, 0.04, "Ferro", seg=12)]
    for k in range(dentes):
        a = k * 2 * math.pi / dentes
        d = caixa((0, 0, 0), (0.11, 0.15, 0.16), "Bronze", 0.012)
        d.rotation_euler = (0, -a, 0); d.location = (c[0] + math.cos(a) * r * 0.93, c[1], c[2] + math.sin(a) * r * 0.93)
        bpy.context.view_layer.update(); d.data.transform(d.matrix_world); d.matrix_world = Matrix.Identity(4)
        o.append(d)
    for k in range(4):  # raios vazados
        a = k * math.pi / 2 + math.pi / 4
        rr = caixa((0, 0, 0), (r * 0.45, 0.04, 0.06), "Ferro")
        rr.rotation_euler = (0, -a, 0); rr.location = (c[0] + math.cos(a) * r * 0.55, c[1] - 0.085, c[2] + math.sin(a) * r * 0.55)
        bpy.context.view_layer.update(); rr.data.transform(rr.matrix_world); rr.matrix_world = Matrix.Identity(4)
        o.append(rr)
    lanca = [(-0.02, -0.18), (0.02, -0.18), (0.02, 0.08), (0.06, 0.08), (0.0, 0.2), (-0.06, 0.08), (-0.02, 0.08)]
    o.append(prisma([(c[0] + x * r * 1.2, c[2] + z * r * 1.2) for x, z in lanca][::-1], c[1] - 0.13, c[1] - 0.16, "Ferro"))
    o.append(cilindro((c[0], c[1] + 0.12, c[2]), r * 0.22, 0.12, "Ferro", seg=16))  # tambor da corrente atrás
    return juntar(o, nome, c)


def antecamara():
    """Parede da antecâmara: pano de pedra com seteira (engrenagem dentro), trilhos e grade; polias levam a corrente
    da engrenagem até o alto da grade. Origem = chão no plano do jogo; x = 0 no centro da grade."""
    limpar(); rnd = random.Random(11)
    L, H = 1.9, 3.1
    SET_X = -2.45                     # seteira (mecanismo) à esquerda da grade
    SET_Z = 1.53
    par = []
    # pano de parede: de x −5,0 (cobre a parede pintada do fundo) até depois do vão, até o alto da tela; as fiadas
    # são cortadas em volta do vão e da seteira (o bloco que invade um furo vira dois pedaços)
    x0, x1 = -5.85, L / 2 + 0.85
    furos = [(-L / 2 - 0.02, L / 2 + 0.02, 0.0, H + 0.05), (SET_X - 0.68, SET_X + 0.68, SET_Z - 0.86, SET_Z + 0.86)]
    z = 0.0; fi = 0
    while z < 9.8:
        h = 0.58 * rnd.uniform(0.85, 1.15)
        x = x0 - (0.35 if fi % 2 else 0.0)
        while x < x1:
            w = rnd.uniform(0.7, 1.25); pecas = [(max(x, x0), min(x + w, x1))]
            for fa, fb, fz0, fz1 in furos:
                if z < fz1 and z + h > fz0:
                    novas = []
                    for a, b in pecas:
                        if b <= fa or a >= fb: novas.append((a, b)); continue
                        if a < fa: novas.append((a, fa))
                        if b > fb: novas.append((fb, b))
                    pecas = novas
            for a, b in pecas:
                if b - a > 0.08:
                    par.append(caixa(((a + b) / 2, -0.3 - rnd.uniform(-0.02, 0.03), z + h / 2), (b - a - 0.035, 0.6, h - 0.035), "Pedra", 0.025))
            x += w
        z += h; fi += 1
    # moldura da seteira (vergas chanfradas) e nicho escuro
    par.append(caixa((SET_X, -0.34, SET_Z + 0.94), (1.62, 0.7, 0.22), "Pedra", 0.03))
    par.append(caixa((SET_X, -0.34, SET_Z - 0.94), (1.62, 0.7, 0.22), "Pedra", 0.03))
    for sx in (-1, 1):
        par.append(caixa((SET_X + sx * 0.76, -0.34, SET_Z), (0.18, 0.7, 1.7), "Pedra", 0.03))
    par.append(caixa((SET_X, 0.05, SET_Z), (1.36, 0.1, 1.72), "Interior"))
    # verga do vão
    par.append(caixa((0, -0.36, H + 0.3), (L + 0.6, 0.72, 0.6), "Pedra", 0.03))
    par.append(caixa((0, -0.73, H + 0.05), (L + 0.4, 0.04, 0.08), "Bronze", 0.01))
    # trilhos de ferro (U) dos dois lados do vão, do chão até o alto
    for sx in (-1, 1):
        par.append(caixa((sx * (L / 2 + 0.04), -0.82, 2.85), (0.12, 0.22, 5.7), "Ferro", 0.012))
        par.append(caixa((sx * (L / 2 + 0.1), -0.94, 2.85), (0.05, 0.04, 5.7), "Bronze", 0.006))
        for zf in (0.6, 1.8, 3.0, 4.2, 5.3):
            par.append(cilindro((sx * (L / 2 + 0.04), -0.95, zf), 0.026, 0.04, "Bronze", seg=8))
    # suportes das polias
    for px in (SET_X, 0.0):  # consoles das polias
        par.append(caixa((px, -0.62, 5.95), (0.2, 0.7, 0.2), "Ferro", 0.01))
        par.append(caixa((px, -0.95, 5.78), (0.06, 0.06, 0.36), "Ferro", 0.006))
    juntar(par, "Parede")
    inte = [caixa((-L / 2 - 0.05, 0.5, H / 2), (0.1, 1.2, H), "Interior"), caixa((L / 2 + 0.05, 0.5, H / 2), (0.1, 1.2, H), "Interior"),
            caixa((0, 0.5, H + 0.05), (L + 0.2, 1.2, 0.1), "Interior"), caixa((0, 0.5, 0.0), (L + 0.2, 1.2, 0.02), "Interior")]
    juntar(inte, "Interior")
    luz = caixa((0, 1.15, H / 2), (L, 0.02, H), "Fresta"); luz.name = "Fresta"
    g = grade(L - 0.05, H + 0.15, 7, rnd); g.location = (0, -0.86, 0)
    engrenagem((SET_X, -0.35, SET_Z), 0.6, 18, "Engrenagem")
    for px, nome in ((SET_X, "Polia_A"), (0.0, "Polia_B")):
        c = (px, -0.95, 5.6)
        juntar([cilindro(c, 0.17, 0.1, "Bronze", seg=24), cilindro((c[0], c[1] - 0.06, c[2]), 0.05, 0.04, "Ferro", seg=10)], nome, c)
    exportar("antecamara_parede.glb")


def exportar(nome):
    for o in bpy.context.selected_objects: o.select_set(False)
    bpy.ops.export_scene.gltf(filepath=os.path.join(SAIDA, nome), export_format='GLB', use_selection=False,
                              export_apply=True, export_yup=True, export_materials='EXPORT', export_vertex_color='ACTIVE')
    print("exportado", nome, [o.name for o in bpy.data.objects])


def rebite(c, r):
    """Rebite de cabeça abaulada (meia esfera achatada voltada para a frente): pega luz e aparece na faixa."""
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=14, v_segments=8, radius=r)
    for v in bm.verts: v.co.y = min(v.co.y, 0.0) * 0.75
    bmesh.ops.translate(bm, vec=Vector(c), verts=bm.verts)
    me = bpy.data.meshes.new("rebite"); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("rebite", me); bpy.context.collection.objects.link(o); me.materials.append(mat("Bronze")); tingir(o, "Bronze")
    for p in me.polygons: p.use_smooth = True
    return o


def grade_s41():
    """Grade do cenário final dos Portões (pintura s41): 10 barras quadradas com pontas, três faixas de bronze
    rebitadas nas alturas da pintura e o ferrolho de bronze. Feita de frente (plano XZ); a Godot a desenha numa
    SubViewport frontal e projeta no vão do arco com uma homografia (portao_s41.gd). Pivô no centro da base."""
    limpar(); rnd = random.Random(41)
    W, H = 2.94, 4.6                # plano do vão: u 0..1 = x −W/2..W/2 · v 0..1 = z 0..H (v = 1 ↔ 420 px no batente esquerdo)
    o = []
    n = 10
    for i in range(n):
        x = -W / 2 + W * (0.035 + 0.93 * i / (n - 1))
        o.append(cilindro((x, 0, 0.3 + (H + 3.0 - 0.3) / 2), 0.085, H + 3.0 - 0.3, "Ferro", eixo='Z', seg=16))   # barra redonda (como na pintura)
        o.append(cilindro((x, 0, 0.33), 0.115, 0.09, "Ferro", eixo='Z', seg=16))          # colar da ponta
        o.append(cilindro((x, 0, 0.15), 0.002, 0.3, "Ferro", eixo='Z', seg=12, r2=0.1))   # ponta (cone para baixo)
    for zf in (0.77, 1.48, 3.04):   # faixas de bronze com rebites entre as barras e sobre elas
        o.append(caixa((0, -0.1, zf), (W + 0.1, 0.12, 0.2), "Bronze", 0.03))
        for i in range(n - 1):   # um rebite entre cada par de barras, como na pintura
            x = -W / 2 + W * (0.035 + 0.93 * (i + 0.5) / (n - 1))
            o.append(rebite((x, -0.16, zf), 0.075))
    for zf in (4.1, 5.2, 6.3):      # travessas de cima (só aparecem quando a grade sobe atrás do arco)
        o.append(caixa((0, 0.02, zf), (W + 0.1, 0.1, 0.13), "Ferro", 0.015))
    juntar(o, "Grade")
    ZT = 2.25                       # ferrolho a meia altura (visível acima do herói): barra que entra no batente esquerdo
    t = [caixa((-W / 2 + 0.75, -0.24, ZT), (1.7, 0.14, 0.17), "Bronze", 0.025),
         caixa((-W / 2 + 1.55, -0.3, ZT), (0.12, 0.08, 0.42), "Bronze", 0.015),
         cilindro((-W / 2 + 1.62, -0.36, ZT + 0.1), 0.06, 0.1, "Ferro", eixo='Y', seg=12)]
    juntar(t, "Trava", (-W / 2 + 0.75, -0.24, ZT))
    exportar("grade_s41.glb")


portao()
antecamara()
grade_s41()
