import json, numpy as np
from PIL import Image, ImageFilter, ImageDraw
U="/mnt/user-data/uploads/Projeto - CG/"; R=U+"Drive/01_referencias/reforma_v001/reforma_v001_"; B=U+"ascensao-ajustes/_revisao/reforma/mockup_base/"
def recorta(f):
    a=np.array(Image.open(f).convert("RGB")).astype(np.float32)
    fundo=np.median(np.concatenate([a[:8].reshape(-1,3),a[-8:].reshape(-1,3),a[:,:8].reshape(-1,3),a[:,-8:].reshape(-1,3)]),axis=0)
    dist=np.sqrt(((a-fundo)**2).sum(-1)); al=np.clip((dist-14)/22,0,1)
    m=Image.fromarray((al*255).astype(np.uint8)).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
    im=Image.fromarray(a.astype(np.uint8)).convert("RGBA"); im.putalpha(m)
    return im.crop(im.getbbox())
def altura(im,h): k=h/im.height; return im.resize((max(1,int(im.width*k)),int(h)),Image.LANCZOS)
def integra(im, amb=(0.78,0.92,1.0), f=0.45):
    a=np.array(im).astype(np.float32); a[...,:3]=a[...,:3]*(1-f)+a[...,:3]*np.array(amb)*1.15*f
    # luz de recorte azulada no topo da silhueta
    al=a[...,3]/255; topo=np.clip(al-np.roll(al,4,axis=0),0,1)
    a[...,:3]=a[...,:3]*(1-topo[...,None]*0.5)+np.array([190,240,255])*topo[...,None]*0.5
    return Image.fromarray(np.clip(a,0,255).astype(np.uint8))
def sombra(base,cx,cy,rx):
    s=Image.new("RGBA",base.size,(0,0,0,0)); d=ImageDraw.Draw(s); d.ellipse((cx-rx,cy-rx*0.22,cx+rx,cy+rx*0.22),fill=(0,10,20,110))
    base.alpha_composite(s.filter(ImageFilter.GaussianBlur(4)))
def heroi(forma, h=150):
    corpo=recorta(R+f"heroi_{forma}_frente_s29_00001_.png"); corpo=altura(corpo,h)
    esp=recorta(R+f"espada_{forma}_s29_00001_.png"); esp=altura(esp,h*0.62).rotate(28,expand=True,resample=Image.BICUBIC)
    tela=Image.new("RGBA",(corpo.width+esp.width,corpo.height+20),(0,0,0,0))
    ox=esp.width//2; tela.alpha_composite(corpo,(ox,0))
    # mão direita do herói fica à esquerda da imagem, ~52% da altura
    tela.alpha_composite(esp,(ox+int(corpo.width*0.13)-esp.width//2-6,int(h*0.47)))
    return integra(tela.crop(tela.getbbox())), ox
def poseidon(h=228, horizontal=False):
    corpo=altura(recorta(R+"poseidon_frente_s7_00001_.png"),h)
    tri=recorta(R+"tridente_s7_00001_.png"); tri=altura(tri,h*1.12)
    if horizontal: tri=tri.rotate(90,expand=True,resample=Image.BICUBIC)
    else: tri=tri.rotate(-8,expand=True,resample=Image.BICUBIC)
    tela=Image.new("RGBA",(corpo.width+tri.width+40,max(corpo.height,tri.height)+40),(0,0,0,0))
    if horizontal:
        cx=tri.width-40; tela.alpha_composite(corpo,(cx,tela.height-corpo.height-20)); tela.alpha_composite(tri,(cx+int(corpo.width*0.15)-tri.width+60,tela.height-20-int(h*0.55)-tri.height//2))
    else:
        cx=20; tela.alpha_composite(tri,(cx+int(corpo.width*0.12)-tri.width//2,tela.height-20-tri.height)); tela.alpha_composite(corpo,(cx,tela.height-corpo.height-20))
    return integra(tela.crop(tela.getbbox()))
for q,horiz in [("m1_onda",False),("m2_tridente",True)]:
    info=json.load(open(B+q+".json")); base=Image.open(B+q+".png").convert("RGBA")
    hx,hy,_=info["heroi"]; bx,by,_,_=info["chefe"]
    hero,_=heroi("hades"); pos=poseidon(horizontal=horiz)
    sombra(base,int(hx),int(hy),34); sombra(base,int(bx),int(by),55)
    base.alpha_composite(hero,(int(hx-hero.width*0.58),int(hy-hero.height+6)))
    base.alpha_composite(pos,(int(bx-pos.width*(0.62 if horiz else 0.5)),int(by-pos.height+8)))
    base.convert("RGB").save(f"/mnt/user-data/outputs/ares/mockup/mockup_1280_{q}.png")
# comparação mortal × Hades no tamanho real (150 px) e ampliada 3×
fundo=Image.open(B+"m1_onda.png").convert("RGBA").crop((300,400,800,640))
real=fundo.copy()
for i,forma in enumerate(["mortal","hades"]):
    h,_=heroi(forma); real.alpha_composite(h,(70+i*220,232-h.height))
tela=Image.new("RGB",(1500,960),(24,26,30)); d=ImageDraw.Draw(tela)
tela.paste(real.convert("RGB"),(0,0)); d.text((10,245),"tamanho real no jogo (150 px)",fill=(255,230,120))
for i,forma in enumerate(["mortal","hades"]):
    h,_=heroi(forma, 600); tela.paste(h,(560+i*470,300),h); d.text((560+i*470,280),"forma "+forma,fill=(255,230,120))
tela.save("/mnt/user-data/outputs/ares/mockup/comparacao_mortal_hades_escala.png")
print("ok")
