# Roteiro de apresentação (5–7 minutos)

Prepare duas fontes:

1. **Ao vivo:** o jogo da v14 aberto. Os saves de atalho ficam em `Projeto/testes/saves/`. Para usar um deles:
   - copie o arquivo para a pasta de save como `progresso_v1.json` (Windows: `%APPDATA%\AscensaoOlimpo\`);
   - abra o jogo e use **Continuar**.
2. **Reserva:** os clipes do Drive (`08_validacao/…`), abertos num player. Use se o ao vivo falhar ou para economizar tempo.

| Atalho | Arquivo | Abre em |
|---|---|---|
| Galeria | `jardim.json` (o portal do Jardim leva à Galeria) | Jardim dos Espelhos |
| Ares | `ares.json` | Portões de Ares, com a Bênção |
| Zeus | `zeus.json` | Pontes do Olimpo, com o Salto da Maré |

## 0:00–0:45 · Proposta

- **Mostrar:** o menu do jogo (ao vivo ou `docs/imagens/01_menu.jpg`).
- **Falar:**
  - plataforma 2D de ação em 5 fases, uma por deus (Afrodite, Ares, Hades, Poseidon, Zeus);
  - cada deus vencido dá um poder que dura só a fase seguinte e cobra um preço;
  - no fim, uma escolha entre dois finais;
  - feito na Godot 4.7.2, para Computação Gráfica.

## 0:45–1:30 · Equipe e contribuições

- **Mostrar:** a tabela "Equipe" do `README.md`.
- **Falar** (papéis registrados no projeto; ajustar se a divisão real foi outra):
  - **Pedro:** programação, integração, testes e builds;
  - **Aurélio:** arte e efeitos sonoros;
  - **Julia:** documentação, interface e validação.
- Mencionar que o código teve assistência de IA (Claude), sempre com aprovação do grupo a cada etapa.

## 1:30–2:45 · Como a arte foi feita (o pipeline de CG)

- **Mostrar:**
  - o diagrama de `docs/ARTE_E_ASSETS.md`;
  - `Drive/08_validacao/reforma_v001/antes_depois_heroi.jpg` (o herói renderizado em várias poses);
  - `Drive/08_validacao/v14/v14b/heroi_formas.jpg` (as três formas do herói).
- **Falar:**
  - os personagens são modelos 3D do Tripo AI, com rig Mixamo;
  - foram renderizados no Blender com câmera ortográfica, quadro a quadro, a 12 fps, e viram sprites;
  - um shader na Godot dá contorno e brilho das essências;
  - os cenários são do ComfyUI (Flux), recortados em camadas com paralaxe;
  - portões, grades e o espelho são modelos 3D procedurais do Blender, desenhados em 3D dentro da cena 2D.

## 2:45–5:15 · Demonstração rápida (três trechos)

### a) Uma mecânica: o enigma dos espelhos (≈50 s)

- **Ao vivo:** save `jardim.json`. Atravesse o Jardim, entre na Galeria e gire os espelhos com **E**: janela → 1º espelho → 2º espelho → disco. Espere a ilusão de Afrodite tentar desalinhar o 1º espelho e acerte-a no aviso.
- **Reserva:** `Drive/08_validacao/galeria_espelhos/clipe_galeria_ilusao_3d.mp4`.
- **Falar:**
  - o ângulo certo é calculado pela reflexão (normal na bissetriz);
  - o espelho é um `.glb` renderizado em SubViewport com câmera ortográfica.

### b) Uma animação: o portão de Ares se abrindo (≈40 s)

- **Ao vivo:** save `ares.json`.
  1. Dois disparos da Bênção (**K**) através do fogo derrubam o vigia.
  2. Vença os espartanos.
  3. A grade 3D sobe.
- **Reserva:**
  - `Drive/08_validacao/ares_portoes_s41/clipe_grade_entrada.mp4` (grade);
  - `Drive/08_validacao/ares_partida_normal/partida_portoes_ate_arena.mp4` (partida inteira, 60 s; mostrar só o trecho final);
  - `p1_fechado.png` … `p5_aberto.png`, para mostrar quadro a quadro.
- **Falar:**
  - a pintura do cenário (s41) foi reconstruída atrás da grade;
  - a grade é um modelo do Blender com barras, faixas de bronze e rebites, animado em 3D;
  - o fogo é 3D com shaders próprios.

### c) Integração arte–código: os avisos de ataque de Zeus (≈60 s)

- **Ao vivo:** save `zeus.json`. Atravesse as Pontes e a Subida, depois enfrente Zeus. Mostre:
  - o raio (alvo no chão que enche e fecha);
  - a varrida de perto;
  - a descarga a meia distância.
- **Reserva:**
  - `Drive/08_validacao/v14/v14b/clip_zeus_descarga_varrida_raio.mp4`;
  - prancha `Drive/08_validacao/v14/v14b/zeus_ataques_prancha.jpg`.
- **Falar:**
  - cada pose do sprite renderizado (preparo → golpe → recuperação) está sincronizada com o aviso desenhado em código;
  - a área marcada no chão é exatamente a zona de dano;
  - na recuperação aparece a janela "ATAQUE!";
  - no Difícil, os tempos encolhem, mas o aviso da varrida nunca fica abaixo de 0,85 s.

## 5:15–6:30 · Desafios técnicos

Escolha 3 ou 4:

1. **Ler o golpe.** Avisos com a área real de dano, legíveis em qualquer piso (contorno escuro e traço claro). Testados por robôs que jogam lendo os avisos.
2. **Sprites de 3D com cara de jogo 2D.** Câmera e luz fixas, quadril travado, arma presa ao punho por PCA do cabo. O mesmo tamanho e os mesmos pés para dez personagens.
3. **Personagem "pisando" na pintura.** O piso é medido na arte (primeira linha opaca) e o herói é assentado ao entrar e ao voltar, em rampas inclusive. Antes/depois em `Drive/08_validacao/v14/v14/pes_antes` e `pes_depois`.
4. **Garantir que nada quebra.** São 191 testes automáticos, muitos a 30 e 60 fps e com teclas remapeadas, e todos passam numa cópia limpa do repositório. Os saves das versões antigas continuam abrindo.
5. **Exportar.** Um único `.exe`/`.x86_64` com o PCK embutido, sem testes e sem arte de produção. A conferência do pacote é feita por script.

## 6:30–7:00 · Fechamento

- **Mostrar:** `docs/imagens/08_escolha_final.jpg` (a escolha), sem revelar os desfechos.
- **Falar:** onde baixar (Drive `09_entrega_v14/`), o repositório no GitHub e a documentação em `docs/`.

## Checklist antes de apresentar

- [ ] Jogo v14 extraído e aberto uma vez no computador da apresentação (Windows nativo ainda pendente de teste).
- [ ] Os 3 saves de atalho à mão e a pasta de save localizada.
- [ ] Clipes de reserva baixados localmente: Galeria, grade de Ares, ataques de Zeus.
- [ ] Som do computador ligado (a música e os avisos fazem parte da demonstração).
- [ ] Dificuldade Fácil para a demonstração, para os avisos com texto aparecerem.
