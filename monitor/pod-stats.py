"""Read-only cgroup v2 fallback for the single-node lab. Restart when pods change."""
import os,subprocess,json,http.server
pods=json.loads(subprocess.check_output(['kubectl','-n','team','get','pods','-o','json']))['items']
names={p['metadata']['uid'].replace('-','_'):p['metadata']['name'] for p in pods if p['metadata']['name'].startswith('app-')}
assert names
script="""for d in /sys/fs/cgroup/kubepods.slice/*/*pod*.slice;do
 read -r key usage < "$d/cpu.stat"
 read -r current < "$d/memory.current"
 while read -r name value;do if [ "$name" = inactive_file ]; then echo "${d##*/} $usage $current $value"; break;fi;done < "$d/memory.stat"
done"""
class Handler(http.server.BaseHTTPRequestHandler):
 def do_GET(self):
  if self.path!='/metrics':self.send_error(404);return
  try:
   rows=subprocess.check_output([os.environ['SSH_VM'],script],timeout=12,text=True)
   lines=[]
   for line in rows.splitlines():
    group,cpu,mem,cache=line.split()
    for uid,name in names.items():
     if uid not in group:continue
     labels='{namespace="team",pod="'+name+'"}'
     lines.extend(['course_pod_cpu_seconds_total'+labels+' '+str(int(cpu)/1e6),'course_pod_working_set_bytes'+labels+' '+str(max(0,int(mem)-int(cache)))])
   if len(lines)!=2*len(names):raise ValueError('Pod list changed')
  except Exception:
   self.send_error(503);return
  self.send_response(200);self.send_header('Content-Type','text/plain; version=0.0.4');self.end_headers()
  self.wfile.write(('\n'.join(lines)+'\n').encode())
http.server.HTTPServer(('127.0.0.1',19109),Handler).serve_forever()
