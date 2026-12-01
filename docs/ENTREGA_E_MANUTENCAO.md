# Entrega e manutenção

## Versão final (01/12/2026)

- **Origem:** gerada a partir do commit "Finaliza documentação e entrega de Ascensão ao Olimpo".
- **Arquivos:**
  - `AscensaoAoOlimpo_Windows_final.zip`
  - `AscensaoAoOlimpo_Linux_final.zip`
- **Onde estão:**
  - na pasta `Entrega/` da máquina do grupo;
  - na pasta `10_entrega_final/` do [Drive do projeto](https://drive.google.com/drive/folders/1A40mxYQiW_i0_f7i8TISLlVQ_TdBiC_0), junto de `SHA256SUMS.txt` e `BUILD.txt`.

O commit e os SHA-256 só existem depois da build, por isso estão nesses dois arquivos e não neste documento.

**Diferenças em relação à v14:** o jogo é o mesmo. Mudaram só três coisas:
- saíram os assets sem uso e as pastas de comparação do Poseidon, o que deixou cada executável cerca de 30 MB menor;
- as licenças das fontes passaram a vir no pacote;
- o `LEIA-ME` foi atualizado.

## Versão anterior: v14 (01/12/2026)

| | Windows | Linux |
|---|---|---|
| ZIP (nome atual) | `AscensaoAoOlimpo_Windows_v14_(FINAL).zip` | `AscensaoAoOlimpo_Linux_v14.zip` |
| Tamanho | 228 319 881 bytes | 218 660 182 bytes |
| SHA-256 do ZIP | `5535925523d9c9a6811b2a404bc50780408062de165770c386d3d3b0df813322` | `da424e91e74991c29bb776c1c7a6f649e789961a39c2eb6e622112767bd10ea3` |
| Executável | `AscensaoAoOlimpo_Windows/AscensaoAoOlimpo.exe` | `AscensaoAoOlimpo_Linux/AscensaoAoOlimpo.x86_64` (+ `criar_atalho.sh`, `icone.png`) |
| SHA-256 do executável | `a4038a0e8cfaaebf51998ab43b94c745c2e556a42714c790790d0daf655c5324` | `6f35f81d040dd82096a4d35a54f3e8e818aecbcaa2945b850492deee561b4ea9` |

- **Origem da build:**
  - commit **`5612f0a`**;
  - Godot 4.7.2.stable.official.ed1daf0bf, com os templates 4.7.2.stable.
- **Onde estão os ZIPs:**
  - na pasta `Entrega/` da máquina do grupo;
  - na pasta `09_entrega_v14/` do Drive, junto de `SHA256SUMS.txt`, `BUILD.txt` e `LEIA-ME.txt`.
- **Sobre o nome:** o ZIP do Windows se chamava `AscensaoAoOlimpo_Windows_v14.zip` e foi renomeado depois, mas o conteúdo é o mesmo (hash igual).
- **Conferir um download:**
  - Linux: `sha256sum -c SHA256SUMS.txt`;
  - Windows: `Get-FileHash <zip> -Algorithm SHA256` no PowerShell.

## Verificação: humana × automatizada

| Verificação | Tipo | Situação |
|---|---|---|
| 191 testes do runner no commit da build | Automatizada | Passaram |
| 191 testes numa **cópia limpa** da branch `publicacao-github` (clone novo, importação do zero) | Automatizada | Passaram (01/12) |
| Linux nativo: abre, menu, Continuar com save antigo, sai com código 0, áudio gravado | Automatizada (execução real do `.x86_64`) | Passou |
| Pacotes Windows e Linux com `--main-pack`: Continuar com save antigo, andar, pular, atacar, pausa, música | Automatizada | Passou |
| Build da cópia limpa: Novo jogo até o Jardim, os dois finais, Rever o final, conteúdo do pacote | Automatizada | Passou (ver abaixo) |
| Windows nativo, v14: Pedro jogou no Windows e confirmou que funcionava | **Humana** | Confirmado |
| Visual de cada rodada (capturas e clipes v12–v14) | Humana (aprovação do Pedro) | Aprovado |

O registro detalhado de cada verificação está em `README_AGENTS.md`, nas seções "Entrega v14", "Publicação no GitHub" e "Rodada final". A validação dos pacotes finais está no `BUILD.txt` de `10_entrega_final/`.

## Rodar os testes

Veja [TESTES.md](TESTES.md):

```
python ferramentas/rodar_testes.py --godot <Godot 4.7.2>
```

## Exportar Windows e Linux

**Pré-requisito:** Godot 4.7.2 com os templates de exportação 4.7.2.stable instalados (Editor → Gerenciar modelos de exportação).

```
cd Projeto
godot --headless --path . --export-release "Linux"           ../exportacao/linux/AscensaoAoOlimpo.x86_64
godot --headless --path . --export-release "Windows Desktop" ../exportacao/windows/AscensaoAoOlimpo.exe
```

`exportacao/` está no `.gitignore`.

**O que os presets fazem** (`Projeto/export_presets.cfg`):
- `export_filter = all_resources`, com o PCK embutido no executável;
- `include_filter = assets/fontes/OFL_*.txt`: as licenças das fontes vão junto;
- `exclude_filter = testes/*, assets/cenario/ares/entrada_ceu.png, assets/interface/botao.png`: testes e assets que só os testes usam;
- `producao/` e `ferramentas/` ficam fora de `Projeto/` e nunca entram no pacote;
- Windows: ícone embutido (`icone.ico`, `modify_resources=true`), empresa "UNIFAL - Computação Gráfica".

**Montar o ZIP de entrega:**
1. Pasta `AscensaoAoOlimpo_Windows/` com o `.exe` e o `LEIA-ME.txt`, em CRLF.
2. Pasta `AscensaoAoOlimpo_Linux/` com o `.x86_64` (permissão `+x`), `criar_atalho.sh`, `icone.png` e `LEIA-ME.txt`.
3. Registrar o SHA-256 do ZIP e do executável.

**Conferir o conteúdo do pacote:**

```
godot --headless --main-pack AscensaoAoOlimpo.x86_64 -s listar_pck.gd -- lista.txt
```

O script está em `_revisao/publicacao/validacao/` e no Drive, em `08_validacao/publicacao_github`.

Na cópia limpa da publicação, a lista do pacote:
- tem os 4 762 arquivos dos assets aprovados (todos os arquivos de `Projeto/` rastreados, menos `testes/` e os dois assets só de teste);
- não tem nada de `testes/`, de `producao/`, nem as pastas de comparação do Poseidon;
- inclui as licenças OFL.

O executável ficou cerca de 30 MB menor que o da v14.

**Exportar direto de uma pasta de rede ou montada é lento.** Copie `Projeto/` para um disco local antes.

## Manutenção

- **Assets novos:**
  - colocar em `Projeto/assets/…`;
  - a fonte que as ferramentas precisam vai em `producao/originais/` (fora do jogo);
  - registrar prompt e seed em `docs/PROMPTS.md`;
  - copiar o aprovado para o `aprovado/` correspondente no Drive.
- **Scripts novos:** commitar o `.gd` **e** o `.gd.uid`. Os UIDs mantêm as referências estáveis entre clones.
- **Teste novo:** registrar em `TESTES` de `ferramentas/rodar_testes.py`, com o save inicial e os trechos esperados.
- **Decisões, rodadas e verificações:** registrar em `README_AGENTS.md`.
- **Saves:**
  - mudar o formato exige manter `carregar()` compatível com os saves antigos (ver [SISTEMAS.md](SISTEMAS.md));
  - o teste "save antigo" de cada fase precisa continuar passando.
