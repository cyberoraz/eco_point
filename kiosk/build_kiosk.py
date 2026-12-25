import io

base = r"C:\Users\belli\Desktop\eco point\kiosk"
tpl = io.open(base + r"\otomat_real_template.html", encoding="utf-8").read()
lib = io.open(base + r"\_qrcode_lib.js", encoding="utf-8").read()
app = io.open(base + r"\_app.js", encoding="utf-8").read()
assert "/*__QRCODE_LIB__*/" in tpl
assert "/*__APP_JS__*/" in tpl
assert "</script>" not in lib.lower()
assert "</script>" not in app.lower()
out = tpl.replace("/*__QRCODE_LIB__*/", lib).replace("/*__APP_JS__*/", app)
io.open(base + r"\otomat.html", "w", encoding="utf-8", newline="\n").write(out)
print("ok", len(out))