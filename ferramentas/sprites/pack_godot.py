"""Empacota quadros renderizados em pacote Godot 4: <anim>/quadros, sheet.png, personagem.tres (SpriteFrames), visual.tscn, preview.gif.
Uso: python pack_godot.py <render_dir> <destino> <res_prefix> [renomear=idle:parado,...]"""
import sys, os, json, shutil
from PIL import Image
src, dst, res = sys.argv[1], sys.argv[2], sys.argv[3].rstrip('/')
ren = dict(x.split(':') for x in sys.argv[4].split(',')) if len(sys.argv) > 4 else {}
man = json.load(open(os.path.join(src, 'manifest.json')))
os.makedirs(dst, exist_ok=True)
anims = {}
for nome, info in man['anims'].items():
    novo = ren.get(nome, nome)
    fr = sorted(f for f in os.listdir(os.path.join(src, nome)) if f.endswith('.png'))
    os.makedirs(os.path.join(dst, novo), exist_ok=True)
    caminhos = []
    for i, f in enumerate(fr):
        alvo = f'{novo}_{i:04d}.png'
        shutil.copy(os.path.join(src, nome, f), os.path.join(dst, novo, alvo))
        caminhos.append(f'{novo}/{alvo}')
    anims[novo] = {'frames': caminhos, 'loop': info['loop']}
fps, size = man['fps'], man['size']
# folha de sprites (uma linha por animação) e prévia GIF
cols = max(len(v['frames']) for v in anims.values())
sheet = Image.new('RGBA', (cols * size, len(anims) * size))
gif = []
for r, (n, v) in enumerate(anims.items()):
    for c, f in enumerate(v['frames']):
        im = Image.open(os.path.join(dst, f)).convert('RGBA'); sheet.paste(im, (c * size, r * size))
        bg = Image.new('RGBA', im.size, (60, 62, 70, 255)); bg.alpha_composite(im); gif.append(bg.convert('P'))
sheet.save(os.path.join(dst, 'sheet.png'))
gif[0].save(os.path.join(dst, 'preview.gif'), save_all=True, append_images=gif[1:], duration=int(1000 / fps), loop=0)
# SpriteFrames
ext, lines, ids = [], [], {}
for v in anims.values():
    for f in v['frames']:
        ids[f] = len(ids) + 1; ext.append(f'[ext_resource type="Texture2D" path="{res}/{f}" id="{ids[f]}"]')
blocos = []
for n, v in anims.items():
    fr = ', '.join('{\n"duration": 1.0,\n"texture": ExtResource("%d")\n}' % ids[f] for f in v['frames'])
    blocos.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %.1f\n}' % (fr, 'true' if v['loop'] else 'false', n, fps))
tres = f'[gd_resource type="SpriteFrames" load_steps={len(ids)+1} format=3]\n\n' + '\n'.join(ext) + '\n\n[resource]\nanimations = [' + ', '.join(blocos) + ']\n'
open(os.path.join(dst, 'personagem.tres'), 'w').write(tres)
off = size / 2 - man['pes_px']
primeira = next(iter(anims))
open(os.path.join(dst, 'visual.tscn'), 'w').write(
f'''[gd_scene load_steps=2 format=3]

[ext_resource type="SpriteFrames" path="{res}/personagem.tres" id="1"]

[node name="Visual" type="Node2D"]

[node name="Sprite" type="AnimatedSprite2D" parent="."]
position = Vector2(0, {-off})
sprite_frames = ExtResource("1")
animation = &"{primeira}"
autoplay = "{primeira}"
''')
json.dump({'size': size, 'fps': fps, 'pes_px': man['pes_px'], 'origem': 'pés', 'animacoes': {k: {'quadros': len(v['frames']), 'loop': v['loop']} for k, v in anims.items()}}, open(os.path.join(dst, 'manifest.json'), 'w'), indent=2, ensure_ascii=False)
open(os.path.join(dst, 'COMPLETE'), 'w').write('ok\n')
print('pacote', dst, {k: len(v['frames']) for k, v in anims.items()})
