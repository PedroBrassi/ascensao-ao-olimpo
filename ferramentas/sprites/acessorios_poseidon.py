"""Forma de Poseidon do protagonista (reforma v002): a forma de Hades (acessorios_hades.py, ombreira + braçadeira)
mais a caneleira-barbatana com náutilo na perna do lado da câmera. Executado por render_sprites.py --poses.
A espada da maré entra pelo --arma (mesmo pivô e tamanho da espada de Hades: a ponta fica no mesmo alcance).
Variáveis de ambiente (além das de acessorios_hades.py):
  CANELEIRA_CORTE  altura (fração da malha) abaixo da qual a peça é cortada: tira a bota da referência e preserva a
                   sandália atual (padrão 0.12)
  CANELEIRA_JOELHO altura (fração) do disco do náutilo, que vai no joelho (padrão 0.55)
  CANELEIRA_ESC    multiplicador do tamanho (padrão 1.0: do tornozelo ao joelho = do corte ao náutilo)
  CANELEIRA_GIRO   giro em graus em torno do eixo da canela (padrão 0: o náutilo e as marcas azuis ficam do lado
                   da câmera e a barbatana sobe pela frente do joelho; 90/180/270 comparados em _revisao)
  CANELEIRA_FIN    achata a barbatana acima do joelho (fator vertical; padrão 0.5: sobe até o meio da coxa sem
                   cobrir o quadril nem a roupa)
  CANELEIRA_RECUO  deslocamento para trás da canela, em fração da altura do herói (padrão 0.004)
A peça é presa ao osso da canela (Leg) na pose de referência e acompanha o joelho em todas as animações."""
import os
exec(open(os.path.join(os.path.dirname(os.path.abspath(a.poses)), 'acessorios_hades.py'), encoding='utf-8').read(), globals())
_corte = float(os.environ.get('CANELEIRA_CORTE', '0.12'))
_joelho = float(os.environ.get('CANELEIRA_JOELHO', '0.55'))
_esc_can = float(os.environ.get('CANELEIRA_ESC', '1.0'))
_giro = float(os.environ.get('CANELEIRA_GIRO', '0'))
_recuo = float(os.environ.get('CANELEIRA_RECUO', '0.004'))
_fin = float(os.environ.get('CANELEIRA_FIN', '0.5'))
import bmesh
_antes = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=os.path.join(_dir, 'reforma_caneleira_mare_v002.glb'))
_can = [o for o in bpy.data.objects if o not in _antes and o.type == 'MESH'][0]
_mwc = _can.matrix_world.copy(); _can.parent = None; _can.matrix_world = _mwc
for o in bpy.context.selected_objects: o.select_set(False)
bpy.context.view_layer.objects.active = _can; _can.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
_bb = [Vector(c) for c in _can.bound_box]; _z0 = min(v.z for v in _bb); _z1 = max(v.z for v in _bb); _H = _z1 - _z0
# corta a bota: tudo abaixo de _corte
_bm = bmesh.new(); _bm.from_mesh(_can.data)
_lim = _z0 + _corte * _H
bmesh.ops.delete(_bm, geom=[v for v in _bm.verts if v.co.z < _lim], context='VERTS')
_zj = _z0 + _joelho * _H
for v in _bm.verts:   # barbatana mais baixa: acima do joelho a altura encolhe (a largura fica)
    if v.co.z > _zj: v.co.z = _zj + (v.co.z - _zj) * _fin
_bm.to_mesh(_can.data); _bm.free()
# origem no eixo da canela, na altura do corte (tornozelo)
_xs = [v.co.x for v in _can.data.vertices if v.co.z < _z0 + (_corte + 0.15) * _H]
_ys = [v.co.y for v in _can.data.vertices if v.co.z < _z0 + (_corte + 0.15) * _H]
_orig = Vector(((min(_xs) + max(_xs)) / 2, (min(_ys) + max(_ys)) / 2, _lim))
_can.data.transform(Matrix.Translation(-_orig))
_lado_p = os.environ.get('ACESS_LADO', 'Left')
_tor = _mw @ pbs[f'{_lado_p}Foot'].head; _joe = _mw @ pbs[f'{_lado_p}Leg'].head
_L = (_joe - _tor).length
_kc = _esc_can * _L / ((_joelho - _corte) * _H)
_eixo_c = (_joe - _tor).normalized()
_q = Vector((0, 0, 1)).rotation_difference(_eixo_c)
_rot = _q.to_matrix().to_4x4() @ Matrix.Rotation(math.radians(_giro), 4, 'Z')
_pos = _tor + Vector((-_recuo * altura, 0.0, 0.004 * altura))
_prender(_can, f'{_lado_p}Leg', Matrix.Translation(_pos) @ _rot @ Matrix.Diagonal((_kc, _kc, _kc, 1.0)))
_can.name = 'caneleira_mare'
print('CANELEIRA', _lado_p, 'canela', round(_L, 3), 'escala', round(_kc, 4), 'altura peça', round(_can.dimensions.z, 3), 'herói', round(altura, 3))
