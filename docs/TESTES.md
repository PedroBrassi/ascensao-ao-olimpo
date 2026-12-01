# Testes

## Como rodar

```
python ferramentas/rodar_testes.py --godot <Godot 4.7.2> [filtro]
python ferramentas/rodar_testes.py --godot <Godot 4.7.2> --de 0 --ate 50 --tempo 70
```

**Como o runner trabalha:**
- Cada teste abre a Godot sem janela (`--headless`) e começa de um save conhecido (`Projeto/testes/saves/*.json`).
- O teste passa quando a saída contém todos os trechos esperados. O runner imprime `PASSOU` ou `FALHOU` e, no fim, "Tudo certo".
- O progresso e as teclas de quem roda os testes são guardados antes e devolvidos no fim.

**Opções:**
- `filtro`: roda só os testes cujo nome contém o texto (`estige`, `remap`, `zeus`…).
- `--de` / `--ate`: dividem em lotes.
- `--tempo`: é o limite por teste, em segundos.

**Na prática:**
- Os testes rodam com `--fixed-fps 30` ou `60`, porque muitos repetem o mesmo cenário nas duas taxas.
- Em disco local, os 191 levam cerca de 7 minutos.
- Para isolar o save, defina `XDG_DATA_HOME` (Linux).

## O que é coberto (191 entradas)

| Grupo | Exemplos de entradas | Arquivos |
|---|---|---|
| Fase 1 | prólogo completo e pulado, morte no Jardim, espelho, galeria (interromper ilusão, desalinhar e corrigir, dica só se demorar), santuário (golpe final, tecla presa, Esc, sair pelo menu) | `teste_fase1.gd`, `teste_fase1_fluxo.gd`, `teste_galeria.gd`, `teste_santuario_narrativa.gd`, `teste_portal_santuario.gd`, `teste_jardim_retomada.gd` |
| Portais e retomada | portal Afrodite→Ares, retomada pelo menu em cada fase, save antigo com ponto seguro | `teste_portal.gd`, `teste_portal_olimpo.gd`, `teste_retomada_subida.gd`, `teste_jardim_retomada.gd` |
| Ares | portões a 30/60 fps, partida inteira por teclado (também remapeada), antecâmara, ciclo, vitória, narrativa | `teste_partida_ares.gd`, `teste_entrada_ares.gd`, `teste_ares_*.gd` |
| Poderes | um poder por fase, Bênção, Escudo, troca na vitória, Passo, Salto | `teste_bencao.gd`, `teste_poderes.gd`, `teste_espada.gd` |
| Hades | corrente do Estige (Fácil, Médio e Difícil; remap; já partida), Estige→trono, rota/alavanca, luta só com Escudo, desfecho e atril | `teste_corrente_estige.gd`, `teste_estige.gd`, `teste_estige_trono.gd`, `teste_hades_*.gd` |
| Poseidon | onda da praia, travessia (queda, aviso, lugar seguro), ruínas, Abismo com pulo/recuo ou com Passo, desfecho | `teste_onda_praia.gd`, `teste_ruinas_travessia.gd`, `teste_travessia.gd`, `teste_poseidon_*.gd` |
| Zeus | fundações e subida (janela do salto a 30/60, remap, Médio), portal do Olimpo, ciclo, dois raios, combate completo Médio/Difícil, descarga, desfechos romper/entregar, carga cancelada, Esc no epílogo, retomada no salão e na escolha | `teste_fundacoes.gd`, `teste_subida.gd`, `teste_subida_salto.gd`, `teste_zeus_*.gd` |
| Dificuldade, teclas e saída | Fácil, Médio, Difícil e escolha no Novo jogo; teclas redefinidas; sair do jogo | `teste_dificuldade.gd`, `teste_controles.gd`, `teste_saida.gd` |
| Entradas | herói assentado no piso ao entrar e ao voltar (Arquivos, arena de Poseidon, escadaria) | `auditoria_entradas.gd`, `teste_pes_santuario.gd` |
| Ritmo e efeitos | prévia do ritmo variado do Estige, desintegração dos 5 deuses | `teste_ritmo_estige.gd`, `teste_desintegrar.gd` |

`testes/verificar_scripts.gd` compila todos os scripts do projeto.

**Fora do runner:**
- **Robôs** (`testes/bots/bot_chefe.gd`, `bot_travessia.gd`): jogam lendo os avisos com tempo de reação configurável, para medir dificuldade.
- **Capturas e clipes** (`testes/visuais/captura.gd`, `captura_*.gd`, `clipe_*.gd`): para revisão visual, rodam com `xvfb-run` e `--rendering-driver opengl3`.

## Conferência de uma build exportada

O template de release ignora `-s`. Por isso o pacote é testado com o binário do **editor** apontando para o executável:

```
Godot_v4.7.2 --main-pack AscensaoAoOlimpo.x86_64 -s teste_build.gd -- <pasta>
```

Os scripts usados na entrega e na publicação estão em `_revisao/entrega_v14/teste_build.gd` e `_revisao/publicacao/validacao/teste_publicacao.gd`. As cópias ficam no Drive, em `08_validacao/v14/entrega` e `08_validacao/publicacao_github`. Eles cobrem:

- menu e Continuar com save antigo;
- controles, pausa e música;
- Novo jogo até o Jardim;
- os dois finais;
- Rever o final.

Para listar o conteúdo do pacote, use `listar_pck.gd`, guardado na mesma pasta.
