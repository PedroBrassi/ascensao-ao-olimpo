"""Poses próprias de Poseidon (onda: ergue o tridente e crava no chão; tridente: estocada horizontal curta). Derivado de poses_hades.py.
Poses próprias de Ares (executado por render_sprites.py --poses): guarda, bloqueio, preparo, estocada, recupera.
O personagem olha para +X (direita na tela), câmera em -Y. Braços por IK (alvos em coordenadas do mundo),
tronco e pernas por rotações no espaço do mundo aplicadas por cima da pose 'idle'.
Cada ação nova é uma cópia da 'idle' (que fica parada no último quadro) com as chaves de IK/rotação em
uma faixa própria da linha do tempo. O deslocamento horizontal fica com o jogo (a câmera segue o quadril)."""
import bpy, math, os
DEPURAR = os.environ.get('DEPURAR') == '1'
from mathutils import Vector, Matrix, Quaternion

base = bpy.data.actions['idle']
arm.animation_data_create(); arm.animation_data.action = base
if base.slots: arm.animation_data.action_slot = base.slots[0]
sc.frame_set(0); bpy.context.view_layer.update()

def P(n): return pbs[n]
def mundo(n): return arm.matrix_world @ P(n).head

def alvo(nome):
    e = bpy.data.objects.new(nome, None); sc.collection.objects.link(e); return e

ik = {}
for lado in ('Right', 'Left'):
    t = alvo(f'ik_{lado}'); pol = alvo(f'polo_{lado}')
    c = P(f'{lado}ForeArm').constraints.new('IK'); c.target = t; c.chain_count = 2
    c.pole_target = pol; c.pole_angle = math.radians(-90); c.use_tail = True
    ik[lado] = (t, pol, c)

H = mundo('Hips'); OMB_D = mundo('RightArm'); OMB_E = mundo('LeftArm')
# poses-chave: (alvo mão direita/lança, alvo mão esquerda/escudo, inclinação do tronco (+ = frente, graus),
#               perna de trás (graus, + = mais para trás), cotovelos)
def V(x, z, y): return Vector((H.x + x, y, z))
POSES = {
    'guarda':        dict(d=V(0.12, 0.50, -0.15), e=V(0.06, 0.40, 0.14), tronco=3,  perna=6,  lanca=62),
    'guarda2':       dict(d=V(0.12, 0.51, -0.15), e=V(0.06, 0.41, 0.14), tronco=4,  perna=6,  lanca=60),
    # onda: firma os pés (base larga), ergue o tridente acima da cabeça com as duas mãos e crava no chão à frente
    'onda_meio':     dict(d=V(0.06, 0.70, -0.13), e=V(0.04, 0.62, 0.11), tronco=-3, perna=12, lanca=88),
    'onda_prep':     dict(d=V(0.02, 0.86, -0.12), e=V(0.00, 0.78, 0.10), tronco=-9, perna=18, lanca=100),
    'onda_g1':       dict(d=V(0.16, 0.66, -0.12), e=V(0.10, 0.60, 0.10), tronco=10, perna=18, lanca=20),
    'onda_golpe':    dict(d=V(0.24, 0.42, -0.10), e=V(0.16, 0.48, 0.10), tronco=30, perna=20, lanca=-68),
    'onda_rec1':     dict(d=V(0.20, 0.36, -0.12), e=V(0.10, 0.40, 0.12), tronco=34, perna=14, lanca=-60),
    'onda_recupera': dict(d=V(0.12, 0.38, -0.14), e=V(0.02, 0.40, 0.13), tronco=22, perna=10, lanca=-25),
    # tridente: recua o braço com as pontas apontadas para a frente e estoca na horizontal
    'tri_prep':      dict(d=V(-0.10, 0.56, -0.14), e=V(0.04, 0.54, 0.11), tronco=-5, perna=12, lanca=4),
    'tri_meio':      dict(d=V(0.14, 0.56, -0.12), e=V(0.10, 0.54, 0.11), tronco=8,  perna=15, lanca=2),
    'tri_golpe':     dict(d=V(0.32, 0.55, -0.10), e=V(0.18, 0.53, 0.11), tronco=18, perna=18, lanca=0),
    'tri_recupera':  dict(d=V(0.18, 0.40, -0.13), e=V(0.06, 0.42, 0.12), tronco=16, perna=10, lanca=-22),
}

def girar(nome, eixo, graus):
    """Gira o osso em torno do próprio início, com eixo no espaço do mundo."""
    pb = P(nome); R = (arm.matrix_world.inverted().to_3x3() @ Matrix.Rotation(math.radians(graus), 3, eixo)).normalized()
    Rarm = arm.matrix_world.to_3x3().inverted() @ Matrix.Rotation(math.radians(graus), 3, eixo) @ arm.matrix_world.to_3x3()
    h = pb.head.copy()
    pb.matrix = Matrix.Translation(h) @ Rarm.to_4x4() @ Matrix.Translation(-h) @ pb.matrix

def aplicar(pose, fr, act):
    sc.frame_set(0); bpy.context.view_layer.update()  # volta à pose base
    for b in ('Spine', 'Spine1', 'LeftUpLeg', 'RightUpLeg', 'RightHand'):
        P(b).rotation_quaternion = base_rot[b]
    bpy.context.view_layer.update()
    k = POSES[pose]
    girar('Spine', Vector((0, 1, 0)), k['tronco'] * 0.6); bpy.context.view_layer.update()
    girar('Spine1', Vector((0, 1, 0)), k['tronco'] * 0.4); bpy.context.view_layer.update()
    girar('RightUpLeg', Vector((0, 1, 0)), -k['perna']); bpy.context.view_layer.update()   # perna de trás
    girar('LeftUpLeg', Vector((0, 1, 0)), k['perna'] * 0.5); bpy.context.view_layer.update()
    for b in ('Spine', 'Spine1', 'LeftUpLeg', 'RightUpLeg'):
        P(b).keyframe_insert('rotation_quaternion', frame=fr)
    for lado, ch in (('Right', 'd'), ('Left', 'e')):
        t, pol, c = ik[lado]
        t.location = k[ch]; t.keyframe_insert('location', frame=fr)
        pol.location = k[ch] + Vector((-0.25, -0.05 if lado == 'Right' else 0.05, -0.25)); pol.keyframe_insert('location', frame=fr)
    # orienta a lança: gira a mão até a ponta apontar no ângulo pedido (graus acima da horizontal, para a frente)
    bpy.context.view_layer.update()
    lanca = ARMAS[0]['obj']
    atual = ((lanca.matrix_world @ PONTA) - (arm.matrix_world @ P('RightHand').head)).normalized()
    desejada = Vector((math.cos(math.radians(k['lanca'])), 0.0, math.sin(math.radians(k['lanca'])))).normalized()
    q = atual.rotation_difference(desejada)
    pb = P('RightHand'); Rarm = arm.matrix_world.to_3x3().inverted() @ q.to_matrix() @ arm.matrix_world.to_3x3()
    h = pb.head.copy(); pb.matrix = Matrix.Translation(h) @ Rarm.to_4x4() @ Matrix.Translation(-h) @ pb.matrix
    bpy.context.view_layer.update()
    if os.environ.get('DENTES_FRENTE') == '1': _dentes_para_camera(pb)   # tridente da reforma: os três dentes de frente
    pb.keyframe_insert('rotation_quaternion', frame=fr)
    if DEPURAR: print('  pose', pose, fr, 'lanca antes', tuple(round(v, 2) for v in atual), 'depois', tuple(round(v, 2) for v in ((lanca.matrix_world @ PONTA) - (arm.matrix_world @ P('RightHand').head)).normalized()))

def _dentes_para_camera(pb):
    """Gira a mão em torno do cabo até o plano dos dentes ficar de frente para a câmera (normal paralela a Y).
    O plano dos dentes é medido uma vez na malha (eixo transversal em que a cabeça mais se espalha)."""
    global _PLANO_LOCAL
    lanca = ARMAS[0]['obj']
    if _PLANO_LOCAL is None:
        import numpy as np
        V = np.array([v.co[:] for v in lanca.data.vertices]); pt = np.array(PONTA[:])
        ax = pt / np.linalg.norm(pt)                       # malha com origem na empunhadura: eixo até a ponta
        tt = V @ ax; cab = V[tt > tt.max() - 0.22 * (tt.max() - tt.min())]
        R = cab - np.outer(cab @ ax, ax); R -= R.mean(0)
        w, U = np.linalg.eigh(np.cov(R.T)); _PLANO_LOCAL = Vector(U[:, int(os.environ.get("DENTES_EIXO", "-2"))].tolist())
    eixo = ((lanca.matrix_world @ PONTA) - (lanca.matrix_world @ Vector((0, 0, 0)))).normalized()
    plano = (lanca.matrix_world.to_3x3() @ _PLANO_LOCAL).normalized()
    normal = eixo.cross(plano).normalized()
    alvo = Vector((0, 1, 0)); alvo = (alvo - eixo * alvo.dot(eixo)).normalized()
    nproj = (normal - eixo * normal.dot(eixo)).normalized()
    if nproj.dot(alvo) < 0: nproj = -nproj
    ang = nproj.angle(alvo)
    if eixo.dot(nproj.cross(alvo)) < 0: ang = -ang
    q = Quaternion(eixo, ang)
    Rarm = arm.matrix_world.to_3x3().inverted() @ q.to_matrix() @ arm.matrix_world.to_3x3()
    h = pb.head.copy(); pb.matrix = Matrix.Translation(h) @ Rarm.to_4x4() @ Matrix.Translation(-h) @ pb.matrix
    bpy.context.view_layer.update()
_PLANO_LOCAL = None

# ponta da arma = vértice mais longe da mão na pose base (cabeça do machado)
_m = ARMAS[0]['obj']; _h = arm.matrix_world @ P('RightHand').head
PONTA = max((v.co for v in _m.data.vertices), key=lambda c: ((_m.matrix_world @ c) - _h).length).copy()
base_rot = {b: P(b).rotation_quaternion.copy() for b in ('Spine', 'Spine1', 'LeftUpLeg', 'RightUpLeg', 'RightHand')}

SEQ = {  # ação: [(quadro relativo, pose)]
    'guarda':            [(0, 'guarda'), (6, 'guarda2'), (12, 'guarda')],
    'onda_preparo':      [(0, 'guarda'), (4, 'onda_meio'), (9, 'onda_prep'), (13, 'onda_prep')],
    'onda_golpe':        [(0, 'onda_golpe'), (3, 'onda_golpe')],   # 1º quadro já com o tridente cravado (o jogo desenha o rastro da descida): toque = som = nascimento da onda
    'onda_recupera':     [(0, 'onda_golpe'), (4, 'onda_rec1'), (10, 'onda_recupera'), (14, 'onda_recupera')],
    'tridente_preparo':  [(0, 'guarda'), (4, 'tri_prep'), (7, 'tri_prep')],
    'tridente_golpe':    [(0, 'tri_meio'), (1, 'tri_golpe'), (4, 'tri_golpe')],
    'tridente_recupera': [(0, 'tri_golpe'), (5, 'tri_recupera'), (12, 'tri_recupera')],
}
inicio = 1000
for nome, chaves in SEQ.items():
    act = base.copy(); act.name = nome
    arm.animation_data.action = act
    if act.slots: arm.animation_data.action_slot = act.slots[0]
    for rel, pose in chaves: aplicar(pose, inicio + rel, act)
    act.use_frame_range = True; act.frame_start = inicio; act.frame_end = inicio + chaves[-1][0] + 1
    inicio += 100
print('POSES prontas:', list(SEQ))
if DEPURAR:
    for nome, f in (('onda_golpe', 1202),):
        arm.animation_data.action = bpy.data.actions[nome]
        if bpy.data.actions[nome].slots: arm.animation_data.action_slot = bpy.data.actions[nome].slots[0]
        sc.frame_set(f); bpy.context.view_layer.update()
        print('  avaliado', nome, f)
