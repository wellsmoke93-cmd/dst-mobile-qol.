"""Generate an original 128x128 texture test asset and Klei-format atlas.
RGBA KTEX; format fields independently checked against public nsimplex/ktools specs.
No mobile runtime assumptions. No third-party artwork.
"""
from pathlib import Path
import math, struct
from PIL import Image, ImageDraw
from xml.etree import ElementTree as ET
here=Path(__file__).parent
n=128; S=4; im=Image.new("RGBA",(n*S,n*S))
d=ImageDraw.Draw(im)
def pts(p):return [(round(x*S),round(y*S)) for x,y in p]
def poly(p, fill,outline=None,width=1):
    d.polygon(pts(p),fill=fill)
    if outline:d.line(pts(p+[p[0]]),fill=outline,width=width*S,joint="curve")
def ellipse(box, fill,outline,width=1):
    d.ellipse(tuple(round(x*S) for x in box),fill=fill,outline=outline,width=width*S)
gold=(216,163,86,255); pale=(253,220,149,255); ink=(29,24,24,255); dark=(79,51,29,255); sea=(92,176,145,255)
ellipse((7,11,121,125),(9,9,10,110),None)
ellipse((8,6,120,118),dark,ink,3)
ellipse((11,9,117,115),gold,ink,2)
ellipse((17,15,111,109),(44,46,40,255),dark,2)
ellipse((23,21,105,103),(25,31,29,255),(125,93,55,255),1)
cx,cy=64,62
for i in range(16):
    a=math.tau*i/16
    r1=42 if i%4==0 else 44; r2=48
    d.line(pts([(cx+math.sin(a)*r1,cy-math.cos(a)*r1),(cx+math.sin(a)*r2,cy-math.cos(a)*r2)]), fill=pale if i%4==0 else gold, width=(2 if i%4==0 else 1)*S)
# four eight-sided, hand-constructed compass blades
for i in range(4):
    a=math.tau*i/4
    def r(x,y):return (cx+x*math.cos(a)-y*math.sin(a),cy+x*math.sin(a)+y*math.cos(a))
    poly([r(0,-37),r(8,-9),r(16,0),r(0,7),r(-14,0),r(-8,-9)],gold,ink,2)
    poly([r(0,-34),r(0,2),r(-8,-7)],pale)
    poly([r(0,-34),r(8,-7),r(0,2)],dark)
poly([(64,48),(78,62),(64,76),(50,62)],gold,ink,2)
poly([(64,53),(73,62),(64,71),(55,62)],sea,ink,1)
poly([(64,54),(67,59),(64,62),(60,59)],(192,244,208,255))
# tiny engraving / deliberate asymmetry
for x,y in [(27,28),(96,88),(32,97),(104,40)]:
    d.line(pts([(x,y),(x+3,y+1),(x+5,y-2)]),fill=(161,119,63,255),width=S)
im=im.resize((n,n),Image.Resampling.LANCZOS)
im.save(here/"survivor_compass.png")
# KTEX: platform=default, compression=RGBA, 2D, mip count=1, flags/fill per ktools.
header=(0)|(4<<4)|(1<<9)|(1<<13)|(3<<18)|(4095<<20)
flipped=im.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
rgba=bytearray(flipped.tobytes())
for p in range(0,len(rgba),4):
    for c in range(3):rgba[p+c]=(rgba[p+c]*rgba[p+3]+127)//255
tex=b"KTEX"+struct.pack("<IHHHI",header,n,n,n*4,len(rgba))+rgba
(here/"survivor_compass.tex").write_bytes(tex)
# normalized UV with half-pixel inset; image specific atlas.
atlas=ET.Element("Atlas")
ET.SubElement(atlas,"Texture",filename="survivor_compass.tex")
sub=ET.SubElement(atlas,"Elements")
ET.SubElement(sub,"Element",name="survivor_compass.tex",u1=str(.5/n),u2=str(1-.5/n),v1=str(.5/n),v2=str(1-.5/n))
ET.indent(atlas)
ET.ElementTree(atlas).write(here/"survivor_compass.xml",encoding="utf-8",xml_declaration=False)
# Parse and validate encoded fields and every decoded premultiplied pixel.
raw=(here/"survivor_compass.tex").read_bytes()
magic=raw[:4]; flags,w,h,pitch,size=struct.unpack_from("<IHHHI",raw,4)
assert magic==b"KTEX" and ((flags>>4)&31)==4 and ((flags>>9)&15)==1 and ((flags>>13)&31)==1
assert w==h==128 and pitch==512 and size==65536 and len(raw)==18+size
decoded=Image.frombytes("RGBA",(w,h),raw[18:]).transpose(Image.Transpose.FLIP_TOP_BOTTOM)
expected=[((r*a+127)//255,(g*a+127)//255,(b*a+127)//255,a) for r,g,b,a in im.getdata()]
assert list(decoded.getdata())==expected
root=ET.parse(here/"survivor_compass.xml").getroot()
assert root.find("Texture").attrib["filename"]=="survivor_compass.tex"
assert root.find("Elements/Element").attrib["name"]=="survivor_compass.tex"
print("PASS: PNG / KTEX RGBA header, pitch, dimensions, data, all 16384 pixels and XML atlas")
