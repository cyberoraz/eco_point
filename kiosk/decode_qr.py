import cv2, json, sys
img = cv2.imread(r"C:\Users\belli\Desktop\eco point\kiosk\_shot_receipt.png")
det = cv2.QRCodeDetector()
data, pts, _ = det.detectAndDecode(img)
print("detected:", bool(data), "len:", len(data))
print(data)
if data:
    obj = json.loads(data)
    print("keys:", list(obj.keys()))
    print("sum points:", sum(i["points"] for i in obj["items"]), "total:", obj["points"])
    print("sum grams:", sum(i["weightGrams"] for i in obj["items"]))