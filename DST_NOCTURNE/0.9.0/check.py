from pathlib import Path
import os,subprocess,sys
from lupa.lua51 import LuaRuntime
from PIL import Image,ImageDraw,ImageFont
from math import sin,cos,radians
os.chdir(Path(__file__).parent)
subprocess.run([sys.executable,'build.py'],check=True)
paths=sorted(Path('.').rglob('*.lua'))
for p in paths: LuaRuntime().compile(p.read_text(),name=str(p))
print('Lua 5.1 syntax OK',len(paths),flush=True)
font='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
def measure(t,n):return ImageFont.truetype(font,int(n*2)).getlength(t)/2
def capture(root):
 im=Image.new('RGB',(3840,2160),'#1e2c36')
 d=ImageDraw.Draw(im,'RGBA')
 def draw(q,x,y,z):
  if q.killed or not q.visible:return
  x+=(q.x or 0)*z;y-=(q.y or 0)*z;z*=q.scale or 1
  c=q.image.color if q.image else q.color
  col=tuple(round(255*(c[i] if c[i]!=None else 1)) for i in range(1,5)) if c else (255,255,255,255)
  if q.w:
   a=radians(q.angle or 0)
   d.polygon([(x+(i*q.w*cos(a)-j*q.h*sin(a))*z/2,y+(i*q.w*sin(a)+j*q.h*cos(a))*z/2) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]],fill=col)
  if q.text and isinstance(q.n,(float,int)):
   d.text((x,y),q.text,font=ImageFont.truetype(font,round(z*q.n)),fill=col,anchor='mm')
  for i in range(1,len(q.children)+1):draw(q.children[i],x,y,z)
 draw(root,1920,1080,2)
 im.resize((1920,1080),Image.Resampling.LANCZOS).save('Preview.png')
allm={}
for p in sorted(Path('tests').glob('*.lua')):
 l=LuaRuntime()
 if p.name=='integration.lua':
  l.globals().record=lambda i,*a:allm.update({i:a})
  l.globals().capture=capture
  l.globals().measure=measure
 l.execute(p.read_text(),name=str(p))
Path('Commands.md').write_text('# DST NOCTURNE · '+str(len(allm))+' панелей\n\n|Код|Раздел|Панель|Подсказка|Значок|\n|---|---|---|---|---|\n'+'\n'.join('|'+'|'.join([i,*a])+'|' for i,a in allm.items()))
