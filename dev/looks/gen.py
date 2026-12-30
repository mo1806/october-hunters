import re,math,pathlib
I=pathlib.Path('../icons'); D=pathlib.Path('.')
def ic(n,s=48,c='currentColor',w=2.2):
    t=(I/f'{n}.svg').read_text(); t=re.sub(r'class="[^"]*"','',t); t=re.sub(r'width="24"',f'width="{s}"',t,1); t=re.sub(r'height="24"',f'height="{s}"',t,1)
    return t.replace('stroke-width="2"',f'stroke-width="{w}"').replace('<svg',f'<svg style="color:{c};flex:none"',1)
BASE='''<!doctype html><html dir=rtl><meta charset="utf-8"><style>@font-face{font-family:C;src:url(Cairo.ttf);font-weight:200 1000}*{box-sizing:border-box;margin:0}
body{width:1920px;height:1080px;overflow:hidden;font-family:C;font-weight:800;color:#f5f6f3;background:#111 url(bg.jpg) center/cover;position:relative}
.dim{position:absolute;inset:0}.a{position:absolute}.f{display:flex;align-items:center;justify-content:center}.col{flex-direction:column}bdi{direction:ltr}</style><body>'''
Y='#ffc315';INK='#121418';BL='#0c3f9c'
ACT={'W':('gas-station','بنزين','g'),'S':('brake','فرامل','g'),'A':('arrow-left','شمال','g'),'D':('arrow-right','يمين','g'),'Space':('hand-stop','فرامل يد','g'),'Shift':('flame','نيترو','g'),
'E':('arrow-up','ارمي قدام','t'),'Q':('arrow-down','ارمي ورا','t'),'G':('arrows-exchange','غيّر','t'),
'C':('camera','كاميرا','v'),'X':('eye','بص ورا','v'),'V':('car','المراية','v'),'P':('photo','صوّر','v'),
'1':('arrow-left','إشارة','c'),'2':('alert-triangle','انتظار','c'),'3':('arrow-right','إشارة','c'),'H':('speakerphone','كلاكس','c'),'R':('arrow-back-up','رجّعني','c'),'T':('users','بدّلوا','c'),
'N':('radio','راديو','m'),'B':('microphone','مايك','m'),'Y':('ear','مين سامعك','m')}
COL={'g':'#ffc315','t':'#ff7a45','v':'#5fc8ff','c':'#7fe08a','m':'#d79bff'}
GR=[('g','السواقة'),('t','الرمي'),('v','الكاميرا'),('c','العربية'),('m','الصوت')]
def keyboard(k=92,gap=9,off='rgba(255,255,255,.10)'):
    rows=[(['Esc','1','2','3','4','5','6','7','8','9','0'],0),(['Q','W','E','R','T','Y','U','I','O','P'],.5),(['A','S','D','F','G','H','J','K','L'],.8),(['Shift','Z','X','C','V','B','N','M'],0),(['Space'],3.4)]
    h=''
    for r,o in rows:
        h+=f'<div style="display:flex;gap:{gap}px;margin-bottom:{gap}px;direction:ltr;padding-left:{o*k}px">'
        for q in r:
            w=k*(5.2 if q=='Space' else 1.55 if q=='Shift' else 1); a=ACT.get(q)
            if q=='Esc': a=('parking','استنى','c')
            if a:
                h+=f'<div style="width:{w}px;height:{k}px;border-radius:14px;background:{COL[a[2]]};color:{INK};position:relative;box-shadow:0 6px 0 rgba(0,0,0,.38)" class="f col"><span style="position:absolute;left:9px;top:1px;font-size:{k*.2}px;opacity:.75">{q}</span>{ic(a[0],k*.42,INK,2.5)}<span style="font-size:{k*.165}px;line-height:1.1;white-space:nowrap;direction:rtl">{a[1]}</span></div>'
            else: h+=f'<div style="width:{w}px;height:{k}px;border-radius:14px;background:{off};color:rgba(255,255,255,.35);font-size:{k*.24}px" class="f">{q}</div>'
        h+='</div>'
    return h
def legend(): return '<div style="display:flex;gap:34px;font-size:26px">'+''.join(f'<span class=f style="gap:11px"><i style="width:24px;height:24px;border-radius:7px;background:{COL[a]}"></i>{b}</span>' for a,b in GR)+'</div>'
def save(n,b): (D/f'{n}.html').write_text(BASE+b)
P=[('player-play','كمّل'),('refresh','من الأول'),('adjustments','ظبّط السباق'),('camera','صوّر'),('settings','الإعدادات'),('home','الرئيسية')]
# ===== 1 road signs
def sign(x,y,w,h,inner,on=False,r=22,ex=''):
    bg,fg=(Y,INK) if on else ('linear-gradient(180deg,#124bb3,#0a3585)','#fff')
    return f'<div class="a f col" style="left:{x}px;top:{y}px;width:{w}px;height:{h}px;border-radius:{r}px;background:{bg};color:{fg};box-shadow:0 18px 36px rgba(0,0,0,.45);{ex}"><div class=a style="inset:8px;border:5px solid {fg};border-radius:{r-7}px"></div>{inner}</div>'
def beam(y,posts=(95,1789)):
    h=''.join(f'<div class=a style="left:{p}px;top:{y-20}px;width:36px;height:1100px;background:linear-gradient(90deg,#8d949c,#dfe3e7,#7d848c)"></div>' for p in posts)
    h+=f'<div class=a style="left:60px;right:60px;top:{y}px;height:16px;background:linear-gradient(#e6e9ec,#8b929a)"></div><div class=a style="left:60px;right:60px;top:{y+54}px;height:16px;background:linear-gradient(#e6e9ec,#8b929a)"></div><svg class=a style="left:60px;top:{y+14}px" width=1800 height=42>'+''.join(f'<path d="M{i*45} {0 if i%2 else 42}L{(i+1)*45} {42 if i%2 else 0}" stroke="#aab1b8" stroke-width=7 />' for i in range(40))+'</svg>'
    return h
b='<div class=dim style="background:rgba(8,14,28,.42)"></div>'+beam(250)
b+=sign(740,70,440,150,f'<div class=f style="gap:26px;font-size:66px;font-weight:900">{ic("parking",82,"currentColor",2.4)}على جنب</div>')
for i,(a,t) in enumerate(P):
    x=1920-170-(i+1)*250-i*16+0; on=i==0
    b+=f'<div class=a style="left:{x+50}px;top:318px;width:10px;height:50px;background:#c5cad0"></div><div class=a style="left:{x+190}px;top:318px;width:10px;height:50px;background:#c5cad0"></div>'
    b+=sign(x,360-(0),250,300 if not on else 330,ic(a,128 if on else 112,'currentColor',2.2)+f'<div style="font-size:{44 if on else 34}px;font-weight:900;margin-top:10px">{t}</div>',on)
save('1a',b)
b='<div class=dim style="background:rgba(8,14,28,.55)"></div>'+f'<div class=a style="left:110px;top:200px;width:1700px;height:790px;border-radius:34px;background:linear-gradient(180deg,#0f45a8,#092f78);box-shadow:0 24px 60px rgba(0,0,0,.5)"><div class=a style="inset:12px;border:6px solid #fff;border-radius:24px"></div></div>'
def tabs1(on):
    h=''
    for i,(a,t) in enumerate([('device-gamepad-2','التحكم'),('volume','الصوت'),('photo','الصورة'),('car','اللعب')]):
        h+=sign(1810-(i+1)*250-i*14,56,250,118,f'<div class=f style="gap:16px;font-size:32px">{ic(a,50)}{t}</div>',i==on,18)
    return h+sign(110,56,118,118,ic('arrow-left',62,'currentColor',3),False,18)
b+=tabs1(0)+f'<div class=a style="right:190px;top:262px;display:flex;flex-direction:column;gap:20px">'+''.join(f'<div class=f style="width:130px;height:130px;border-radius:24px;background:{Y if i==0 else "rgba(255,255,255,.14)"};color:{INK if i==0 else "#fff"}">{ic(n,76)}</div>' for i,n in enumerate(['keyboard','device-gamepad-2','device-mobile']))+'</div>'
b+=f'<div class=a style="left:180px;top:262px;direction:ltr">{keyboard(108,10,"rgba(255,255,255,.12)")}</div><div class=a style="left:180px;top:896px">{legend()}</div>'
save('1b',b)
def road(v,y,icon,t):
    w=1120; x=250
    return f'<div class="a f" style="right:180px;top:{y}px;width:130px;height:130px;background:#fff;color:{BL};border-radius:26px">{ic(icon,84)}</div><div class=a style="right:334px;top:{y+36}px;font-size:36px">{t}</div><div class=a style="left:{x}px;top:{y+22}px;width:{w}px;height:86px;border-radius:43px;background:#2b2f36;border:4px solid #fff;direction:ltr;overflow:hidden"><div class=a style="left:0;top:0;bottom:0;width:{v}%;background:{Y}"></div><div class=a style="left:40px;right:40px;top:35px;height:8px;background:repeating-linear-gradient(90deg,#fff 0 46px,transparent 46px 86px)"></div></div><div class="a f" style="left:{x+w*v/100-62}px;top:{y+4}px;width:124px;height:124px;border-radius:50%;background:#fff;color:#c4161c;box-shadow:0 8px 18px rgba(0,0,0,.45)">{ic("car",80,"currentColor",2.3)}</div>'
b='<div class=dim style="background:rgba(8,14,28,.55)"></div>'+f'<div class=a style="left:110px;top:200px;width:1700px;height:790px;border-radius:34px;background:linear-gradient(180deg,#0f45a8,#092f78)"><div class=a style="inset:12px;border:6px solid #fff;border-radius:24px"></div></div>'+tabs1(1)
b+=road(80,262,'volume','')+road(50,422,'music','')+road(80,582,'microphone','')
def pick1(x,y,items,on): return ''.join(f'<div class="a f" style="left:{x+(len(items)-1-i)*400}px;top:{y}px;width:384px;height:136px;border-radius:24px;gap:20px;font-size:36px;background:{Y if i==on else "rgba(255,255,255,.14)"};color:{INK if i==on else "#fff"}">{ic(a,70)}{t}</div>' for i,(a,t) in enumerate(items))
b+=f'<div class="a f" style="right:180px;top:772px;width:130px;height:136px;background:#fff;color:{BL};border-radius:26px">{ic("ear",84)}</div>'+pick1(586,772,[('user','القريب بس'),('users','كل الأوضة')],0)
save('1c',b)
# ===== 2 dashboard
def arc(cx,cy,r,a0,a1,w,c):
    p=lambda a:(cx+r*math.cos(math.radians(a)),cy+r*math.sin(math.radians(a)))
    x0,y0=p(a0);x1,y1=p(a1); return f'<path d="M{x0:.1f} {y0:.1f}A{r} {r} 0 {int(a1-a0>180)} 1 {x1:.1f} {y1:.1f}" stroke="{c}" stroke-width="{w}" fill="none"/>'
b='<div class=dim style="background:radial-gradient(circle at 50% 50%,rgba(6,8,12,.72) 0 30%,rgba(6,8,12,.45) 60%)"></div>'
cx,cy=960,540; b+='<svg class=a style="left:0;top:0" width=1920 height=1080>'+f'<circle cx={cx} cy={cy} r=452 fill="rgba(12,14,18,.94)" stroke="#3a4048" stroke-width=6 /><circle cx={cx} cy={cy} r=214 fill="#1b1f26" stroke="#4b525b" stroke-width=5 />'
for i in range(6): a=-90+i*60; b+=arc(cx,cy,333,a-28.4,a+28.4,206,Y if i==0 else '#262b33')
b+=''.join(f'<line x1={cx+441*math.cos(math.radians(a)):.1f} y1={cy+441*math.sin(math.radians(a)):.1f} x2={cx+(452)*math.cos(math.radians(a)):.1f} y2={cy+(452)*math.sin(math.radians(a)):.1f} stroke="#9aa2ab" stroke-width=3 />' for a in range(0,360,6))+'</svg>'
for i,(q,t) in enumerate(P):
    a=math.radians(-90+i*60); x=cx+333*math.cos(a); y=cy+333*math.sin(a); c=INK if i==0 else '#fff'
    b+=f'<div class="a f col" style="left:{x-110}px;top:{y-80}px;width:220px;height:160px;color:{c};font-size:28px">{ic(q,92)}{t if i else ""}</div>'
b+=f'<div class="a f col" style="left:{cx-200}px;top:{cy-200}px;width:400px;height:400px"><div style="font-size:30px;color:#9aa2ab">استراحة</div><div style="font-size:88px;font-weight:900;line-height:1.15;color:{Y}">كمّل</div><div class=f style="gap:12px;font-size:30px;color:#cfd4d9;margin-top:8px"><bdi>5.7</bdi> كم {ic("map-pin",34)}</div></div>'
save('2a',b)
def tabs2(on):
    return '<div class="a f" style="left:0;right:0;top:44px;gap:26px">'+''.join(f'<div class="f" style="width:{250 if i==on else 104}px;height:104px;border-radius:52px;gap:14px;font-size:34px;background:{Y if i==on else "rgba(14,16,20,.9)"};color:{INK if i==on else "#cfd4d9"}">{ic(a,56)}{t if i==on else ""}</div>' for i,(a,t) in enumerate([('device-gamepad-2','التحكم'),('volume','الصوت'),('photo','الصورة'),('car','اللعب')]))+'</div>'+f'<div class="a f" style="left:60px;top:44px;width:104px;height:104px;border-radius:52px;background:rgba(14,16,20,.9)">{ic("arrow-left",56)}</div>'
b='<div class=dim style="background:rgba(6,8,12,.80)"></div>'+tabs2(0)
b+='<svg class=a style="left:0;top:0" width=1920 height=1080><path d="M690 330 C560 320 470 470 430 660 C405 790 470 880 560 850 C640 825 680 730 760 730 L1160 730 C1240 730 1280 825 1360 850 C1450 880 1515 790 1490 660 C1450 470 1360 320 1230 330 C1150 336 1140 360 1090 360 L830 360 C780 360 770 336 690 330Z" fill="#20242b" stroke="#59616b" stroke-width=6 />'
b+=''.join(f'<circle cx={x} cy={y} r={r} fill="#121418" stroke="#59616b" stroke-width=5 />' for x,y,r in[(650,480,78),(1110,620,70),(810,620,70)])+'</svg>'
def dot(x,y,L,g,r=40): return f'<div class="a f" style="left:{x-r}px;top:{y-r}px;width:{2*r}px;height:{2*r}px;border-radius:50%;background:{COL[g]};color:{INK};font-size:{r*.85}px;font-weight:900">{L}</div>'
b+=dot(1270,410,'Y','c')+dot(1195,485,'X','v')+dot(1345,485,'B','g')+dot(1270,560,'A','g')
b+=f'<div class="a f" style="left:570px;top:400px;width:160px;height:160px;color:{COL["g"]}">{ic("steering-wheel",96)}</div>'
b+='<svg class=a style="left:762px;top:572px" width=96 height=96><path d="M34 6h28v28h28v28H62v28H34V62H6V34h28z" fill="#59616b"/><path d="M6 34h28v28H6z" fill="'+COL['c']+'"/></svg>'
for x,L,g in[(600,'LB','t'),(1200,'RB','t')]: b+=f'<div class="a f" style="left:{x}px;top:262px;width:130px;height:52px;border-radius:18px;background:{COL[g]};color:{INK};font-size:30px;font-weight:900">{L}</div>'
for x,L in[(600,'LT'),(1200,'RT')]: b+=f'<div class="a f" style="left:{x}px;top:192px;width:130px;height:60px;border-radius:22px 22px 8px 8px;background:{COL["g"]};color:{INK};font-size:30px;font-weight:900">{L}</div>'
def call(x,y,a,t,g,left): return f'<div class="a f" style="{"left" if left else "right"}:{x}px;top:{y}px;height:84px;gap:18px;font-size:33px;flex-direction:{"row" if left else "row-reverse"};direction:rtl"><span class=f style="width:84px;height:84px;border-radius:24px;background:{COL[g]};color:{INK};order:0">{ic(a,54)}</span>{t}</div>'
lines=[(470,232,600,222),(470,352,598,290),(470,482,570,482),(1450,232,1330,222),(1450,352,1330,290),(1450,452,1385,480),(1450,552,1312,560),(1450,652,1300,590)]
for x,y,a,t,g in[(0,190,'brake','فرامل','g'),(0,310,'arrow-down','ارمي ورا','t'),(0,440,'steering-wheel','دركسيون','g'),(0,570,'bulb','إشارات','c')]: b+=f'<div class="a f" style="right:1530px;top:{y}px;height:84px;gap:18px;font-size:33px;direction:rtl"><span class=f style="width:84px;height:84px;border-radius:24px;background:{COL[g]};color:{INK}">{ic(a,54)}</span>{t}</div>'
for y,a,t,g,L in[(190,'gas-station','بنزين','g','RT'),(290,'arrow-up','ارمي قدام','t','RB'),(390,'arrow-back-up','رجّعني','c','Y'),(490,'camera','كاميرا','v','X'),(590,'flame','نيترو','g','B'),(690,'hand-stop','فرامل يد','g','A')]: b+=f'<div class="a f" style="left:1530px;top:{y}px;height:84px;gap:18px;font-size:33px;direction:ltr"><span class=f style="width:84px;height:84px;border-radius:24px;background:{COL[g]};color:{INK}">{ic(a,54)}</span><span>{t}</span></div>'
b+=f'<div class="a f" style="left:0;right:0;top:930px;gap:22px">'+''.join(f'<div class=f style="width:112px;height:92px;border-radius:28px;background:{Y if i==1 else "#20242b"};color:{INK if i==1 else "#cfd4d9"}">{ic(n,60)}</div>' for i,n in enumerate(['keyboard','device-gamepad-2','device-mobile']))+'</div>'
save('2b',b)
def gauge(cx,cy,r,v,icon,t,on=False):
    c=Y if on else '#5fc8ff'; s=f'<svg class=a style="left:0;top:0" width=1920 height=1080><circle cx={cx} cy={cy} r={r} fill="rgba(14,16,20,.95)" stroke="{Y if on else "#4b525b"}" stroke-width=8 />'+arc(cx,cy,r-44,135,405,26,'#2c323a')+(arc(cx,cy,r-44,135,135+270*v/100,26,c) if v else '')
    for i in range(11): a=math.radians(135+27*i); s+=f'<line x1={cx+(r-72)*math.cos(a):.1f} y1={cy+(r-72)*math.sin(a):.1f} x2={cx+(r-90)*math.cos(a):.1f} y2={cy+(r-90)*math.sin(a):.1f} stroke="#cfd4d9" stroke-width=5 />'
    a=math.radians(135+270*v/100); s+=f'<line x1={cx+74*math.cos(a):.1f} y1={cy+74*math.sin(a):.1f} x2={cx+(r-96)*math.cos(a):.1f} y2={cy+(r-96)*math.sin(a):.1f} stroke="#ff4b3a" stroke-width=12 stroke-linecap=round /></svg>'
    return s+f'<div class="a f" style="left:{cx-66}px;top:{cy-66}px;width:132px;height:132px;color:{c}">{ic(icon,104)}</div><div class="a f col" style="left:{cx-120}px;top:{cy+r-118}px;width:240px;font-size:42px;font-weight:900;line-height:1">{v}</div><div class="a f" style="left:{cx-150}px;top:{cy+r+16}px;width:300px;font-size:36px">{t}</div>'
b='<div class=dim style="background:rgba(6,8,12,.74)"></div>'+tabs2(1)+gauge(1470,470,240,80,'volume','اللعبة',True)+gauge(960,470,240,50,'music','المزيكا')+gauge(450,470,240,80,'microphone','صحابك')
b+=f'<div class="a f" style="left:0;right:0;top:850px;gap:28px"><div class=f style="width:110px;height:110px;border-radius:55px;background:#d79bff;color:{INK}">{ic("ear",70)}</div>'+''.join(f'<div class=f style="height:110px;padding:0 44px;border-radius:55px;gap:18px;font-size:36px;background:{Y if i==0 else "rgba(14,16,20,.95)"};color:{INK if i==0 else "#fff"}">{ic(a,62)}{t}</div>' for i,(a,t) in enumerate([('user','القريب بس'),('users','كل الأوضة')]))+'</div>'
save('2c',b)
# ===== 3 light dock
b='<div class=dim style="background:linear-gradient(180deg,rgba(10,12,16,.55) 0,transparent 32%,transparent 45%,rgba(10,12,16,.92) 88%)"></div>'
b+=f'<div class="a f" style="right:90px;top:64px;gap:24px;font-size:76px;font-weight:900">خد نفسك</div><div class="a f" style="left:0;right:0;bottom:92px;gap:34px;align-items:flex-end">'
for i,(a,t) in enumerate(P):
    if i==0: b+=f'<div class="f" style="width:470px;height:208px;border-radius:44px;background:{Y};color:{INK};gap:30px;font-size:74px;font-weight:900">{ic("f-player-play",116)}{t}</div>'
    else: b+=f'<div class="f col" style="width:186px;gap:12px;font-size:28px"><span class=f style="width:150px;height:150px;border-radius:40px;background:rgba(245,246,243,.95);color:{INK}">{ic(a,86)}</span>{t}</div>'
save('3a',b+'</div>')
def tabs3(on): return '<div class=a style="right:0;top:0;bottom:0;width:190px;background:rgba(10,12,16,.92);display:flex;flex-direction:column;align-items:center;justify-content:center;gap:26px">'+''.join(f'<div class="f col" style="width:142px;height:142px;border-radius:36px;font-size:24px;background:{Y if i==on else "transparent"};color:{INK if i==on else "#cfd4d9"}">{ic(a,70)}{t}</div>' for i,(a,t) in enumerate([('device-gamepad-2','التحكم'),('volume','الصوت'),('photo','الصورة'),('car','اللعب')]))+f'<div class=f style="width:142px;height:110px;color:#fff">{ic("arrow-right",66)}</div></div>'
b='<div class=dim style="background:rgba(10,12,16,.78)"></div>'+tabs3(0)+'<div class=a style="left:70px;top:64px;width:1590px;display:flex;flex-direction:column;gap:22px">'
for g,t in GR:
    b+=f'<div style="display:flex;gap:18px;align-items:center"><div style="width:150px;font-size:34px;font-weight:900;color:{COL[g]}">{t}</div>'
    for k,(a,w,q) in ACT.items():
        if q==g: b+=f'<div class="f col" style="width:216px;height:172px;border-radius:30px;background:rgba(245,246,243,.09);position:relative;font-size:27px;gap:6px"><span style="color:{COL[g]};display:flex;{"transform:translateX(44px)" if len(k)>1 else ""}">{ic(a,74)}</span>{w}<bdi style="position:absolute;left:12px;top:10px;background:#f5f6f3;color:{INK};border-radius:9px;font-size:23px;padding:0 11px;box-shadow:0 4px 0 #9aa2ab">{k}</bdi></div>'
    b+='</div>'
save('3b',b.replace('width:216px','width:212px')+'</div>')
def bars(icon,t,v,c): return f'<div style="display:flex;align-items:center;gap:44px"><div class="f col" style="width:170px;font-size:28px;color:{c}">{ic(icon,104)}<span style="color:#fff">{t}</span></div><div style="display:flex;gap:14px;align-items:flex-end;height:150px">'+''.join(f'<i style="width:92px;height:{44+i*11}px;border-radius:16px;background:{c if i<v else "rgba(245,246,243,.14)"}"></i>' for i in range(10))+f'</div><div style="font-size:60px;font-weight:900">{v*10}</div></div>'
b='<div class=dim style="background:rgba(10,12,16,.78)"></div>'+tabs3(1)+'<div class=a style="right:270px;top:110px;display:flex;flex-direction:column;gap:46px">'+bars('volume','اللعبة',8,Y)+bars('music','المزيكا',5,'#5fc8ff')+bars('microphone','صحابك',8,'#d79bff')
b+=f'<div style="display:flex;align-items:center;gap:44px"><div class="f col" style="width:170px;font-size:28px;color:#7fe08a">{ic("ear",104)}<span style="color:#fff">سامعني</span></div>'+''.join(f'<div class=f style="width:500px;height:156px;border-radius:38px;gap:22px;font-size:40px;background:{Y if i==0 else "rgba(245,246,243,.12)"};color:{INK if i==0 else "#fff"}">{ic(a,86)}{q}</div>' for i,(a,q) in enumerate([('user','القريب بس'),('users','كل الأوضة')]))+'</div>'
save('3c',b+'</div>')
