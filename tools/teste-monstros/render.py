import json, math, sys, os
from PIL import Image, ImageDraw, ImageFont
D=json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'dump.json')))
yaw, pitch = math.radians(-30), math.radians(-15)
def view(p):
    x,y,z=p
    # yaw around Y
    x,z = x*math.cos(yaw)+z*math.sin(yaw), -x*math.sin(yaw)+z*math.cos(yaw)
    # pitch around X
    y,z = y*math.cos(pitch)-z*math.sin(pitch), y*math.sin(pitch)+z*math.cos(pitch)
    return (-x, y, z)
LIGHT=(0.4,0.8,-0.5); n=math.sqrt(sum(c*c for c in LIGHT)); LIGHT=tuple(c/n for c in LIGHT)
def render(parts, size=360, label=None):
    faces=[]
    pts_all=[]
    for name,px,py,pz,r,sx,sy,sz,cr,cg,cb,tr,mat in parts:
        axes=[(r[0],r[3],r[6]),(r[1],r[4],r[7]),(r[2],r[5],r[8])]
        half=[sx/2,sy/2,sz/2]
        def corner(s):
            return tuple([px,py,pz][k]+sum(s[i]*half[i]*axes[i][k] for i in range(3)) for k in range(3))
        for i in range(3):
            for sgn in (-1,1):
                nrm=tuple(sgn*axes[i][k] for k in range(3))
                vn=view(nrm)
                if vn[2]>=0: continue
                j,k=[a for a in range(3) if a!=i]
                cs=[]
                for a,b in ((-1,-1),(1,-1),(1,1),(-1,1)):
                    s=[0,0,0]; s[i]=sgn; s[j]=a; s[k]=b
                    cs.append(view(corner(s)))
                depth=sum(c[2] for c in cs)/4
                shade=0.55+0.45*max(0,sum(nrm[q]*LIGHT[q] for q in range(3)))
                if 'Neon' in mat: shade=1.15
                col=tuple(min(255,int(c*255*shade)) for c in (cr,cg,cb))
                faces.append((depth,cs,col,tr))
                pts_all+=cs
    import numpy as np
    if not pts_all: return Image.new('RGB',(size,size),'white')
    xs=[p[0] for p in pts_all]; ys=[p[1] for p in pts_all]
    w=max(xs)-min(xs); h=max(ys)-min(ys); sc=(size*0.82)/max(w,h,1e-3)
    cx=(max(xs)+min(xs))/2; cy=(max(ys)+min(ys))/2
    S=size*2
    sc2=sc*2
    img=np.zeros((S,S,3),dtype=np.float32); img[:]=(236,240,246)
    zb=np.full((S,S),1e9,dtype=np.float32)
    yy,xx=np.mgrid[0:S,0:S].astype(np.float32)+0.5
    for depth,cs,col,tr in faces:
        P=[(S/2+(p[0]-cx)*sc2, S/2-(p[1]-cy)*sc2+16, p[2]) for p in cs]
        for tri in ((P[0],P[1],P[2]),(P[0],P[2],P[3])):
            (x0,y0,z0),(x1,y1,z1),(x2,y2,z2)=tri
            minx=max(int(min(x0,x1,x2)),0); maxx=min(int(max(x0,x1,x2))+1,S)
            miny=max(int(min(y0,y1,y2)),0); maxy=min(int(max(y0,y1,y2))+1,S)
            if minx>=maxx or miny>=maxy: continue
            X=xx[miny:maxy,minx:maxx]; Y=yy[miny:maxy,minx:maxx]
            den=(y1-y2)*(x0-x2)+(x2-x1)*(y0-y2)
            if abs(den)<1e-9: continue
            a=((y1-y2)*(X-x2)+(x2-x1)*(Y-y2))/den
            b=((y2-y0)*(X-x2)+(x0-x2)*(Y-y2))/den
            c=1-a-b
            m=(a>=-1e-4)&(b>=-1e-4)&(c>=-1e-4)
            z=a*z0+b*z1+c*z2
            sub=zb[miny:maxy,minx:maxx]
            upd=m&(z<sub)
            if tr>0.3:
                region=img[miny:maxy,minx:maxx]
                region[upd]=region[upd]*tr+np.array(col)*(1-tr)
            else:
                sub[upd]=z[upd]
                img[miny:maxy,minx:maxx][upd]=col
    # contorno: onde a profundidade muda muito
    edge=np.zeros((S,S),bool)
    dz=np.abs(np.diff(zb,axis=0))>0.15; edge[1:,:]|=dz
    dz=np.abs(np.diff(zb,axis=1))>0.15; edge[:,1:]|=dz
    img[edge]*=0.55
    im=Image.fromarray(np.clip(img,0,255).astype('uint8')).resize((size,size),Image.LANCZOS)
    if label:
        ImageDraw.Draw(im).text((8,6),label,fill=(20,20,30))
    return im
def sheet(keys, cols, out, size=300):
    rows=math.ceil(len(keys)/cols)
    S=Image.new('RGB',(cols*size,rows*size),'white')
    for i,(k,lab) in enumerate(keys):
        S.paste(render(D[k],size,lab),((i%cols)*size,(i//cols)*size))
    S.save(out)

if __name__ == '__main__':
    pasta = sys.argv[1] if len(sys.argv) > 1 else '.'
    ids = [k[:-2] for k in D if k.endswith('_1')]
    metade = (len(ids) + 1) // 2
    sheet([(i + '_1', i + ' (est.1)') for i in ids[:metade]], 6, os.path.join(pasta, 'estagio1-a.png'), 260)
    sheet([(i + '_1', i + ' (est.1)') for i in ids[metade:]], 6, os.path.join(pasta, 'estagio1-b.png'), 260)
    sheet([(i + '_3', i + ' (est.3)') for i in ids[:metade]], 6, os.path.join(pasta, 'estagio3-a.png'), 260)
    sheet([(i + '_3', i + ' (est.3)') for i in ids[metade:]], 6, os.path.join(pasta, 'estagio3-b.png'), 260)
    sheet([(k, k[6:]) for k in D if k.startswith('chefe_')], 5, os.path.join(pasta, 'chefes.png'), 300)
    novos = ['Minhocao', 'Galinha', 'Gaivota', 'EstrelaMar', 'Joaninha', 'Pato', 'Tatu', 'Marshmallow', 'Urso', 'Semaforo', 'Balao',
             'QueijoLunar', 'AstroBatata', 'ETFofoqueiro', 'Foguete', 'Satelite', 'Estrelinha', 'Cometa', 'PolvoGalactico', 'Ovni',
             'BuracoNegro', 'Planetinha', 'MiniLua', 'MiniVacuo']
    novos = [i for i in novos if i + '_1' in D]
    sheet([(i + '_1', i + ' (est.1)') for i in novos], 6, os.path.join(pasta, 'novos-estagio1.png'), 260)
    sheet([(i + '_3', i + ' (est.3)') for i in novos], 6, os.path.join(pasta, 'novos-estagio3.png'), 260)
