"""Monta workflows Flux 3 Klein (formato API) e os coloca na fila por arquivos.

Uso: python fila_comfy.py <jobs.json> <pasta_pendentes>
jobs.json: lista de {"nome", "prompt", "w", "h", "seed", "ref" (opcional, arquivo em ComfyUI/input), "prefixo"}
O no custom_nodes/fila_por_arquivos.py (no ComfyUI) envia cada arquivo ao servidor.
Saidas: ComfyUI/output/<prefixo>_00001_.png
"""
import json, sys, os

UNET = "flux3-image-klein-int8-convrot.safetensors"
CLIP = "qwen3vl_4b_int8_convrot.safetensors"
VAE = "flux2-vae.safetensors"


def workflow(j):
    w, h = j.get("w", 1536), j.get("h", 864)
    g = {
        "1": {"class_type": "UNETLoader", "inputs": {"unet_name": UNET, "weight_dtype": "default"}},
        "2": {"class_type": "CLIPLoader", "inputs": {"clip_name": CLIP, "type": "flux3", "device": "default"}},
        "3": {"class_type": "VAELoader", "inputs": {"vae_name": VAE}},
        "4": {"class_type": "ModelSamplingFlux", "inputs": {"model": ["1", 0], "max_shift": 2.772588722239781, "base_shift": 2.772588722239781, "width": w, "height": h}},
        "5": {"class_type": "CLIPTextEncode", "inputs": {"text": j["prompt"], "clip": ["2", 0]}},
        "6": {"class_type": "CLIPTextEncode", "inputs": {"text": "", "clip": ["2", 0]}},
        "7": {"class_type": "EmptyFlux2LatentImage", "inputs": {"width": w, "height": h, "batch_size": 1}},
        "9": {"class_type": "VAEDecode", "inputs": {"samples": ["8", 0], "vae": ["3", 0]}},
        "10": {"class_type": "SaveImage", "inputs": {"images": ["9", 0], "filename_prefix": j["prefixo"]}},
    }
    pos, neg = ["5", 0], ["6", 0]
    refs = j.get("refs") or ([j["ref"]] if j.get("ref") else [])
    for i, ref in enumerate(refs):
        b = 20 + i * 10
        rw, rh = j.get("ref_w", w), j.get("ref_h", h)
        g[str(b)] = {"class_type": "LoadImage", "inputs": {"image": ref}}
        g[str(b+1)] = {"class_type": "ImageScale", "inputs": {"image": [str(b), 0], "upscale_method": "lanczos", "width": rw, "height": rh, "crop": "center"}}
        g[str(b+2)] = {"class_type": "VAEEncode", "inputs": {"pixels": [str(b+1), 0], "vae": ["3", 0]}}
        g[str(b+3)] = {"class_type": "ReferenceLatent", "inputs": {"conditioning": pos, "latent": [str(b+2), 0]}}
        g[str(b+4)] = {"class_type": "ReferenceLatent", "inputs": {"conditioning": neg, "latent": [str(b+2), 0]}}
        pos, neg = [str(b+3), 0], [str(b+4), 0]
    g["8"] = {"class_type": "KSampler", "inputs": {"model": ["4", 0], "positive": pos, "negative": neg, "latent_image": ["7", 0],
              "seed": j.get("seed", 1), "steps": j.get("steps", 16), "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}}
    return g


if __name__ == "__main__":
    jobs = json.load(open(sys.argv[1], encoding="utf-8"))
    for j in jobs:
        with open(os.path.join(sys.argv[2], j["nome"] + ".json"), "w", encoding="utf-8") as f:
            json.dump({"prompt": workflow(j)}, f, indent=1)
        print("na fila:", j["nome"])
