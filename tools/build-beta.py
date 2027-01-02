"""Build only the audited Manager candidate, pinning the public signing key."""
import base64, hashlib, io, json, pathlib, re, sys, zipfile, xml.etree.ElementTree as ET
from verify import names_ok, scan, parse_yaml, SENSITIVE_BASENAME
root=pathlib.Path('.')
version='0.2.12'
p=root/'candidate'/('Nocturne_Manager_v'+version+'.pext')
out=root/'beta'/version
out.mkdir(parents=True,exist_ok=True)
source=json.loads((root/'feeds/source-v2.json').read_text(encoding='utf-8'))
assert source['url']=='https://raw.githubusercontent.com/LusnaProd/Nocturne-Releases/main/feeds/beta-v2.json' and source['channel']=='beta'
xml=ET.fromstring(source['publicKey']);assert xml.tag=='RSAKeyValue' and [c.tag for c in xml]==['Modulus','Exponent']
assert len(base64.b64decode(xml.findtext('Modulus'),validate=True))>=256
def pack(files):
 b=io.BytesIO()
 with zipfile.ZipFile(b,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=9) as z:
  for n,data in sorted(files.items()):
   x=zipfile.ZipInfo(n,(1980,1,1,0,0,0));x.compress_type=zipfile.ZIP_DEFLATED;x.external_attr=0o100644<<16;z.writestr(x,data)
 return b.getvalue()
with zipfile.ZipFile(p) as z:
 names_ok(z)
 assert set(z.namelist())=={'Bridge.cs','CREDITS.txt','Center.ps1','Inventory.json','LISEZ-MOI.txt','ManagerCore.ps1','NocturneManager.psm1','RemoteFetch.ps1','Worker.ps1','extension.yaml'}
 files={n:z.read(n) for n in z.namelist()}
files['OfficialSource.json']=(root/'feeds/source-v2.json').read_bytes()
for n,data in files.items():
 assert not SENSITIVE_BASENAME.search(n) and not scan(data,pathlib.Path(n).suffix),n
m=parse_yaml(files['extension.yaml']);assert m['Author']=='Lusna' and m['Version']==version and m['Id']=='NocturneManager_01c870bb-c69b-4cdf-acbb-a3b6fed93db7'
inv=json.loads(files['Inventory.json']);assert len(inv)==11 and all(isinstance(x[k],str) for x in inv for k in ('id','kind','version'))
pkg=pack(files)
component={'id':m['Id'],'name':m['Name'],'kind':'extension','version':version,'optional':False,'file':p.name,'sha256':hashlib.sha256(pkg).hexdigest().upper()}
manifest={'schema':1,'channel':'beta','version':version,'components':[component]}
bundle=pack({'release.json':json.dumps(manifest,indent=2).encode(),'packages/'+p.name:pkg})
with zipfile.ZipFile(io.BytesIO(bundle)) as z:names_ok(z)
(out/('Nocturne_Manager_BETA_'+version+'.zip')).write_bytes(bundle)
print('Audited Manager-only publication created.')
