"""Plan lesson illustrations offline. No writes to application code or assets."""
import csv, json, hashlib, subprocess, re
from collections import Counter
from pathlib import Path
here=Path(__file__).resolve().parent
repo=here.parents[1]
levels='a1 a2 b1 b2 c1 c2'.split()
labels={'ambiguous':'نیازمند تعیین معنی','time':'زمان','geography':'نام کشور','abstract':'فاقد تصویر مستقل'}
def signature(lang,level,w,p,t,m):
    return hashlib.sha256(json.dumps([lang,level,w,p,t,m],ensure_ascii=False).encode()).hexdigest()
def save(path,data):
    temp=path.with_suffix('.tmp')
    temp.write_text(json.dumps(data,ensure_ascii=False,indent=1)+'\n')
    temp.replace(path)
def refresh(folder):
    folder=Path(folder)
    state=json.loads((folder/'sources.json').read_text())
    for name,old in state.items():
        path=repo/name
        if not path.exists():
            raise FileNotFoundError(path)
        current=subprocess.check_output(['git','hash-object',str(path)],text=True).strip()
        if current==old: continue
        lang,level=path.parent.name,path.stem
        target=folder/level/'ledger.csv'
        with target.open(encoding='utf-8-sig') as f:
            header,*rows=csv.reader(f)
        retained=[r for r in rows if r[0][:2]!=lang]
        cache={r[-1]:r[5:8] for r in rows if r[0][:2]==lang}
        for i,e in enumerate(json.loads(path.read_text())['entries'],1):
            values=[e[k] for k in ('w','p','t','m')]
            sig=signature(lang,level,*values)
            retained.append([f'{lang}_{level}_{i:04d}',*values,*cache.get(sig,['جدید یا تغییرکرده','','']),sig])
        write(target,header,sorted(retained))
        state[name]=current
    save(folder/'sources.json',state)
    summarize(folder)
def write(path,header,rows):
    tmp=path.with_suffix('.tmp')
    with tmp.open('w',encoding='utf-8-sig',newline='') as f:
        writer=csv.writer(f);writer.writerow(header);writer.writerows(rows)
    tmp.replace(path)
def summarize(folder):
    summary=[]
    for level in levels:
        sub=folder/level
        with (sub/'ledger.csv').open(encoding='utf-8-sig') as f:
            head,*rows=csv.reader(f)
        todo=[r for r in rows if r[5] in ['نیازمند تعیین معنی','نیازمند بررسی معنا','جدید یا تغییرکرده']]
        write(sub/'review.csv',head,todo)
        write(sub/'verify.csv',head,[r for r in rows if r[5]=='تطابق متنی'])
        write(sub/'produce.csv',head,[r for r in rows if r[5]=='ساخت'])
        summary.append([level.upper(),len(rows),len(todo),len(set(r[4] for r in todo)),len(set(r[6] for r in rows if r[5]=='ساخت' and r[6])),sum(r[5]=='تطابق متنی' for r in rows)])
    write(folder/'summary.csv',['سطح','مدخل','باز','معنی فارسی متمایز در صف','شناسه در صف ساخت','تطابق متنی تأییدنشده'],summary)
if __name__=='__main__':
    import sys
    refresh(Path(sys.argv[1]))
