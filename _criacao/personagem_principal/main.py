import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

# Recarrega o pacote a cada execução (o Blender guarda módulos em cache)
for nome in list(sys.modules):
    if nome == "heroi" or nome.startswith("heroi."):
        del sys.modules[nome]

from heroi.core.scene import build_scene
from heroi.character.body import create_body


def build_hero():
    return create_body()


if __name__ == "__main__":
    build_scene()
    build_hero()
    print("Done")
