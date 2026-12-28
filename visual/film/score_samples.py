import json,re,sys,urllib.parse,os
o=open('urls.txt','w'); tot=0
def go(repo,br,tree,pats):
    global tot
    for x in json.load(open(tree))['tree']:
        p=x['path']
        if any(re.search(q,p) for q in pats) and re.search(r'\.(wav|flac)$',p):
            n=re.sub(r'[^A-Za-z0-9.]+','_',p.replace('#','s')); tot+=x['size']
            if not os.path.exists('smp/'+n): o.write('url = "https://raw.githubusercontent.com/%s/%s/%s"\noutput = "smp/%s"\n'%(repo,br,urllib.parse.quote(p),n))
br=lambda r:open('br_'+r).read().strip()
go('sgossner/VSCO-2-CE','master','vsco.json',[r'Cello Section/spic/.*v2',r'Cello Section/susvib/.*v3',r'Cello Section/trem/.*v2',r'Viola Section/spic/.*v[23]',r'Violin Section/(spic|Spic).*v[23]',r'Violin Section/[sS]us[vV]ib.*v[23]',r'Violin Section/[tT]rem.*v[23]',r'F Horn/sus/.*v3',r'F Horn/stac/.*v3',r'Tenor Trombone/sus/.*v2',r'Tenor Trombone/stac/.*v4_rr1',r'Tuba/sus/.*v3',r'Solo Contrabass/SusVib/.*v3',r'Percussion/Timpani/Timpani\d_Hit_v4',r'Timpani/Rolls/Timpani[23]_Roll_v5',r'Percussion/BDrumNewhit_v7',r'Percussion/gongHit_fff',r'Percussion/susCymb1-hit_fff',r'Percussion/cymbal-crash1',r'Percussion/susCymb1-.*(roll|cresc)',r'Percussion/Tamb1',r'Percussion/Anvil_Hit1_v3',r'Percussion/BrakeDrum1_Hammer_v3',r'Percussion/(Conga|Quinto|Tumba).*v3',r'Percussion/Snare2-HitSN_v9',r'Flute/susvib/.*(C3|E3|A3|C4_v1_1|E4_v1_1|A4)',r'Fing_Cymb'])
for r,q in [('cithara-barbarica',[r'/nail/.*rr[12]\.']),('karoryfer.gogodze-phu-vol-i',[r'bobobo_.*rr[12]\.'])]:
    go('sfzinstruments/'+r,br(r),'tree_%s.json'%r,q)
o.close(); print(tot/1e6,'MB')
