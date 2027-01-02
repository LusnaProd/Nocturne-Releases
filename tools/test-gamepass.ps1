$ErrorActionPreference='Stop'
Add-Type -AssemblyName WindowsBase,PresentationCore,PresentationFramework,System.Xaml,System.Web.Extensions,System.IO.Compression.FileSystem
$sdk=Get-ChildItem -LiteralPath (Join-Path $env:RUNNER_TEMP 'NocturneSdkCompile') -Filter Playnite.SDK.dll -Recurse | Select-Object -First 1
[void][Reflection.Assembly]::LoadFrom($sdk.FullName)
$zip=[IO.Compression.ZipFile]::OpenRead((Join-Path $PWD 'candidate/Nocturne_GamePass_v0.1.10.pext'))
try {$reader=[IO.StreamReader]::new($zip.GetEntry('GamePass.cs').Open());try{$code=$reader.ReadToEnd()}finally{$reader.Dispose()}}finally{$zip.Dispose()}
$refs=@([System.Windows.Application].Assembly.Location,[System.Windows.Media.Brush].Assembly.Location,[System.Windows.Threading.Dispatcher].Assembly.Location,[System.Xaml.XamlReader].Assembly.Location,[System.Linq.Enumerable].Assembly.Location,[System.Uri].Assembly.Location,[System.Web.Script.Serialization.JavaScriptSerializer].Assembly.Location,$sdk.FullName)|Select-Object -Unique
Add-Type -TypeDefinition $code -Language CSharp -ReferencedAssemblies $refs -IgnoreWarnings -ErrorAction Stop
if(-not [Windows.Application]::Current){[void][Windows.Application]::new()}
$blank=Join-Path $env:RUNNER_TEMP 'NocturneGamePassProbe'
[void][IO.Directory]::CreateDirectory($blank)
[Nocturne.GamePass.V012.Engine]::Start($null,$blank)
try{
 $key='2-FR-fr-fr-pc'
 $mock=@{Key=$key;Ticks=[DateTime]::UtcNow.Ticks;TotalIds=1;Games=@(@{Id='EXAMPLE00001';Title='Example Xbox game';Desktop=$true})}|ConvertTo-Json -Depth 5 -Compress
 [IO.File]::WriteAllText((Join-Path $blank ("catalog-v011-"+$key+".json")),$mock)
 $result=[Nocturne.GamePass.V012.Engine]::ReadPartyCatalogJson(2,0)|ConvertFrom-Json
 if($result.Key -ne $key -or $result.Games.Count -ne 1 -or $result.Games[0].Id -ne 'EXAMPLE00001'){throw 'Shared actual cache lookup failed.'}
 Write-Host 'Game Pass compiled and shared a fresh PC catalog from its configured data folder.'
}finally{[Nocturne.GamePass.V012.Engine]::Stop()}
