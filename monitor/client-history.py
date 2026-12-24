"""Export anonymised Memos client completions into a fresh Loki stream."""
import datetime,sys,json,urllib.request as http,urllib.parse as url
from pathlib import Path
base='http://127.0.0.1:13100/loki/api/v1/'
for folder in sys.argv[1:]:
    rows=[line.split('\t') for line in (Path(folder)/'requests.tsv').read_text().splitlines()]
    values=[]
    for i,(start,method,code,result,key,end) in enumerate(rows):
        dt=datetime.datetime.fromisoformat(end)
        assert dt.tzinfo is not None
        stamp=str(round(dt.timestamp()*1000)*1000000)
        failed=int(result!='OK' or not code.startswith('2'))
        values.append([stamp,json.dumps(dict(seq=i,failed=failed))])
    values.sort()
    run=values[0][0]
    stream=dict(job='memos-client',run=run)
    params=url.urlencode(dict(query='{job="memos-client",run="'+run+'"}',start=run,end=str(int(values[-1][0])+1),limit=5000))
    def existing():
        res=json.load(http.urlopen(base+'query_range?'+params))['data']['result']
        return sorted(x for r in res for x in r['values'])
    if not existing():
        req=http.Request(base+'push',json.dumps(dict(streams=[dict(stream=stream,values=values)])).encode(),{'Content-Type':'application/json'})
        with http.urlopen(req) as response:
            if response.status != 204: raise RuntimeError(response.status)
        if not existing():
            http.urlopen(http.Request('http://127.0.0.1:13100/flush',method='POST')).close()
    if existing()!=values: raise RuntimeError('Loki verification failed')
    print(folder,len(values),sum(json.loads(x[1])['failed'] for x in values))
