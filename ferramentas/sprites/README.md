# Sprites a partir do Tripo3D

1. No Tripo: retopologia (~20 mil triângulos) → Auto Rig (Mixamo) → predefinições de animação → Exportar GLB com esqueleto e "Animação no Lugar".
2. Render (Blender/bpy 5.x, sem janela): câmera ortográfica lateral, 256×256, 12 fps, PNG RGBA, pés a 16 px da base, deslocamento horizontal do quadril anulado.
   `python render_sprites.py -- personagem.glb render/ --arma arma.glb --anims idle,walk,run,jump,chop,hit_to_body_01`
3. Pacote Godot (quadros, sheet.png, personagem.tres, visual.tscn, preview.gif, COMPLETE):
   `python pack_godot.py render/ Drive/06_prontos_para_o_jogo/personagens/<nome>/v001 res://assets/characters/<nome> idle:parado,walk:andar,...`
