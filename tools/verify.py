"""Offline publication preflight. Does not extract ZIPs, access Playnite, or use network.
Usage: python verify.py distribution.zip
A clean result is not proof of secrecy or of runtime compatibility.
"""
import argparse, io, json, re, hashlib, zipfile, struct, xml.etree.ElementTree as ET
from pathlib import PurePosixPath
from collections import Counter
import sys
SECRET_PATTERNS={
 'email':r'(?i)\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\b',
 'absolute-user-path':r'(?i)(?:[A-Z]:[\\/](?:Users|Documents and Settings)[\\/][^\\/\r\n"<>]+[\\/]|/(?:home|Users)/[\w.-]+/)',
 'private-key':r'-----BEGIN (?:[A-Z]+ )*PRIVATE KEY-----|<RSAKeyValue>\s*<Modulus>[^<]+</Modulus>\s*<Exponent>[^<]+</Exponent>\s*<P>',
 'access-token':r'(?i)\b(?:gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|sk-(?:proj-)?[A-Za-z0-9_-]{20,}|AKIA[A-Z0-9]{16}|AIza[\w-]{35}|xox[baprs]-[\w-]{12,}|mfa\.[\w-]{30,})\b',
 'bot-token':r'\b[A-Za-z0-9_-]{23,28}\.[A-Za-z0-9_-]{6}\.[A-Za-z0-9_-]{25,}\b',
 'quoted-account-id':r'["\']\d{17,20}["\']',
 'literal-credential':r'(?i)\b(?:api[_-]?key|client[_-]?secret|access[_-]?token|refresh[_-]?token|password|webhook|authorization)\s*[:=]\s*["\'][A-Za-z0-9._-]{12,}["\']',
 'webhook-url':r'(?i)https?://(?:canary\.|ptb\.)?discord(?:app)?\.com/api/webhooks/\d+/[A-Za-z0-9_-]+',
}
SAFE_SUFFIXES={'.ps1','.psm1','.cs','.xaml','.yaml','.txt','.md','.json','.config','.dll','.png','.jpg','.jpeg','.ico'}
SENSITIVE_BASENAME=re.compile(r'(?i)^(?:account\.(?:json|dat)|config\.json|source-v2\.json|discord-(?:oauth\.bin|client-id\.txt|names\.json|icons\.json)|diagnostic\.log|.*\.(?:pdb|pfx|p12|key|pem|log|db|sqlite|sqlite3|dat|bin))$')
def require(cond,msg):
 if not cond: raise ValueError(msg)
def names_ok(z):
 seen=set();total=0
 for e in z.infolist():
  n=e.filename
  p=PurePosixPath(n)
  require(not e.is_dir() and len(n)<300 and not n.startswith('/') and '\\' not in n and all(x not in ('','.','..') and not re.search(r'[:<>|?*"\x00-\x1f]|[. ]$|^(?:CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\.|$)',x,re.I) for x in n.split('/')), 'Unsafe ZIP path')
  require(n.casefold() not in seen,'Duplicate ZIP path')
  require(not ((e.external_attr>>16)&0o170000)==0o120000,'ZIP symlink')
  require(not e.extra and not e.comment,'Unexpected ZIP metadata')
  require(e.date_time==(1980,1,1,0,0,0),'Nonstandard ZIP timestamp')
  seen.add(n.casefold());total+=e.file_size
  require(e.file_size<134217728 and total<268435456,'ZIP size limit')
 require(not z.comment,'ZIP archive comment')
 require(z.testzip() is None,'ZIP CRC failure')
def texts(data,ext):
 if ext in ('.png','.jpg','.jpeg','.ico','.dll'):
  yield from (x.decode('ascii') for x in re.findall(rb'[ -~]{5,}',data))
  yield from (x.decode('utf-16le') for x in re.findall(rb'(?:[ -~]\x00){5,}',data))
 else:yield data.decode('utf-8-sig')
def scan(data,ext,private_patterns=()):
 found=set()
 for s in texts(data,ext):
  for label,p in SECRET_PATTERNS.items():
   if re.search(p,s):found.add(label)
  for p in private_patterns:
   if re.search(p,s,re.I):found.add('private-reference')
 return sorted(found)
def parse_yaml(data):
 s=data.decode('utf-8-sig')
 result={}
 for key in ['Id','Name','Version','Author','Module']:
  found=re.findall(r'^'+key+r':\s*(.*?)\s*$',s,re.M)
  require(len(found)<=1,'Duplicate manifest field')
  if found:result[key]=found[0]
 return result
def validate(bundle,private_patterns=()):
 counts=Counter();warnings=[];identities=set()
 with zipfile.ZipFile(io.BytesIO(bundle)) as z:
  names_ok(z)
  m=json.loads(z.read('release.json'))
  require(m['schema']==1 and m['channel']=='beta' and re.fullmatch(r'\d+\.\d+\.\d+',m['version']),'Wrong publication manifest')
  cs=m['components'];require(len(cs)==11,'Expected 11 components')
  require(set(z.namelist())=={'release.json'}|{'packages/'+c['file'] for c in cs},'Unexpected publication entries')
  require(not scan(z.read('release.json'),'.json',private_patterns),'Sensitive manifest')
  for c in cs:
   require(c['id'] not in identities,'Duplicate component ID');identities.add(c['id'])
   require(c['kind'] in ('theme','extension'),'Unknown component kind')
   require(re.fullmatch(r'[A-Za-z0-9._-]+\.(?:pext|pthm)',c['file']),'Invalid package name')
   d=z.read('packages/'+c['file'])
   require(hashlib.sha256(d).hexdigest().upper()==c['sha256'],'Package hash mismatch')
   with zipfile.ZipFile(io.BytesIO(d)) as sub:
    names_ok(sub);counts['packages']+=1
    mf='theme.yaml' if c['kind']=='theme' else 'extension.yaml'
    y=parse_yaml(sub.read(mf));require(y.get('Author')=='Lusna','Unexpected author')
    for key in ('id','name','version'):require(y.get(key.capitalize())==c[key],'Manifest identity mismatch')
    if c['kind']=='extension':require(y.get('Module') in sub.namelist(),'Extension module missing')
    require('CREDITS.txt' in sub.namelist(),'Missing credits')
    for n in sub.namelist():
     p=PurePosixPath(n);ext=p.suffix.lower()
     require(ext in SAFE_SUFFIXES and not SENSITIVE_BASENAME.search(p.name),'Unexpected/sensitive filename')
     data=sub.read(n);counts['files']+=1
     found=scan(data,ext,private_patterns)
     # Never echo matched credential contents.
     if found: warnings.append((c['name'],n,found))
     if ext=='.xaml':ET.fromstring(data);counts['xaml']+=1
     if ext=='.json':json.loads(data);counts['json']+=1
     if ext=='.dll':require(data[:2]==b'MZ','Malformed DLL');counts['dll']+=1
     if ext in ('.png','.jpg','.jpeg','.ico'):counts['media']+=1
     if ext in ('.cs','.ps1','.psm1'):counts['sources']+=1
 return dict(counts),warnings
if __name__=='__main__':
 from pathlib import Path
 a=argparse.ArgumentParser(description=__doc__);a.add_argument('bundle');args=a.parse_args()
 try:
  result,warnings=validate(Path(args.bundle).read_bytes())
  print(json.dumps(result,ensure_ascii=False))
  for component,path,labels in warnings:print('REVIEW:',component,path,', '.join(labels))
  sys.exit(1 if warnings else 0)
 except Exception as e:
  print('FAILED:',type(e).__name__,str(e));sys.exit(2)
