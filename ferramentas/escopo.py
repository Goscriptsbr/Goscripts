# Acusa variável local repetida num bloco de dentro, que o GDScript recusa.
import re,glob
bad=0
for f in glob.glob('scripts/*.gd')+glob.glob('tests/*.gd'):
    pilha=[]
    for n,l in enumerate(open(f),1):
        if not l.strip() or l.strip().startswith('#'): continue
        ind=len(l)-len(l.lstrip('\t'))
        if l.startswith(('func','static')): pilha=[(1,x.split('=')[0].strip()) for x in re.search(r'\((.*)\)',l)[1].split(',')]; continue
        pilha=[p for p in pilha if p[0]<=ind]
        m=re.match(r'\t+var (\w+)',l); q=re.match(r'\t+for (\w+)',l)
        if ind and (m or q):
            v=(m or q)[1]
            if any(p[1]==v for p in pilha): print(f,n,v); bad=1
            pilha.append((ind+(1 if q else 0),v))
print('escopo', 'com problema' if bad else 'ok')
