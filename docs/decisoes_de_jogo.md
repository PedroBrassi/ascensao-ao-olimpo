# Decisões de jogo — Ascensão ao Olimpo (23/11/2026)

- **Escopo:** 5 fases completas (Afrodite, Ares, Hades, Poseidon, Zeus), conforme o guia.
- **Base do código:** projeto oficial em `Projeto/`, promovido a partir de `_testes/11_Menu_e_Pausa`
  (encontro com Espinheiro, combate, checkpoint, salvamento, menu e pausa). As pastas `_testes/` ficam como histórico.
- **Ferramentas:** Godot 4.7.2-stable (GL Compatibility); Blender 5.2 LTS.
- **Pipeline de arte 3D:** modelos e rig/animação gerados no Tripo3D (studio.tripo3d.ai) → exportação
  → renderização de sprites no Blender (câmera ortográfica fixa) → pacotes em `Drive/02_personagens/pacotes` (até 29/11: `Drive/06_prontos_para_o_jogo`, hoje `Drive/_arquivo/06_prontos_ate_29-11`); a cópia do que está no jogo fica em `Drive/06_prontos_para_o_jogo`.
- **Geração 2D auxiliar:** ComfyUI + Flux 3 Klein (cenários, retratos, interface) e CG_Dev/Wan2.2 (idle).
- **Fluxo de trabalho:** uma etapa por vez, com aprovação do Pedro antes da seguinte.
- **Pendentes do guia (D1–D8):** áreas por fase, saúde × vidas e tamanho dos quadros — a confirmar.

## 23/11 — Inimigos comuns e estrutura das fases
- Inimigos escolhidos pelo Pedro: Ares B (espartano de brasas), Hades B (alma acorrentada), Poseidon C (marinheiro afogado), Zeus A (sentinela celestial).
- Cada fase = área de exploração (inimigos comuns + portal) + arena do chefe; a área 09 mistura inimigos já vistos com a sentinela, como pede o pré-projeto.
- Todas as telas são fixas 1280×720; personagens 40% maiores que na primeira versão (protagonista 0.78, chefes 0.95, inimigos 0.8).
- 23/11 — Leitura dos personagens: os 10 personagens foram re-renderizados com **iluminação de 3 pontos** (principal pela frente, preenchimento e contraluz; `render_sprites.py --luz`, padrão `3pontos`), e o shader `essencia.gdshader` aplica a todos um realce leve (brilho/gama/saturação) e um **contorno escuro fino** para separar a figura do cenário. O piscar de dano passa pelo `COLOR` do shader.

## 23/11 — Interface e prazo
- Prazo interno do jogo passou para **30/11/2026** (Pedro). Entrega acadêmica: 03/12.
- Layout da HUD recomendado e aplicado: mínimo na tela (vida + tentativas no canto, objetivo temporário, barra do chefe embaixo); selos das essências só na absorção e na pausa; controles só na primeira vez e na pausa.
- Avisos de ataque estilizados no lugar de retângulos; impacto com pausa curta, tremor e faíscas; inimigos comuns recuam ao levar golpe, chefes recuam pouco; o jogador é empurrado ao ser atingido.
- Créditos: equipe Aurélio · Julia · Pedro (confirmar nomes completos com o Pedro).
