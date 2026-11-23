"""Fila por arquivos (Ascensao ao Olimpo).

Vigia Agents/_fila_comfy/pendentes/*.json. Cada arquivo e um workflow no formato
API do ComfyUI (ou {"prompt": {...}}). O pedido e enviado ao proprio servidor
(http://127.0.0.1:8188/prompt) e o arquivo vai para enviados/ (ou erros/).
Tambem grava _fila_comfy/object_info.json uma vez, para conferir nomes de nos.
Permite que um agente gere imagens sem usar a tela nem o navegador.
"""
import json, os, threading, time, urllib.request, shutil

BASE = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", "_fila_comfy"))
URL = "http://127.0.0.1:8188"


def _post(caminho, dados):
    req = urllib.request.Request(URL + caminho, data=json.dumps(dados).encode(), headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.loads(r.read().decode())


def _get(caminho):
    with urllib.request.urlopen(URL + caminho, timeout=60) as r:
        return r.read()


def _laco():
    pend = os.path.join(BASE, "pendentes")
    for p in ("pendentes", "enviados", "erros"):
        os.makedirs(os.path.join(BASE, p), exist_ok=True)
    while True:
        try:
            _get("/system_stats")
            break
        except Exception:
            time.sleep(2)
    try:
        with open(os.path.join(BASE, "object_info.json"), "wb") as f:
            f.write(_get("/object_info"))
    except Exception as e:
        print("[fila_por_arquivos] object_info falhou:", e)
    print("[fila_por_arquivos] vigiando", pend)
    while True:
        try:
            with open(os.path.join(BASE, "status.json"), "w") as f:
                f.write(_get("/queue").decode())
            for nome in sorted(os.listdir(pend)):
                if not nome.endswith(".json"):
                    continue
                arq = os.path.join(pend, nome)
                try:
                    with open(arq, encoding="utf-8") as f:
                        d = json.load(f)
                    prompt = d.get("prompt", d)
                    resp = _post("/prompt", {"prompt": prompt, "client_id": "fila_por_arquivos"})
                    destino = os.path.join(BASE, "enviados", nome)
                    with open(destino + ".resp", "w") as f:
                        json.dump(resp, f)
                    shutil.move(arq, destino)
                except Exception as e:
                    msg = str(e)
                    if hasattr(e, "read"):
                        try:
                            msg += "\n" + e.read().decode()
                        except Exception:
                            pass
                    with open(os.path.join(BASE, "erros", nome + ".erro.txt"), "w") as f:
                        f.write(msg)
                    shutil.move(arq, os.path.join(BASE, "erros", nome))
        except Exception as e:
            print("[fila_por_arquivos]", e)
        time.sleep(3)


threading.Thread(target=_laco, daemon=True, name="fila_por_arquivos").start()
NODE_CLASS_MAPPINGS = {}
NODE_DISPLAY_NAME_MAPPINGS = {}
