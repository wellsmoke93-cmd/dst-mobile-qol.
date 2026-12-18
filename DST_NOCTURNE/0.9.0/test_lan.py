import os,subprocess,sys,urllib.request,re
from pathlib import Path
from lupa.lua51 import LuaRuntime
os.chdir(Path(__file__).parent)
with subprocess.Popen([sys.executable,'serve.py','127.0.0.1'],stdout=subprocess.PIPE,text=True) as server:
    try:
        cmd=server.stdout.readline()
        url=re.search('http://[^"]+',cmd)[0]
        with urllib.request.urlopen(url,timeout=4) as r: body=r.read()
        assert body==Path('Install.lua').read_bytes()
        l=LuaRuntime()
        l.globals().payload=body
        l.execute('TheSim={QueryServer=function(_,url,fn) fn(payload,true,200) end}; local compiler=loadstring; loadstring=function(b) assert(compiler(b)); return function() success=true end end')
        l.execute(cmd)
        assert l.globals().success
        print("LAN installer loopback, command check and Lua compile OK")
    finally:server.terminate()
