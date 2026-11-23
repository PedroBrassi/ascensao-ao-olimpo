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

if a.arma:
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(a.arma))
    arma = [o for o in bpy.data.objects if o not in antes and o.type == 'MESH'][0]
    for o in set(bpy.data.objects) - antes:
        if o != arma and o.type == 'MESH': o.hide_render = True
    arma.parent = None
    esc = a.arma_escala or (altura * 0.55 / max(arma.dimensions))
    arma.scale = (esc,)*3
    bone = next(b.name for b in arm.data.bones if b.name.lower().endswith('righthand'))
    rx, ry, rz = (math.radians(float(v)) for v in a.arma_rot.split(','))
    ox, oy, oz = (float(v) for v in a.arma_off.split(','))
    arma.parent = arm; arma.parent_type = 'BONE'; arma.parent_bone = bone
    arma.matrix_parent_inverse = Matrix()
    arma.rotation_mode = 'XYZ'; arma.rotation_euler = (rx, ry, rz)
    arma.location = (ox, oy - arm.data.bones[bone].length, oz)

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
    quadros = list(range(f0, f1, passo))[:a.max]
    if a.test: quadros = quadros[len(quadros)//3: len(quadros)//3 + 1]
    pasta = os.path.join(a.out, nome); os.makedirs(pasta, exist_ok=True)
    hips = next((b for b in arm.pose.bones if b.name.lower().endswith('hips')), None)
    x0 = (arm.matrix_world @ hips.bone.head_local).x if hips else 0.0
    for i, f in enumerate(quadros):
        sc.frame_set(f)
        if hips:  # anula deslocamento horizontal (root motion): câmera acompanha o quadril
            cam.location.x = (arm.matrix_world @ hips.head).x - x0
        sc.render.filepath = os.path.join(pasta, f'{nome}_{i:04d}.png')
        bpy.ops.render.render(write_still=True)
    manifest['anims'][nome] = {'quadros': len(quadros), 'loop': nome in ('idle', 'walk', 'run')}
    print('OK', nome, len(quadros))
with open(os.path.join(a.out, 'manifest.json'), 'w') as fh: json.dump(manifest, fh, indent=2)
