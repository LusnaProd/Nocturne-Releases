$ErrorActionPreference='Stop'
$root=Join-Path $env:RUNNER_TEMP 'NocturneSdkCompile'
$sdk=Get-ChildItem -LiteralPath $root -Filter Playnite.SDK.dll -Recurse | Select-Object -First 1
if(-not $sdk){throw 'SDK assembly missing.'}
Add-Type -AssemblyName WindowsBase,PresentationCore,PresentationFramework,System.Xaml,System.Web.Extensions,System.Security,System.IO.Compression.FileSystem
[void][Reflection.Assembly]::LoadFrom($sdk.FullName)
$zip=[IO.Compression.ZipFile]::OpenRead((Join-Path $PWD 'candidate/Nocturne_Library_Tools_v0.8.4.pext'))
try {
 $reader=[IO.StreamReader]::new($zip.GetEntry('LibraryTools.cs').Open())
 try {$code=$reader.ReadToEnd()} finally {$reader.Dispose()}
} finally {$zip.Dispose()}
$refs=@(
 [System.Windows.Application].Assembly.Location
 [System.Windows.Media.Brush].Assembly.Location
 [System.Windows.Threading.Dispatcher].Assembly.Location
 [System.Xaml.XamlReader].Assembly.Location
 [System.Linq.Enumerable].Assembly.Location
 [System.Uri].Assembly.Location
 [System.Security.Cryptography.ProtectedData].Assembly.Location
 [System.Web.Script.Serialization.JavaScriptSerializer].Assembly.Location
 $sdk.FullName
) | Select-Object -Unique
Add-Type -TypeDefinition $code -Language CSharp -ReferencedAssemblies $refs -IgnoreWarnings -ErrorAction Stop
# Validate the actual button template/geometry without starting an account-dependent host.
if(-not [System.Windows.Application]::Current){[void][System.Windows.Application]::new()}
$flags=[Reflection.BindingFlags]'Static,NonPublic'
$type=[Nocturne.LibraryTools.V044.Engine]
$method=$type.GetMethod('HomeButton',$flags)
$button=$method.Invoke($null,@('Jouer ensemble',[Action]{},$false))
$button.HorizontalContentAlignment=[System.Windows.HorizontalAlignment]::Stretch
[void]$button.ApplyTemplate()
$button.Measure([System.Windows.Size]::new(340,100))
if(-not $button.Template.FindName('HomeBg',$button)){throw 'Home Button template missing.'}
Write-Host 'Complete Library Tools compiled; Home button template applied.'
