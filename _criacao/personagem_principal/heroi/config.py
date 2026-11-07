"""Parâmetros do herói, calibrados pela referência assets/references/hero_reference.png.

Unidades em metros. Cores escritas em sRGB (como no Photoshop/site de cores)
e convertidas para linear, que é o que o Blender espera em Base Color.
"""


def srgb(hex_cor: str, alpha: float = 1.0):
    """'#RRGGBB' (sRGB) -> (r, g, b, a) linear para o Blender."""
    hex_cor = hex_cor.lstrip("#")
    canais = [int(hex_cor[i:i + 2], 16) / 255 for i in (0, 2, 4)]

    def linear(c):
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

    return tuple(round(linear(c), 4) for c in canais) + (alpha,)


class HeroConfig:
    # ---------- proporções (herói clássico, ~7,5 cabeças) ----------
    HEIGHT = 1.80
    HEADS_TALL = 7.5
    SHOULDER_WIDTH = 0.46      # largura externa dos ombros (deltoide a deltoide)
    HIP_WIDTH = 0.34
    ARM_LENGTH = 0.75          # do ombro até a ponta da mão
    LEG_LENGTH = 0.90          # altura da articulação do quadril

    # ---------- paleta (amostrada da referência) ----------
    BRONZE = srgb("#B8893E")        # couraça, braçadeira, grevas, medalhões, punho da espada
    BRONZE_DARK = srgb("#6E4A22")   # sombras/gravações do bronze
    BURGUNDY = srgb("#7A1E26")      # capa no ombro e faixa da cintura
    IVORY = srgb("#EDE4CC")         # túnica
    GREEK_KEY = srgb("#C9A24E")     # barra grega dourada da túnica
    LEATHER = srgb("#4A2E1C")       # cinto, tiras, sandálias
    SKIN = srgb("#B07A55")          # pele bronzeada
    HAIR = srgb("#3B2416")          # cabelo castanho-escuro, curto e ondulado
    STEEL = srgb("#C8CCCF")         # lâmina da espada (xiphos)
