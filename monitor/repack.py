"""Install pinned binary distributions in LAB/packages, one archive at a time."""
import zipfile,gzip,shutil,json,hashlib,subprocess,os
from pathlib import Path
os.umask(0o077)
packages=Path(os.environ['LAB'])/'packages'
packages.mkdir(parents=True,exist_ok=True)
for f,url,h in json.loads(Path(__file__).with_name('sources.json').read_text()):
 p=packages/f
 if not p.exists():
  subprocess.run(['curl','-fsSL','--retry','3',url,'-o',p],check=True)
 if hashlib.file_digest(open(p,'rb'),'sha256').hexdigest()!=h:raise ValueError(f)
 if f.endswith('.zip'):
  with zipfile.ZipFile(p) as z:
   if z.namelist()!=[f[:-4]]:raise ValueError(f)
   with z.open(f[:-4]) as s,gzip.open(p.with_suffix('.gz'),'wb',compresslevel=1) as d:shutil.copyfileobj(s,d,1024*1024)
   if hashlib.file_digest(z.open(f[:-4]),'sha256').digest()!=hashlib.file_digest(gzip.open(p.with_suffix('.gz')),'sha256').digest():raise ValueError(f)
  p.unlink()
 print(f,'OK',flush=True)
