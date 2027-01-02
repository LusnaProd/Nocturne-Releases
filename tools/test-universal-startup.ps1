$ErrorActionPreference='Stop'
# Compile exactly the distributed code with the same references and strict
# Windows PowerShell Add-Type path used in the installed plugin. No mock SDK.
$root=Join-Path $env:RUNNER_TEMP 'NocturneSdkCompile'
[void][IO.Directory]::CreateDirectory($root)
& nuget install PlayniteSDK -Version 6.18.0 -OutputDirectory $root -Source https://api.nuget.org/v3/index.json -NonInteractive -DirectDownload
if($LASTEXITCODE -ne 0){throw 'SDK restore failed.'}
$sdk=Get-ChildItem -LiteralPath $root -Filter Playnite.SDK.dll -Recurse | Select-Object -First 1
if(-not $sdk){throw 'SDK assembly missing.'}
Add-Type -AssemblyName WindowsBase,PresentationCore,PresentationFramework,System.Xaml,System.Web.Extensions,System.Security,System.IO.Compression.FileSystem
[void][Reflection.Assembly]::LoadFrom($sdk.FullName)
$zip=[IO.Compression.ZipFile]::OpenRead((Join-Path $PWD 'candidate/Nocturne_Universal_Connect_v0.6.15.pext'))
try {
 $reader=[IO.StreamReader]::new($zip.GetEntry('SteamConnect.cs').Open())
 try {$code=$reader.ReadToEnd()} finally {$reader.Dispose()}
} finally {$zip.Dispose()}
$refs=@(
 [System.Windows.Application].Assembly.Location
 [System.Windows.Media.Brush].Assembly.Location
 [System.Windows.Threading.Dispatcher].Assembly.Location
 [System.Xaml.XamlReader].Assembly.Location
 [System.Net.WebRequest].Assembly.Location
 [System.Linq.Enumerable].Assembly.Location
 [System.Web.Script.Serialization.JavaScriptSerializer].Assembly.Location
 [System.Security.Cryptography.ProtectedData].Assembly.Location
 $sdk.FullName
) | Select-Object -Unique
Add-Type -TypeDefinition $code -Language CSharp -ReferencedAssemblies $refs -ErrorAction Stop
# Synthetic blank storage, no network/account data, no actual Playnite library.
if(-not [System.Windows.Application]::Current){[void][System.Windows.Application]::new()}
$blank=Join-Path $root 'blank-test-profile'
try {
 [Nocturne.SteamConnect.V057.Engine]::Start($blank)
 $resources=[System.Windows.Application]::Current.Resources
 if(-not ($resources['NocturneRequestHomeFriends'] -is [Action])){throw 'Home Steam friends entry point not registered.'}
 if(-not ($resources['NocturnePlayTogether'] -is [Action])){throw 'Party entry point not registered.'}
 if(-not ($resources['NocturnePartyPageFactory'] -is [Func[System.Windows.FrameworkElement]])){throw 'Embedded party factory not registered.'}
 Write-Host 'Complete Universal Connect compiled under strict Add-Type and started with the real Playnite SDK; Home Steam resources registered.'
} finally { [Nocturne.SteamConnect.V057.Engine]::Stop() }
if([System.Windows.Application]::Current.Resources.Contains('NocturneRequestHomeFriends')){throw 'Stop failed to unregister home entry point.'}
