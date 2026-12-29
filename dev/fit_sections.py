"""Run after dev/fit_sections.gd with the same FIT_DIR. Only the resulting JSON ships."""
import numpy as np
import os,json
from pathlib import Path
src=Path(os.environ["FIT_DIR"])
cars=json.loads((src/"cars.json").read_text())
def section(t,axis,offset):
    # Linear intersection of every triangle with a plane. Keep segment endpoints.
    v=t[:,:,axis]
    a=t[(v.min(1)<=offset)&(v.max(1)>offset)]
    b=np.roll(a,1,axis=1)
    use=(a[:,:,axis]>offset)!=(b[:,:,axis]>offset)
    a,b=a[use],b[use]
    return a+(b-a)*((offset-a[:,axis])/(b[:,axis]-a[:,axis]))[:,None]
def top(p,z):
    a,b=p[::2],p[1::2]
    use=(a[:,2]>z)!=(b[:,2]>z)
    a,b=a[use],b[use]
    return np.max(a[:,1]+(b[:,1]-a[:,1])*(z-a[:,2])/(b[:,2]-a[:,2]),initial=0)

# Distances from rearmost point to the mounting pad. Keep pads ahead of the backlight seam.
roofs=dict(jact5=.55,xlv=.55,astra=.67,carens=.66,duster=.55,fortuner=.395,gclass=.545,golf4=.535,lc200=.40,
           p3008=.62,punto=.565,sportage=.55,swift=.545,trackhawk=.58,tucson=.54,vaz2104=.745,x5m=.545)
oem=dict(jacs3=.44,evo9=.155,lancermid=.267,p930=.11)
def smooth(p):
    p=np.array(p)
    return np.round((np.vstack([p[:1],p[:-1]])+p*2+np.vstack([p[1:],p[-1:]]))/4,3).tolist()

def measure(id,d):
    print(id,flush=True)
    t=np.fromfile(src/(id+".bin"),dtype=np.float32).reshape(-1,3,3)
    l=d["size"][2]/2
    ax=d["axles"]
    z1=ax[0][2]+ax[0][3]+.067
    z2=ax[2][2]-ax[2][3]-.067
    low=t[(t[:,:,1].min(1)<.65)&(t[:,:,1].max(1)>.08)]
    sill=[]
    for z in np.linspace(z1,z2,11):
        p=section(low,2,z)
        x,y=np.abs(p[:,0]),p[:,1]
        w=x[(y<.52)&(y>.09)].max(initial=0)
        if w<.55:
            sill.append([np.nan,np.nan])
            continue
        h=y[(x>w-.085)&(y>.085)].min()
        sill.append([float(w),float(h)])
    w,h=np.nanmedian(sill,0)
    sill=np.where(np.isnan(sill),[w,h],sill)
    rocker=smooth(np.clip(sill,[w-.035,h-.024],[w+.035,h+.024]))
    def bumper(sign,span):
        end=low[(low[:,:,2]*sign).max(1)>l-.77]
        profile=[]
        for x in np.linspace(.001,w*span,17):
            p=section(end,0,x)
            y,z=p[:,1],p[:,2]*sign
            mask=(y>.089)&(y<.64)&(z>l-.77)
            if not mask.any():
                profile.append(profile[-1])
                continue
            lead=z[mask].max()
            bottom=y[mask&(z>lead-.16)].min()
            face=z[mask&(y<bottom+.069)].max()
            profile.append([float(face),float(bottom)])
        values=np.array(profile)
        mid=np.median(values[:13,1])
        values[:,1]=np.clip(values[:,1],max(mid-.04,.112),mid+.046)
        # Isolated number plates, tow hooks and lamps must not distort the mould.
        for j in range(1,len(values)-1):
            v=values[j-1:j+2,0]
            values[j,0]=np.clip(v[1],np.median(v)-.025,np.median(v)+.025)
        return smooth(values)
    pad=l-roofs.get(id,oem.get(id,dict(nexia=.305,w124=.195,amggt=.275).get(id,.248)))
    pad_x=.421
    p=section(t,0,pad_x)
    base=[round(float(top(p,pad+off)),3) for off in (-.06,0,.06)]
    assert min(base)>.7,(id,base)
    return dict(width=round(float(w),3),sill=rocker,front=bumper(-1,.95),rear=bumper(1,.84),
                wing=[round(pad,3),*base],mount="roof" if id in roofs else "factory" if id in oem else "deck")

if __name__=="__main__":
    data={k:measure(k,v) for k,v in cars.items()}
    Path("data/fit.json").write_text(json.dumps(data,separators=(',',':')).replace('},"','},\n"')+'\n')
