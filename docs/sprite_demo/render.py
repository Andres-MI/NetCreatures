# Demo: pixel-art creatures defined as text grids -> PNG
from PIL import Image, ImageDraw
PAL = {'k':(28,24,40),'w':(240,240,235),'l':(170,175,190),'b':(60,120,220),'e':(10,10,10),
       'y':(240,200,60),'G':(80,230,90),'g':(70,160,90),'r':(220,70,70),'o':(240,140,50)}
def sym(half): return [r + r[::-1] for r in half]   # symmetric: draw left half only

SWITCHO = sym([  # Enlace (capa 2): switch con patas
"............","............","............",
"..kkkkkkkkkk","..kbbbbbbbbb","..kbwwwbbbbb","..kbwekbbbbb","..kbwkkbbbbb",
"..kbbbbbbbbk","..kbbbbbbbbb","..kkkkkkkkkk","..klllllllll","..klkkklkkkl",
"..klkGklkGkl","..klkkklkkkl","..klllllllll","..kkkkkkkkkk",
"....kk......","....kk......","...kkk......"])
RUTEX = sym([  # Red (capa 3): router con antenas
"..k.........",".kyk........","..k.........","..k.........","..k.........",
"..kkkkkkkkkk",".kgggggggggg",".kgwwwgggggg",".kgwekgggggg",".kgwkkgggggg",
".kggggggggkk",".kgggggggggg",".kkkkkkkkkkk",".kgGgGgGgGgk",".kkkkkkkkkkk",
"...kk.......","..kkk......."])
CABLIN = [  # Fisica (capa 1): cable con cabeza RJ45
"........................","....kkkkkkkk............","...klllllllk............",
"..kkwwwwwwwwk...........","..kywekwwekwk...........","..kywkkwwkkwk...........",
"..kywwwwwwwwk...........","..kywwwkkwwwk...........","..kkkkwwwwwkk...........",
".....kkbbkk.............","......kbbk..............","......kbbk..............",
"......kbbk.......kkkk...","......kbbbk.....kbbbbk..",".......kbbbkkkkkbbkkbk..",
"........kbbbbbbbbk.kbk..",".........kkkkkkkk..kbk..","..........kkkkkkkkkbbk..",
".........kbbbbbbbbbbk...",".........kkkkkkkkkkk...."]
S=10
sprites=[("Cablín · Física",CABLIN),("Switcho · Enlace",SWITCHO),("Rútex · Red",RUTEX)]
img=Image.new("RGB",(len(sprites)*26*S,24*S+30),(235,230,215)); d=ImageDraw.Draw(img)
for i,(name,g) in enumerate(sprites):
    ox=i*26*S+S
    for y,row in enumerate(g):
        for x,c in enumerate(row):
            if c in PAL: d.rectangle([ox+x*S,(y+2)*S,ox+x*S+S-1,(y+2)*S+S-1],fill=PAL[c])
    d.text((ox,24*S+8),name,fill=(28,24,40))
img.save("/home/user/netcreatures/docs/sprite_demo/demo.png")
