#!/usr/bin/env python3
"""Lee Contenido/lecciones.txt, lo comprueba y escribe Contragolpe/Contenido/lecciones.json.

  ## tema | nombre | símbolo      # id | título      - carta      = dato | carta
  ? pregunta     * correcta     x otra     ! por qué     @ fuente | enlace
Con --comprobar no escribe: falla si el JSON guardado no es el que sale del texto."""
import json, pathlib, sys
R = pathlib.Path(__file__).resolve().parent.parent
temas, lecc, malos = [], [], []
partir = lambda s: [x.strip() for x in s.split(" | ")]
for n, l in enumerate((R / "Contenido/lecciones.txt").read_text(encoding="utf-8").splitlines(), 1):
    if not l.strip(): continue
    m, _, r = l.partition(" ")
    if m == "##":
        i, nom, s = partir(r); temas.append(dict(id=i, nombre=nom, simbolo=s)); continue
    if m == "#":
        i, t = partir(r)
        lecc.append(dict(id=i, tema=temas[-1]["id"], titulo=t, cartas=[], pregunta=dict(texto="", correcta="", otras=[], porque=""), fuentes=[])); continue
    a = lecc[-1]; q = a["pregunta"]
    if m == "-": a["cartas"].append(dict(texto=r))
    elif m == "=": d, t = partir(r); a["cartas"].append(dict(dato=d, texto=t))
    elif m == "?": q["texto"] = r
    elif m == "*": q["correcta"] = r
    elif m == "x": q["otras"].append(r)
    elif m == "!": q["porque"] = r
    elif m == "@": p = partir(r); a["fuentes"].append(dict(texto=p[0], **({"enlace": p[1]} if len(p) > 1 else {})))
    else: malos.append(f"línea {n}: no se entiende «{l[:40]}»")
for a in lecc:
    q = a["pregunta"]; e = lambda s: malos.append(f"{a['id']}: {s}")
    if not 3 <= len(a["cartas"]) <= 4: e(f"{len(a['cartas'])} cartas")
    for c in a["cartas"]:
        if len(c["texto"]) > 230: e(f"carta de {len(c['texto'])} letras")
        if len(c.get("dato", "")) > 14: e("dato largo")
    if not (q["texto"] and q["correcta"] and q["porque"]) or len(q["otras"]) != 2: e("pregunta incompleta")
    if len({q["correcta"], *q["otras"]}) != 3: e("respuestas repetidas")
    if not a["fuentes"]: e("sin fuente")
    if " — " in json.dumps(a, ensure_ascii=False): e("guion largo")
    palabras = sum(len((c.get("dato", "") + " " + c["texto"]).split()) for c in a["cartas"])
    if palabras > 105: e(f"{palabras} palabras: no se lee en un minuto")
if len({a["id"] for a in lecc}) != len(lecc): malos.append("ids repetidos")
if malos: print("\n".join(malos)); sys.exit(1)
s = json.dumps(dict(temas=temas, lecciones=lecc), ensure_ascii=False, indent=1) + "\n"
f = R / "Contragolpe/Contenido/lecciones.json"
if "--comprobar" in sys.argv:
    if f.read_text(encoding="utf-8") != s: sys.exit("lecciones.json no está al día: python3 Herramientas/montar.py")
else: f.write_text(s, encoding="utf-8")
largas = sum(max(map(len, a["pregunta"]["otras"])) < len(a["pregunta"]["correcta"]) for a in lecc)
print(f"{len(temas)} temas, {len(lecc)} lecciones. La correcta es la más larga en {largas}.")
