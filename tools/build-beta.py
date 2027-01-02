"Espaces de stockage et notifications : publication beta approuvee de deux extensions." 
import base64, hashlib, io, json, pathlib, zipfile, xml.etree.ElementTree as ET
from verify import names_ok, scan, parse_yaml, SENSITIVE_BASENAME
root=pathlib.Path('.')
version='0.2.18'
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
specs=[
 ('Nocturne_Manager_v0.2.16.pext','NocturneManager_01c870bb-c69b-4cdf-acbb-a3b6fed93db7','Nocturne Manager','0.2.16',{'Bridge.cs','CREDITS.txt','Center.ps1','Inventory.json','LISEZ-MOI.txt','ManagerCore.ps1','NocturneManager.psm1','RemoteFetch.ps1','Worker.ps1','extension.yaml'}),
 ('Nocturne_Library_Tools_v0.8.2.pext','NocturneLibraryTools_1dee6f01-8fac-4b2d-8390-d380b4e470aa','Nocturne Library Tools','0.8.2',{'CREDITS.txt','CatalogStatisticsReader.ps1','DiscoveryProvider.cs','Initialize.ps1','LISEZ-MOI.txt','LibraryTools.cs','LibraryTools.psm1','NocturneDiscoveryProvider.dll','extension.yaml'}),
 ('Nocturne_Devices_v0.1.4.pext','NocturneDevices_f7426be6-897b-48ce-89bf-2ed53b30d479','Nocturne Devices','0.1.4',{'CREDITS.txt','Devices.cs','Devices.psm1','Initialize.ps1','LISEZ-MOI.txt','extension.yaml'}),
 ('Nocturne_Universal_Connect_v0.6.13.pext','NocturneSteamConnect_32c182eb-9a9c-4380-b07f-ef7edea6c602','Nocturne Universal Connect','0.6.13',{'CREDITS.txt','CatalogReader.ps1','LISEZ-MOI.txt','SteamConnect.cs','SteamConnect.psm1','extension.yaml'})
]
packages={};components=[]
for filename,id,name,v,allowlist in specs:
 with zipfile.ZipFile(root/'candidate'/filename) as z:
  names_ok(z); assert z.testzip() is None
  assert set(z.namelist())==allowlist
  files={n:z.read(n) for n in z.namelist()}
 if id.startswith('NocturneManager_'):
  files['OfficialSource.json']=(root/'feeds/source-v2.json').read_bytes()
  inv=json.loads(files['Inventory.json'])
  assert len(inv)==11 and all(isinstance(x[k],str) for x in inv for k in ('id','kind','version'))
  for _,expected_id,_,expected_version,_ in specs:
   assert any(x['id']==expected_id and x['kind']=='extension' and (x['version']==expected_version if expected_id.startswith('NocturneManager_') else tuple(map(int,x['version'].split('.'))) <= tuple(map(int,expected_version.split('.')))) for x in inv)
 elif id.startswith('NocturneLibraryTools_'):
  assert hashlib.sha256(files['NocturneDiscoveryProvider.dll']).hexdigest()=='065629c1d154ae7d1933eb6a21f0133fbe27e8184b2278b61ac8d306a9ad00ae'
 for n,data in files.items():
  assert not SENSITIVE_BASENAME.search(n) and not scan(data,pathlib.Path(n).suffix),n
 m=parse_yaml(files['extension.yaml']);assert m['Author']=='Lusna' and m['Version']==v and m['Id']==id and m['Name']==name
 assert m['Module'] in files and 'CREDITS.txt' in files
 pkg=pack(files)
 packages['packages/'+filename]=pkg
 components.append({'id':id,'name':name,'kind':'extension','version':v,'optional':False,'file':filename,'sha256':hashlib.sha256(pkg).hexdigest().upper()})
manifest={'schema':1,'channel':'beta','version':version,'components':components}
bundle=pack({'release.json':json.dumps(manifest,indent=2).encode(),**packages})
with zipfile.ZipFile(io.BytesIO(bundle)) as z:names_ok(z);assert z.testzip() is None
(out/('Nocturne_Manager_BETA_'+version+'.zip')).write_bytes(bundle)
print('Audited four-component publication created.')
