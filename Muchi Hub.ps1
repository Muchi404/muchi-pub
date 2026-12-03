#Requires -Version 5.1
# ============================================================
#  Muchi Hub - WPF dark GUI launcher
# ============================================================
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$ProgressPreference = 'SilentlyContinue'

# ---- Self-elevate (most tools need admin) ----
$script:IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $script:IsAdmin -and $PSCommandPath) {
    Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -STA -File `"$PSCommandPath`""
    exit
}

# ---- Native helpers: hide console + dark title bar ----
Add-Type -Name Win -Namespace Native -MemberDefinition @'
[DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
[DllImport("user32.dll")]   public static extern bool ShowWindow(IntPtr h, int c);
[DllImport("dwmapi.dll")]   public static extern int DwmSetWindowAttribute(IntPtr hwnd, int attr, ref int val, int size);
'@
try { [void][Native.Win]::ShowWindow([Native.Win]::GetConsoleWindow(), 0) } catch {}

# ---- Links ----
$base = 'https://raw.githubusercontent.com/Muchi404/muchi-pub/refs/heads/main/'
$gh   = 'https://github.com/Muchi404/muchi-pub/raw/refs/heads/main/'

$sections = @(
    @{ Name = "Muchi's Apps"; Primary = $true
       Title = "Muchi's Apps"
       Tools = @(
        @{ Name = 'Muchility';         Desc = 'Windows tweak toolkit with switches for privacy, performance, services and power.'; Cmd = "irm '${base}Muchility.ps1' | iex";             Exe = "${gh}Muchility.exe";          Hidden = $true }
        @{ Name = "Muchi's Debloater"; Desc = 'Strip out bloatware and unwanted apps from Windows.';                              Cmd = "irm '${base}Muchility%20Debloater.ps1' | iex"; Exe = "${gh}Muchi%20Debloater.exe";  Hidden = $true }
        @{ Name = 'Extra Tweaks';      Desc = 'Download third party tweaks (Win Aero Tweaker, Nvidia Profile Inspector, OOSU and more). Comes with presets.';               Cmd = "irm '${gh}Extra%20Tweaks%20Download.ps1' | iex" }
    )}
    @{ Name = 'Windows Settings'
       Title = 'Windows Settings'
       Tools = @(
        @{ Name = 'Activate Windows';           Desc = 'Activate Windows using the Massgrave method.';                  Cmd = 'irm https://get.activated.win | iex' }
        @{ Name = 'Upgrade Windows Edition';    Desc = 'Upgrade your Windows edition.';                                 Cmd = "irm '${base}UpgradeWindows.ps1' | iex" }
        @{ Name = 'Reset Windows Update';       Desc = 'Reset Windows Update settings and components back to default.'; Cmd = "irm '${base}WindowsUpdateReset.ps1' | iex" }
        @{ Name = 'Restore Old Context Menu';   Desc = 'Bring back the classic right-click menu. Windows 11 ONLY.';     Cmd = "irm '${base}Old%20Context%20Menu.ps1' | iex"; Win11Only = $true }
        @{ Name = 'Disable MPO';                Desc = 'Disable Multiplane Overlay, which can fix flickering and black screens on some GPUs.'; Cmd = "irm '${base}Disable%20MPO.ps1' | iex" }
    )}
    @{ Name = 'Misc'
       Title = 'Misc'
       Tools = @(
        @{ Name = 'PCGR AIO Redists Installer'; Desc = 'All-in-one installer for the runtimes and redistributables games rely on.'; Cmd = "irm '${base}redists.ps1' | iex" }
        @{ Name = 'SpotX (Spotify Adblocker)';  Desc = 'Patch the Spotify desktop app to block ads. Recommended version: spotify-1-2-92-148-g882cc571'; ExtraLabel = 'Get Spotify'; ExtraTip = 'Open the download page for the recommended older Spotify version'; ExtraUrl = 'https://spotify.en.uptodown.com/windows/download/1180288646';                                Cmd = "irm '${base}SpotBlocker.ps1' | iex" }
        @{ Name = 'Apex Legends Potato GFX';      Desc = 'Potato GFX for low end computers. Better FPS & Less latency.'; Cmd = "irm '${base}apex.ps1' | iex"; Hidden = $true }
    )}
)

# Windows 11 starts at build 22000
try { $build = [int](Get-CimInstance Win32_OperatingSystem).BuildNumber } catch { $build = [Environment]::OSVersion.Version.Build }
$script:IsWin11 = $build -ge 22000

# ---- Main window XAML ----
$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Muchi Hub" Width="1100" Height="780" MinWidth="880" MinHeight="620"
        WindowStartupLocation="CenterScreen" Background="#14141b"
        FontFamily="Segoe UI Variable Text, Segoe UI" UseLayoutRounding="True">
  <Window.Resources>
    <LinearGradientBrush x:Key="Rainbow" StartPoint="0,0" EndPoint="1,0">
      <GradientStop Color="#FFB4C8" Offset="0"/>
      <GradientStop Color="#FFD6A5" Offset="0.25"/>
      <GradientStop Color="#F1F7A8" Offset="0.5"/>
      <GradientStop Color="#A8F0D4" Offset="0.75"/>
      <GradientStop Color="#A8C8FF" Offset="1"/>
    </LinearGradientBrush>

    <Style x:Key="Btn" TargetType="Button">
      <Setter Property="Foreground" Value="#E6E6EE"/>
      <Setter Property="Background" Value="#23232d"/>
      <Setter Property="BorderBrush" Value="#33333f"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Padding" Value="18,9"/>
      <Setter Property="MinWidth" Value="84"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="10" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#2f2f3c"/></Trigger>
              <Trigger Property="IsPressed" Value="True"><Setter TargetName="b" Property="Background" Value="#3a3a4a"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.45"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="BtnPrimary" TargetType="Button">
      <Setter Property="Foreground" Value="#14141b"/>
      <Setter Property="Background" Value="{StaticResource Rainbow}"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Padding" Value="18,9"/>
      <Setter Property="MinWidth" Value="84"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="{TemplateBinding Background}" CornerRadius="10" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.88"/></Trigger>
              <Trigger Property="IsPressed" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.7"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.45"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>

  <Grid>
    <Grid.ColumnDefinitions>
      <ColumnDefinition Width="236"/>
      <ColumnDefinition Width="*"/>
    </Grid.ColumnDefinitions>

    <!-- Sidebar -->
    <Border Grid.Column="0" Background="#0f0f14" BorderBrush="#1b1b24" BorderThickness="0,0,1,0">
      <DockPanel>
        <TextBlock DockPanel.Dock="Bottom" Text="Made by Muchi404" Foreground="#5c5c6c" FontSize="11" Margin="22,0,0,16"/>
        <Grid DockPanel.Dock="Top" Margin="20,24,16,18">
          <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
          <Border x:Name="Logo" Width="40" Height="40" CornerRadius="6" Background="#23232d"/>
          <StackPanel Grid.Column="1" Margin="12,0,0,0" VerticalAlignment="Center">
            <TextBlock Text="MUCHI HUB" FontSize="18" FontWeight="Bold" Foreground="{StaticResource Rainbow}"/>
            <TextBlock Text="Script launcher" FontSize="10.5" Foreground="#6f6f80"/>
          </StackPanel>
        </Grid>
        <StackPanel x:Name="NavPanel" Margin="14,10,14,0"/>
      </DockPanel>
    </Border>

    <!-- Main area -->
    <Grid Grid.Column="1" Margin="26,24,26,20">
      <Grid.RowDefinitions>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="*"/>
        <RowDefinition Height="Auto"/>
      </Grid.RowDefinitions>
      <TextBlock x:Name="HdrTitle" Grid.Row="0" FontSize="26" FontWeight="Bold" Foreground="#F4F4F8" Margin="0,0,0,18"/>
            <ScrollViewer Grid.Row="2" VerticalScrollBarVisibility="Auto">
        <Grid x:Name="PagesHost"/>
      </ScrollViewer>
      <Border Grid.Row="3" Margin="0,12,0,0" Background="#101015" BorderBrush="#1b1b24" BorderThickness="1" CornerRadius="10" Padding="10,8">
        <RichTextBox x:Name="Log" Height="130" IsReadOnly="True" Background="Transparent" BorderThickness="0"
                     Foreground="#C8C8D2" FontFamily="Consolas" FontSize="12" VerticalScrollBarVisibility="Auto">
          <RichTextBox.Resources>
            <Style TargetType="Paragraph"><Setter Property="Margin" Value="0,0,0,2"/></Style>
          </RichTextBox.Resources>
        </RichTextBox>
      </Border>
    </Grid>
  </Grid>
</Window>
'@

$script:Win   = [Windows.Markup.XamlReader]::Parse($xaml)
$script:Log   = $script:Win.FindName('Log')
$navPanel     = $script:Win.FindName('NavPanel')
$pagesHost    = $script:Win.FindName('PagesHost')
$script:HdrTitle = $script:Win.FindName('HdrTitle')
$logo         = $script:Win.FindName('Logo')
$styleBtn     = $script:Win.FindResource('Btn')
$stylePrimary = $script:Win.FindResource('BtnPrimary')
$ns = 'xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"'

$script:Conv = New-Object Windows.Media.BrushConverter
function Get-Brush($hex) { $script:Conv.ConvertFromString($hex) }

# ---- Log ----
$script:Log.Document.Blocks.Clear()
function Write-Log {
    param([string]$Message, [string]$Color = '#C8C8D2')
    $run = New-Object Windows.Documents.Run("[$(Get-Date -Format 'HH:mm:ss')] $Message")
    $run.Foreground = Get-Brush $Color
    $p = New-Object Windows.Documents.Paragraph
    $p.Inlines.Add($run)
    $script:Log.Document.Blocks.Add($p)
    $script:Log.ScrollToEnd()
}

# ---- Actions ----
function Invoke-Tool($tool) {
    Write-Log "Launching: $($tool.Name)" '#C9A8FF'
    try {
        if ($tool.Hidden) {
            # GUI tools: no console window sitting behind them
            Start-Process powershell.exe -WindowStyle Hidden -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-WindowStyle', 'Hidden', '-Command', $tool.Cmd)
            Write-Log "$($tool.Name) started." '#6EDC82'
        } else {
            Start-Process powershell.exe -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-NoExit', '-Command', $tool.Cmd)
            Write-Log 'Opened in a new PowerShell window.' '#6EDC82'
        }
    } catch {
        Write-Log "Failed to launch $($tool.Name): $($_.Exception.Message)" '#FF6E6E'
    }
}

function Start-ExeDownload($tool, $btn) {
    $file = [uri]::UnescapeDataString(($tool.Exe -split '/')[-1])
    $dest = Join-Path (Join-Path $env:USERPROFILE 'Downloads') $file
    Write-Log "Downloading $file ..." '#C9A8FF'
    $btn.IsEnabled = $false
    $btn.Content   = 'Downloading...'
    try {
        $wc = New-Object Net.WebClient
        $wc.Headers['User-Agent'] = 'MuchiHub'
        $task = $wc.DownloadFileTaskAsync([uri]$tool.Exe, $dest)
        $timer = New-Object Windows.Threading.DispatcherTimer
        $timer.Interval = [TimeSpan]::FromMilliseconds(250)
        $timer.Tag = @{ Task = $task; Wc = $wc; Dest = $dest; Btn = $btn; File = $file }
        $timer.Add_Tick({
            param($s, $e)
            $st = $s.Tag
            if (-not $st.Task.IsCompleted) { return }
            $s.Stop()
            $st.Btn.IsEnabled = $true
            $st.Btn.Content   = 'Download EXE'
            if ($st.Task.IsFaulted) {
                Write-Log "Download failed: $($st.Task.Exception.GetBaseException().Message)" '#FF6E6E'
            } elseif ($st.Task.IsCanceled) {
                Write-Log 'Download cancelled.' '#FFC85A'
            } else {
                Write-Log "Saved to $($st.Dest)" '#6EDC82'
                Start-Process explorer.exe "/select,`"$($st.Dest)`""
            }
            $st.Wc.Dispose()
        })
        $timer.Start()
    } catch {
        $btn.IsEnabled = $true
        $btn.Content   = 'Download EXE'
        Write-Log "Download failed: $($_.Exception.Message)" '#FF6E6E'
    }
}

# ---- Pages + navigation ----
$script:Pages   = @{}
$script:Navs    = @{}
$script:Meta    = @{}
$script:Current = $null

function Show-Page($name) {
    $script:Current = $name
    foreach ($k in $script:Pages.Keys) {
        $sel = ($k -eq $name)
        $script:Pages[$k].Visibility = $(if ($sel) { 'Visible' } else { 'Collapsed' })
        $nav = $script:Navs[$k]
        $nav.Background = Get-Brush $(if ($sel) { '#1c1c27' } else { 'Transparent' })
        $nav.FindName('Bar').Visibility = $(if ($sel) { 'Visible' } else { 'Collapsed' })
        $nav.FindName('Lbl').Foreground = Get-Brush $(if ($sel) { '#FFFFFF' } else { '#B4B4C0' })
    }
    $script:HdrTitle.Text = $script:Meta[$name].Title
}

foreach ($section in $sections) {
    $name = $section.Name
    $script:Meta[$name] = @{ Title = $section.Title }

    # nav item
    $navXaml = @"
<Border $ns CornerRadius="10" Height="38" Margin="0,0,0,4" Cursor="Hand" Background="Transparent">
  <Grid>
    <Rectangle x:Name="Bar" Width="3" Height="16" RadiusX="1.5" RadiusY="1.5" HorizontalAlignment="Left" Margin="2,0,0,0" Fill="#E8F5A8" Visibility="Collapsed"/>
    <TextBlock x:Name="Lbl" Text="$([Security.SecurityElement]::Escape($name))" Margin="18,0,0,0" VerticalAlignment="Center" Foreground="#B4B4C0" FontSize="13.5"/>
  </Grid>
</Border>
"@
    $nav = [Windows.Markup.XamlReader]::Parse($navXaml)
    $nav.Tag = $name
    $nav.Add_MouseLeftButtonUp({ param($s, $e) Show-Page $s.Tag })
    $nav.Add_MouseEnter({ param($s, $e) if ($script:Current -ne $s.Tag) { $s.Background = Get-Brush '#17171f' } })
    $nav.Add_MouseLeave({ param($s, $e) if ($script:Current -ne $s.Tag) { $s.Background = Get-Brush 'Transparent' } })
    [void]$navPanel.Children.Add($nav)
    $script:Navs[$name] = $nav

    # page of cards
    $page = New-Object Windows.Controls.StackPanel
    $page.Visibility = 'Collapsed'
    foreach ($tool in $section.Tools) {
        $title = [Security.SecurityElement]::Escape($tool.Name)
        $desc  = [Security.SecurityElement]::Escape($tool.Desc)
        $exeXaml = if ($tool.Exe) { '<Button x:Name="ExeBtn" Content="Download EXE" Margin="0,0,8,0"/>' } else { '' }
        $extraXaml = if ($tool.ExtraUrl) { '<Button x:Name="ExtraBtn" Content="' + [Security.SecurityElement]::Escape($tool.ExtraLabel) + '" Margin="0,0,8,0"/>' } else { '' }
        $cardXaml = @"
<Border $ns Background="#1a1a23" BorderBrush="#272731" BorderThickness="1" CornerRadius="12" Padding="18,14" Margin="0,0,0,10">
  <Grid>
    <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
    <StackPanel VerticalAlignment="Center" Margin="0,0,16,0">
      <TextBlock Text="$title" Foreground="#EDEDF3" FontSize="14" FontWeight="SemiBold"/>
      <TextBlock Text="$desc" Foreground="#7D7D8C" FontSize="11.5" TextWrapping="Wrap" Margin="0,3,0,0"/>
    </StackPanel>
    <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center">
      $extraXaml
      $exeXaml
      <Button x:Name="RunBtn" Content="Run"/>
    </StackPanel>
  </Grid>
</Border>
"@
        $card = [Windows.Markup.XamlReader]::Parse($cardXaml)
        $run  = $card.FindName('RunBtn')
        $run.Style = $(if ($section.Primary) { $stylePrimary } else { $styleBtn })
        $run.Tag   = $tool
        $run.Add_Click({ param($s, $e) Invoke-Tool $s.Tag })
        if ($tool.Win11Only -and -not $script:IsWin11) {
            $run.IsEnabled = $false
            $run.ToolTip   = 'Windows 11 only - not available on Windows 10'
            [Windows.Controls.ToolTipService]::SetShowOnDisabled($run, $true)
            $card.Opacity  = 0.55
        }
        if ($tool.Exe) {
            $exe = $card.FindName('ExeBtn')
            $exe.Style = $styleBtn
            $exe.Tag   = $tool
            $exe.Add_Click({ param($s, $e) Start-ExeDownload $s.Tag $s })
        }
        if ($tool.ExtraUrl) {
            $x = $card.FindName('ExtraBtn')
            $x.Style   = $styleBtn
            $x.Tag     = $tool
            $x.ToolTip = $tool.ExtraTip
            $x.Add_Click({ param($s, $e)
                Start-Process $s.Tag.ExtraUrl
                Write-Log "Opened download page: $($s.Tag.ExtraLabel)" '#6EDC82'
            })
        }
        [void]$page.Children.Add($card)
    }
    [void]$pagesHost.Children.Add($page)
    $script:Pages[$name] = $page
}

# ---- Icon ----
try {
    $icoPath = Join-Path $env:TEMP 'muchi.ico'
    Invoke-WebRequest -Uri "${base}muchi.ico" -OutFile $icoPath -UseBasicParsing
    $dec  = New-Object Windows.Media.Imaging.IconBitmapDecoder([uri]$icoPath, 'None', 'OnLoad')
    $best = $dec.Frames | Sort-Object PixelWidth -Descending | Select-Object -First 1
    $script:Win.Icon = $best
    $logo.Background = New-Object Windows.Media.ImageBrush($best)
} catch {}

# ---- Dark title bar ----
$script:Win.Add_SourceInitialized({
    param($s, $e)
    try {
        $h = (New-Object Windows.Interop.WindowInteropHelper($s)).Handle
        $v = 1
        [void][Native.Win]::DwmSetWindowAttribute($h, 20, [ref]$v, 4)   # immersive dark mode (Win10 2004+/11)
        [void][Native.Win]::DwmSetWindowAttribute($h, 19, [ref]$v, 4)   # older Win10 builds
        $c = 0x00140F0F                                                  # caption colour #0F0F14 (Win11)
        [void][Native.Win]::DwmSetWindowAttribute($h, 35, [ref]$c, 4)
    } catch {}
})

Show-Page $sections[0].Name
Write-Log 'Muchi Hub ready. Click Run to open a tool in PowerShell, or Download EXE for the standalone version.' '#C8C8D2'
if (-not $script:IsWin11) {
    Write-Log 'Windows 10 detected - Restore Old Context Menu is disabled (Windows 11 only).' '#FFC85A'
}
if (-not $script:IsAdmin) {
    Write-Log 'Not running as Administrator - some tools may fail. Save this as a .ps1 and run it for auto-elevation.' '#FFC85A'
}

[void]$script:Win.ShowDialog()
