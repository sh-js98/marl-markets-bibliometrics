"""Step 8 - Publication figures redrawn from the bibliometrix exports.

bibliometrix's networkPlot() draws nothing when R runs without a screen, and its ggplot output carries
a logo, so the networks, the thematic-evolution alluvial chart, the MCA map, the historiograph and the
three-field plot are drawn here from the CSV files written by scripts/R/05_synthesis.R.

Input : outputs/exports/*.csv   (outputs/exports/M.csv is needed for the three-field plot and the historiograph)
Output: outputs/figures/fig_{cooc,cocit,collab,te,mca,hist,threefield}.{pdf,png}
Run   : python scripts/python/08_figures.py
"""
import re, math, collections, zlib
from pathlib import Path
import pandas as pd, numpy as np, networkx as nx
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import FancyArrowPatch, PathPatch, Rectangle
from matplotlib.path import Path as MPath
from matplotlib.lines import Line2D
from adjustText import adjust_text as _adjust_text
import random

def adjust_text(*args, **kw):
    """Deterministic label placement: adjustText stops after 1 s by default, so the result depends on
    machine speed. A fixed iteration budget (and a reseed) gives the same layout on every run."""
    random.seed(SEED); np.random.seed(SEED)
    kw.setdefault('iter_lim', 1000); kw.setdefault('time_lim', 1e6)
    return _adjust_text(*args, **kw)

ROOT = Path(__file__).resolve().parents[2]
E = str(ROOT / 'outputs/exports') + '/'; OUT = ROOT / 'outputs/figures'; OUT.mkdir(parents=True, exist_ok=True)
SEED = 2026
np.random.seed(SEED)
# categorical palette (validated for contrast and colour-vision deficiency, light background)
PAL=['#2a78d6','#eb6834','#1baf7a','#eda100','#e87ba4','#008300','#6250d6','#e34948']
INK='#222222'; MUTED='#666666'; EDGE='#c9c9c4'
plt.rcParams.update({'font.family':'serif','font.serif':['TeX Gyre Termes','Nimbus Roman','Times New Roman','DejaVu Serif'],
                     'font.size':8,'pdf.fonttype':42,'axes.titlesize':9})

def save(fig, name):
    """Save a figure as vector PDF (paper) and PNG (website)."""
    fig.savefig(OUT / f'{name}.pdf', bbox_inches='tight')
    fig.savefig(OUT / f'{name}.png', bbox_inches='tight', dpi=200, facecolor='white')
    plt.close(fig)

def short_ref(s):
    s=s.strip(); m=re.match(r"([a-z\-' ]+?)\s+([a-z]\.(?:[a-z]\.)*)?\s*(\d{4})", s)
    if m: return f"{m.group(1).strip().title()} {m.group(3)}"
    return s.title()

def draw_net(name, out, size=(7.1,4.3), label_fn=lambda s:s, title=None, min_label_deg=0, legend=None, fs=7):
    V=pd.read_csv(E+name+'_nodes.csv'); Ed=pd.read_csv(E+name+'_edges.csv')
    comms=sorted(V.community.unique(), key=lambda c:-(V.community==c).sum()); cmap={c:PAL[i%len(PAL)] for i,c in enumerate(comms)}
    fig,ax=plt.subplots(figsize=size)
    pos={r.id:(r.x,r.y) for r in V.itertuples()}
    wmax=Ed.w.max() if len(Ed) else 1
    for r in Ed.itertuples():
        (x1,y1),(x2,y2)=pos[r[1]],pos[r[2]]
        ax.plot([x1,x2],[y1,y2],color=EDGE,lw=0.3+1.6*r.w/wmax,alpha=0.55,zorder=1)
    s=V.deg/ V.deg.max()
    ax.scatter(V.x,V.y,s=25+300*s,c=[cmap[c] for c in V.community],edgecolors='white',linewidths=1,zorder=2)
    texts=[ax.text(r.x,r.y,label_fn(r.name),fontsize=fs if r.deg<V.deg.quantile(.8) else fs+1.2,color=INK,ha='center',va='center',zorder=3,
                   fontweight='bold' if r.deg>=V.deg.quantile(.9) else 'normal') for r in V.itertuples() if r.deg>=min_label_deg]
    adjust_text(texts, ax=ax, expand=(1.15,1.3), arrowprops=dict(arrowstyle='-',color='#999999',lw=0.4))
    ax.axis('off')
    if legend:
        h=[Line2D([0],[0],marker='o',lw=0,markersize=6,markerfacecolor=cmap[c],markeredgecolor='white',label=legend.get(c,f'Cluster {c}')) for c in comms if c in legend]
        ax.legend(handles=h,loc='upper center',bbox_to_anchor=(0.5,-0.0),ncol=min(4,len(h)),frameon=False,fontsize=7.5)
    fig.tight_layout(); save(fig, out)
    return cmap

# ---------- co-occurrence network
V=pd.read_csv(E+'cooc_nodes.csv')
for c,g in V.groupby('community'): print('cooc',c,list(g.sort_values('deg',ascending=False).name.head(5)))
cm=draw_net('cooc','fig_cooc',size=(7.1,4.4),legend={1:'C1 Behavioural ABM, stylised facts',2:'C2 RL trading, market simulation',3:'C3 MAS, market making, collusion',4:'C4 Manipulation, spoofing'},fs=6.8)
def ref_label(s):
    s=re.sub(r'-\d+$','',s.strip()); m=re.match(r"(.+?)\s+((?:[a-z]\.)+(?:[a-z]\.)*)?\s*(\d{4})$", s)
    if m: return f"{m.group(1).strip().title()} {m.group(3)}"
    return s.title()
draw_net('cocit_refs','fig_cocit',size=(7.1,4.0),label_fn=ref_label,legend={1:'Cluster 1: ABM foundations, stylised facts, RL methods',2:'Cluster 2: heterogeneous-agent (chartist-fundamentalist) models'},fs=6.8)
A=pd.read_csv(E+'collab_authors_nodes.csv')
lab={}
for c,g in A.groupby('community'):
    top=g.sort_values('deg',ascending=False).name.head(2).str.split().str[0].str.title().tolist(); lab[c]=' & '.join(top)+' group'
draw_net('collab_authors','fig_collab',size=(7.1,3.9),label_fn=lambda s:s.title(),fs=6.5,legend=lab)

# ---------- thematic evolution (alluvial)
N=pd.read_csv(E+'te_nodes.csv'); Ed=pd.read_csv(E+'te_edges.csv')
fig,ax=plt.subplots(figsize=(7.1,2.9))
periods=['2015-2020','2021-2022','2023-2024']; X={p:i*3.2 for i,p in enumerate(periods)}; W=0.28
themecol={'agent-based model':PAL[0],'reinforcement learning':PAL[2],'deep reinforcement learning':PAL[6],'multi-agent reinforcement learning':PAL[3],'multi-agent systems':PAL[4],'behavioral finance':PAL[1],'spoofing':PAL[7],'algorithmic trading':'#8c8c8c'}
geom={}
for p in periods:
    order=['agent-based model','behavioral finance','spoofing','multi-agent systems','reinforcement learning','algorithmic trading','deep reinforcement learning','multi-agent reinforcement learning']
    g=N[N.group==p].copy(); g['o']=g.name.map(order.index); g=g.sort_values('o'); tot=g['sum'].sum(); y=0; gap=0.06
    for r in g.itertuples():
        h=r.sum/tot*(1-gap*(len(g)-1)); geom[r.id if 'id' in N.columns else r.Index]=(X[p],y,h,r.name); y+=h+gap
ids=N['id'].tolist() if 'id' in N.columns else list(range(len(N)))
geo={i:geom[i] for i in geom}
# out/in offsets
outoff=collections.defaultdict(float); inoff=collections.defaultdict(float)
outsum=Ed.groupby('from').lineage_strength.sum(); insum=Ed.groupby('to').lineage_strength.sum()
idmap=dict(zip(range(len(N)), ids))
Ed['ya']=Ed['from'].map(lambda i: geo[idmap[i]][1]); Ed['yb']=Ed['to'].map(lambda i: geo[idmap[i]][1])
inord={}
for t,g in Ed.sort_values('ya').groupby('to'):
    acc=0
    for rr in g.itertuples():
        b=geo[idmap[t]]; hb=b[2]*rr.lineage_strength/max(insum[t],1e-9)*0.95; inord[(rr[1],t)]=acc; acc+=hb
for r in Ed.sort_values(['from','yb']).itertuples():
    a=geo[idmap[r[1]]]; b=geo[idmap[r[2]]]
    ha=a[2]*r.lineage_strength/max(outsum[r[1]],1e-9)*0.95; hb=b[2]*r.lineage_strength/max(insum[r[2]],1e-9)*0.95
    y0a=a[1]+outoff[r[1]]; y0b=b[1]+inord[(r[1],r[2])];  outoff[r[1]]+=ha; inoff[r[2]]+=hb
    x0=a[0]+W; x1=b[0]; xm=(x0+x1)/2
    verts=[(x0,y0a),(xm,y0a),(xm,y0b),(x1,y0b),(x1,y0b+hb),(xm,y0b+hb),(xm,y0a+ha),(x0,y0a+ha),(x0,y0a)]
    codes=[MPath.MOVETO,MPath.CURVE4,MPath.CURVE4,MPath.CURVE4,MPath.LINETO,MPath.CURVE4,MPath.CURVE4,MPath.CURVE4,MPath.CLOSEPOLY]
    ax.add_patch(PathPatch(MPath(verts,codes),facecolor=themecol.get(a[3],'#999'),alpha=0.30,lw=0))
    ax.text(x1-0.12, y0b+hb/2, f'{r.lineage_strength:.2f}', fontsize=6.3, color=INK, ha='right', va='center')
for i,(x,y,h,nm) in geo.items():
    ax.add_patch(Rectangle((x,y),W,h,facecolor=themecol.get(nm,'#999'),edgecolor='white',lw=0.8))
    ax.text(x+W+0.07, y+h/2, nm, fontsize=7.3, va='center', ha='left', color=INK, bbox=dict(boxstyle='square,pad=0.1',fc='white',ec='none',alpha=0.75) if x<6 else None)
for p in periods: ax.text(X[p]+W/2, 1.08, p, ha='center', fontsize=8.5, fontweight='bold', color=INK)
ax.set_xlim(-0.2, 2*3.2+W+2.3); ax.set_ylim(1.14,-0.04); ax.axis('off')
fig.text(0.01,0.0,'Band width = lineage strength (Aria et al., 2026; alpha = 0.5); numbers on bands give the strength. Themes from author keywords, Louvain clustering per period.',fontsize=6.5,color=MUTED)
fig.tight_layout(); save(fig, 'fig_te')

# ---------- MCA conceptual map
T=pd.read_csv(E+'mca_terms.csv')
fig,ax=plt.subplots(figsize=(3.5,3.0))
for k,g in T.groupby('clust'):
    ax.scatter(g.Dim1,g.Dim2,s=14,color=PAL[(k-1)%8],edgecolors='white',linewidths=0.5,zorder=2,label=f'Cluster {k}')
tx=[ax.text(r.Dim1,r.Dim2,r.term,fontsize=6.3,color=INK) for r in T.itertuples()]
ax.axhline(0,color=EDGE,lw=0.6,ls='--',zorder=0); ax.axvline(0,color=EDGE,lw=0.6,ls='--',zorder=0)
adjust_text(tx,ax=ax,arrowprops=dict(arrowstyle='-',color='#aaaaaa',lw=0.3))
ax.set_xlabel('Dim 1'); ax.set_ylabel('Dim 2'); ax.spines[['top','right']].set_visible(False); ax.legend(frameon=False,fontsize=6.5,loc='upper center',bbox_to_anchor=(0.5,-0.16),ncol=2)
fig.tight_layout(); save(fig, 'fig_mca')

# ---------- per-document data (query set of each document; fields for the three-field plot)
DS=pd.read_csv(E+'document_sets.csv',dtype=str,keep_default_na=False)
setof=dict(zip(DS.SR.str.upper(),DS.SETS))

# ---------- historiograph

H=pd.read_csv(E+'hist_data.csv'); L=pd.read_csv(E+'hist_links.csv'); L=L[L.citing!=L.cited]
keep=set(H[H.LCS>=2].Paper)
L2=L[L.cited.isin(keep)]; nodes=keep|set(L2.citing[L2.citing.map(lambda p: H.set_index('Paper').LCS.get(p,0)>=1)])
L2=L2[L2.citing.isin(nodes)]
G=nx.DiGraph(); G.add_nodes_from(sorted(nodes)); G.add_edges_from(sorted(zip(L2.citing,L2.cited)))  # sorted: set order depends on PYTHONHASHSEED
Hd=H.set_index('Paper')
pos0=nx.spring_layout(G.to_undirected(),seed=4,k=0.9)
yrs={n:int(Hd.Year[n]) for n in G}
pos={n:(yrs[n]+np.random.RandomState(zlib.crc32(n.encode())%999).uniform(-0.25,0.25), pos0[n][1]) for n in G}
setcol={'Q0':PAL[0],'Q1':PAL[1],'Q2':PAL[2],'Q0+Q1':PAL[3],'Q0+Q2':PAL[6],'Q1+Q2':PAL[4]}
fig,ax=plt.subplots(figsize=(7.1,3.6))
for a,b in G.edges():
    ax.add_patch(FancyArrowPatch(pos[a],pos[b],arrowstyle='-|>',mutation_scale=6,color='#b5b5b0',lw=0.6,connectionstyle='arc3,rad=0.12',zorder=1,shrinkA=4,shrinkB=5))
for n in G:
    s=setof.get(n.upper(),'Q0'); ax.scatter(*pos[n],s=18+28*Hd.LCS[n],color=setcol.get(s,'#999'),edgecolors='white',linewidths=0.8,zorder=2)
def lab(p):
    m=re.match(r"([^,]+), (\d{4}), (.*)",p); au=m.group(1).split()[0].title(); return f"{au} {m.group(2)}"
tx=[ax.text(*pos[n],lab(n),fontsize=6.4,color=INK,zorder=3) for n in G if Hd.LCS[n]>=2 or G.in_degree(n)==0 and Hd.LCS[n]>=1]
adjust_text(tx,ax=ax,arrowprops=dict(arrowstyle='-',color='#aaaaaa',lw=0.3))
ax.set_yticks([]); ax.spines[['left','top','right']].set_visible(False); ax.set_xticks(range(min(yrs.values()),2025))
nm={'Q0':'core (Q0)','Q1':'collusion (Q1)','Q2':'cognition (Q2)','Q0+Q1':'core + collusion'}
used=sorted({setof.get(n.upper(),'Q0') for n in G}); ax.legend(handles=[Line2D([0],[0],marker='o',lw=0,markersize=6,markerfacecolor=setcol[s],markeredgecolor='white',label=nm.get(s,s)) for s in used if s in nm],frameon=False,fontsize=7,loc='upper left',ncol=4)
fig.tight_layout(); save(fig, 'fig_hist')
print('hist nodes',G.number_of_nodes(),'edges',G.number_of_edges())

# ---------- three-field plot: cited references -> authors -> author keywords
# keyword thesaurus shared with the R scripts (config/thesaurus.csv)
th=pd.read_csv(ROOT/'config/thesaurus.csv'); syn=dict(zip(th.variant, th.canonical))
def kw(s): return [syn.get(k.strip().lower(),k.strip().lower()) for k in s.split(';') if k.strip()]
def crkey(r):
    r=r.strip(); m=re.match(r"([A-Z\-' ]+?)\s+[A-Z]\.",r); y=re.search(r"\((\d{4})\)",r)
    return f"{m.group(1).title()} {y.group(1)}" if m and y else None
M=pd.read_csv(E+'M.csv',dtype=str,keep_default_na=False)
rows=[]
for d in M.itertuples():
    au=[a.strip() for a in d.AU.split(';') if a.strip()]; cr={crkey(x) for x in d.CR.split(';')}-{None}; de=set(kw(d.DE))
    rows.append((au,cr,de))
topCR=[k for k,_ in collections.Counter(c for _,cr,_ in rows for c in cr).most_common(10)]
topAU=[k for k,_ in collections.Counter(a for au,_,_ in rows for a in au).most_common(12)]
topDE=[k for k,_ in collections.Counter(k for *_,de in rows for k in de).most_common(10)]
f1=collections.Counter(); f2=collections.Counter()
for au,cr,de in rows:
    for a in au:
        if a in topAU:
            for c in cr:
                if c in topCR: f1[(c,a)]+=1
            for k in de:
                if k in topDE: f2[(a,k)]+=1
print('topCR',topCR); print('topAU',topAU); print('topDE',topDE)
cols=[topCR,topAU,topDE]; X=[0,3.4,6.8]; W=0.22
def col_geom(items, flows_in, flows_out):
    tot={i: max(sum(v for (a,b),v in flows_in.items() if b==i), sum(v for (a,b),v in flows_out.items() if a==i)) for i in items}
    T=sum(tot.values()); gap=0.012; y=0; g={}
    for i in items:
        h=tot[i]/T*(1-gap*(len(items)-1)); g[i]=[y,h,tot[i]]; y+=h+gap
    return g
g1=col_geom(topCR,{},f1); g2=col_geom(topAU,f1,f2); g3=col_geom(topDE,f2,{})
fig,ax=plt.subplots(figsize=(7.1,3.9))
AUcol={a:PAL[i%8] for i,a in enumerate(topAU)}
def flows(F,gA,gB,xA,xB,colfn):
    offA=collections.defaultdict(float); offB=collections.defaultdict(float)
    for (a,b),v in sorted(F.items(), key=lambda kv:(gA[kv[0][0]][0],gB[kv[0][1]][0])):
        ha=gA[a][1]*v/gA[a][2]; hb=gB[b][1]*v/gB[b][2]; ya=gA[a][0]+offA[a]; yb=gB[b][0]+offB[b]; offA[a]+=ha; offB[b]+=hb
        x0=xA+W; x1=xB; xm=(x0+x1)/2
        verts=[(x0,ya),(xm,ya),(xm,yb),(x1,yb),(x1,yb+hb),(xm,yb+hb),(xm,ya+ha),(x0,ya+ha),(x0,ya)]
        codes=[MPath.MOVETO,MPath.CURVE4,MPath.CURVE4,MPath.CURVE4,MPath.LINETO,MPath.CURVE4,MPath.CURVE4,MPath.CURVE4,MPath.CLOSEPOLY]
        ax.add_patch(PathPatch(MPath(verts,codes),facecolor=colfn(a,b),alpha=0.33,lw=0))
flows(f1,g1,g2,X[0],X[1],lambda a,b:AUcol[b]); flows(f2,g2,g3,X[1],X[2],lambda a,b:AUcol[a])
for ci,(g,items) in enumerate([(g1,topCR),(g2,topAU),(g3,topDE)]):
    for i in items:
        y,h,_=g[i]; c=AUcol[i] if ci==1 else '#7a7a7a'
        ax.add_patch(Rectangle((X[ci],y),W,h,facecolor=c,edgecolor='white',lw=0.6))
        lbl=i.title() if ci==1 else i
        if ci==0: ax.text(X[ci]-0.06,y+h/2,lbl,ha='right',va='center',fontsize=7)
        else: ax.text(X[ci]+W+0.06,y+h/2,lbl,ha='left',va='center',fontsize=7)
for x,t in zip(X,['Cited references (CR)','Authors (AU)','Author keywords (DE)']): ax.text(x+W/2,-0.04,t,ha='center',fontsize=8.5,fontweight='bold')
ax.set_xlim(-1.9,9.0); ax.set_ylim(1.02,-0.08); ax.axis('off')
fig.tight_layout(); save(fig, 'fig_threefield')

# ---------- PRISMA 2020 flow diagram (numbers read from outputs/tables/prisma_counts.csv)
PC=pd.read_csv(ROOT/'outputs/tables/prisma_counts.csv'); n=dict(zip(PC['item'],PC['n']))
CS=pd.read_csv(ROOT/'outputs/tables/corpus_sets.csv'); cs=dict(zip(CS.sets,CS.documents))
def g(k): return int(next(v for kk,v in n.items() if kk.startswith(k)))
fig,ax=plt.subplots(figsize=(3.5,4.6)); ax.set_xlim(0,10); ax.set_ylim(0,13.2); ax.axis('off')
def box(x,y,w,h,txt,fc='white',ec=PAL[0],bold=False):
    ax.add_patch(Rectangle((x,y),w,h,facecolor=fc,edgecolor=ec,lw=0.9))
    ax.text(x+w/2,y+h/2,txt,ha='center',va='center',fontsize=6.3,color=INK,fontweight='bold' if bold else 'normal',linespacing=1.25)
def arrow(x1,y1,x2,y2): ax.add_patch(FancyArrowPatch((x1,y1),(x2,y2),arrowstyle='-|>',mutation_scale=7,color=MUTED,lw=0.8))
stages=[(10.3,12.9,'Identification'),(5.35,10.1,'Screening'),(0.35,5.15,'Included')]
for y0,y1,lab in stages:
    ax.add_patch(Rectangle((0,y0),0.7,y1-y0,facecolor='#e8f0fb',edgecolor='none'))
    ax.text(0.35,(y0+y1)/2,lab,rotation=90,ha='center',va='center',fontsize=6.8,fontweight='bold',color=PAL[0])
L,LW,R,RW=0.95,4.15,5.55,4.4
box(L,10.45,LW,2.3,'Records identified in Scopus\n(10 Nov 2026)\nQ0 core: %d\nQ1 collusion: %d\nQ2 cognition: %d\nTotal: %d'%(g('Records identified, Scopus Q0'),g('Records identified, Scopus Q1'),g('Records identified, Scopus Q2'),g('Records identified, Scopus total')))
box(R,10.45,RW,2.3,'Removed before screening:\nduplicates (same EID): %d\n\nWeb of Science records\n(cross-check only): %d'%(g('Duplicate records removed'),g('Records identified, Web')),ec=MUTED)
box(L,8.15,LW,1.4,'Records screened on\ntitle and abstract\nn = %d'%g('Records screened'))
box(R,7.75,RW,2.2,'Records excluded: %d\nE1 not a financial market: %d\nE2 single agent: %d\nE3 not about trading\nagents: %d'%(g('Records excluded: E1')+g('Records excluded: E2')+g('Records excluded: E3'),g('Records excluded: E1'),g('Records excluded: E2'),g('Records excluded: E3')),ec=MUTED)
box(L,5.55,LW,1.4,'Records retained after\nscreening (unique EID)\nn = %d'%g('Records retained'))
box(R,5.55,RW,1.4,'Removed at import (same\ntitle, two EIDs): %d'%g('Duplicates removed at import'),ec=MUTED)
others=sum(v for k,v in cs.items() if '+' in k)
box(L,0.5,LW,3.9,'Documents included in the\nbibliometric analysis\nn = %d\n\nonly Q0: %d\nonly Q1: %d\nonly Q2: %d\nin two queries: %d'%(g('Documents included'),cs.get('Q0',0),cs.get('Q1',0),cs.get('Q2',0),others),fc='#e8f0fb')
cx=L+LW/2
arrow(cx,10.45,cx,9.55); arrow(cx,8.15,cx,6.95); arrow(cx,5.55,cx,4.4)
arrow(L+LW,11.6,R,11.6); arrow(L+LW,8.85,R,8.85); arrow(L+LW,6.25,R,6.25)
fig.tight_layout(); save(fig,'fig_prisma')

print('figures written to', OUT)
