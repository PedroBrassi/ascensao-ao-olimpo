# Personagem principal: Ascensão ao Olimpo

Herói grego gerado de forma procedural no Blender 4.5 com Python.
Referência visual: `assets/references/hero_reference.png`.

## Como rodar

Pelo VS Code (extensão Blender Development):
1. Abra `main.py`.
2. `Ctrl+Shift+P` → **Blender: Start** (selecione o `blender.exe` do 4.5).
3. `Ctrl+Shift+P` → **Blender: Run Script**.

Pelo terminal, a partir desta pasta:

```powershell
& "C:\Program Files\Blender Foundation\Blender 4.5\blender.exe" --python main.py
```

## Testes

```powershell
& "C:\Program Files\Blender Foundation\Blender 4.5\blender.exe" -b --factory-startup --python-exit-code 1 -P tests\run_tests.py
```

No VS Code: `Ctrl+Shift+P` → **Tasks: Run Test Task**.
Os testes rodam dentro do Blender. O `pytest` no `.venv` não funciona, porque ali o `bpy` é só um stub.

## Convenções

- Todo o código fica dentro do pacote `heroi`, com imports absolutos (`from heroi.core.scene import ...`).
- O `main.py` coloca a pasta no `sys.path` e limpa o cache de `heroi.*` a cada execução.
- Unidades em metros, Z para cima, frente do personagem em -Y, pose em T.
- Cores ficam no `config.py` em hex sRGB e são convertidas para linear pela função `srgb()`.
- Formato de exportação principal: GLB (Godot).

## Ficha visual do herói (da referência)

| Parte | Descrição | Cor (config) |
|---|---|---|
| Corpo | Atlético, cerca de 7,5 cabeças, ombros largos | `SKIN` |
| Cabelo | Curto, ondulado, castanho-escuro | `HAIR` |
| Túnica | Marfim, até o meio da coxa, barra grega dourada nas mangas e na saia | `IVORY`, `GREEK_KEY` |
| Couraça | Peitoral anatômico de bronze, com tiras de couro nas laterais | `BRONZE`, `BRONZE_DARK` |
| Capa | Pano bordô preso no ombro esquerdo por um disco de bronze | `BURGUNDY`, `BRONZE` |
| Cintura | Faixa bordô e cinto de couro com medalhão de bronze | `BURGUNDY`, `LEATHER`, `BRONZE` |
| Braços | Braçadeira de bronze com folhas no antebraço direito; tiras de couro no esquerdo | `BRONZE`, `LEATHER` |
| Pernas | Grevas de bronze com folhas, presas por tiras de couro cruzadas | `BRONZE`, `LEATHER` |
| Pés | Sandálias de tiras de couro com rebites de bronze | `LEATHER`, `BRONZE` |
| Espada | Xiphos: lâmina em folha de aço, guarda e pomo de bronze, empunhadura escura | `STEEL`, `BRONZE`, `LEATHER` |

## Status

- [x] Cena base (`heroi/core/scene.py`)
- [x] Malha base do corpo (`heroi/character/body.py`): esqueleto de arestas + Mirror → Skin → Subdivision
- [ ] Cabeça e cabelo
- [ ] Materiais
- [ ] Equipamentos
- [ ] Rig, animações, render de sprites e exportação
