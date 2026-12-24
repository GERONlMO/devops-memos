"""Mirror only Memos JSON logs over the existing SSH connection."""
import io,os,re,subprocess,tarfile,time
from pathlib import Path
os.umask(0o077)
dest=Path(os.environ['LAB'])/'pods'
while True:
 try:
  r=subprocess.run([os.environ['SSH_VM'],"sudo sh -c 'cd /var/log/pods && tar -chf - team_app-*/app/*.log'"],stdout=subprocess.PIPE,timeout=90,check=True)
  with tarfile.open(fileobj=io.BytesIO(r.stdout)) as t:
   for item in t:
    if not item.isfile() or not re.fullmatch(r'team_app-[a-z0-9-]+_[0-9a-f-]+/app/\d+\.log',item.name):continue
    data=t.extractfile(item).read()
    p=dest/item.name
    p.parent.mkdir(parents=True,exist_ok=True)
    old=p.read_bytes() if p.exists() else b''
    if data!=old:
     if data.startswith(old):
      with p.open('ab') as stream:stream.write(data[len(old):])
     else:p.write_bytes(data)
     print(item.name,len(data),flush=True)
 except (subprocess.SubprocessError,tarfile.TarError) as err:print(type(err).__name__,flush=True)
 time.sleep(60)
