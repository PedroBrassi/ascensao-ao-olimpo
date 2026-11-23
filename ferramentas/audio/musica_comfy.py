"""Pedidos de música (ACE-Step 1.5, checkpoint AIO) para a fila de arquivos do ComfyUI.

Uso: python musica_comfy.py <faixas.json> <pasta_pendentes> [--variacoes 2]
faixas.json: lista de {nome, tags, bpm, duracao, tom, seed}. Saída: ComfyUI/output/Ascensao_Musica/<lote>/<nome>_vN_*.flac (lote padrão v002)
Todas instrumentais, com seções marcadas (ESTRUTURA); "codigos": false desliga o planejamento por códigos do LM.
"""
import json, sys, os

# Seções instrumentais: com só "[Instrumental]" o modelo planeja ~40 s e deixa o resto em silêncio.
ESTRUTURA = "[Intro - instrumental]\n\n[Theme A - instrumental]\n\n[Theme B - instrumental]\n\n[Bridge - instrumental]\n\n[Theme A - instrumental]\n\n[Climax - instrumental]\n\n[Outro - instrumental]"

def workflow(f, seed, prefixo):
    return {
        "1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "ace_step_1.5_turbo_aio.safetensors"}},
        "2": {"class_type": "TextEncodeAceStepAudio1.5", "inputs": {"clip": ["1", 1], "tags": f["tags"], "lyrics": f.get("estrutura", ESTRUTURA),
              "seed": seed, "bpm": f["bpm"], "duration": float(f["duracao"]), "timesignature": f.get("compasso", "4"), "language": "en",
              "keyscale": f["tom"], "generate_audio_codes": f.get("codigos", True), "cfg_scale": 2.0, "temperature": 0.85, "top_p": 0.9, "top_k": 0, "min_p": 0.0}},
        "3": {"class_type": "ModelSamplingAuraFlow", "inputs": {"model": ["1", 0], "shift": 3.0}},
        "4": {"class_type": "EmptyAceStep1.5LatentAudio", "inputs": {"seconds": float(f["duracao"]), "batch_size": 1}},
        "5": {"class_type": "ConditioningZeroOut", "inputs": {"conditioning": ["2", 0]}},
        "6": {"class_type": "KSampler", "inputs": {"model": ["3", 0], "positive": ["2", 0], "negative": ["5", 0], "latent_image": ["4", 0],
              "seed": seed, "steps": 8, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
        "7": {"class_type": "VAEDecodeAudio", "inputs": {"samples": ["6", 0], "vae": ["1", 2]}},
        "8": {"class_type": "SaveAudio", "inputs": {"audio": ["7", 0], "filename_prefix": prefixo}},
    }

if __name__ == "__main__":
    faixas = json.load(open(sys.argv[1], encoding="utf-8")); pend = sys.argv[2]
    nvar = int(sys.argv[sys.argv.index("--variacoes") + 1]) if "--variacoes" in sys.argv else 2
    for f in faixas:
        for v in range(1, nvar + 1):
            nome = f"musica_{f['nome']}_v{v}"
            json.dump({"prompt": workflow(f, f["seed"] + v * 1000, "Ascensao_Musica/%s/%s_v%d" % (f.get("lote", "v002"), f["nome"], v))}, open(os.path.join(pend, nome + ".json"), "w"), indent=1)
            print("na fila:", nome)
