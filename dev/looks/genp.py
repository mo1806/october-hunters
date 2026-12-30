import math
src=open('gen.py').read().split("P=[('player-play'")[0]; exec(src)
W,H=2400,1080
def arc(cx,cy,r,a0,a1,w,c):
    p=lambda a:(cx+r*math.cos(math.radians(a)),cy+r*math.sin(math.radians(a)))
    x0,y0=p(a0);x1,y1=p(a1); return f'<path d="M{x0:.1f} {y0:.1f}A{r} {r} 0 {int(a1-a0>180)} 1 {x1:.1f} {y1:.1f}" stroke="{c}" stroke-width="{w}" fill="none" stroke-linecap="round"/>'
def dial(): return '<svg class=a style="left:0;top:0" width=2400 height=1080><circle cx=2210 cy=235 r=138 fill="#0e1014b0" />'+arc(2210,235,118,135,405,13,'#ffffff30')+arc(2210,235,118,135,320,13,Y)+'</svg>'+el(2210,235,260,200,'','<div style="font-size:80px;font-weight:900;line-height:1">124</div><div style="font-size:24px;opacity:.75">كم/س</div>')
def tool(st): return el(180,255,240,120,st,f'<div class=f style="gap:14px;font-size:30px">{ic("traffic-cone",62,Y,2.2)}بيض</div>')

HEAD=BASE.replace('width:1920px;height:1080px','width:2400px;height:1080px').replace("url(bg.jpg) center/cover","url(bg.jpg) -634px -480px/3686px auto")
def css(**k): return ';'.join(f'{a.replace("_","-")}:{b}' for a,b in k.items())
def el(x,y,w,h,st,inner=''): return f'<div class="a f col" style="left:{x-w/2:.0f}px;top:{y-h/2:.0f}px;width:{w}px;height:{h}px;{st}">{inner}</div>'
TOPS=[('parking','c'),('camera','v'),('arrow-back-up','c'),('radio','m'),('arrow-left','c'),('alert-triangle','c'),('arrow-right','c'),('microphone','m'),('ear','m')]
hud=lambda st='border-radius:20px;background:#0e1014a0':'<div class=a style="left:70px;top:44px;direction:ltr;font-size:46px;font-weight:900;text-shadow:0 3px 8px #0008">2 <span style="font-size:28px;opacity:.8">/ 6</span></div>'+dial()+tool(st)
def speed(st,n=''): return el(1200,964,270,150,st,f'<div style="font-size:88px;font-weight:900;line-height:.95">124</div><div style="font-size:26px;opacity:.8">كم/س</div>')
def write(n,b): open(f'{n}.html','w').write(HEAD+b)
# 1 road signs: small solid blue signs, arrows to steer
def sg(x,y,s,i,t='',c=None,on=False,rd=.26,h=None):
    h=h or s; bg=Y if on else 'linear-gradient(180deg,#1450b8e8,#0a3585e8)'; fg=INK if on else '#fff'; r=s*rd; z=min(s,h)*(.5 if t else .58)
    return el(x,y,s,h,f'border-radius:{r}px;background:{bg};color:{fg};box-shadow:0 5px 12px #0005',f'<div class=a style="inset:{s*.045+2:.0f}px;border:{max(3,s*.024):.0f}px solid {fg};border-radius:{r*.76}px"></div>{ic(i,z,"currentColor",2.4)}'+(f'<div style="font-size:{min(s,h)*.155:.0f}px;line-height:1.1;font-weight:900">{t}</div>' if t else ''))
b=hud('border-radius:22px;background:#0a3585e8;box-shadow:inset 0 0 0 7px #0a3585,inset 0 0 0 11px #fff')
b+=''.join(sg(1200+(i-4)*112,62,92,q[0]) for i,q in enumerate(TOPS))
b+=sg(190,850,250,'arrow-left')+sg(470,850,250,'arrow-right')+sg(160,560,130,'speakerphone')
b+=sg(2215,790,270,'gas-station','بنزين',None,True,.2,380)+sg(1945,890,210,'brake','فرامل')+sg(1950,665,150,'flame','نيترو')+sg(1760,930,130,'hand-stop')
b+=sg(2140,500,140,'arrow-up','قدام')+sg(2300,500,140,'arrow-down','ورا')+sg(370,255,104,'arrows-exchange')
write('p1',b)
# 2 dashboard: a wheel, metal pedals, black dials
def dk(x,y,s,i,c='#fff',t=''): return el(x,y,s,s,f'border-radius:50%;background:#0e1014d0;border:4px solid {c}aa;color:{c}',ic(i,s*.5,'currentColor',2.2)+(f'<div style="font-size:{s*.15:.0f}px;color:#fff">{t}</div>' if t else ''))
cx,cy,R=370,760,250
b=hud()+f'<svg class=a style="left:0;top:0" width={W} height={H}><circle cx={cx} cy={cy} r={R} fill="none" stroke="#0e1014" stroke-width=58 opacity=.86 /><circle cx={cx} cy={cy} r={R} fill="none" stroke="#565e68" stroke-width=5 /><circle cx={cx} cy={cy} r={R+29} fill="none" stroke="#565e68" stroke-width=3 opacity=.7 /><circle cx={cx} cy={cy} r={R-29} fill="none" stroke="#565e68" stroke-width=3 opacity=.7 />'
b+=''.join(f'<line x1={cx+70*math.cos(a):.0f} y1={cy+70*math.sin(a):.0f} x2={cx+(R-26)*math.cos(a):.0f} y2={cy+(R-26)*math.sin(a):.0f} stroke="#0e1014" stroke-width=48 opacity=.86 />' for a in (0.05,math.pi-.05,math.pi/2))+f'<circle cx={cx} cy={cy} r=88 fill="#15181d" stroke="{Y}" stroke-width=6 /><path d="M{cx-26} {cy-R-29}h52v58h-52z" fill="{Y}"/>'
b+='</svg>'
b+=el(cx,cy,140,140,'color:'+Y,ic('speakerphone',84,'currentColor',2.2))
def pedal(x,y,w,h,i,t,c):
    ribs=''.join(f'<i class=a style="left:22px;right:22px;top:{q:.0f}px;height:11px;border-radius:6px;background:#0008"></i>' for q in [h-46-j*28 for j in range(4 if h>400 else 2)])
    return el(x,y,w,h,f'border-radius:34px;background:linear-gradient(100deg,#8c949de6,#cfd5dbe6 45%,#8c949de6);border:5px solid {c};color:{INK};justify-content:flex-start;padding-top:{h*.09:.0f}px;transform:perspective(900px) rotateX(16deg);box-shadow:0 12px 24px #0007',ic(i,w*.46,'currentColor',2.4)+f'<div style="font-size:34px;font-weight:900">{t}</div>'+ribs)
b+=pedal(2220,780,220,440,'gas-station','بنزين',Y)+pedal(1965,860,230,280,'brake','فرامل','#ff4b3a')
b+=dk(1950,600,150,'flame',Y,'نيترو')+dk(1755,930,136,'hand-stop','#ff7a6b')+dk(2130,480,136,'arrow-up',COL['t'])+dk(2295,480,136,'arrow-down',COL['t'])+dk(370,255,100,'arrows-exchange',COL['t'])
b+=''.join(dk(1200+(i-4)*108,62,88,q[0],COL[q[1]] if q[1]!='c' else '#ffffff') for i,q in enumerate(TOPS))
write('p2',b)
# 3 light: only thin white signs, nothing solid but the pedal
def lt(x,y,s,i,t='',c='#fff',fill='#0b0d1138',on=False): return el(x,y,s,s,f'border-radius:{s*.32:.0f}px;background:{Y+"e0" if on else fill};color:{INK if on else c};'+('' if on else 'filter:drop-shadow(0 2px 5px #000a)'),ic(i,s*.52,'currentColor',2.1)+(f'<div style="font-size:{s*.145:.0f}px">{t}</div>' if t else ''))
b=hud('border-radius:22px;background:#0b0d1138')
b+=el(400,800,360,360,'border-radius:50%;border:5px solid #ffffff66;background:#0b0d1126')+el(455,800,140,140,f'border-radius:50%;background:#f5f6f3d8;color:{INK}',ic('steering-wheel',86,'currentColor',2.1))
b+=lt(2210,830,260,'gas-station','بنزين',on=True)+lt(1945,900,200,'brake','فرامل')+lt(1985,680,150,'flame','نيترو',Y)+lt(1760,940,130,'hand-stop')
b+=lt(2140,560,130,'arrow-up','قدام',COL['t'])+lt(2295,560,130,'arrow-down','ورا',COL['t'])+lt(365,255,96,'arrows-exchange','',COL['t'])+lt(150,540,120,'speakerphone')
b+=''.join(lt(1200+(i-4)*104,58,86,q[0],'',COL[q[1]] if q[1]=='m' else '#fff') for i,q in enumerate(TOPS))
write('p3',b)
