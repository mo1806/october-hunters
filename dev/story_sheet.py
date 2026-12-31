"""story_sheet.py folder [rims.jpg] [glass folder]: before/after sheets of all cars, five on a page, from the pictures of dev/car_story in folder/parts;
then the named rims (picture of dev/rim_sheet for 5 to 28, five in a row) and the Carens glass (dev/glass_look, _a before and _final after)."""
import sys,os,re
from PIL import Image,ImageDraw,ImageFont
D=sys.argv[1]; P=D+'/parts/'; R=os.path.dirname(os.path.abspath(__file__))+'/../'; F=lambda s:ImageFont.truetype(R+'assets/fonts/Cairo.ttf',s)
N=dict(carens='KIA CARENS',corolla22='COROLLA 2022',aveo='AVEO',p508='PEUGEOT 508',fortuner='FORTUNER',vaz2104='LADA 2104',evo9='EVO IX',lancermid='EVO X WIDE',e36='BMW E36 M3',w124='MERCEDES W124',x5m='BMW X5 M',gclass='G CLASS',cerato='CERATO',mazda3='MAZDA 3',p3008='PEUGEOT 3008',sentra='SENTRA',tucson='TUCSON',sportage='SPORTAGE',duster='DUSTER',swift='SWIFT',logan='LOGAN',corolla80='COROLLA 80',lada2107b='LADA 2107',punto='PUNTO',golf4='GOLF 4',astra='ASTRA',p930='PORSCHE 930',w212='MERCEDES W212',lc200='LAND CRUISER 200',trackhawk='TRACKHAWK',amggt='AMG GT',sunny16='SUNNY N16',sunny13='SUNNY N16 2013',elantra10='ELANTRA HD',fiesta='FIESTA',corolla20='COROLLA 2020',sunny17='SUNNY N17',lanosh='LANOS 2009',lacetti='LACETTI',accent='ACCENT',k4='KIA K4',tiggo8='TIGGO 8',id6='VW ID.6',p508gt='PEUGEOT 508 GT',octrs='OCTAVIA RS',octpro='OCTAVIA PRO',oct24='OCTAVIA 2024',formentor='FORMENTOR',leon='LEON',w204='MERCEDES W204',f30='BMW F30',f80='BMW F80',elantra='ELANTRA',jact5='JAC T5',jacs3='JAC S3',xlv='TIVOLI XLV',hiace='HIACE')
W,H,T=480,288,46; GOLD=(255,225,130)
def cell(im,x,y,f):
    if os.path.exists(f): im.paste(Image.open(f).convert('RGB').resize((W,H),Image.LANCZOS),(x,y))
    else: print('MISSING',f)
ids=list(N)
for p in range(0,len(ids),5):
    im=Image.new('RGB',(W*6+40,T+(H+T)*5),(18,20,26)); d=ImageDraw.Draw(im)
    for j,(v,t) in enumerate((('w','WHEEL'),('x','EXHAUST'),('b','BACK'))):
        for c,(k,s) in enumerate((('before','BEFORE'),('after','AFTER'))):
            x=j*(W*2+20)+c*W; d.text((x+W/2,T/2-4),t+' - '+s,font=F(24),fill=GOLD,anchor='mm')
            for r,i in enumerate(ids[p:p+5]): cell(im,x,T+r*(H+T)+T,f'{P}{i}_{v}_{k}.jpg')
    for r,i in enumerate(ids[p:p+5]): d.text((W*3+20,T+r*(H+T)+T/2-4),N[i],font=F(28),fill='white',anchor='mm')
    im.save(f'{D}/cars-{p//5+1:02d}.jpg',quality=88)
if len(sys.argv)>2:
    g=Image.open(sys.argv[2]); s=g.width//5; names=re.search(r'"spokes","[^"]*",\[(.*?)\]',open(R+'visual/custom.gd').read()).group(1).replace('"','').split(',')[5:]
    im=Image.new('RGB',(s*5,(s+T)*5),(18,20,26)); d=ImageDraw.Draw(im)
    for n,t in enumerate(names):
        x,y=n%5*s,n//5*(s+T); im.paste(g.crop((n%5*s,n//5*s,n%5*s+s,n//5*s+s)),(x,y+T)); d.text((x+s/2,y+T/2-4),t,font=F(26),fill=GOLD,anchor='mm')
    im.save(D+'/rims-all.jpg',quality=90); print(len(names),'rims')
if len(sys.argv)>3:
    im=Image.new('RGB',(W*4,(T+H)*2),(18,20,26)); d=ImageDraw.Draw(im); g=sys.argv[3]
    for n,v in enumerate(('side','apil','wind','rear')):
        for c,(k,t) in enumerate((('a','BEFORE'),('final','AFTER'))):
            x,y=n%2*W*2+c*W,n//2*(T+H); d.text((x+W/2,y+T/2-4),t,font=F(24),fill=GOLD,anchor='mm'); cell(im,x,y+T,f'{g}/carens_{v}_{k}.jpg')
    im.save(D+'/carens-glass.jpg',quality=92)
