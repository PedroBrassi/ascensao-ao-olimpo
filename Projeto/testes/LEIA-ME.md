# Testes do jogo

- **`testes/*.gd`** — testes automáticos (rodam sem janela). Todos de uma vez:
  `python ferramentas/rodar_testes.py --godot <Godot 4.7.2>` (ou com um filtro: `... estige`). O script guarda o seu
  progresso salvo, prepara o save que cada teste precisa (`testes/saves/`) e devolve o seu save no fim.
- **`testes/visuais/`** — capturas para conferir a aparência (precisam de janela/placa de vídeo): `captura.gd`,
  `captura_area.gd`, `captura_controles.gd`, `captura_estige_ruinas.gd`, `captura_objetivo.gd`, `vitrine.tscn`.
- **`testes/bots/`** — robôs que jogam uma fase para medir dificuldade (`bot_chefe.gd`, `bot_travessia.gd`).
- **`testes/saves/`** — saves de partida usados pelos testes (início de cada fase).

A pasta `testes/` não entra no executável exportado.
