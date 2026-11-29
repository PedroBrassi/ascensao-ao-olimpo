#!/usr/bin/env python3
"""Roda os testes automáticos do jogo (Godot headless) e mostra PASSOU/FALHOU para cada um.

Uso:  python ferramentas/rodar_testes.py --godot <caminho do executável da Godot 4.7.2> [filtro]
      (o filtro roda só os testes cujo nome contém o texto, ex.: "estige")

O progresso salvo do jogador é guardado antes e devolvido no fim: cada teste começa de um save conhecido
(Projeto/testes/saves/*.json). Os testes visuais (testes/visuais) e os robôs (testes/bots) não entram aqui.
"""
import argparse, os, shutil, subprocess, sys, time
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent / "Projeto"
SAVES = RAIZ / "testes" / "saves"
# nome, save inicial, fps, script, argumentos, trechos que precisam aparecer na saída
TESTES = [
    ("fase1 fluxo completo", "jardim", 30, "teste_fase1_fluxo.gd", ["completo"], ["páginas=6 (voz=true, tarefa=true)", "Encontre o espelho de Afrodite", "dica mover some ao andar=true", "dica do espelho=true", "FALTA: VENCER O ESPINHEIRO", "dica pular=true", "passou a coluna=true", "GALERIA DOS ESPELHOS", "viram aquela noite"]),
    ("fase1 pular prólogo", "jardim", 30, "teste_fase1_fluxo.gd", ["pular"], ["objetivo ao entrar='Encontre o espelho de Afrodite"]),
    ("fase1 morte no jardim", "jardim", 30, "teste_fase1_fluxo.gd", ["morte"], ["TENTE NOVAMENTE", "vida=3/3", "tentativas 3 → 3"]),
    ("fase1 interagir remapeado", "jardim", 30, "teste_fase1_fluxo.gd", ["remap"], ["tecla=F", "(F)", "E girou=false"]),
    ("fase1 jardim", "jardim", 30, "teste_fase1.gd", ["jardim"], ['"portal_liberado": 2', "sala_espelhos.tscn"]),
    ("fase1 contato", "afrodite", 30, "teste_fase1.gd", ["contato"], ["vida 3 -> 1"]),
    ("fase1 vitória", "afrodite", 30, "teste_fase1.gd", ["vitoria"], ["bencao=true", "cena depois = res://cenas/areas/area03_ares.tscn"]),
    ("galeria interromper ilusão", "jardim", 30, "teste_galeria.gd", ["interromper"], ["1º espelho antes=4 depois=4", "luz depois='m2'", "marca NO LUGAR na peça=true", "santuário=true"]),
    ("galeria desalinhar e corrigir", "jardim", 30, "teste_galeria.gd", ["desalinhar"], ["1º espelho 4 → 5", "2º preservado=true", "luz logo depois=''", "marca DESALINHADO na peça=true", "dica de correção aos -1.0 s", "corrigiu=true"]),
    ("galeria dica só se demorar", "jardim", 30, "teste_galeria.gd", ["demorar"], ["dica de correção aos 8.0 s", "corrigiu=true"]),
    ("galeria resolver antes", "jardim", 30, "teste_galeria.gd", ["antes"], ["ilusão apareceu=false", "santuário=true"]),
    ("galeria interagir remapeado", "jardim", 30, "teste_galeria.gd", ["remap"], ["tecla=F", "E girou=false", "F levou a luz ao 2º=true"]),
    ("jardim morte e menu (sem ponto seguro)", "jardim", 30, "teste_jardim_retomada.gd", ["morte_menu"], ["pedestal removido=true", "volta x=230 vida=3", "retomada x=230"]),
    ("jardim save antigo com ponto seguro", "jardim", 30, "teste_jardim_retomada.gd", ["save_antigo"], ["teste_afrodite.tscn", "retomada no Jardim x=230", "espelho resolvido mantido=true"]),
    ("santuário golpe forte e tecla presa", "jardim", 30, "teste_santuario_narrativa.gd", ["forte"], ["vida após o golpe=1", "piso emitido 1×", "contenção 1×", "tecla presa: 0, solta: 0", "dica do golpe=true", "morreu 1×", "essência=1 bênção=true", "dano depois=false", "Perdeu: o som da risada", "fortaleza de Ares guarda"]),
    ("santuário dois acertos", "jardim", 30, "teste_santuario_narrativa.gd", ["simultaneos"], ["vida após o golpe=1", "piso emitido 1×", "contenção 1×", "morreu 1×"]),
    ("santuário pulando com Esc", "jardim", 30, "teste_santuario_narrativa.gd", ["esc"], ["após Esc: 0", "golpes finais=1", "Perdeu: o som da risada", "Siga para a fortaleza de Ares", "fortaleza de Ares guarda"]),
    ("santuário sair pelo menu", "jardim", 30, "teste_santuario_narrativa.gd", ["menu"], ["cena salva=area03_ares.tscn", "Portões: cena=area03_ares.tscn bênção=true"]),
    ("santuário morte sem repetir conversa", "jardim", 30, "teste_santuario_narrativa.gd", ["morte"], ["TENTE NOVAMENTE", "conversa ativa=false", "estado='luta'"]),
    ("fase1 novo jogo até os portões", "jardim", 30, "teste_fase1_fluxo.gd", ["ate_ares"], ["Afrodite com 1 após golpe de 50", "Perdeu: o som da risada", "mapa=true", "Portões=area03_ares.tscn", "bênção=true", "essência=1", "fortaleza de Ares guarda"]),
    ("portal afrodite→ares", "afrodite", 30, "teste_portal.gd", ["res://cenas/chefes/chefe_afrodite.tscn", "entrar"], ["entrou → res://cenas/areas/area03_ares.tscn"]),
    ("portal retomada menu", "afrodite", 30, "teste_portal.gd", ["res://cenas/chefes/chefe_afrodite.tscn", "menu"], ["→ res://cenas/areas/area03_ares.tscn"]),
    ("portões ares 60 fps", "ares", 60, "teste_entrada_ares.gd", [], ["vigia caiu com a Bênção=true", "dano levado no espartano=0", "dentro da arena=true", "cena=res://cenas/areas/antecamara_ares.tscn"]),
    ("portões ares 30 fps", "ares", 30, "teste_entrada_ares.gd", [], ["vigia caiu com a Bênção=true", "dano levado no espartano=0", "dentro da arena=true", "cena=res://cenas/areas/antecamara_ares.tscn"]),
    ("partida ares 30 fps", "afrodite", 30, "teste_partida_ares.gd", ["normal"], ["x máximo andando contra o fogo=585", "Bênção atravessou 2× e o vigia caiu=true", "vida mínima=3", "saiu aos", "com a passagem livre=true", "antecâmara abriu=true", "arena=chefe_ares.tscn"]),
    ("partida ares 60 fps", "afrodite", 60, "teste_partida_ares.gd", ["normal"], ["x máximo andando contra o fogo=585", "Bênção atravessou 2× e o vigia caiu=true", "vida mínima=3", "saiu aos", "com a passagem livre=true", "antecâmara abriu=true", "arena=chefe_ares.tscn"]),
    ("partida ares remap 30 fps", "afrodite", 30, "teste_partida_ares.gd", ["remap"], ["x máximo andando contra o fogo=585", "Bênção atravessou 2× e o vigia caiu=true", "vida mínima=3", "saiu aos", "com a passagem livre=true", "antecâmara abriu=true", "arena=chefe_ares.tscn", "K disparou com magia em L=false"]),
    ("partida ares remap 60 fps", "afrodite", 60, "teste_partida_ares.gd", ["remap"], ["x máximo andando contra o fogo=585", "Bênção atravessou 2× e o vigia caiu=true", "vida mínima=3", "saiu aos", "com a passagem livre=true", "antecâmara abriu=true", "arena=chefe_ares.tscn", "K disparou com magia em L=false"]),
    ("percurso ares desde o santuário", "afrodite", 60, "teste_ares_percurso.gd", ["desde_santuario"], ["Bênção ganha=true", "dica antes de esperar=''", "lance através do fogo", "1ª tentativa bloqueada de frente=true", "abriu a grade", "magia passou por cima 1×", "O portão de Ares se fechou", "Como o guarda da antecâmara"]),
    ("percurso ares tecla remapeada", "afrodite", 30, "teste_ares_percurso.gd", ["remap"], ["bloqueada de frente=true", "abriu a grade", "K disparou com magia em L=false"]),
    ("antecâmara morte", "afrodite", 60, "teste_ares_percurso.gd", ["morte"], ["TENTE NOVAMENTE", "tentativas 3 → 2", "recomeçou na antecâmara=true", "grade fechada=true"]),
    ("antecâmara retomada menu", "afrodite", 60, "teste_ares_percurso.gd", ["menu"], ["cena salva=antecamara_ares.tscn", "Continuar → antecamara_ares.tscn", "bênção=true"]),
    ("bênção ensino ares", "afrodite", 60, "teste_bencao.gd", ["ensino_ares"], ["vigia morto=true, fogo=false"]),
    ("bênção escudo ares", "afrodite", 60, "teste_bencao.gd", ["escudo_ares"], ["vida 12->12, bloqueios 0->1", "na abertura: vida 12->11"]),
    ("bênção morte/reinício", "afrodite", 60, "teste_bencao.gd", ["morte_reinicio"], ["tem_bencao=true"]),
    ("bênção save antigo", "afrodite", 60, "teste_bencao.gd", ["save_antigo"], ["tem_bencao=false"]),  # essência 2 = fase de Hades: o poder é o Escudo
    ("bênção bloqueada", "afrodite", 60, "teste_bencao.gd", ["sem_bencao"], ["tem_bencao=false | projéteis após K = 0"]),
    ("bênção ganha", "afrodite", 60, "teste_bencao.gd", ["vitoria_afrodite"], ["antes=false depois=true"]),
    ("poderes: um por fase", "ares", 60, "teste_poderes.gd", ["regra"], ["0:- 1:afrodite* 2:ares 3:hades 4:poseidon 5:zeus"]),
    ("poderes: escudo de ares", "hades", 60, "teste_poderes.gd", ["escudo"], ["poder=ares", "K lança pétalas=false", "golpe bloqueado=true", "fica em recarga=true", "sem escudo perde 1"]),
    ("poderes: troca na vitória", "ares", 60, "teste_poderes.gd", ["vitoria_ares"], ["poder agora=ares", "Escudo de Ares", "Bênção de Afrodite se apagou"]),
    ("poderes: passo das sombras", "hades", 60, "teste_poderes.gd", ["passo"], ["poder=hades", "em névoa=true", "passou do chefe=true", "dano na névoa=0", "empurrão de onda na névoa=false", "recarga logo depois=true"]),
    ("poderes: salto da maré", "zeus", 60, "teste_poderes.gd", ["salto"], ["poder=poseidon", "usado no ar=true", "volta ao tocar o chão=true"]),
    ("ares ciclo", "ares", 60, "teste_ares_ciclo.gd", [], ["estocada evitada=true", "contra-ataque acertou=true", "bloqueado=true"]),
    ("ares vitória", "ares", 60, "teste_ares_vitoria.gd", [], ["essencia=2", "cena salva = res://cenas/areas/sala_arquivos.tscn"]),
    ("ares narrativa golpe forte e tecla presa 30 fps", "ares", 30, "teste_ares_narrativa.gd", ["forte"], ["vida após o golpe=1", "piso 1×", "rendição 1×", "golpes finais=1", "morreu 1×", "painel 1×", "Perdeu: o medo que o fazia recuar", "essência=2 poder=ares", "dano depois=false", "cena salva=sala_arquivos.tscn", "Antes eu recuava.", "Antes você tinha medo.", "não recuou=true", "Desça pela brecha", "Falta examinar o registro", "Cidade dos Condenados.' (HUD", "corrente=true", "tecla presa: 0, solta: 0", "dica do golpe=true"]),
    ("ares narrativa golpe forte 60 fps", "ares", 60, "teste_ares_narrativa.gd", ["forte"], ["vida após o golpe=1", "piso 1×", "rendição 1×", "golpes finais=1", "morreu 1×", "painel 1×", "Perdeu: o medo que o fazia recuar", "essência=2 poder=ares", "dano depois=false", "cena salva=sala_arquivos.tscn", "Antes eu recuava.", "Antes você tinha medo.", "não recuou=true", "Desça pela brecha", "Falta examinar o registro", "Cidade dos Condenados.' (HUD", "corrente=true", "tecla presa: 0, solta: 0", "dica do golpe=true"]),
    ("ares narrativa dois acertos", "ares", 30, "teste_ares_narrativa.gd", ["simultaneos"], ["vida após o golpe=1", "piso 1×", "rendição 1×", "golpes finais=1", "morreu 1×", "painel 1×", "Perdeu: o medo que o fazia recuar", "essência=2 poder=ares", "dano depois=false", "cena salva=sala_arquivos.tscn", "Antes eu recuava.", "Antes você tinha medo.", "não recuou=true", "Desça pela brecha", "Falta examinar o registro", "Cidade dos Condenados.' (HUD", "corrente=true"]),
    ("ares narrativa pulando com Esc", "ares", 30, "teste_ares_narrativa.gd", ["esc"], ["vida após o golpe=1", "piso 1×", "rendição 1×", "golpes finais=1", "morreu 1×", "painel 1×", "Perdeu: o medo que o fazia recuar", "essência=2 poder=ares", "dano depois=false", "cena salva=sala_arquivos.tscn", "Antes eu recuava.", "Antes você tinha medo.", "não recuou=true", "Desça pela brecha", "Falta examinar o registro", "Cidade dos Condenados.' (HUD", "corrente=true", "após Esc: 0"]),
    ("ares narrativa concessão única", "ares", 30, "teste_ares_narrativa.gd", ["unica"], ["vida após o golpe=1", "piso 1×", "rendição 1×", "golpes finais=1", "morreu 1×", "painel 1×", "Perdeu: o medo que o fazia recuar", "essência=2 poder=ares", "dano depois=false", "cena salva=sala_arquivos.tscn", "Antes eu recuava.", "Antes você tinha medo.", "não recuou=true", "Desça pela brecha", "Falta examinar o registro", "Cidade dos Condenados.' (HUD", "corrente=true", "depois da 2ª vitória: 2"]),
    ("ares narrativa sair pelo menu", "ares", 30, "teste_ares_narrativa.gd", ["menu"], ["cena salva=sala_arquivos.tscn", "Continuar → sala_arquivos.tscn", "essência=2 poder=ares"]),
    ("estige corrente fácil 30 fps", "hades", 30, "teste_corrente_estige.gd", ["normal", "0"], ["acertos=3 erros=2", "4:ultimo Δx=0", "1:bloco Δx=0", "dica após 2 erros=true", "antes do golpe=true", "pronto nos avisos=[true, true, true, true, true]", "inimigos antes=0 depois=1", "salvo=true", "Uma alma sai da névoa", "vida 3→3", "com 'K'"]),
    ("estige corrente médio 30 fps", "hades", 30, "teste_corrente_estige.gd", ["normal", "1"], ["acertos=3 erros=2", "4:ultimo Δx=0", "1:bloco Δx=0", "dica após 2 erros=true", "antes do golpe=true", "pronto nos avisos=[true, true, true, true, true]", "inimigos antes=0 depois=1", "salvo=true", "Uma alma sai da névoa", "vida 3→1", "com 'K'"]),
    ("estige corrente difícil 60 fps", "hades", 60, "teste_corrente_estige.gd", ["normal", "2"], ["acertos=3 erros=2", "4:ultimo Δx=0", "1:bloco Δx=0", "dica após 2 erros=true", "antes do golpe=true", "pronto nos avisos=[true, true, true, true, true]", "inimigos antes=0 depois=1", "salvo=true", "Uma alma sai da névoa", "vida 3→1", "com 'K'"]),
    ("estige corrente fácil 60 fps", "hades", 60, "teste_corrente_estige.gd", ["normal", "0"], ["acertos=3 erros=2", "4:ultimo Δx=0", "1:bloco Δx=0", "dica após 2 erros=true", "antes do golpe=true", "pronto nos avisos=[true, true, true, true, true]", "inimigos antes=0 depois=1", "salvo=true", "Uma alma sai da névoa", "vida 3→3", "com 'K'"]),
    ("estige corrente remap 30 fps", "hades", 30, "teste_corrente_estige.gd", ["remap", "2"], ["acertos=3 erros=2", "4:ultimo Δx=0", "1:bloco Δx=0", "dica após 2 erros=true", "antes do golpe=true", "pronto nos avisos=[true, true, true, true, true]", "inimigos antes=0 depois=1", "salvo=true", "Uma alma sai da névoa", "vida 3→1", "com 'L'", "K com remap ergueu=false"]),
    ("estige corrente remap 60 fps", "hades", 60, "teste_corrente_estige.gd", ["remap", "1"], ["acertos=3 erros=2", "4:ultimo Δx=0", "1:bloco Δx=0", "dica após 2 erros=true", "antes do golpe=true", "pronto nos avisos=[true, true, true, true, true]", "inimigos antes=0 depois=1", "salvo=true", "Uma alma sai da névoa", "vida 3→1", "com 'L'", "K com remap ergueu=false"]),
    ("estige corrente já partida (salvo)", "hades", 30, "teste_corrente_estige.gd", ["salvo", "0"], ["desafio ativo=false (poste e coluna no cais=true)", "inimigos em cena=1"]),
    ("estige→trono completo 30 fps", "hades", 30, "teste_estige_trono.gd", ["completo"], ["contador antes das almas=''", "depois='INIMIGOS  3 / 3'", "almas em cena no máx=1", "avisos juntos=0", "recarga depois=true", "contra-ataque=true", "alavanca reagiu antes de puxar=true, ruínas espiaram=true", "puxou=true", "próximo ponto=[0, 1, 2, 3]", "subtítulo=true, Hades parado na conversa=true, falas=4", "registros da família estão com Hades", "corrente partiu", "vida 3→3"]),
    ("estige→trono completo 60 fps", "hades", 60, "teste_estige_trono.gd", ["completo"], ["contador antes das almas=''", "depois='INIMIGOS  3 / 3'", "almas em cena no máx=1", "avisos juntos=0", "recarga depois=true", "contra-ataque=true", "alavanca reagiu antes de puxar=true, ruínas espiaram=true", "puxou=true", "próximo ponto=[0, 1, 2, 3]", "subtítulo=true, Hades parado na conversa=true, falas=4", "registros da família estão com Hades", "corrente partiu", "vida 3→3"]),
    ("estige→trono retomada 60 fps", "hades", 60, "teste_estige_trono.gd", ["retomada"], ["contador antes das almas=''", "depois='INIMIGOS  3 / 3'", "almas em cena no máx=1", "avisos juntos=0", "recarga depois=true", "contra-ataque=true", "alavanca reagiu antes de puxar=true, ruínas espiaram=true", "puxou=true", "próximo ponto=[0, 1, 2, 3]", "subtítulo=true, Hades parado na conversa=true, falas=4", "registros da família estão com Hades", "entradas no Estige=1", "vida 3→3"]),
    ("estige→trono esquiva", "hades", 30, "teste_estige_trono.gd", ["esquiva"], ["contador antes das almas=''", "depois='INIMIGOS  3 / 3'", "almas em cena no máx=1", "avisos juntos=0", "recarga depois=true", "contra-ataque=true", "alavanca reagiu antes de puxar=true, ruínas espiaram=true", "puxou=true", "próximo ponto=[0, 1, 2, 3]", "subtítulo=true, Hades parado na conversa=true, falas=4", "registros da família estão com Hades", "recuou do aviso"]),
    ("estige→trono remap 30 fps", "hades", 30, "teste_estige_trono.gd", ["remap"], ["contador antes das almas=''", "depois='INIMIGOS  3 / 3'", "almas em cena no máx=1", "avisos juntos=0", "recarga depois=true", "contra-ataque=true", "alavanca reagiu antes de puxar=true, ruínas espiaram=true", "puxou=true", "próximo ponto=[0, 1, 2, 3]", "subtítulo=true, Hades parado na conversa=true, falas=4", "registros da família estão com Hades", "E com remap puxou=false"]),
    ("estige→trono remap 60 fps", "hades", 60, "teste_estige_trono.gd", ["remap"], ["contador antes das almas=''", "depois='INIMIGOS  3 / 3'", "almas em cena no máx=1", "avisos juntos=0", "recarga depois=true", "contra-ataque=true", "alavanca reagiu antes de puxar=true, ruínas espiaram=true", "puxou=true", "próximo ponto=[0, 1, 2, 3]", "subtítulo=true, Hades parado na conversa=true, falas=4", "registros da família estão com Hades", "E com remap puxou=false"]),
    ("estige→trono morte", "hades", 30, "teste_estige_trono.gd", ["morte"], ["contador antes das almas=''", "depois='INIMIGOS  3 / 3'", "almas em cena no máx=1", "avisos juntos=0", "recarga depois=true", "contra-ataque=true", "alavanca reagiu antes de puxar=true, ruínas espiaram=true", "puxou=true", "próximo ponto=[0, 1, 2, 3]", "subtítulo=true, Hades parado na conversa=true, falas=4", "registros da família estão com Hades", "entradas no Estige=2", "tela='TENTE NOVAMENTE' salvo=true"]),
    ("estige→trono menu", "hades", 30, "teste_estige_trono.gd", ["menu"], ["contador antes das almas=''", "depois='INIMIGOS  3 / 3'", "almas em cena no máx=1", "avisos juntos=0", "recarga depois=true", "contra-ataque=true", "alavanca reagiu antes de puxar=true, ruínas espiaram=true", "puxou=true", "próximo ponto=[0, 1, 2, 3]", "subtítulo=true, Hades parado na conversa=true, falas=4", "registros da família estão com Hades", "entradas no Estige=2", "\"desafio\": false, \"salvo\": true"]),
    ("estige rota", "hades", 60, "teste_estige.gd", ["lateral"], ["saiu para res://cenas/chefes/chefe_hades.tscn"]),
    ("estige sem alavanca", "hades", 60, "teste_estige.gd", ["lateral_sem_alavanca"], ["não chegou à saída"]),
    ("estige trancada", "hades", 60, "teste_estige.gd", ["trancada"], ["alavanca abriu = false"]),
    ("estige ponte", "hades", 60, "teste_estige.gd", ["ponte"], ["não sai da área = true"]),
    ("estige reinício", "hades", 60, "teste_estige.gd", ["reinicio"], ["aberta depois de reiniciar = false"]),
    ("hades luta só Escudo 30 fps", "hades", 30, "teste_hades_luta.gd", ["escudo", "0"], ["venceu=true", "golpes sofridos=0", "bloqueios=8"]),
    ("hades luta só Escudo 60 fps difícil", "hades", 60, "teste_hades_luta.gd", ["escudo", "2"], ["venceu=true", "golpes sofridos=0", "bloqueios=8"]),
    ("hades luta saindo da faixa 30 fps", "hades", 30, "teste_hades_luta.gd", ["esquiva", "0"], ["venceu=true", "golpes sofridos=0", "bloqueios=0"]),
    ("hades luta saindo da faixa 60 fps difícil", "hades", 60, "teste_hades_luta.gd", ["esquiva", "2"], ["venceu=true", "golpes sofridos=0", "bloqueios=0"]),
    ("hades ciclo", "hades", 60, "teste_hades_ciclo.gd", [], ["vida herói 3 -> 3", "contra-ataque nas correntes acertou=true", "desviou=true"]),
    ("hades vitória", "hades", 60, "teste_hades_vitoria.gd", [], ["essencia=3", "cena salva = res://cenas/areas/area07_poseidon.tscn", "cena depois = res://cenas/areas/area07_poseidon.tscn"]),
    ("hades desfecho golpe forte 30 fps", "hades", 30, "teste_hades_narrativa.gd", ["forte"], ["vida após o golpe=1", "piso 1×", "rendição 1×", "Os registros são autênticos. Leia o que veio buscar.", "golpes finais=1", "quadros=[0, 1, 2]", "morreu 1×", "painel 1×", "Perdeu: o calor das próprias mãos.", "O Escudo de Ares se apagou.", "essência=3 poder=hades", "dano depois=false", "cena salva=area07_poseidon.tscn", "Ruínas Alagadas, onde Poseidon guarda", "praia:", "onda=true poder=hades", "braseiros apagados=4", "subtítulo=true", "dica do golpe=true"]),
    ("hades desfecho golpe forte 60 fps", "hades", 60, "teste_hades_narrativa.gd", ["forte"], ["vida após o golpe=1", "piso 1×", "rendição 1×", "Os registros são autênticos. Leia o que veio buscar.", "golpes finais=1", "quadros=[0, 1, 2]", "morreu 1×", "painel 1×", "Perdeu: o calor das próprias mãos.", "O Escudo de Ares se apagou.", "essência=3 poder=hades", "dano depois=false", "cena salva=area07_poseidon.tscn", "Ruínas Alagadas, onde Poseidon guarda", "praia:", "onda=true poder=hades", "braseiros apagados=4", "subtítulo=true", "dica do golpe=true"]),
    ("hades desfecho dois acertos", "hades", 30, "teste_hades_narrativa.gd", ["simultaneos"], ["vida após o golpe=1", "piso 1×", "rendição 1×", "Os registros são autênticos. Leia o que veio buscar.", "golpes finais=1", "quadros=[0, 1, 2]", "morreu 1×", "painel 1×", "Perdeu: o calor das próprias mãos.", "O Escudo de Ares se apagou.", "essência=3 poder=hades", "dano depois=false", "cena salva=area07_poseidon.tscn", "Ruínas Alagadas, onde Poseidon guarda", "praia:", "onda=true poder=hades", "braseiros apagados=4", "subtítulo=true"]),
    ("hades desfecho pulando com Esc", "hades", 30, "teste_hades_narrativa.gd", ["esc"], ["vida após o golpe=1", "piso 1×", "rendição 1×", "Os registros são autênticos. Leia o que veio buscar.", "golpes finais=1", "quadros=[0, 1, 2]", "morreu 1×", "painel 1×", "Perdeu: o calor das próprias mãos.", "O Escudo de Ares se apagou.", "essência=3 poder=hades", "dano depois=false", "cena salva=area07_poseidon.tscn", "Ruínas Alagadas, onde Poseidon guarda", "praia:", "onda=true poder=hades", "braseiros apagados=4", "subtítulo=true", "após Esc: 0"]),
    ("hades desfecho tecla de ataque presa", "hades", 30, "teste_hades_narrativa.gd", ["presa"], ["vida após o golpe=1", "piso 1×", "rendição 1×", "Os registros são autênticos. Leia o que veio buscar.", "golpes finais=1", "quadros=[0, 1, 2]", "morreu 1×", "painel 1×", "Perdeu: o calor das próprias mãos.", "O Escudo de Ares se apagou.", "essência=3 poder=hades", "dano depois=false", "cena salva=area07_poseidon.tscn", "Ruínas Alagadas, onde Poseidon guarda", "praia:", "onda=true poder=hades", "braseiros apagados=4", "subtítulo=true", "tecla presa: 0, solta: 0"]),
    ("hades desfecho exame remapeado", "hades", 30, "teste_hades_narrativa.gd", ["remap"], ["vida após o golpe=1", "piso 1×", "rendição 1×", "Os registros são autênticos. Leia o que veio buscar.", "golpes finais=1", "quadros=[0, 1, 2]", "morreu 1×", "painel 1×", "Perdeu: o calor das próprias mãos.", "O Escudo de Ares se apagou.", "essência=3 poder=hades", "dano depois=false", "cena salva=area07_poseidon.tscn", "Ruínas Alagadas, onde Poseidon guarda", "praia:", "onda=true poder=hades", "braseiros apagados=4", "subtítulo=true", "E com remap examinou=false", "à direita (F)"]),
    ("hades desfecho ataque antes do exame", "hades", 30, "teste_hades_narrativa.gd", ["antes"], ["vida após o golpe=1", "piso 1×", "rendição 1×", "Os registros são autênticos. Leia o que veio buscar.", "golpes finais=1", "quadros=[0, 1, 2]", "morreu 1×", "painel 1×", "Perdeu: o calor das próprias mãos.", "O Escudo de Ares se apagou.", "essência=3 poder=hades", "dano depois=false", "cena salva=area07_poseidon.tscn", "Ruínas Alagadas, onde Poseidon guarda", "praia:", "onda=true poder=hades", "braseiros apagados=4", "subtítulo=true", "antes do exame: 0"]),
    ("hades desfecho concessão única", "hades", 30, "teste_hades_narrativa.gd", ["unica"], ["vida após o golpe=1", "piso 1×", "rendição 1×", "Os registros são autênticos. Leia o que veio buscar.", "golpes finais=1", "quadros=[0, 1, 2]", "morreu 1×", "painel 1×", "Perdeu: o calor das próprias mãos.", "O Escudo de Ares se apagou.", "essência=3 poder=hades", "dano depois=false", "cena salva=area07_poseidon.tscn", "Ruínas Alagadas, onde Poseidon guarda", "praia:", "onda=true poder=hades", "braseiros apagados=4", "subtítulo=true", "2ª vitória: 3"]),
    ("hades desfecho sair pelo menu", "hades", 30, "teste_hades_narrativa.gd", ["menu"], ["vida após o golpe=1", "piso 1×", "rendição 1×", "Os registros são autênticos. Leia o que veio buscar.", "golpes finais=1", "quadros=[0, 1, 2]", "morreu 1×", "painel 1×", "Perdeu: o calor das próprias mãos.", "O Escudo de Ares se apagou.", "essência=3 poder=hades", "dano depois=false", "cena salva=area07_poseidon.tscn", "Ruínas Alagadas, onde Poseidon guarda", "praia:", "onda=true poder=hades", "Continuar"]),
    ("onda praia 30 fps", "hades", 30, "teste_onda_praia.gd", ["normal", "0"], ["atravessou=true", "erros=2", "usou o Passo na travessia=true", "dica após 2 erros=true", "Passo 0.2/1.4 s", "contador antes=''", "inimigos antes=0 depois=1", "salvo=true", "vida 3→3", "com 'K'"]),
    ("onda praia 60 fps difícil", "hades", 60, "teste_onda_praia.gd", ["normal", "2"], ["atravessou=true", "erros=2", "usou o Passo na travessia=true", "dica após 2 erros=true", "Passo 0.2/1.4 s", "contador antes=''", "inimigos antes=0 depois=1", "salvo=true", "vida 3→1", "com 'K'"]),
    ("onda praia remap 30 fps médio", "hades", 30, "teste_onda_praia.gd", ["remap", "1"], ["atravessou=true", "erros=2", "usou o Passo na travessia=true", "dica após 2 erros=true", "Passo 0.2/1.4 s", "contador antes=''", "inimigos antes=0 depois=1", "salvo=true", "vida 3→1", "com 'L'", "K com remap virou névoa=false"]),
    ("onda praia remap 60 fps", "hades", 60, "teste_onda_praia.gd", ["remap", "0"], ["atravessou=true", "erros=2", "usou o Passo na travessia=true", "dica após 2 erros=true", "Passo 0.2/1.4 s", "contador antes=''", "inimigos antes=0 depois=1", "salvo=true", "vida 3→3", "com 'L'", "K com remap virou névoa=false"]),
    ("onda praia já atravessada (salvo)", "hades", 30, "teste_onda_praia.gd", ["salvo", "0"], ["onda ativa=false (blocos na areia=true)", "parede=false", "inimigos em cena=1"]),
    ('ruínas travessia 30 fps', "hades", 30, "teste_ruinas_travessia.gd", ['normal'], ['com o 1º vivo no máx=1', 'avisos juntos=0', 'golpes sofridos=0', 'portal=true', 'arena=chefe_poseidon.tscn', 'ABISMO DE ATLÂNTIDA', '1º atravessado com o Passo=true', 'contra-ataque pelas costas=true', 'falha=true', 'Passo oferecido=true', 'tentativas 3→3']),
    ('ruínas travessia 60 fps', "hades", 60, "teste_ruinas_travessia.gd", ['normal'], ['com o 1º vivo no máx=1', 'avisos juntos=0', 'golpes sofridos=0', 'portal=true', 'arena=chefe_poseidon.tscn', 'ABISMO DE ATLÂNTIDA', '1º atravessado com o Passo=true', 'contra-ataque pelas costas=true', 'falha=true', 'Passo oferecido=true', 'tentativas 3→3']),
    ('ruínas travessia passo na onda 30 fps', "hades", 30, "teste_ruinas_travessia.gd", ['passo'], ['com o 1º vivo no máx=1', 'avisos juntos=0', 'golpes sofridos=0', 'portal=true', 'arena=chefe_poseidon.tscn', 'ABISMO DE ATLÂNTIDA', 'Passo oferecido=true']),
    ('ruínas travessia passo na onda 60 fps', "hades", 60, "teste_ruinas_travessia.gd", ['passo'], ['com o 1º vivo no máx=1', 'avisos juntos=0', 'golpes sofridos=0', 'portal=true', 'arena=chefe_poseidon.tscn', 'ABISMO DE ATLÂNTIDA', 'Passo oferecido=true']),
    ('ruínas travessia remap L', "hades", 30, "teste_ruinas_travessia.gd", ['remap'], ['com o 1º vivo no máx=1', 'avisos juntos=0', 'golpes sofridos=0', 'portal=true', 'arena=chefe_poseidon.tscn', 'ABISMO DE ATLÂNTIDA', '1º atravessado com o Passo=true']),
    ('ruínas afogado: recuar do aviso', "hades", 30, "teste_ruinas_travessia.gd", ['recuo'], ['com o 1º vivo no máx=1', 'avisos juntos=0', 'golpes sofridos=0', 'portal=true', 'arena=chefe_poseidon.tscn', 'ABISMO DE ATLÂNTIDA', 'recuou do aviso=true']),
    ('ruínas travessia queda', "hades", 30, "teste_ruinas_travessia.gd", ['queda'], ['com o 1º vivo no máx=1', 'avisos juntos=0', 'golpes sofridos=0', 'portal=true', 'arena=chefe_poseidon.tscn', 'ABISMO DE ATLÂNTIDA', 'quedas 1']),
    ("ruínas final: save após Hades → arena", "hades", 30, "teste_ruinas_travessia.gd", ["final"], ["fase_essencia=3 onda_praia=false", "HUD na praia: hades visível=true", "forma=protagonista_hades", "erros=0 atravessou=true", "golpes sofridos=0", "falha=true", "tentativas 3→3", "ABISMO DE ATLÂNTIDA"]),
    ('abismo reações pulo/recuo 30 fps', "hades", 30, "teste_poseidon_reacoes.gd", ['pulo'], ['sprites herói=protagonista_hades chefe=poseidon_reforma2', 'poder=hades', 'golpes sofridos: onda=0 tridente=0', 'área até 185 px, ponta do tridente em 185 px', 'Passos=0']),
    ('abismo reações pulo/recuo 60 fps', "hades", 60, "teste_poseidon_reacoes.gd", ['pulo'], ['sprites herói=protagonista_hades chefe=poseidon_reforma2', 'poder=hades', 'golpes sofridos: onda=0 tridente=0', 'área até 185 px, ponta do tridente em 185 px', 'Passos=0']),
    ('abismo reações Passo 30 fps', "hades", 30, "teste_poseidon_reacoes.gd", ['passo'], ['sprites herói=protagonista_hades chefe=poseidon_reforma2', 'poder=hades', 'golpes sofridos: onda=0 tridente=0', 'área até 185 px, ponta do tridente em 185 px']),
    ('abismo reações Passo 60 fps', "hades", 60, "teste_poseidon_reacoes.gd", ['passo'], ['sprites herói=protagonista_hades chefe=poseidon_reforma2', 'poder=hades', 'golpes sofridos: onda=0 tridente=0', 'área até 185 px, ponta do tridente em 185 px']),
    ("poseidon fluxo", "hades", 60, "teste_poseidon_fluxo.gd", [], ["portal da área 07 aberto=true", "mergulho=true", "arena=res://cenas/chefes/chefe_poseidon.tscn"]),
    ("travessia aviso andando", "hades", 60, "teste_travessia.gd", ["andando"], ["PULE! apareceu"]),
    ("travessia aviso parado", "hades", 60, "teste_travessia.gd", ["parado"], ["PULE! apareceu"]),
    ("travessia queda", "hades", 60, "teste_travessia.gd", ["queda"], ["vida 3 -> 3 | tentativas 3 -> 3"]),
    ("travessia reinício", "hades", 60, "teste_travessia.gd", ["reinicio"], ["tentativas 3 -> 3"]),
    ("travessia lugar seguro", "hades", 60, "teste_travessia.gd", ["seguro"], ["PULE! nunca apareceu"]),
    ("travessia chegada", "hades", 60, "teste_travessia.gd", ["chegada"], ["cena atual = res://cenas/chefes/chefe_poseidon.tscn"]),
    ("poseidon ciclo", "hades", 30, "teste_poseidon_ciclo.gd", ["-"], ["vida herói 3 -> 3", "contra-ataque no tridente acertou=true"]),
    ("poseidon vitória", "hades", 60, "teste_poseidon_vitoria.gd", [], ["essencia=4", "cena depois = res://cenas/areas/area09_zeus.tscn"]),
    ("subida demonstração", "zeus", 60, "teste_subida.gd", ["demo"], ["raios 1 | acertos 0 | vida 3"]),
    ("subida desvia do raio", "zeus", 60, "teste_subida.gd", ["desvia"], ["acertos 0 | vida 3"]),
    ("subida fica no raio", "zeus", 60, "teste_subida.gd", ["parado"], ["acertos 1 | vida 2"]),
    ("subida escadaria inteira", "zeus", 60, "teste_subida.gd", ["subir"], ["cena = res://cenas/chefes/chefe_zeus.tscn", "quedas 0"]),
    ("subida morte", "zeus", 60, "teste_subida.gd", ["morte"], ["tentativas 3 -> 2"]),
    ("subida retomada", "zeus", 60, "teste_retomada_subida.gd", [], ["→ res://cenas/areas/subida_olimpo.tscn"]),
    ("zeus ciclo", "zeus", 60, "teste_zeus_ciclo.gd", [], ["saiu da marca (vida herói 3 -> 3)", "fúria=true"]),
    ("zeus final", "zeus", 30, "teste_zeus_final.gd", ["romper"], ["jornada concluída=true", "Rever o final"]),
    ("dificuldade fácil", "ares", 60, "teste_dificuldade.gd", ["facil"], ["dicas=true", "dano=1"]),
    ("dificuldade médio", "ares", 60, "teste_dificuldade.gd", ["medio"], ["dicas=false", "preparação do deus=1.00", "dano=1"]),
    ("dificuldade difícil", "ares", 60, "teste_dificuldade.gd", ["dificil"], ["dicas=false", "preparação do deus=0.70", "vida perdida num golpe=2"]),
    ("dificuldade no novo jogo", "ares", 60, "teste_dificuldade.gd", ["menu"], ["painel aberto=true", "carregado=2"]),
] + [(f"desintegração {d}", s, 30, "teste_desintegrar.gd", [f"res://cenas/chefes/chefe_{d}.tscn"], ["desfaz=1.00 corpo visível=false"])
     for d, s in [("afrodite", "afrodite"), ("ares", "ares"), ("hades", "hades"), ("poseidon", "hades"), ("zeus", "zeus")]]

def pasta_dados() -> Path:
    if sys.platform.startswith("win"): return Path(os.environ["APPDATA"]) / "AscensaoOlimpo"
    if sys.platform == "darwin": return Path.home() / "Library/Application Support/AscensaoOlimpo"
    return Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share")) / "AscensaoOlimpo"

def main() -> int:
    ap = argparse.ArgumentParser(); ap.add_argument("--godot", required=True); ap.add_argument("filtro", nargs="?", default="")
    ap.add_argument("--tempo", type=int, default=90, help="limite por teste (s)")
    ap.add_argument("--de", type=int, default=0, help="roda a partir do teste N (contando de 0), para dividir em lotes")
    ap.add_argument("--ate", type=int, default=10**6, help="para antes do teste N")
    a = ap.parse_args()
    dados = pasta_dados(); dados.mkdir(parents=True, exist_ok=True); save = dados / "progresso_v1.json"; opcoes = dados / "opcoes.cfg"
    reserva = save.read_bytes() if save.exists() else None
    reserva_op = opcoes.read_bytes() if opcoes.exists() else None  # o teste de controles troca teclas e salva
    falhas = 0; t0 = time.time()
    try:
        for i, (nome, sv, fps, script, args, esperado) in enumerate(TESTES):
            if not (a.de <= i < a.ate): continue
            if a.filtro and a.filtro.lower() not in nome.lower(): continue
            shutil.copyfile(SAVES / f"{sv}.json", save)
            cmd = [a.godot, "--headless", "--fixed-fps", str(fps), "--path", str(RAIZ), "-s", f"res://testes/{script}"] + (["--"] + args if args else [])
            try: saida = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=a.tempo).stdout
            except subprocess.TimeoutExpired as e: saida = (e.stdout or b"").decode("utf-8", "replace") if isinstance(e.stdout, bytes) else (e.stdout or "")
            ok = "SCRIPT ERROR" not in saida and all(x in saida for x in esperado)
            falhas += 0 if ok else 1
            print(f"{'PASSOU' if ok else 'FALHOU'}  {nome}")
            if not ok:
                for l in saida.splitlines():
                    if "RESULTADO" in l or "SCRIPT ERROR" in l: print("        " + l.strip()[:220])
                print("        esperado: " + " · ".join(esperado))
    finally:
        if reserva is None: save.unlink(missing_ok=True)
        else: save.write_bytes(reserva)
        if reserva_op is None: opcoes.unlink(missing_ok=True)
        else: opcoes.write_bytes(reserva_op)
    print(f"\n{'Tudo certo' if falhas == 0 else f'{falhas} falha(s)'} em {time.time() - t0:.0f} s (progresso salvo e teclas do jogador restaurados).")
    return 1 if falhas else 0

if __name__ == "__main__": sys.exit(main())
