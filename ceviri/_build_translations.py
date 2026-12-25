import re, json, sys, collections
sys.stdout.reconfigure(encoding='utf-8')
base=r"C:\Users\belli\Desktop\eco point\ceviri"
raw=open(base+r"\UI_METINLERI.txt",encoding="utf-8").read()
ui={}
for ln in raw.splitlines():
    m=re.match(r"^(\d{3}) \| (.*?) \|\|\| ?$", ln)
    if m:
        ui[m.group(1)]=m.group(2).replace('$field','{field}')
rows={}
bad=[]
for fn in ["i18n_1.tsv","i18n_2.tsv","i18n_3.tsv"]:
    for ln in open(base+"\\"+fn,encoding="utf-8"):
        ln=ln.rstrip("\r\n")
        if not ln.strip(): continue
        p=ln.split("\t")
        if len(p)!=4 or any(not c.strip() for c in p):
            bad.append((fn,len(p),ln[:80]))
        rows[p[0]]=p[1:]
print("ui",len(ui),"rows",len(rows),"bad",bad[:10])
out={}
dups=[]
for k in sorted(ui):
    disp=ui[k]
    tk,ru,en=rows[k]
    if disp in out: dups.append(disp)
    out[disp]={"id":k,"tk":tk,"ru":ru,"en":en}
print("dups",dups)
# placeholder consistency
for disp,v in out.items():
    ph=set(re.findall(r"\{([^{}]+)\}",disp))
    for lang in ("tk","ru","en"):
        rest=re.sub(r"\{([^{}]+)\}", "", v[lang])
        if "{" in rest or "}" in rest:
            print("BRACE", v["id"], lang, repr(v[lang]))
json.dump(out, open(base+r"\translations.json","w",encoding="utf-8"), ensure_ascii=False, indent=0)
print("written",len(out))
