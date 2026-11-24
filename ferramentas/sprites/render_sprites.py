"""Renderiza sprites 2D a partir de um GLB riggado do Tripo (Blender bpy 5.x, sem janela).

Uso:
  python -I render_sprites.py -- personagem.glb saida/ [--arma arma.glb] [--arma2 escudo.glb --lado2 Left]
         [--anims idle,walk] [--range anim:ini:fim:passo,...] [--max 48] [--test] [--size 256] [--fps 12]

Arma 1 (mão direita) e arma 2 (mão esquerda, opcional). Para cada uma:
  --pivo fx,fy,fz   ponto de empunhadura como fração da caixa da malha (padrão: origem da malha = cabo)
  --eixo x|-x|y|...  eixo local que aponta para a frente (padrão: o lado mais longo a partir do cabo)
  --arma_tam        tamanho da arma em relação à altura do personagem
  --arma_ang_extra  inclinação extra (graus) em torno da normal da palma
  --escudo2         a arma 2 é um escudo: a face larga fica perpendicular à palma
Animações 'defeat*': as armas soltam da mão no meio da queda e caem ao lado do corpo.
"""
import bpy, sys, os, math, json, argparse
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index('--') + 1:]
p = argparse.ArgumentParser()
p.add_argument('glb'); p.add_argument('out')
p.add_argument('--size', type=int, default=256); p.add_argument('--fps', type=int, default=12)
p.add_argument('--anims', default=''); p.add_argument('--max', type=int, default=48)
p.add_argument('--range', default='', help='anim:ini:fim:passo,...')
p.add_argument('--test', action='store_true'); p.add_argument('--close', action='store_true')
p.add_argument('--yaw', type=float, default=90.0); p.add_argument('--ref_anim', default='idle')
p.add_argument('--luz', default='3pontos'); p.add_argument('--curl', type=float, default=70.0); p.add_argument('--palma', type=float, default=0.35)
p.add_argument('--zoom', type=float, default=1.3, help='enquadramento: altura do quadro / altura do personagem')
for s in ('', '2'):
    p.add_argument(f'--arma{s}'); p.add_argument(f'--pivo{s}', default=''); p.add_argument(f'--eixo{s}', default='')
    p.add_argument(f'--arma{s}_tam', type=float, default=0.62)
    p.add_argument(f'--arma{s}_ang_extra', type=float, default=-20.0 if s == '' else 0.0)
p.add_argument('--lado2', default='Left'); p.add_argument('--escudo2', action='store_true')
p.add_argument('--poses', default='', help='script .py executado antes do render: cria ações novas (poses com IK) a partir do rig')
a = p.parse_args(argv)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath(a.glb))
arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
for act in bpy.data.actions:  # ações geradas por IA vêm com o prompt como nome
    if ' ' in act.name or ',' in act.name: act.name = 'ai_attack'
meshes = [o for o in bpy.data.objects if o.type == 'MESH' and (o.find_armature() == arm or o.parent == arm)]
for o in bpy.data.objects:
    if o.type == 'MESH' and o not in meshes: o.hide_render = True
arm.rotation_mode = 'XYZ'; arm.rotation_euler.z += math.radians(a.yaw)
altura = max(o.dimensions.z for o in meshes)
pbs = {b.name.split(':')[-1]: b for b in arm.pose.bones}
sc = bpy.context.scene

def colecoes_fcurves(act):
    try: return [act.fcurves]
    except AttributeError: return [cb.fcurves for lay in act.layers for st in lay.strips for cb in st.channelbags]

def fechar_mao(lado, curl):
    for act in bpy.data.actions:
        for col in colecoes_fcurves(act):
            for fc in [fc for fc in col if f'{lado}Hand' in fc.data_path and any(d in fc.data_path for d in ('Index', 'Middle', 'Ring', 'Pinky', 'Thumb'))]:
                col.remove(fc)
    for dedo in ('Index', 'Middle', 'Ring', 'Pinky'):
        for i in (1, 2, 3):
            b = pbs.get(f'{lado}Hand{dedo}{i}')
            if b: b.rotation_mode = 'XYZ'; b.rotation_euler = (math.radians(curl * (0.8 if i == 1 else 1.0)), 0, 0)
    for i in (1, 2, 3):
        b = pbs.get(f'{lado}HandThumb{i}')
        if b: b.rotation_mode = 'XYZ'; b.rotation_euler = (math.radians(curl * 0.35), 0, 0)

def pose_ref():
    ref = bpy.data.actions.get(a.ref_anim) or bpy.data.actions[0]
    arm.animation_data_create(); arm.animation_data.action = ref
    if ref.slots: arm.animation_data.action_slot = ref.slots[0]
    sc.frame_set(int(ref.frame_range[0])); bpy.context.view_layer.update()

def centro_malha_mao(lado):
    """Centro (mundo) dos vértices da malha dominados pelos ossos da mão, na pose atual."""
    deps = bpy.context.evaluated_depsgraph_get()
    pts = []
    for ob in meshes:
        nomes = {g.index: g.name.split(':')[-1] for g in ob.vertex_groups}
        alvo = {i for i, n in nomes.items() if n.startswith(f'{lado}Hand')}
        if not alvo: continue
        ev = ob.evaluated_get(deps); me = ev.to_mesh()
        for v, vo in zip(me.vertices, ob.data.vertices):
            if not vo.groups: continue
            g = max(vo.groups, key=lambda x: x.weight)
            if g.group in alvo and g.weight > 0.5:
                pts.append(ob.matrix_world @ v.co)
        ev.to_mesh_clear()
    if len(pts) < 10: return None
    return sum(pts, Vector()) / len(pts)

def montar_arma(caminho, lado, pivo, eixo, tam, ang_extra, escudo=False, curl=70.0):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(caminho))
    novos = [o for o in bpy.data.objects if o not in antes]
    arma = [o for o in novos if o.type == 'MESH'][0]
    for o in novos:
        if o != arma and o.type == 'MESH': o.hide_render = True
    arma.parent = None; arma.matrix_world = Matrix()
    vs = [v.co for v in arma.data.vertices]
    mn = Vector([min(v[i] for v in vs) for i in range(3)]); mx = Vector([max(v[i] for v in vs) for i in range(3)])
    if eixo == 'pca':
        # eixo principal dos vértices = cabo; ponta mais larga = cabeça (+Z); empunhadura no centro do cabo
        import numpy as np
        V = np.array([v.co[:] for v in arma.data.vertices]); c = V.mean(0)
        w, U = np.linalg.eigh(np.cov((V - c).T)); e = U[:, -1]
        t = (V - c) @ e; tmin, tmax = t.min(), t.max()
        def largura(sel):
            P = V[sel] - c; P = P - np.outer(P @ e, e); return np.linalg.norm(P, axis=1).mean()
        if largura(t < tmin + 0.25 * (tmax - tmin)) > largura(t > tmax - 0.25 * (tmax - tmin)): e = -e; t = -t; tmin, tmax = t.min(), t.max()
        f = float(pivo.split(',')[-1]) if pivo else 0.3
        tz = tmin + (tmax - tmin) * f
        banda = np.abs(t - tz) < 0.03 * (tmax - tmin)
        piv = V[banda].mean(0) if banda.sum() > 5 else c + e * tz
        R = Vector(e.tolist()).rotation_difference(Vector((0, 0, 1))).to_matrix().to_4x4()
        arma.data.transform(R @ Matrix.Translation(-Vector(piv.tolist())))
        vs = [v.co for v in arma.data.vertices]
        mn = Vector([min(v[i] for v in vs) for i in range(3)]); mx = Vector([max(v[i] for v in vs) for i in range(3)])
        pivo = ''; eixo = ''
    if pivo:  # ponto de empunhadura vira a origem da malha
        f = [float(x) for x in pivo.split(',')]
        piv = Vector([mn[i] + (mx[i] - mn[i]) * f[i] for i in range(3)])
        arma.data.transform(Matrix.Translation(-piv)); mn -= piv; mx -= piv
    sinal = -1.0 if abs(mn.z) > abs(mx.z) else 1.0
    comp = max(mx - mn)
    if eixo:  # o eixo pedido passa a ser +Z (lâmina)
        ax = {'x': Vector((1, 0, 0)), 'y': Vector((0, 1, 0)), 'z': Vector((0, 0, 1))}[eixo[-1]] * (-1 if eixo.startswith('-') else 1)
        arma.data.transform(ax.rotation_difference(Vector((0, 0, 1))).to_matrix().to_4x4()); sinal = 1.0
    esc = altura * tam / comp
    fechar_mao(lado, curl)
    pose_ref()
    mw = arm.matrix_world
    pb = pbs[f'{lado}Hand']; L = pb.bone.length
    H = lambda n: mw @ pbs[f'{lado}Hand{n}'].head if n else mw @ pb.head
    M_osso = mw @ pb.matrix @ Matrix.Translation((0, L, 0))
    k = (H('Index1') - H('Pinky1')).normalized()                # linha dos nós dos dedos
    eixo_mao = (H('Middle1') - H('')).normalized()
    k = (k - eixo_mao * k.dot(eixo_mao)).normalized()
    centro = H('') * 0.175 + H('Middle1') * 0.825
    normal = eixo_mao.cross(k).normalized()                      # lado da palma
    if normal.dot(H('Thumb1') - centro) < 0: normal = -normal
    larg = (H('Index1') - H('Pinky1')).length
    grip = centro + normal * larg * a.palma
    mao_malha = centro_malha_mao(lado)
    if mao_malha is not None:                                    # centro real do punho na malha
        grip = mao_malha
    if escudo:
        # face larga do escudo voltada para fora do braço (menor eixo da malha -> -normal)
        dims = [mx[i] - mn[i] for i in range(3)]
        fino = dims.index(min(dims))
        eixos = [Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))]
        R = eixos[fino].rotation_difference(-normal).to_matrix().to_4x4()
        centro_m = Vector([(mx[i] + mn[i]) / 2 for i in range(3)])
        W = Matrix.Translation(grip - normal * larg * 0.6) @ R @ Matrix.Diagonal((esc, esc, esc, 1)) @ Matrix.Translation(-centro_m)
    else:
        d = k
        if ang_extra: d = (Matrix.Rotation(math.radians(ang_extra), 3, normal) @ d).normalized()
        lateral = normal.cross(d).normalized(); y_loc = d.cross(lateral).normalized()
        R = Matrix((lateral, y_loc * sinal, d * sinal)).transposed().to_4x4()
        W = Matrix.Translation(grip) @ R @ Matrix.Diagonal((esc, esc, esc, 1))
    arma.parent = arm; arma.parent_type = 'BONE'; arma.parent_bone = pb.name
    arma.matrix_parent_inverse = Matrix(); arma.matrix_basis = M_osso.inverted() @ W
    bpy.context.view_layer.update()
    # pose de repouso no chão: maior eixo -> X, menor eixo -> Y (face para a câmera), médio -> vertical
    vs2 = [v.co for v in arma.data.vertices]
    dims = [max(v[i] for v in vs2) - min(v[i] for v in vs2) for i in range(3)]
    i_long = dims.index(max(dims)); i_fino = dims.index(min(dims)); i_mid = 3 - i_long - i_fino
    # deitada no chão: maior eixo -> X; eixo médio quase na horizontal (profundidade), inclinado 25° para a câmera
    inc = math.radians(25)
    cols = [None] * 3
    cols[i_long] = Vector((1, 0, 0))
    cols[i_mid] = Vector((0, -math.cos(inc), math.sin(inc)))
    cols[i_fino] = cols[i_long].cross(cols[i_mid])
    if Matrix(cols).determinant() < 0: cols[i_fino] = -cols[i_fino]
    return dict(obj=arma, osso=pb.name, basis=arma.matrix_basis.copy(), esc=esc,
                rot_chao=Matrix(cols).transposed().to_quaternion(),
                centro_local=Vector([(max(v[i] for v in vs2) + min(v[i] for v in vs2)) / 2 for i in range(3)]),
                altura_chao=(dims[i_mid] * math.sin(inc) + dims[i_fino] * math.cos(inc)) * esc, comp=comp * esc, mao_ref=H(''))

ARMAS = []
if a.arma: ARMAS.append(montar_arma(a.arma, 'Right', a.pivo, a.eixo, a.arma_tam, a.arma_ang_extra, curl=a.curl))
if a.arma2: ARMAS.append(montar_arma(a.arma2, a.lado2, a.pivo2, a.eixo2, a.arma2_tam, a.arma2_ang_extra, a.escudo2, a.curl))

sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 24; sc.cycles.use_denoising = False
sc.render.film_transparent = True
sc.render.resolution_x = sc.render.resolution_y = a.size
sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'
sc.view_settings.view_transform = 'Standard'
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[1].default_value = 1.0
pad = 16 / a.size                                   # pés a 16 px da base
cam_d = bpy.data.cameras.new('cam'); cam_d.type = 'ORTHO'; cam_d.ortho_scale = altura * a.zoom
cam = bpy.data.objects.new('cam', cam_d); sc.collection.objects.link(cam); sc.camera = cam
cam.location = (0, -10, cam_d.ortho_scale * (0.5 - pad)); cam.rotation_euler = (math.radians(90), 0, 0)
if a.close and ARMAS:
    m = ARMAS[0]['mao_ref']; cam_d.ortho_scale = 0.28; cam.location = (m.x, -10, m.z)
# Iluminação de 3 pontos (v2, 23/11): principal pela frente-esquerda (lado da câmera), preenchimento suave
# do outro lado e contraluz por trás para destacar o contorno sobre os cenários pintados.
# --luz antiga = sol único de cima/trás (deixava o lado da câmera na sombra).
def _sol(nome, energia, rx, rz, cor=(1, 1, 1)):
    l = bpy.data.lights.new(nome, 'SUN'); l.energy = energia; l.color = cor; l.angle = math.radians(8)
    o = bpy.data.objects.new(nome, l); o.rotation_euler = (math.radians(rx), 0, math.radians(rz)); sc.collection.objects.link(o)
if a.luz == 'antiga':
    sol = bpy.data.objects.new('sol', bpy.data.lights.new('sol', 'SUN'))
    sol.data.energy = 5.0; sol.rotation_euler = (math.radians(50), math.radians(-35), math.radians(-30))
    sc.collection.objects.link(sol)
else:
    _sol('principal', 4.0, 55, 30, (1.0, 0.96, 0.9))
    _sol('preenchimento', 1.6, 70, -45, (0.85, 0.9, 1.0))
    _sol('contraluz', 3.5, -55, 160, (1.0, 0.95, 0.85))
    w.node_tree.nodes['Background'].inputs[1].default_value = 1.3

def encaixar(A):
    o = A['obj']
    if o.parent is None:
        o.parent = arm; o.parent_type = 'BONE'; o.parent_bone = A['osso']
        o.matrix_parent_inverse = Matrix(); o.matrix_basis = A['basis']

if a.poses: exec(open(a.poses, encoding='utf-8').read(), globals())  # poses próprias (ver poses_ares.py)
faixas = {r.split(':')[0]: [int(x) for x in r.split(':')[1:]] for r in a.range.split(',') if r}
nomes = [n for n in a.anims.split(',') if n] or [x.name for x in bpy.data.actions]
manifest = {'size': a.size, 'fps': a.fps, 'pes_px': 16, 'anims': {}}
hips = next((b for b in arm.pose.bones if b.name.lower().endswith('hips')), None)
cab = next((b for b in arm.pose.bones if b.name.lower().endswith('head')), None)
for nome in nomes:
    act = bpy.data.actions.get(nome)
    if not act: print('sem acao', nome); continue
    for A in ARMAS: encaixar(A)
    arm.animation_data_create(); arm.animation_data.action = act
    if act.slots: arm.animation_data.action_slot = act.slots[0]
    f0, f1 = (int(v) for v in act.frame_range)
    if nome in faixas:
        fi, ff, ps = faixas[nome]; quadros = list(range(fi, ff, ps))
    else:
        quadros = list(range(f0, f1, max(1, round(sc.render.fps / a.fps))))[:a.max]
    if a.test: quadros = quadros[len(quadros) // 3: len(quadros) // 3 + 1]
    pasta = os.path.join(a.out, nome); os.makedirs(pasta, exist_ok=True)
    x0 = (arm.matrix_world @ hips.bone.head_local).x if hips else 0.0
    soltar = []
    if ARMAS and 'defeat' in nome and hips:
        sc.frame_set(f0); z0 = (arm.matrix_world @ hips.head).z
        for fr in range(f0, f1 + 1):
            sc.frame_set(fr)
            if (arm.matrix_world @ hips.head).z < z0 * 0.8: break
        tr = fr; bpy.context.view_layer.update()
        inicio = [(A['obj'].matrix_world.to_translation(), A['obj'].matrix_world.to_quaternion()) for A in ARMAS]
        sc.frame_set(f1)
        hx = (arm.matrix_world @ hips.head).x
        frente = max((arm.matrix_world @ cab.head).x, *[(arm.matrix_world @ pbs[A['osso'].split(':')[-1]].head).x for A in ARMAS])
        for j, A in enumerate(ARMAS):
            dx = hx + (frente - hx) * (0.35 if j == 0 else -0.25)
            soltar.append((tr, 16, inicio[j][0], inicio[j][1], dx, -0.35 - 0.05 * j))
    for i, f in enumerate(quadros):
        for j, A in enumerate(ARMAS):
            if soltar and f >= soltar[j][0]:
                tr, nq, p0, q0, dx, dy = soltar[j]
                t = min(1.0, (f - tr) / nq)
                q = q0.slerp(A['rot_chao'], min(1.0, t * 1.3))
                esc = A['esc']
                alvo = Vector((dx, dy, A['altura_chao'] / 2)) - q.to_matrix() @ (A['centro_local'] * esc)
                pos = Vector((p0.x + (alvo.x - p0.x) * t, p0.y + (alvo.y - p0.y) * t, p0.z + (alvo.z - p0.z) * t * t))
                A['obj'].parent = None
                A['obj'].matrix_world = Matrix.Translation(pos) @ q.to_matrix().to_4x4() @ Matrix.Diagonal((esc, esc, esc, 1))
            else:
                encaixar(A)
        sc.frame_set(f)
        if hips and not a.close:  # anula o deslocamento horizontal: câmera acompanha o quadril
            cam.location.x = (arm.matrix_world @ hips.head).x - x0
        sc.render.filepath = os.path.join(pasta, f'{nome}_{i:04d}.png')
        bpy.ops.render.render(write_still=True)
    manifest['anims'][nome] = {'quadros': len(quadros), 'loop': nome in ('idle', 'walk', 'run')}
    print('OK', nome, len(quadros))
with open(os.path.join(a.out, 'manifest.json'), 'w') as fh: json.dump(manifest, fh, indent=2)
