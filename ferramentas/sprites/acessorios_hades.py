"""Forma de Hades do protagonista: prende a ombreira-caveira e a braçadeira (Tripo, reforma v001) aos ossos do rig.
Executado por render_sprites.py --poses (globais: arm, pbs, sc, altura, bpy, math, Vector, Matrix).
Variáveis de ambiente:
  ACESS_LADO   Left | Right  — ombro/antebraço que recebem as peças (padrão Left, como na referência)
  OMBREIRA_ESC escala da ombreira em relação à altura do herói (padrão 0.20 ≈ +30% sobre 0.155 da referência)
  BRACADEIRA_ESC (padrão 0.13)
  ACESS_DIR    pasta dos GLBs
A peça é posicionada na pose de referência (quadro 0 da 'idle') no espaço do mundo e então presa ao osso, mantendo
a posição: acompanha o ombro e o antebraço em todas as animações."""
import os
_dir = os.environ.get('ACESS_DIR', '')
_lado = os.environ.get('ACESS_LADO', 'Left')
_esc_omb = float(os.environ.get('OMBREIRA_ESC', '0.20'))
_esc_bra = float(os.environ.get('BRACADEIRA_ESC', '0.13'))

def _importar(caminho):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=caminho)
    novos = [o for o in bpy.data.objects if o not in antes]
    malhas = [o for o in novos if o.type == 'MESH']
    m = malhas[0]
    for o in novos:  # desfaz hierarquia do glTF: só a malha fica, com a transformação aplicada
        if o is not m and o.type != 'MESH': pass
    mw = m.matrix_world.copy(); m.parent = None; m.matrix_world = mw
    bpy.context.view_layer.objects.active = m
    for o in bpy.context.selected_objects: o.select_set(False)
    m.select_set(True); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    # origem no centro da caixa
    bb = [m.matrix_world @ Vector(c) for c in m.bound_box]
    cen = sum(bb, Vector()) / 8.0
    m.data.transform(Matrix.Translation(-cen)); m.location = (0, 0, 0)
    return m, max(m.dimensions)

def _prender(obj, osso, mundo):
    pb = pbs[osso]
    obj.parent = arm; obj.parent_type = 'BONE'; obj.parent_bone = pb.name
    bpy.context.view_layer.update()
    obj.matrix_world = mundo

_base = bpy.data.actions.get('idle') or bpy.data.actions[0]   # o GLB da derrota só tem a derrota
arm.animation_data_create(); arm.animation_data.action = _base
if _base.slots: arm.animation_data.action_slot = _base.slots[0]
sc.frame_set(0); bpy.context.view_layer.update()
_mw = arm.matrix_world
_lat = 1.0 if _lado == 'Left' else -1.0          # o herói olha para +X: o lado esquerdo dele é +Y (longe da câmera)

# ombreira: sobre a cabeça do úmero (osso Arm), um pouco acima e para fora; a caveira olha para fora do ombro
_omb, _d = _importar(os.path.join(_dir, 'reforma_ombreira_hades_v001.glb'))
_k = _esc_omb * altura / _d
_ombro = _mw @ pbs[f'{_lado}Arm'].head
_pos = _ombro + Vector((0.0, _lat * 0.022 * altura, 0.035 * altura))
_rot = Matrix.Rotation(math.radians(180 if _lado == 'Left' else 0), 4, 'Z') @ Matrix.Rotation(math.radians(-12), 4, 'X')
_prender(_omb, f'{_lado}Arm', Matrix.Translation(_pos) @ _rot @ Matrix.Diagonal((_k, _k, _k, 1.0)))
_omb.name = 'ombreira_hades'

# braçadeira: no meio do antebraço, eixo longo ao longo do osso
_bra, _d2 = _importar(os.path.join(_dir, 'reforma_bracadeira_hades_v001.glb'))
_k2 = _esc_bra * altura / _d2
_a = _mw @ pbs[f'{_lado}ForeArm'].head; _b = _mw @ pbs[f'{_lado}Hand'].head
_meio = _a.lerp(_b, 0.55)
_eixo = (_b - _a).normalized()
# o eixo longo da malha (maior dimensão) vira a direção do antebraço
_dims = list(_bra.dimensions); _i = _dims.index(max(_dims))
_local = Vector([1.0 if j == _i else 0.0 for j in range(3)])
_q = _local.rotation_difference(_eixo)
_prender(_bra, f'{_lado}ForeArm', Matrix.Translation(_meio) @ _q.to_matrix().to_4x4() @ Matrix.Diagonal((_k2, _k2, _k2, 1.0)))
_bra.name = 'bracadeira_hades'
print('ACESSORIOS', _lado, 'ombreira', round(_omb.dimensions.z, 3), 'bracadeira', round(max(_bra.dimensions), 3), 'altura', round(altura, 3))
