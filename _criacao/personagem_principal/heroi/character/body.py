"""Malha base (blockout) do herói: esqueleto de arestas + Skin Modifier.

Só o lado +X é modelado; x = 0 é o eixo central (coluna e cabeça).
Frente do personagem = -Y. Pose em T, que facilita o rig depois.
Pilha de modificadores: Mirror -> Skin -> Subdivision.
"""
import bpy
import bmesh

from heroi.config import HeroConfig as C

CADEIAS = [
    # coluna e cabeça (eixo central)
    ["pelve", "cintura", "peito", "peito_alto", "pescoco",
     "queixo", "cabeca_meio", "topo_cabeca"],
    # perna
    ["pelve", "quadril", "coxa", "joelho", "panturrilha", "tornozelo", "ponta_pe"],
    # braço
    ["peito_alto", "ombro", "biceps", "cotovelo", "antebraco", "pulso", "mao"],
]
ARESTAS = [(a, b) for cadeia in CADEIAS for a, b in zip(cadeia, cadeia[1:])]


def pontos():
    """nome -> ((x, y, z), (raio_x, raio_y)).

    O Skin Modifier fecha as pontas de forma achatada exatamente no vértice,
    então as extremidades (topo da cabeça, pés, mãos) ficam no limite real
    do corpo e com raio pequeno, para arredondar.
    """
    h = C.HEIGHT
    cabeca = h / C.HEADS_TALL
    queixo = h - cabeca
    pescoco = queixo - 0.04
    ombro_z = pescoco - 0.07
    quadril = C.LEG_LENGTH
    perna_x = C.HIP_WIDTH / 2 * 0.55
    ombro_x = C.SHOULDER_WIDTH / 2 - 0.06   # desconta o raio do ombro
    braco = C.ARM_LENGTH
    r_cab = cabeca * 0.40

    def b(t):   # posição ao longo do braço (0 = ombro, 1 = ponta da mão)
        return ombro_x + braco * t

    return {
        # eixo central
        "pelve":       ((0.0, 0.0, quadril),                    (0.16, 0.10)),
        "cintura":     ((0.0, 0.0, quadril + 0.20),             (0.14, 0.095)),
        "peito":       ((0.0, -0.01, ombro_z - 0.17),           (0.19, 0.115)),
        "peito_alto":  ((0.0, 0.0, ombro_z - 0.02),             (0.17, 0.10)),
        "pescoco":     ((0.0, 0.0, pescoco),                    (0.055, 0.055)),
        "queixo":      ((0.0, -0.015, queixo + cabeca * 0.12),  (r_cab * 0.70, r_cab * 0.80)),
        "cabeca_meio": ((0.0, 0.0, queixo + cabeca * 0.50),     (r_cab * 0.85, r_cab)),
        "topo_cabeca": ((0.0, 0.01, h - 0.01),                  (r_cab * 0.45, r_cab * 0.50)),
        # perna
        "quadril":     ((perna_x, 0.0, quadril - 0.06),         (0.09, 0.09)),
        "coxa":        ((perna_x, 0.0, quadril * 0.75),         (0.09, 0.09)),
        "joelho":      ((perna_x, 0.0, quadril * 0.52),         (0.055, 0.055)),
        "panturrilha": ((perna_x, 0.01, quadril * 0.36),        (0.055, 0.06)),
        "tornozelo":   ((perna_x, 0.02, 0.07),                  (0.035, 0.035)),
        "ponta_pe":    ((perna_x, -0.15, 0.025),                (0.04, 0.025)),
        # braço (T-pose)
        "ombro":       ((b(0.0), 0.0, ombro_z),                 (0.065, 0.065)),
        "biceps":      ((b(0.20), 0.0, ombro_z),                (0.055, 0.055)),
        "cotovelo":    ((b(0.42), 0.0, ombro_z),                (0.04, 0.04)),
        "antebraco":   ((b(0.58), 0.0, ombro_z),                (0.042, 0.038)),
        "pulso":       ((b(0.78), 0.0, ombro_z),                (0.03, 0.025)),
        "mao":         ((b(0.97), 0.0, ombro_z),                (0.035, 0.015)),
    }


def _add_modifiers(obj):
    mirror = obj.modifiers.new("Mirror", 'MIRROR')
    mirror.use_axis = (True, False, False)
    mirror.use_clip = True
    mirror.use_mirror_merge = True
    mirror.merge_threshold = 0.001

    skin = obj.modifiers.new("Skin", 'SKIN')
    skin.use_smooth_shade = True

    subsurf = obj.modifiers.new("Subdivision", 'SUBSURF')
    subsurf.levels = 1
    subsurf.render_levels = 2


def create_body(collection=None):
    mesh = bpy.data.meshes.new("HeroBody")
    obj = bpy.data.objects.new("HeroBody", mesh)
    (collection or bpy.context.scene.collection).objects.link(obj)

    bm = bmesh.new()
    skin = bm.verts.layers.skin.verify()

    verts = {}
    for nome, (co, raio) in pontos().items():
        v = bm.verts.new(co)
        v[skin].radius = raio
        verts[nome] = v
    verts["pelve"][skin].use_root = True

    for a, b in ARESTAS:
        bm.edges.new((verts[a], verts[b]))

    bm.to_mesh(mesh)
    bm.free()

    _add_modifiers(obj)
    return obj
