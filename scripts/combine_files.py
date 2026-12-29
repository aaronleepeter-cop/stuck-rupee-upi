# Combines the monthly NPCI files into one CSV. Run from the repo root: python scripts/combine_files.py
import openpyxl,re,pandas as pd
U='data/raw/'
M='Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov'.split()
def num(v):
    if isinstance(v,str):
        t=v.strip().replace(',','')
        if t.lower() in('','nan','-','na'): return None
        return float(t.strip('%'))
    return v
def norm(s):
    k=re.sub(r'[^a-z]','',s.lower().replace('limited','').replace('ltd',''))
    k=k.replace('barodaupbank','uttarpradeshgraminbank')
    return k
frames=[];notes=[]
for i,m in enumerate(M,1):
    fs=[U+f'remitter_2026_{i:02d}.xlsx']
    ws=openpyxl.load_workbook(fs[0],data_only=True).worksheets[0]
    r=list(ws.iter_rows(values_only=True))
    h=next(j for j,x in enumerate(r) if any('Volume' in str(v) for v in x))
    title=r[0][0] if h else 'no title'
    d=pd.DataFrame([x[:8] for x in r[h+1:] if x[1] and num(x[2]) is not None],columns=['sr','bank','vol','app','bd','td','rc','rs'])
    for c in ['vol','app','bd','td','rc','rs']: d[c]=pd.to_numeric(d[c].map(num))
    frac = d.app.max()<=1.5
    if frac: d[['app','bd','td']]*=100
    if d.rs.max()<=1.5: d['rs']*=100
    if d.rs.max()>101: notes.append((m,'rs>100',d.rs.max()))
    d['month']=i; d['bank']=d.bank.str.replace('\xa0',' ').str.strip(); d['key']=d.bank.map(norm)
    bad=((d.app+d.bd+d.td-100).abs()>0.1).sum()
    notes.append((m,title,len(d),'fraction' if frac else 'pct','bad_sum',int(bad),'vol',round(d.vol.sum()),'dupkeys',int(d.key.duplicated().sum()),'null_rs',int(d.rs.isna().sum())))
    frames.append(d)
a=pd.concat(frames)
a.loc[a.key.str.contains('slice|northeast'),'key']='slicesmallfinancebank'
canon=a.sort_values('month').groupby('key').bank.last()
a['bank_raw']=a.bank; a['bank']=a.key.map(canon); a['month']=a.month.map(lambda m:f'2026-{m:02d}')
a['unsuccessful_reversals_mn']=(a.rc*(100-a.rs)/100).round(6)
a=a[['month','bank','bank_raw','vol','app','bd','td','rc','rs','unsuccessful_reversals_mn']]
a.columns=['month','bank','bank_raw','total_volume_mn','approved_pct','bd_pct','td_pct','reversal_count_mn','reversal_success_pct','unsuccessful_reversals_mn']
a.to_csv('data/upi_remitter_2026_jan_nov.csv',index=False)
print(len(a),'rows written')
