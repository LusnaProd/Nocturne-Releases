$ErrorActionPreference='Stop'
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.Xaml,System.Web.Extensions,System.IO.Compression.FileSystem
$zip=[IO.Compression.ZipFile]::OpenRead((Join-Path $PWD 'candidate/Nocturne_Universal_Connect_v0.6.17.pext'))
try {
 $reader=[IO.StreamReader]::new($zip.GetEntry('SteamConnect.cs').Open())
 try {$source=$reader.ReadToEnd()} finally {$reader.Dispose()}
} finally {$zip.Dispose()}
function Part($start,$end) {
 $a=$source.IndexOf($start);$b=$source.IndexOf($end,$a+1)
 if($a -lt 0 -or $b -le $a){throw 'Party implementation section missing'}
 $source.Substring($a,$b-$a)
}
$logic=(Part '            internal FrameworkElement Root;' '            private readonly Config account;')+
 (Part '            private readonly HashSet<string> selected=' '            private readonly Dictionary<string,PartyOwned> owned=')+
 (Part '            private Action appendResults;' '            private string capacityPath=')+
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
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Threading;
using System.Globalization;
using System.Text;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;
public class PartyProbe {
 private class Config {public string SteamId="self";}
 private class PartyPerson { public string Id="",Name="",AvatarPath=""; }
 private class PartyGame {public string Name="",App,Platform,Cover,XboxProduct,XboxArt;public Guid Id;public bool Installed,Steam,PassDesktop,Multi,Coop,Pvp,Cross,Solo;public object Modes;}
 private class PartyLicenses {public HashSet<string> DirectIds=new HashSet<string>(),BorrowIds=new HashSet<string>();}
 private class PartyOwned {}
 private static bool PartyKnows(Dictionary<string,PartyOwned> owned,string id){return owned.ContainsKey(id);}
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
 private List<PartyPerson> friends=new List<PartyPerson>();
 private BitmapImage ReadImage(string path,int width){return null;}
 private readonly List<PartyGame> libraryGames=new List<PartyGame>();
 private List<PartyGame> games=new List<PartyGame>();
 private Dictionary<string,PartyOwned> owned=new Dictionary<string,PartyOwned>();
 private void BuildComparison(){}
 private Dictionary<string,PartyMod> mods=new Dictionary<string,PartyMod>();
 private Dictionary<string,PartyCapacity> caps=new Dictionary<string,PartyCapacity>();
 private string modsPath="",capacityPath="",compareMessage="";
 private bool busy=false,binding=false,closed=false,familyLoading=false,analysisPaused=false,partyReindex=false;
 private int checkedFriends,totalFriends,displayLimit=36,renderRevision;
 private DispatcherTimer compareTimer,analysisTimer,gameFilterTimer,friendFilterTimer;
 private ListBox people; private TextBox search,gameSearch;
 private ComboBox players,mode,scope;
 private CheckBox installed,cross,uncertain,offline,includeMods;
 private Button compare,more,refreshPeople,familyButton,randomButton;
 private TextBlock status,groupLabel,resultLabel;
 private StackPanel cards; private ScrollViewer resultsScroll;
 private Random random=new Random();
 private List<Border> randomCards=new List<Border>();
 private HashSet<Guid> expandedCards=new HashSet<Guid>();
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
 private IEnumerable<DependencyObject> Descendants(DependencyObject node){
  foreach(var child in LogicalTreeHelper.GetChildren(node).OfType<DependencyObject>()){
   yield return child;foreach(var desc in Descendants(child))yield return desc;
  }
 }
 internal void Test(){
  if(Root==null)throw new Exception("Embedded mode unexpectedly created a window");
  if(Descendants(Root).OfType<Button>().Any(b=>Object.Equals(b.Content,"Retour à l’accueil")))throw new Exception("Redundant back button displayed with sidebar");
  var surface=Root as DockPanel;
  if(surface==null||surface.Margin!=new Thickness(0)||surface.Opacity!=1||((SolidColorBrush)surface.Background).Color.A!=255||!surface.ClipToBounds)throw new Exception("Page surface is not fully opaque and clipped");
  var host=new ContentControl{Content=Root,HorizontalContentAlignment=HorizontalAlignment.Stretch,VerticalContentAlignment=VerticalAlignment.Stretch};surface.Measure(new Size(2200,1000));surface.Arrange(new Rect(0,0,2200,1000));
  var cols=surface.Children.OfType<Grid>().Single();
  if(cols.ActualWidth<2100||cols.MaxWidth!=Double.PositiveInfinity)throw new Exception("Party page still limited to fixed central width");
  if(!NearResultsEnd(600,1500,1100)||NearResultsEnd(600,1500,1099)||NearResultsEnd(0,0,0)||NextPageLimit(36,100)!=72||NextPageLimit(72,100)!=100)throw new Exception("Infinite scroll thresholds failed");
  if(players.Items.Count!=200||!Object.Equals(players.Items[199],"200 joueurs"))throw new Exception("Group size maximum not available");
  if(people==null||familyButton==null||compare==null||randomButton==null||resultsScroll==null)throw new Exception("Missing controls");
  var expanders=Descendants(Root).OfType<Expander>().ToList();
  if(expanders.Count!=2||expanders.Any(e=>e.IsExpanded))throw new Exception("Advanced controls are not collapsed by default");
  friends.Add(new PartyPerson{Id="test",Name="Example friend"});selected.Add("test");SelectionUpdated();
  if(membersPanel.Children.Count!=1||membersScroll.Visibility!=Visibility.Visible)throw new Exception("Selected friend missing from group");
  var choice=Descendants(membersPanel).OfType<ComboBox>().Single();choice.SelectedIndex=1;
  if(groupPass["test"]!=0)throw new Exception("Game Pass choice not scoped to selected member");
  passTitles[0]=new HashSet<string>(new[]{"Example game"},StringComparer.OrdinalIgnoreCase);
  var sample=new PartyGame{Name="Example game"};var licenses=new PartyLicenses();licenses.DirectIds.Add("self");
  if(!PassCandidate(sample,licenses,new[]{"test"})||PassCandidate(sample,licenses,new[]{"test","other"})||PassCandidate(new PartyGame{Name="Example game 2"},licenses,new[]{"test"}))throw new Exception("Game Pass candidate matching unsafe");
  licenses.DirectIds.Add("other");if(!PassCandidate(sample,licenses,new[]{"test","other"}))throw new Exception("Mixed Steam and Game Pass candidate rejected");
  selfPassPlan=2;groupPass["test"]=2;
  passProducts[2]=new Dictionary<string,PassEntry>{{"EXAMPLE00001",new PassEntry{Id="EXAMPLE00001",Title="Example Xbox only",Desktop=true}}};
  var common=CommonPassGames(new[]{"test"}).Single();
  if(common.XboxProduct!="EXAMPLE00001"||common.Steam||!PassCandidate(common,new PartyLicenses(),new[]{"test"})||CommonPassGames(new[]{"test","other"}).Any())throw new Exception("Xbox-only intersection failed");
  groupPass["test"]=1;passProducts[1]=new Dictionary<string,PassEntry>{{"EXAMPLE00002",new PassEntry{Id="EXAMPLE00002",Title="Example Xbox only",Desktop=true}}};
  if(CommonPassGames(new[]{"test"}).Any())throw new Exception("Different product editions wrongly matched");
  Suspend();if(!suspended||analysisTimer.IsEnabled)throw new Exception("Page suspension failed");suspended=false;
  if(!compareTimer.IsEnabled||!compare.IsEnabled)throw new Exception("Comparison was not scheduled");
  selected.Clear();SelectionUpdated();if(groupPass.Count!=0||membersPanel.Children.Count!=0||membersScroll.Visibility!=Visibility.Collapsed)throw new Exception("Group declarations leaked after removal");if(compareTimer.IsEnabled)throw new Exception("Empty group scheduled comparison");
  var converter=new PartyCardWidth();
  if((double)converter.Convert(900.0,typeof(double),null,CultureInfo.InvariantCulture)!=438.0||(double)converter.Convert(300.0,typeof(double),null,CultureInfo.InvariantCulture)!=288.0)throw new Exception("Responsive card width failed");
  analysisTimer.Start();compareTimer.Start();gameFilterTimer.Start();friendFilterTimer.Start();
  Close();Close();
  if(!closed||!cancel.IsCancellationRequested||analysisTimer.IsEnabled||compareTimer.IsEnabled||gameFilterTimer.IsEnabled||friendFilterTimer.IsEnabled)throw new Exception("Page closure did not cancel work");
  host.Content=null;
 }
 }
 public static void Run(){
  if(Application.Current==null)new Application();
  Application.Current.Resources["NocturnePartySidebarReady"]=true;
  partyWindow=new PartyWindow(config,true);
  partyWindow.Test();
  if(partyWindow!=null)throw new Exception("Page reference was retained");
 }
}
'@
Add-Type -TypeDefinition ($prefix+$logic+$suffix) -Language CSharp -ReferencedAssemblies System.Core,System.Xaml,WindowsBase,PresentationFramework,PresentationCore,System.Web.Extensions -IgnoreWarnings -ErrorAction Stop
[PartyProbe]::Run()
Write-Host 'Embedded WPF constructor, group selection debounce, card width and cancellation verified with synthetic data (no Steam connection).'

# Check the actual native-view hiding/restoring implementation used by Library Tools.
$zip=[IO.Compression.ZipFile]::OpenRead((Join-Path $PWD 'candidate/Nocturne_Library_Tools_v0.8.4.pext'))
try {
 $reader=[IO.StreamReader]::new($zip.GetEntry('LibraryTools.cs').Open())
 try {$source=$reader.ReadToEnd()} finally {$reader.Dispose()}
} finally {$zip.Dispose()}
$nativeLogic=Part '        private static FrameworkElement partyNativeView;' '        private static void PublishDashboardPage'
$nativePrefix=@'
using System;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Data;
public class PartyNativeProbe {
'@
$nativeSuffix=@'
 public static void Run(){
  var native=new ContentControl();
  var host=new Grid();
  var page=new ContentControl();
  host.Children.Add(native);host.Children.Add(page);
  HidePartyNative(native);
  if(native.Visibility!=Visibility.Hidden||native.Parent!=host)throw new Exception("Native view was not hidden in place.");
  RestorePartyNative();
  if(native.Visibility!=Visibility.Visible||native.ReadLocalValue(UIElement.VisibilityProperty)!=DependencyProperty.UnsetValue||native.Parent!=host)throw new Exception("Native view default was not restored.");
  native.Visibility=Visibility.Collapsed;
  HidePartyNative(native);RestorePartyNative();
  if(native.Visibility!=Visibility.Collapsed)throw new Exception("Native local visibility was not restored.");
  var source=new Border{Visibility=Visibility.Visible};
  native.SetBinding(UIElement.VisibilityProperty,new Binding("Visibility"){Source=source,Mode=BindingMode.OneWay});
  HidePartyNative(native);
  if(native.Visibility!=Visibility.Hidden||!BindingOperations.IsDataBound(native,UIElement.VisibilityProperty))throw new Exception("Native binding was lost or visibility wrong.");
  RestorePartyNative();
  if(native.Visibility!=Visibility.Visible||!BindingOperations.IsDataBound(native,UIElement.VisibilityProperty))throw new Exception("Native binding was not restored.");
 }
}
'@
Add-Type -TypeDefinition ($nativePrefix+$nativeLogic+$nativeSuffix) -Language CSharp -ReferencedAssemblies System.Core,System.Xaml,WindowsBase,PresentationFramework,PresentationCore -ErrorAction Stop
[PartyNativeProbe]::Run()
Write-Host 'Native view remains attached, hidden for Party, restored with default/local/bound visibility.'
