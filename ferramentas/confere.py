import re,ast,sys,random
def conv(s):
    s=re.sub(r'^\s*(class_name|extends|signal|@onready|@tool).*$','',s,flags=re.M)
    s=s.replace('static func','func').replace('&"','"')
    s=re.sub(r'\bfunc\s*\(([^)]*)\)\s*:',lambda m:'lambda '+m[1]+':',s)
    s=re.sub(r'\bfunc (\w+)\((.*?)\)(\s*->\s*\w+)?:$',lambda m:f'def {m[1]}('+re.sub(r'\s*:\s*[A-Z]\w*|:\s*(int|float|bool)','',m[2])+'):',s,flags=re.M)
    s=re.sub(r'\b(var|const) (\w+)\s*(:\s*\w+)?\s*:?=',r'\2 =',s); s=re.sub(r'\bvar (\w+)(\s*:\s*\w+)?$',r'\1 = None',s,flags=re.M)
    for a,b in(('null','None'),('true','True'),('false','False')): s=re.sub(rf'\b{a}\b',b,s)
    s=re.sub(r'\$(\w+)',r'NODE_\1',s)
    return s
class Arr(list):
    size=lambda s:len(s); has=lambda s,x:x in s; duplicate=lambda s:Arr(s); pop_front=lambda s:s.pop(0); remove_at=lambda s,i:s.pop(i)
    __add__=lambda s,o:Arr(list(s)+list(o))
class D(dict):
    size=lambda s:len(s); has=lambda s,x:x in s; duplicate=lambda s:D(s)
    __getattr__=lambda s,k:s[k]; __setattr__=dict.__setitem__
class St(str): pass
class RNG:
    @staticmethod
    def new(): return RNG()
    def __setattr__(s,k,v): object.__setattr__(s,'r',random.Random(v))
    randi_range=lambda s,a,b:s.r.randint(a,b); randf=lambda s:s.r.random()
class T(ast.NodeTransformer):
    def visit_List(s,n): s.generic_visit(n); return n if isinstance(n.ctx,ast.Store) else ast.Call(ast.Name('Arr',ast.Load()),[n],[])
    def visit_Dict(s,n): s.generic_visit(n); return ast.Call(ast.Name('D',ast.Load()),[n],[])
    def visit_BinOp(s,n):
        s.generic_visit(n); return ast.Call(ast.Name('div',ast.Load()),[n.left,n.right],[]) if isinstance(n.op,ast.Div) else n
    def visit_Call(s,n):
        s.generic_visit(n)
        if isinstance(n.func,ast.Attribute) and n.func.attr=='length': return ast.Call(ast.Name('len',ast.Load()),[n.func.value],[])
        return n
def carrega(f,cls):
    c=ast.parse(conv(open(f).read()));top=[x for x in c.body if isinstance(x,ast.Assign)];fs=[x for x in c.body if isinstance(x,ast.FunctionDef)]
    for x in fs:
        x.name='__init__' if x.name=='_init' else x.name
        if cls=='Motor': x.args.args.insert(0,ast.arg('self'))
    b=[ast.ClassDef(cls,[],[],top+fs,[])] if cls=='Motor' else fs
    m=ast.fix_missing_locations(T().visit(ast.Module(top+b,[]))); ns=dict(Arr=Arr,D=D,div=lambda a,b:a//b if isinstance(a,int) and isinstance(b,int) else a/b,absi=abs,maxi=max,mini=min,RandomNumberGenerator=RNG); exec(compile(m,f,'exec'),ns); return ns
if __name__=='__main__':
    import glob
    for f in glob.glob('scripts/*.gd')+glob.glob('tests/*.gd'):
        try: ast.parse(conv(open(f).read()))
        except SyntaxError as e: print('SINTAXE',f,e.lineno,e.text); sys.exit(1)
    M=carrega('scripts/motor.gd','Motor')['Motor'];F=carrega('scripts/fases.gd','Fases')['fase'];Q=int(sys.argv[1]) if len(sys.argv)>1 else 12
    combos=0
    for n in range(1,17):
        w=0
        for s in range(Q):
            m=M(F(n),s*31+n)
            while m.moves>0 and not m.won():
                b=m.best()
                if b is None: assert m.shuffle(); continue
                ev=m.swap(b.a,b.b); assert ev is not None,'jogada nula'; m.moves-=1; k=1; combos+=len(ev.fx)>1
                while ev is not None:
                    m.fall()
                    for i in range(72): assert (m.box[i]>0)==(m.g[i] is None)
                    k+=1; ev=m.proximo(k)
            if m.won(): w+=1; m.rush(); m.fall()
        print('fase',n,f'{w/Q:.0%}',end='  ')
    print('\ncombos testados',combos)
