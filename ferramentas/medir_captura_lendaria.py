#!/usr/bin/env python3
"""Compara regras de captura da lendária na natureza (24/12): quantas são capturadas e quantos selos custam.

Três jogadores (novato, médio e craque: acerto, qualidade do anel e uso da curva) contra os quatro selos,
com e sem Jabuticaba. A regra em uso no jogo é a B (data/captura.json). Precisa de numpy.
    python3 ferramentas/medir_captura_lendaria.py
"""
from concurrent.futures import ProcessPoolExecutor

import numpy as np

# acerto, (Excelente, Muito boa), quanto usa a curva
PERF = {"novato": (.70, (.05, .30), .10), "medio": (.85, (.12, .45), .45), "craque": (.95, (.35, .50), .90)}
SELO = {"cobre": 1, "prata": 1.4, "ouro": 1.9, "diam": 3.0}


def sim(a):
    nome,perf,selo,fruta,R,n=a
    rng=np.random.default_rng(3); ac,(ex,mb),cv=PERF[perf]
    viva=np.ones(n,bool); cap=np.zeros(n,bool); selos=np.zeros(n); err=np.zeros(n)
    for k in range(80):
        if not viva.any(): break
        curva=rng.random(n)<cv; hit=rng.random(n)<np.minimum(.99,ac+np.where(curva,R['curva_ac'],0))
        q=rng.random(n); m=np.where(q<ex,1.75,np.where(q<ex+mb,1.4,1.15))
        ch=np.minimum(.95,.08*SELO[selo]*m*np.where(curva,R['curva'],1)*fruta*(1+np.minimum(R['max'],err*R['cresce'][selo])))
        c=hit&(rng.random(n)>.2)&(rng.random(n)<ch)&viva
        selos+=viva; cap|=c; viva&=~c
        risco=(R['fuga'][selo]+(0 if fruta>1 else R['sem']))*np.where(hit&curva,R['calma_curva'],1)+np.where(hit,0,R['errou'])
        if k<R['livres']: risco=risco*0
        f=viva&(rng.random(n)<risco); viva&=~f; err+=viva
    return cap.mean()*100,selos.mean(),np.percentile(selos,90)
F=dict(cobre=.16,prata=.08,ouro=.03,diam=.01)
OP={
'HOJE':dict(curva=1.3,curva_ac=-.04,fuga=F,sem=.03,errou=.02,cresce=dict(cobre=0,prata=0,ouro=.25,diam=.25),max=2,calma_curva=1,livres=0),
'B 1o livre, curva acalma':dict(curva=1.4,curva_ac=.05,fuga=F,sem=.03,errou=.03,cresce=dict(cobre=0,prata=.12,ouro=.25,diam=.35),max=2,calma_curva=.5,livres=1),
'C 2 livres, todos crescem':dict(curva=1.4,curva_ac=.05,fuga=dict(cobre=.15,prata=.08,ouro=.03,diam=.01),sem=.03,errou=.03,cresce=dict(cobre=.06,prata=.15,ouro=.25,diam=.35),max=2.5,calma_curva=.5,livres=2),
'D nunca foge com ouro':dict(curva=1.4,curva_ac=.05,fuga=dict(cobre=.15,prata=.08,ouro=0,diam=0),sem=0,errou=0,cresce=dict(cobre=0,prata=.1,ouro=.2,diam=.3),max=2.5,calma_curva=1,livres=0)}

def main():
    T=[(o,p,se,f,OP[o],20000) for o in OP for se in SELO for f in (1.,1.5) for p in PERF]
    with ProcessPoolExecutor(4) as ex: r=dict(zip([(t[0],t[2],t[3],t[1]) for t in T],ex.map(sim,T)))
    for o in OP:
        print('==',o,'   (captura %, selos em média, 9 em 10 gastam até)')
        for se in SELO:
            print('  %-6s'%se,' | '.join(('fruta ' if f>1 else 'sem   ')+'  '.join('%s %3.0f%% %3.1f %2.0f'%((p[:3],)+r[o,se,f,p]) for p in PERF) for f in (1.,1.5)))


if __name__ == "__main__":
    main()
