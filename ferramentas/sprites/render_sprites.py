"""Renderiza sprites 2D a partir de um GLB riggado do Tripo (Blender bpy, headless).
Uso: python render_sprites.py -- personagem.glb saida/ [--arma arma.glb] [--size 256] [--fps 12]
     [--anims idle,walk] [--max 48] [--test] [--yaw 90] [--tint r,g,b,força]"""
import bpy, sys, os, math, json, argparse
from mathutils import Vector, Matrix
argv = sys.argv[sys.argv.index('--')+1:]
p = argparse.ArgumentParser()
p.add_argument('glb'); p.add_argument('out')
p.add_argument('--arma'); p.add_argument('--size', type=int, default=256)
p.add_argument('--fps', type=int, default=12); p.add_argument('--anims', default='')
p.add_argument('--max', type=int, default=48); p.add_argument('--test', action='store_true')
p.add_argument('--yaw', type=float, default=90.0)
p.add_argument('--arma_rot', default='0,0,0'); p.add_argument('--arma_off', default='0,0,0')
p.add_argument('--arma_escala', type=float, default=0.0)
p.add_argument('--arma_tam', type=float, default=0.62)
p.add_argument('--arma_ang', type=float, default=40.0)
p.add_argument('--ref_anim', default='idle')
p.add_argument('--curl', type=float, default=70.0)
p.add_argument('--palma', type=float, default=0.35)
p.add_argument('--cabo_off', type=float, default=0.0)
p.add_argument('--arma_ang_extra', type=float, default=-20.0)
p.add_argument('--close', action='store_true')
p.add_argument('--range', default='', help='anim:ini:fim:passo,...')
p.add_argument('--pivo', default='', help='fx,fy,fz fração da caixa da arma para o ponto de empunhadura')
p.add_argument('--eixo', default='', help='eixo local que aponta para frente: x,-x,y,-y,z,-z')
a = p.parse_args(argv)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath(a.glb))
arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
meshes = [o for o in bpy.data.objects if o.type == 'MESH' and o.find_armature() == arm or (o.type=='MESH' and o.parent==arm)]
for o in bpy.data.objects:
    if o.type == 'MESH' and o not in meshes:
        o.hide_render = True
root = arm
root.rotation_mode = 'XYZ'; root.rotation_euler.z += math.radians(a.yaw)
altura = max(o.dimensions.z for o in meshes)

ENCAIXE = None
if a.arma:
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(a.arma))
    novos = [o for o in bpy.data.objects if o not in antes]
    arma = [o for o in novos if o.type == 'MESH'][0]
    for o in novos:
        if o != arma and o.type == 'MESH': o.hide_render = True
    arma.parent = None
    # mede a espada no espaço local: lâmina = lado mais longo a partir da origem (cabo)
    vs = [v.co for v in arma.data.vertices]
    mn = Vector([min(v[i] for v in vs) for i in range(3)]); mx = Vector([max(v[i] for v in vs) for i in range(3)])
    if a.pivo:  # recentra a malha para o ponto de empunhadura ficar na origem
        f = [float(x) for x in a.pivo.split(',')]
        piv = Vector([mn[i] + (mx[i] - mn[i]) * f[i] for i in range(3)])
        arma.data.transform(Matrix.Translation(-piv)); vs = [v.co for v in arma.data.vertices]
        mn -= piv; mx -= piv
    zmin, zmax = mn.z, mx.z
    sinal = -1.0 if abs(zmin) > abs(zmax) else 1.0
    comp = max(mx - mn)
    if a.eixo:  # gira a malha para o eixo pedido virar -Z/+Z (convenção da espada)
        ax = {'x': Vector((1,0,0)), 'y': Vector((0,1,0)), 'z': Vector((0,0,1))}[a.eixo[-1]] * (-1 if a.eixo.startswith('-') else 1)
        arma.data.transform(ax.rotation_difference(Vector((0,0,1))).to_matrix().to_4x4()); sinal = 1.0
    esc = a.arma_escala or (altura * a.arma_tam / comp)
    # remove a animação dos dedos da mão direita (a mão fica fechada no cabo)
    def fcurves_de(act):
        try:
            return list(act.fcurves)
        except AttributeError:
            out = []
            for lay in act.layers:
                for st in lay.strips:
                    for cb in st.channelbags: out.append(cb)
            return out
    for act in bpy.data.actions:
        try:
            cols = [act.fcurves]
        except AttributeError:
            cols = [cb.fcurves for lay in act.layers for st in lay.strips for cb in st.channelbags]
        for col in cols:
            for fc in [fc for fc in col if 'RightHand' in fc.data_path and any(d in fc.data_path for d in ('Index','Middle','Ring','Pinky','Thumb'))]:
                col.remove(fc)
    pbs = {b.name.split(':')[-1]: b for b in arm.pose.bones}
    for dedo in ('Index', 'Middle', 'Ring', 'Pinky'):
        for i in (1, 2, 3):
            b = pbs.get(f'RightHand{dedo}{i}')
            if b: b.rotation_mode = 'XYZ'; b.rotation_euler = (math.radians(a.curl * (0.8 if i == 1 else 1.0)), 0, 0)
    for i in (1, 2, 3):
        b = pbs.get(f'RightHandThumb{i}')
        if b: b.rotation_mode = 'XYZ'; b.rotation_euler = (math.radians(a.curl * 0.35), 0, 0)
    # pose de referência: primeiro quadro da animação de repouso
    ref = bpy.data.actions.get(a.ref_anim) or bpy.data.actions[0]
    arm.animation_data_create(); arm.animation_data.action = ref
    if ref.slots: arm.animation_data.action_slot = ref.slots[0]
    bpy.context.scene.frame_set(int(ref.frame_range[0])); bpy.context.view_layer.update()
    mw = arm.matrix_world
    pb = pbs['RightHand']; L = pb.bone.length
    H = lambda n: mw @ pbs[n].head
    M_osso = mw @ pb.matrix @ Matrix.Translation((0, L, 0))
    # eixo do cabo = linha dos nós dos dedos (mindinho -> indicador)
    k = (H('RightHandIndex1') - H('RightHandPinky1')).normalized()
    eixo_mao = (H('RightHandMiddle1') - H('RightHand')).normalized()
    k = (k - eixo_mao * k.dot(eixo_mao)).normalized()
    centro = (H('RightHand') + H('RightHandMiddle1')) * 0.5 * 0.35 + H('RightHandMiddle1') * 0.65
    normal = eixo_mao.cross(k).normalized()             # lado da palma
    if normal.dot(H('RightHandThumb1') - centro) < 0: normal = -normal
    larg = (H('RightHandIndex1') - H('RightHandPinky1')).length
    grip = centro + normal * larg * a.palma
    d = k
    if a.arma_ang_extra:
        d = (Matrix.Rotation(math.radians(a.arma_ang_extra), 3, normal) @ d).normalized()
    lateral = normal.cross(d).normalized()
    y_loc = d.cross(lateral).normalized()
    R = Matrix((lateral, y_loc * sinal, d * sinal)).transposed().to_4x4()
    # o cabo (origem) fica no punho; desloca para a guarda ficar logo à frente do indicador
    W = Matrix.Translation(grip + d * a.cabo_off * esc) @ R @ Matrix.Diagonal((esc, esc, esc, 1))
    arma.parent = arm; arma.parent_type = 'BONE'; arma.parent_bone = pb.name
    arma.matrix_parent_inverse = Matrix()
    arma.matrix_basis = M_osso.inverted() @ W
    mao_ref = H('RightHand')
    ENCAIXE = (pb.name, arma.matrix_basis.copy())
    # pose de repouso no chão: maior eixo da arma -> X do mundo, menor eixo -> vertical
    vs2 = [v.co for v in arma.data.vertices]
    dims = [max(v[i] for v in vs2) - min(v[i] for v in vs2) for i in range(3)]
    i_long = dims.index(max(dims)); i_fino = dims.index(min(dims))
    i_mid = 3 - i_long - i_fino
    cols = [None, None, None]
    cols[i_long] = Vector((1, 0, 0)); cols[i_fino] = Vector((0, 1, 0)); cols[i_mid] = Vector((0, 0, 1))
    if Matrix(cols).determinant() < 0: cols[i_fino] = Vector((0, -1, 0))
    ROT_CHAO = Matrix(cols).transposed().to_quaternion()
    CENTRO_LOCAL = Vector([(max(v[i] for v in vs2) + min(v[i] for v in vs2)) / 2 for i in range(3)])
    ESPESSURA = dims[i_mid] * esc  # altura da arma apoiada de lado

sc = bpy.context.scene
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 24
sc.cycles.use_denoising = False
sc.render.film_transparent = True
sc.render.resolution_x = sc.render.resolution_y = a.size
sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'
sc.view_settings.view_transform = 'Standard'
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[1].default_value = 1.0

# câmera ortográfica lateral fixa; pés a 16 px da base
pad = 16 / a.size
cam_d = bpy.data.cameras.new('cam'); cam_d.type = 'ORTHO'
cam_d.ortho_scale = altura * 1.3
cam = bpy.data.objects.new('cam', cam_d); sc.collection.objects.link(cam); sc.camera = cam
centro_z = cam_d.ortho_scale * (0.5 - pad)
cam.location = (0, -10, centro_z); cam.rotation_euler = (math.radians(90), 0, 0)
if a.close and a.arma:
    cam_d.ortho_scale = 0.28; cam.location = (mao_ref.x, -10, mao_ref.z)
sol = bpy.data.objects.new('sol', bpy.data.lights.new('sol', 'SUN'))
sol.data.energy = 5.0; sol.rotation_euler = (math.radians(50), math.radians(-35), math.radians(-30))
sc.collection.objects.link(sol)

acoes = [x for x in bpy.data.actions]
nomes = [n for n in a.anims.split(',') if n] or [x.name for x in acoes]
manifest = {'size': a.size, 'fps': a.fps, 'pes_px': 16, 'anims': {}}
for nome in nomes:
    act = bpy.data.actions.get(nome)
    if not act: print('sem acao', nome); continue
    arm.animation_data_create(); arm.animation_data.action = act
    if act.slots: arm.animation_data.action_slot = act.slots[0]
    f0, f1 = (int(v) for v in act.frame_range)
    passo = max(1, round(sc.render.fps / a.fps))
    faixas = {r.split(':')[0]: [int(x) for x in r.split(':')[1:]] for r in a.range.split(',') if r}
    if nome in faixas:
        fi, ff, ps = faixas[nome]; quadros = list(range(fi, ff, ps))
    else:
        quadros = list(range(f0, f1, passo))[:a.max]
    if a.test: quadros = quadros[len(quadros)//3: len(quadros)//3 + 1]
    pasta = os.path.join(a.out, nome); os.makedirs(pasta, exist_ok=True)
    hips = next((b for b in arm.pose.bones if b.name.lower().endswith('hips')), None)
    x0 = (arm.matrix_world @ hips.bone.head_local).x if hips else 0.0
    # derrota: arma solta da mão no meio da queda e fica deitada ao lado do corpo
    soltar = None
    if ENCAIXE and 'defeat' in nome and hips:
        sc.frame_set(f0); z0 = (arm.matrix_world @ hips.head).z
        for fr in range(f0, f1 + 1):
            sc.frame_set(fr)
            if (arm.matrix_world @ hips.head).z < z0 * 0.8:
                break
        tr = fr; bpy.context.view_layer.update()
        Mw = arma.matrix_world.copy()
        p0, q0 = Mw.to_translation(), Mw.to_quaternion()
        n_queda = 16
        sc.frame_set(min(tr + n_queda, f1)); hx = (arm.matrix_world @ hips.head).x
        mao = arm.matrix_world @ next(b for b in arm.pose.bones if b.name == ENCAIXE[0]).head
        sc.frame_set(f1)
        cab = next(b for b in arm.pose.bones if b.name.lower().endswith('head'))
        mao_f = arm.matrix_world @ next(b for b in arm.pose.bones if b.name == ENCAIXE[0]).head
        frente = max((arm.matrix_world @ cab.head).x, mao_f.x)
        destino_x = (arm.matrix_world @ hips.head).x + (frente - (arm.matrix_world @ hips.head).x) * 0.35
        soltar = (tr, n_queda, p0, q0, destino_x)
    for i, f in enumerate(quadros):
        if ENCAIXE:
            if soltar and f >= soltar[0]:
                tr, nq, p0, q0, dx = soltar
                t = min(1.0, (f - tr) / nq)
                q = q0.slerp(ROT_CHAO, min(1.0, t * 1.3))
                M_rot = q.to_matrix().to_4x4() @ Matrix.Diagonal((esc, esc, esc, 1))
                centro_mundo_off = (q.to_matrix() @ (CENTRO_LOCAL * esc))
                alvo = Vector((dx, -0.35, ESPESSURA / 2)) - centro_mundo_off
                pos = Vector((p0.x + (alvo.x - p0.x) * t, p0.y + (alvo.y - p0.y) * t, p0.z + (alvo.z - p0.z) * t * t))
                arma.parent = None
                arma.matrix_world = Matrix.Translation(pos) @ M_rot
            elif arma.parent is None:
                arma.parent = arm; arma.parent_type = 'BONE'; arma.parent_bone = ENCAIXE[0]
                arma.matrix_parent_inverse = Matrix(); arma.matrix_basis = ENCAIXE[1]
        sc.frame_set(f)
        if hips and not a.close:  # anula deslocamento horizontal (root motion): câmera acompanha o quadril
            cam.location.x = (arm.matrix_world @ hips.head).x - x0
        sc.render.filepath = os.path.join(pasta, f'{nome}_{i:04d}.png')
        bpy.ops.render.render(write_still=True)
    manifest['anims'][nome] = {'quadros': len(quadros), 'loop': nome in ('idle', 'walk', 'run')}
    print('OK', nome, len(quadros))
with open(os.path.join(a.out, 'manifest.json'), 'w') as fh: json.dump(manifest, fh, indent=2)
