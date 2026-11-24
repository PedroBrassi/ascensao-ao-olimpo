"""Poses próprias de Zeus (raio: ergue o cajado e aponta para o alvo; fúria na meia vida). Derivado de poses_hades.py.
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
    'guarda':        dict(d=V(0.12, 0.50, -0.15), e=V(0.05, 0.40, 0.14), tronco=2,  perna=6,  lanca=78),
    'guarda2':       dict(d=V(0.12, 0.51, -0.15), e=V(0.05, 0.41, 0.14), tronco=3,  perna=6,  lanca=76),
    # raio: firma os pés, ergue o cajado bem acima da cabeça (ponta para o céu) e aponta para o alvo no golpe
    'raio_meio':     dict(d=V(0.08, 0.70, -0.13), e=V(0.10, 0.52, 0.12), tronco=-4, perna=10, lanca=86),
    'raio_prep':     dict(d=V(0.03, 0.90, -0.12), e=V(0.16, 0.60, 0.13), tronco=-11, perna=15, lanca=92),
    'raio_golpe':    dict(d=V(0.30, 0.66, -0.11), e=V(-0.04, 0.48, 0.13), tronco=16, perna=18, lanca=-12),
    'raio_rec1':     dict(d=V(0.24, 0.46, -0.12), e=V(0.00, 0.42, 0.13), tronco=24, perna=15, lanca=-40),
    'raio_recupera': dict(d=V(0.16, 0.36, -0.13), e=V(0.02, 0.38, 0.13), tronco=26, perna=11, lanca=-55),
    # fúria (meia vida): peito aberto, cajado erguido na diagonal, braço livre aberto para trás
    'furia':         dict(d=V(0.14, 0.86, -0.12), e=V(-0.18, 0.62, 0.14), tronco=-14, perna=16, lanca=70),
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
    pb.keyframe_insert('rotation_quaternion', frame=fr)
    if DEPURAR: print('  pose', pose, fr, 'lanca antes', tuple(round(v, 2) for v in atual), 'depois', tuple(round(v, 2) for v in ((lanca.matrix_world @ PONTA) - (arm.matrix_world @ P('RightHand').head)).normalized()))

# ponta da arma = vértice mais longe da mão na pose base (cabeça do machado)
_m = ARMAS[0]['obj']; _h = arm.matrix_world @ P('RightHand').head
PONTA = max((v.co for v in _m.data.vertices), key=lambda c: ((_m.matrix_world @ c) - _h).length).copy()
base_rot = {b: P(b).rotation_quaternion.copy() for b in ('Spine', 'Spine1', 'LeftUpLeg', 'RightUpLeg', 'RightHand')}

SEQ = {  # ação: [(quadro relativo, pose)]
    'guarda':        [(0, 'guarda'), (6, 'guarda2'), (12, 'guarda')],
    'raio_preparo':  [(0, 'guarda'), (4, 'raio_meio'), (9, 'raio_prep'), (13, 'raio_prep')],
    'raio_golpe':    [(0, 'raio_golpe'), (3, 'raio_golpe')],   # 1º quadro já apontando: gesto = raio = som
    'raio_recupera': [(0, 'raio_golpe'), (5, 'raio_rec1'), (12, 'raio_recupera'), (16, 'raio_recupera')],
    'furia':         [(0, 'guarda'), (5, 'furia'), (14, 'furia')],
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
    for nome, f in (('raio_golpe', 1201),):
        arm.animation_data.action = bpy.data.actions[nome]
        if bpy.data.actions[nome].slots: arm.animation_data.action_slot = bpy.data.actions[nome].slots[0]
        sc.frame_set(f); bpy.context.view_layer.update()
        print('  avaliado', nome, f)
