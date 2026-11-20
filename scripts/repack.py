import sys, zipfile
src, dst, *repl = sys.argv[1:]
rep = dict(r.split('=',1) for r in repl)
with zipfile.ZipFile(src) as zi, zipfile.ZipFile(dst, 'w') as zo:
    for i in zi.infolist():
        n = i.filename
        if n.startswith('META-INF/') and n.split('.')[-1] in ('SF','RSA','EC','DSA','MF'): continue
        data = open(rep[n],'rb').read() if n in rep else zi.read(n)
        zo.writestr(i, data, compress_type=i.compress_type)
print('replaced', [n for n in rep])
