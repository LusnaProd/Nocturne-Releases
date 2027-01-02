$ErrorActionPreference='Stop'
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.Xaml,System.Web.Extensions,System.IO.Compression.FileSystem
$zip=[IO.Compression.ZipFile]::OpenRead((Join-Path $PWD 'candidate/Nocturne_Universal_Connect_v0.6.12.pext'))
try {
 $reader=[IO.StreamReader]::new($zip.GetEntry('SteamConnect.cs').Open())
 try {$source=$reader.ReadToEnd()} finally {$reader.Dispose()}
} finally {$zip.Dispose()}
function Part($start,$end) {
 $a=$source.IndexOf($start);$b=$source.IndexOf($end,$a+1)
 if($a -lt 0 -or $b -le $a){throw 'Party implementation section missing'}
 $source.Substring($a,$b-$a)
}
$logic=(Part '            internal Window Window;' '            private readonly Config account;')+
 (Part '            private sealed class PartyCardWidth' '            private sealed class PartyImageEntry')+
 (Part '            private static SolidColorBrush B(' '            private BitmapImage ReadImage(')+
 (Part '            private static TextBlock T(' '            private void BindFriends()')
$prefix=@'
using System;
using System.IO;
using System.Linq;
using System.Collections.Generic;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using System.Windows.Threading;
using System.Globalization;
using System.Web.Script.Serialization;
public class PartyProbe {
 private class Config {}
 private class PartyPerson { public string Id=""; }
 private class PartyGame {}
 private class PartyMod {}
 private class PartyCapacity {}
 private static bool stopped=false;
 private static Config config=new Config();
 private static Dispatcher ui=Dispatcher.CurrentDispatcher;
 private static PartyWindow partyWindow;
 private static void Log(string text){}
 private class PartyWindow {
 private readonly Config account;
 private readonly System.Threading.CancellationTokenSource cancel=new System.Threading.CancellationTokenSource();
 private readonly HashSet<string> selected=new HashSet<string>();
 private readonly List<PartyGame> libraryGames=new List<PartyGame>();
 private List<PartyGame> games=new List<PartyGame>();
 private Dictionary<string,PartyMod> mods=new Dictionary<string,PartyMod>();
 private Dictionary<string,PartyCapacity> caps=new Dictionary<string,PartyCapacity>();
 private string modsPath="",capacityPath="",compareMessage="";
 private bool busy=false,binding=false,closed=false,familyLoading=false,analysisPaused=false;
 private int checkedFriends,totalFriends;
 private DispatcherTimer compareTimer,analysisTimer,gameFilterTimer,friendFilterTimer;
 private ListBox people; private TextBox search,gameSearch;
 private ComboBox players,mode,scope;
 private CheckBox installed,cross,uncertain,offline,includeMods;
 private Button compare,more,refreshPeople,familyButton,randomButton;
 private TextBlock status,groupLabel,resultLabel;
 private StackPanel cards; private ScrollViewer resultsScroll;
 private Random random=new Random();
 private List<Border> randomCards=new List<Border>();
 private Dictionary<string,object> images=new Dictionary<string,object>();
 private static readonly Dictionary<string,SolidColorBrush> palette=new Dictionary<string,SolidColorBrush>(StringComparer.OrdinalIgnoreCase);
 private void LoadDeclaredFamily(){}
 private void BindFriends(){}
 private void LoadFriends(){}
 private void LoadFamily(bool detect){}
 private void ManageFamily(){}
 private void ManageMods(){}
 private void Compare(){}
 private void Render(bool reset){}
 private void Analyse(){}
 private void ReloadPartyIndex(){}
 private void UpdateAnalysisStatus(){}
 private void SchedulePartyAnalysis(){}
'@
$suffix=@'
 internal void Test(){
  if(Window!=null || Root==null)throw new Exception("Embedded mode unexpectedly created a window");
  var host=new ContentControl{Content=Root};host.Measure(new Size(1400,850));host.Arrange(new Rect(0,0,1400,850));
  if(people==null||familyButton==null||compare==null||randomButton==null||resultsScroll==null)throw new Exception("Missing controls");
  selected.Add("test");SelectionUpdated();
  if(!compareTimer.IsEnabled||!compare.IsEnabled)throw new Exception("Comparison was not scheduled");
  selected.Clear();SelectionUpdated();if(compareTimer.IsEnabled)throw new Exception("Empty group scheduled comparison");
  var converter=new PartyCardWidth();
  if((double)converter.Convert(900.0,typeof(double),null,CultureInfo.InvariantCulture)!=370.0||(double)converter.Convert(300.0,typeof(double),null,CultureInfo.InvariantCulture)!=288.0)throw new Exception("Responsive card width failed");
  analysisTimer.Start();compareTimer.Start();gameFilterTimer.Start();friendFilterTimer.Start();
  Close();Close();
  if(!closed||!cancel.IsCancellationRequested||analysisTimer.IsEnabled||compareTimer.IsEnabled||gameFilterTimer.IsEnabled||friendFilterTimer.IsEnabled)throw new Exception("Page closure did not cancel work");
  host.Content=null;
 }
 }
 public static void Run(){
  if(Application.Current==null)new Application();
  partyWindow=new PartyWindow(config,true);partyWindow.Test();
  if(partyWindow!=null)throw new Exception("Page reference was retained");
 }
}
'@
Add-Type -TypeDefinition ($prefix+$logic+$suffix) -Language CSharp -ReferencedAssemblies System.Core,System.Xaml,WindowsBase,PresentationFramework,PresentationCore,System.Web.Extensions -IgnoreWarnings -ErrorAction Stop
[PartyProbe]::Run()
Write-Host 'Embedded WPF constructor, group selection debounce, card width and cancellation verified with synthetic data (no Steam connection).'
