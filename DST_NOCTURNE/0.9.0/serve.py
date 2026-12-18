"""One-file local installer. Run on a trusted LAN. No external dependencies."""
from pathlib import Path
import ipaddress,secrets,sys,zlib,hashlib,time
from http.server import BaseHTTPRequestHandler,HTTPServer
ip=ipaddress.IPv4Address(sys.argv[1])
if not ip.is_private or ip.is_unspecified: raise SystemExit('Нужен локальный IPv4 компьютера')
body=Path(__file__).with_name('Install.lua').read_bytes()
token='/'+secrets.token_hex(12)
class Once(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path!=token: self.send_error(404);return
        self.send_response(200)
        self.send_header('Content-Type','text/plain; charset=utf-8')
        self.send_header('Content-Length',str(len(body)))
        self.send_header('Cache-Control','no-store')
        self.end_headers()
        self.wfile.write(body)
        self.server.done=True
with HTTPServer((str(ip),0),Once) as server:
    server.done=False
    server.timeout=2
    url=f'http://{ip}:{server.server_port}{token}'
    cmd=f'''local p=ThePlayer TheSim:QueryServer("{url}",function(a,b,c) if p~=ThePlayer or not b or type(a)~="string" or (type(c)=="number" and c~=200) then Networking_SystemMessage("Ошибка загрузки") return end local x,y=1,0 for i=1,#a do x=(x+a:byte(i))%65521 y=(y+x)%65521 end assert(#a=={len(body)} and x+65536*y=={zlib.adler32(body)},"Ошибка проверки") assert(loadstring(a))() end,"GET")'''
    print(cmd,flush=True)
    end=time.monotonic()+300
    while not server.done and time.monotonic()<end: server.handle_request()
