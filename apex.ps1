#Requires -Version 5.1
# ============================================================
#  Apex Legends Potato GFX - by Muchi404
#  Better FPS & less latency on low end computers
# ============================================================
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$ProgressPreference = 'SilentlyContinue'

Add-Type -Name ApexWin -Namespace MuchiApex -MemberDefinition @'
[DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(IntPtr hwnd, int attr, ref int val, int size);
'@

# ---- Config ----
$VideoUrl    = 'https://pastebin.com/raw/NNt2VCBr'
$AutoExecUrl = 'https://pastebin.com/raw/biqkk5ht'
$IconUrl     = 'https://raw.githubusercontent.com/Muchi404/muchi-pub/refs/heads/main/muchi.ico'
$LaunchArgs  = '-applaunch 1172470 +exec autoexec -novid -forcenovsync +cl_showfps 4e +cl_showpos 2 +fps_max 0 +m_rawinput 1 -dxlevel95 -high -preload +lobby_fps_max 0 -no_render_on_input_thread'

# ---- XAML ----
$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Apex Legends Potato GFX" Width="960" Height="700" MinWidth="820" MinHeight="600"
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
      <Setter Property="MinWidth" Value="96"/>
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
      <Setter Property="MinWidth" Value="96"/>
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
            <TextBlock Text="APEX POTATO" FontSize="18" FontWeight="Bold" Foreground="{StaticResource Rainbow}"/>
            <TextBlock Text="Low end GFX toolkit" FontSize="10.5" Foreground="#6f6f80"/>
          </StackPanel>
        </Grid>
        <Border Margin="14,10,14,0" Height="38" CornerRadius="10" Background="#1c1c27" VerticalAlignment="Top">
          <Grid>
            <Rectangle Width="3" Height="16" RadiusX="1.5" RadiusY="1.5" HorizontalAlignment="Left" Margin="2,0,0,0" Fill="#E8F5A8"/>
            <TextBlock Text="Setup" Margin="18,0,0,0" VerticalAlignment="Center" Foreground="#FFFFFF" FontSize="13.5"/>
          </Grid>
        </Border>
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
      <TextBlock Grid.Row="0" Text="Apex Legends Potato GFX" FontSize="26" FontWeight="Bold" Foreground="#F4F4F8"/>
      <TextBlock Grid.Row="1" Text="Better FPS &amp; less latency on low end computers." FontSize="13" Foreground="#7d7d8c" Margin="0,2,0,6"/>
      <StackPanel Grid.Row="2" Margin="0,8,0,0">
        <Border x:Name="StatusPill" Background="#1a1a23" BorderBrush="#272731" BorderThickness="1" CornerRadius="10" Padding="14,8" Margin="0,0,0,14">
          <TextBlock x:Name="StatusText" FontSize="12" Foreground="#9a9aaa" TextWrapping="Wrap"/>
        </Border>
        <StackPanel x:Name="Cards"/>
      </StackPanel>
      <Border Grid.Row="3" Margin="0,12,0,0" Background="#101015" BorderBrush="#1b1b24" BorderThickness="1" CornerRadius="10" Padding="10,8">
        <RichTextBox x:Name="Log" Height="150" IsReadOnly="True" Background="Transparent" BorderThickness="0"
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

$script:Win        = [Windows.Markup.XamlReader]::Parse($xaml)
$script:Log        = $script:Win.FindName('Log')
$script:StatusText = $script:Win.FindName('StatusText')
$cardsPanel        = $script:Win.FindName('Cards')
$logo              = $script:Win.FindName('Logo')
$styleBtn          = $script:Win.FindResource('Btn')
$stylePrimary      = $script:Win.FindResource('BtnPrimary')
$ns = 'xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"'

$script:Conv = New-Object Windows.Media.BrushConverter
function Get-Brush($hex) { $script:Conv.ConvertFromString($hex) }

function Update-UI { $script:Win.Dispatcher.Invoke([Action]{}, [Windows.Threading.DispatcherPriority]::Render) }

$script:Log.Document.Blocks.Clear()
function Write-Log {
    param([string]$Message, [string]$Color = '#C8C8D2')
    $run = New-Object Windows.Documents.Run("[$(Get-Date -Format 'HH:mm:ss')] $Message")
    $run.Foreground = Get-Brush $Color
    $p = New-Object Windows.Documents.Paragraph
    $p.Inlines.Add($run)
    $script:Log.Document.Blocks.Add($p)
    $script:Log.ScrollToEnd()
    Update-UI
}

# ---- Helpers ----
function Find-ApexInstall {
    $cands = New-Object 'System.Collections.Generic.List[string]'

    # Steam path + every Steam library folder
    $steam = $null
    try { $steam = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction Stop).SteamPath } catch {}
    if ($steam) {
        $steam = $steam -replace '/', '\'
        $cands.Add((Join-Path $steam 'steamapps\common\Apex Legends'))
        $vdf = Join-Path $steam 'steamapps\libraryfolders.vdf'
        if (Test-Path $vdf) {
            foreach ($m in [regex]::Matches((Get-Content $vdf -Raw), '"path"\s+"([^"]+)"')) {
                $lib = $m.Groups[1].Value -replace '\\\\', '\'
                $cands.Add((Join-Path $lib 'steamapps\common\Apex Legends'))
            }
        }
    }

    # Common locations on every drive
    foreach ($d in (Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Free -gt 0 })) {
        $cands.Add((Join-Path $d.Root 'SteamLibrary\steamapps\common\Apex Legends'))
        $cands.Add((Join-Path $d.Root 'Program Files (x86)\Steam\steamapps\common\Apex Legends'))
        $cands.Add((Join-Path $d.Root 'Program Files\Steam\steamapps\common\Apex Legends'))
    }
    $cands | Where-Object { Test-Path $_ } | Select-Object -First 1
}

function Find-SteamExe {
    try {
        $p = ((Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction Stop).SteamExe) -replace '/', '\'
        if ($p -and (Test-Path $p)) { return $p }
    } catch {}
    $default = 'C:\Program Files (x86)\Steam\steam.exe'
    if (Test-Path $default) { return $default }
    return $null
}

function Get-ApexConfigDir {
    $profile = [Environment]::GetFolderPath('UserProfile')
    $paths = @(
        (Join-Path $profile 'Saved Games\Respawn\Apex\local'),
        (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Respawn\Apex\local')
    )
    foreach ($d in (Get-PSDrive -PSProvider FileSystem)) {
        $paths += Join-Path $d.Root "Users\$env:USERNAME\Saved Games\Respawn\Apex\local"
    }
    $dir = $paths | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $dir) {
        $dir = $paths[0]
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    return $dir
}

function Get-RemoteText($url) {
    $r = Invoke-WebRequest -Uri $url -UseBasicParsing
    if ([string]::IsNullOrWhiteSpace($r.Content)) { throw 'Downloaded file was empty.' }
    return [string]$r.Content
}

# ---- Actions (each returns $true on success) ----
function Import-VideoSettings {
    Write-Log 'Importing video settings...' '#C9A8FF'
    try {
        $dir  = Get-ApexConfigDir
        $file = Join-Path $dir 'VideoConfig.txt'
        if (Test-Path $file) {
            $bdir = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Apex Video Settings Backup'
            New-Item -ItemType Directory -Path $bdir -Force | Out-Null
            $bak = Join-Path $bdir "VideoConfig_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"
            Copy-Item $file $bak -Force
            Write-Log "Backed up your current settings to $bak" '#9A9AAA'
        }
        $text = Get-RemoteText $VideoUrl
        [IO.File]::WriteAllText($file, $text, (New-Object Text.UTF8Encoding($false)))
        Write-Log "Video settings installed: $file" '#6EDC82'
        return $true
    } catch {
        Write-Log "Video settings failed: $($_.Exception.Message)" '#FF6E6E'
        return $false
    }
}

function Import-AutoExec {
    Write-Log 'Installing autoexec...' '#C9A8FF'
    try {
        $apex = Find-ApexInstall
        if (-not $apex) { throw 'Could not find an Apex Legends install on any drive.' }
        $cfgDir = Join-Path $apex 'cfg'
        New-Item -ItemType Directory -Path $cfgDir -Force | Out-Null
        $file = Join-Path $cfgDir 'autoexec.cfg'
        if (Test-Path $file) {
            Copy-Item $file "$file.bak" -Force
            Write-Log 'Existing autoexec.cfg saved as autoexec.cfg.bak' '#9A9AAA'
        }
        $text = Get-RemoteText $AutoExecUrl
        # UTF-8 without BOM so the first line of the cfg isn't corrupted
        [IO.File]::WriteAllText($file, $text, (New-Object Text.UTF8Encoding($false)))
        Write-Log "autoexec.cfg installed: $file" '#6EDC82'
        return $true
    } catch {
        Write-Log "AutoExec failed: $($_.Exception.Message)" '#FF6E6E'
        return $false
    }
}

function New-ApexShortcut {
    Write-Log 'Creating Apex shortcut...' '#C9A8FF'
    try {
        $apex = Find-ApexInstall
        if (-not $apex) { throw 'Could not find an Apex Legends install on any drive.' }
        $exe = Join-Path $apex 'r5apex_dx12.exe'
        if (-not (Test-Path $exe)) { throw "Could not find r5apex_dx12.exe in $apex" }
        $steam = Find-SteamExe
        if (-not $steam) { throw 'Could not find steam.exe.' }

        $lnk = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Apex + Launch Options.lnk'
        $sh  = New-Object -ComObject WScript.Shell
        $s   = $sh.CreateShortcut($lnk)
        $s.TargetPath       = $steam
        $s.Arguments        = $LaunchArgs
        $s.WorkingDirectory = Split-Path $steam
        $s.IconLocation     = "`"$exe`",0"
        $s.Save()
        Write-Log "Shortcut created on your Desktop: $lnk" '#6EDC82'
        return $true
    } catch {
        Write-Log "Shortcut failed: $($_.Exception.Message)" '#FF6E6E'
        return $false
    }
}

function Invoke-Action($id) {
    $script:Win.Cursor = [Windows.Input.Cursors]::Wait
    Update-UI
    try {
        switch ($id) {
            'video'    { [void](Import-VideoSettings) }
            'autoexec' { [void](Import-AutoExec) }
            'shortcut' { [void](New-ApexShortcut) }
            'all' {
                $ok = @((Import-VideoSettings), (Import-AutoExec), (New-ApexShortcut))
                if ($ok -notcontains $false) { Write-Log 'All done. Launch Apex from the new Desktop shortcut.' '#6EDC82' }
                else { Write-Log 'Finished with some errors - see above.' '#FFC85A' }
            }
        }
    } finally {
        $script:Win.Cursor = $null
    }
}

# ---- Cards ----
$actions = @(
    @{ Id = 'all';      Title = 'Apply everything';      Btn = 'Apply all'; Primary = $true
       Desc = 'Imports the video settings and autoexec, then creates the launch options shortcut.' }
    @{ Id = 'video';    Title = 'Import video settings'; Btn = 'Import'
       Desc = 'Installs low end video settings. Your current VideoConfig.txt is backed up to your Desktop first.' }
    @{ Id = 'autoexec'; Title = 'Import autoexec';       Btn = 'Import'
       Desc = 'Installs a tuned autoexec.cfg into your Apex Legends folder.' }
    @{ Id = 'shortcut'; Title = 'Create Apex shortcut';  Btn = 'Create'
       Desc = 'Adds an "Apex + Launch Options" shortcut to your Desktop with FPS and latency launch options.' }
)

foreach ($a in $actions) {
    $title = [Security.SecurityElement]::Escape($a.Title)
    $desc  = [Security.SecurityElement]::Escape($a.Desc)
    $btn   = [Security.SecurityElement]::Escape($a.Btn)
    $cardXaml = @"
<Border $ns Background="#1a1a23" BorderBrush="#272731" BorderThickness="1" CornerRadius="12" Padding="18,14" Margin="0,0,0,10">
  <Grid>
    <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
    <StackPanel VerticalAlignment="Center" Margin="0,0,16,0">
      <TextBlock Text="$title" Foreground="#EDEDF3" FontSize="14" FontWeight="SemiBold"/>
      <TextBlock Text="$desc" Foreground="#7D7D8C" FontSize="11.5" TextWrapping="Wrap" Margin="0,3,0,0"/>
    </StackPanel>
    <Button x:Name="RunBtn" Grid.Column="1" Content="$btn" VerticalAlignment="Center"/>
  </Grid>
</Border>
"@
    $card = [Windows.Markup.XamlReader]::Parse($cardXaml)
    $b = $card.FindName('RunBtn')
    $b.Style = $(if ($a.Primary) { $stylePrimary } else { $styleBtn })
    $b.Tag   = $a.Id
    $b.Add_Click({ param($s, $e) Invoke-Action $s.Tag })
    [void]$cardsPanel.Children.Add($card)
}

# ---- Icon ----
try {
    $icoPath = Join-Path $env:TEMP 'muchi.ico'
    Invoke-WebRequest -Uri $IconUrl -OutFile $icoPath -UseBasicParsing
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
        [void][MuchiApex.ApexWin]::DwmSetWindowAttribute($h, 20, [ref]$v, 4)
        [void][MuchiApex.ApexWin]::DwmSetWindowAttribute($h, 19, [ref]$v, 4)
        $c = 0x00140F0F
        [void][MuchiApex.ApexWin]::DwmSetWindowAttribute($h, 35, [ref]$c, 4)
    } catch {}
})

# ---- Startup detection ----
$script:Win.Add_ContentRendered({
    $apex = Find-ApexInstall
    if ($apex) {
        $script:StatusText.Text = "Apex Legends found: $apex"
        $script:StatusText.Foreground = Get-Brush '#6EDC82'
        Write-Log "Apex Legends found at $apex" '#6EDC82'
    } else {
        $script:StatusText.Text = 'Apex Legends install not found. Video settings will still work, but autoexec and shortcut need a Steam install.'
        $script:StatusText.Foreground = Get-Brush '#FFC85A'
        Write-Log 'Apex Legends install not found.' '#FFC85A'
    }
})

Write-Log 'Ready. Pick an option above, or hit Apply all.' '#C8C8D2'
[void]$script:Win.ShowDialog()
