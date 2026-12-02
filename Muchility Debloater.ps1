#Requires -Version 5.1
<#
    Muchi's Debloater v2026.12.03
    - One-click "1-Click Debloat": removes User apps except protected apps and your exclusions
    - Browse All / Xbox apps, uninstall individually, add/remove exclusions with one click
    - Protected system apps are shown but never removed
#>

$AppTitle = "Muchi's Debloater v2026.12.03"

# ------------------------------------------------------------------ elevation
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    if ($PSCommandPath) {
        Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$PSCommandPath`""
    } else {
        Add-Type -AssemblyName PresentationFramework
        [void][System.Windows.MessageBox]::Show('Please run this from an elevated (Administrator) PowerShell.', $AppTitle, 'OK', 'Warning')
    }
    exit
}

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

# ------------------------------------------------------------------ config
$AppDir   = Join-Path $env:APPDATA 'Muchility'
$KeepFile = Join-Path $AppDir 'keeplist.json'
$IconPath = Join-Path $AppDir 'muchi.ico'
$IconUrl  = 'https://raw.githubusercontent.com/Muchi404/muchi-pub/refs/heads/main/muchi.ico'
New-Item -ItemType Directory -Force -Path $AppDir | Out-Null
if (-not (Test-Path $IconPath)) {
    try { Invoke-WebRequest -Uri $IconUrl -OutFile $IconPath -UseBasicParsing -ErrorAction Stop } catch {}
}

# Original lists from Muchility Debloater.ps1
$GoodApps = "calculator|store|windowsnotepad|chatgpt|minecraft|nvidia|Microsoft.Xbox.TCUI|XboxGameCallableUI|XboxGamingOverlay|XboxIdentityProvider|ImageMagick|NotepadPlusPlus|Microsoft.WindowsNotepad|Microsoft.MicrosoftEdge.Stable|AdvancedMicroDevices|Python"
# SafeApps = apps Windows needs (or that can't be removed without errors). Hidden from the list, never removed.
$SafeApps = "Microsoft.WindowsStore|Microsoft.DesktopAppInstaller|Microsoft.AppInstaller|winget|AAD.brokerplugin|accountscontrol|apprep.chxapp|assignedaccess|asynctext|bioenrollment|capturepicker|cloudexperience|contentdelivery|desktopappinstaller|ecapp|edge|extension|getstarted|immersivecontrolpanel|lockapp|net.native|oobenet|parentalcontrols|PPIProjection|search|sechealth|secureas|shellexperience|startmenuexperience|terminal|vclibs|xaml|XGpuEject"

# ------------------------------------------------------------------ exclusions
$script:KeepList = New-Object System.Collections.ObjectModel.ObservableCollection[string]
if (Test-Path $KeepFile) {
    try {
        foreach ($k in @(Get-Content $KeepFile -Raw | ConvertFrom-Json)) { if ($k) { $script:KeepList.Add([string]$k) } }
    } catch {}
}
function Save-KeepList {
    try { ConvertTo-Json -InputObject @($script:KeepList) | Set-Content -Path $KeepFile -Encoding UTF8 } catch {}
}
function ConvertTo-KeepPattern([string]$t) {
    # partial, case-insensitive match; '*' is allowed as a wildcard
    [regex]::Escape($t.Trim()) -replace '\\\*', '.*'
}
function Get-KeepRegex {
    $parts = foreach ($k in $script:KeepList) { if ($k.Trim()) { ConvertTo-KeepPattern $k } }
    @($parts) -join '|'
}
function Get-KeepMatches([string]$name) {
    @($script:KeepList | Where-Object { $_.Trim() -and ($name -match (ConvertTo-KeepPattern $_)) })
}

# ------------------------------------------------------------------ XAML
$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Muchi's Debloater v2026.12.03" Width="1120" Height="740" MinWidth="940" MinHeight="600"
        WindowStartupLocation="CenterScreen" Background="#14141C" Foreground="#E8E8F0"
        FontFamily="Segoe UI" FontSize="13">
  <Window.Resources>

    <!-- slim, rounded scroll bars -->
    <Style x:Key="ScrollThumb" TargetType="Thumb">
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Thumb">
            <Border x:Name="th" Background="#4A4A66" CornerRadius="4"/>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="th" Property="Background" Value="#7C5CFF"/></Trigger>
              <Trigger Property="IsDragging" Value="True"><Setter TargetName="th" Property="Background" Value="#9B82FF"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="ScrollPage" TargetType="RepeatButton">
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="IsTabStop" Value="False"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RepeatButton"><Border Background="Transparent"/></ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="ScrollBar">
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Width" Value="10"/>
      <Setter Property="MinWidth" Value="10"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ScrollBar">
            <Grid Background="Transparent">
              <Track x:Name="PART_Track" IsDirectionReversed="True">
                <Track.DecreaseRepeatButton><RepeatButton Command="ScrollBar.PageUpCommand" Style="{StaticResource ScrollPage}"/></Track.DecreaseRepeatButton>
                <Track.Thumb><Thumb Style="{StaticResource ScrollThumb}" Margin="2,0"/></Track.Thumb>
                <Track.IncreaseRepeatButton><RepeatButton Command="ScrollBar.PageDownCommand" Style="{StaticResource ScrollPage}"/></Track.IncreaseRepeatButton>
              </Track>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
      <Style.Triggers>
        <Trigger Property="Orientation" Value="Horizontal">
          <Setter Property="Width" Value="Auto"/>
          <Setter Property="MinWidth" Value="0"/>
          <Setter Property="Height" Value="10"/>
          <Setter Property="MinHeight" Value="10"/>
          <Setter Property="Template">
            <Setter.Value>
              <ControlTemplate TargetType="ScrollBar">
                <Grid Background="Transparent">
                  <Track x:Name="PART_Track" IsDirectionReversed="False">
                    <Track.DecreaseRepeatButton><RepeatButton Command="ScrollBar.PageLeftCommand" Style="{StaticResource ScrollPage}"/></Track.DecreaseRepeatButton>
                    <Track.Thumb><Thumb Style="{StaticResource ScrollThumb}" Margin="0,2"/></Track.Thumb>
                    <Track.IncreaseRepeatButton><RepeatButton Command="ScrollBar.PageRightCommand" Style="{StaticResource ScrollPage}"/></Track.IncreaseRepeatButton>
                  </Track>
                </Grid>
              </ControlTemplate>
            </Setter.Value>
          </Setter>
        </Trigger>
      </Style.Triggers>
    </Style>

    <!-- buttons -->
    <Style TargetType="Button">
      <Setter Property="Background" Value="#2A2A3A"/>
      <Setter Property="Foreground" Value="#E8E8F0"/>
      <Setter Property="Padding" Value="14,7"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="BorderThickness" Value="0"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="6" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="bd" Property="Opacity" Value="0.85"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="bd" Property="Opacity" Value="0.35"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Accent" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}">
      <Setter Property="Background" Value="#7C5CFF"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
    </Style>
    <Style x:Key="Danger" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}">
      <Setter Property="Background" Value="#C9424A"/>
    </Style>
    <Style x:Key="Ghost" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}">
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Foreground" Value="#8A8AA0"/>
      <Setter Property="Padding" Value="8,2"/>
    </Style>

    <Style TargetType="TextBox">
      <Setter Property="Background" Value="#14141C"/>
      <Setter Property="Foreground" Value="#E8E8F0"/>
      <Setter Property="CaretBrush" Value="#E8E8F0"/>
      <Setter Property="BorderBrush" Value="#33334A"/>
      <Setter Property="Padding" Value="8,6"/>
    </Style>
    <Style TargetType="RadioButton">
      <Setter Property="Foreground" Value="#B8B8CC"/>
      <Setter Property="Margin" Value="0,0,14,0"/>
      <Setter Property="VerticalAlignment" Value="Center"/>
    </Style>
    <Style TargetType="CheckBox">
      <Setter Property="Foreground" Value="#E8E8F0"/>
      <Setter Property="Margin" Value="0,5,0,5"/>
    </Style>

    <!-- collapsible sections -->
    <Style TargetType="Expander">
      <Setter Property="Foreground" Value="#E8E8F0"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Expander">
            <StackPanel>
              <ToggleButton x:Name="hdr" Content="{TemplateBinding Header}" Foreground="{TemplateBinding Foreground}"
                            IsChecked="{Binding IsExpanded, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}"
                            FontSize="15" FontWeight="SemiBold" Cursor="Hand" Focusable="False">
                <ToggleButton.Template>
                  <ControlTemplate TargetType="ToggleButton">
                    <Border Background="Transparent" Padding="0,2">
                      <DockPanel>
                        <Path x:Name="arrow" DockPanel.Dock="Right" Data="M 0 0 L 5 5 L 10 0" Stroke="#8A8AA0" StrokeThickness="2"
                              VerticalAlignment="Center" Margin="0,0,2,0" RenderTransformOrigin="0.5,0.5"/>
                        <ContentPresenter VerticalAlignment="Center"/>
                      </DockPanel>
                    </Border>
                    <ControlTemplate.Triggers>
                      <Trigger Property="IsChecked" Value="True">
                        <Setter TargetName="arrow" Property="RenderTransform">
                          <Setter.Value><RotateTransform Angle="180"/></Setter.Value>
                        </Setter>
                      </Trigger>
                      <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="arrow" Property="Stroke" Value="#7C5CFF"/></Trigger>
                    </ControlTemplate.Triggers>
                  </ControlTemplate>
                </ToggleButton.Template>
              </ToggleButton>
              <ContentPresenter x:Name="body" Visibility="Collapsed"/>
            </StackPanel>
            <ControlTemplate.Triggers>
              <Trigger Property="IsExpanded" Value="True"><Setter TargetName="body" Property="Visibility" Value="Visible"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- grid -->
    <Style TargetType="DataGridColumnHeader">
      <Setter Property="Background" Value="#1E1E2A"/>
      <Setter Property="Foreground" Value="#8A8AA0"/>
      <Setter Property="Padding" Value="10,9"/>
      <Setter Property="BorderThickness" Value="0"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
    </Style>
    <Style TargetType="DataGridRow">
      <Setter Property="Background" Value="#1E1E2A"/>
      <Setter Property="Foreground" Value="#E8E8F0"/>
      <Style.Triggers>
        <Trigger Property="AlternationIndex" Value="1"><Setter Property="Background" Value="#222233"/></Trigger>
        <Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="#2A2A40"/></Trigger>
        <Trigger Property="IsSelected" Value="True"><Setter Property="Background" Value="#33295F"/></Trigger>
      </Style.Triggers>
    </Style>
    <Style TargetType="DataGridCell">
      <Setter Property="BorderThickness" Value="0"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="DataGridCell">
            <Border Background="Transparent" Padding="10,0">
              <ContentPresenter VerticalAlignment="Center"/>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>

  <Grid Margin="20">
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="*"/>
      <RowDefinition Height="Auto"/>
    </Grid.RowDefinitions>

    <!-- header -->
    <StackPanel Grid.Row="0" Orientation="Horizontal" Margin="0,0,0,14">
      <Image x:Name="imgLogo" Width="42" Height="42" Margin="0,0,14,0"/>
      <StackPanel VerticalAlignment="Center">
        <StackPanel Orientation="Horizontal">
          <TextBlock Text="Muchi's Debloater" FontSize="24" FontWeight="Bold"/>
          <TextBlock Text="v2026.12.03" Foreground="#8A8AA0" VerticalAlignment="Bottom" Margin="10,0,0,4"/>
        </StackPanel>
        <TextBlock Text="Debloat Windows in one click, or pick apps by hand." Foreground="#8A8AA0"/>
      </StackPanel>
    </StackPanel>

    <!-- main -->
    <Grid Grid.Row="1">
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width="*"/>
        <ColumnDefinition Width="320"/>
      </Grid.ColumnDefinitions>

      <!-- app list card -->
      <Border Grid.Column="0" Background="#1E1E2A" CornerRadius="10" ClipToBounds="True">
        <Grid>
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>

          <DockPanel Grid.Row="0" Margin="14,14,14,10" LastChildFill="False">
            <Grid DockPanel.Dock="Left" Width="210">
              <TextBox x:Name="txtSearch"/>
              <TextBlock Text="Search apps..." Foreground="#66667E" Margin="10,0,0,0" VerticalAlignment="Center" IsHitTestVisible="False">
                <TextBlock.Style>
                  <Style TargetType="TextBlock">
                    <Setter Property="Visibility" Value="Collapsed"/>
                    <Style.Triggers>
                      <DataTrigger Binding="{Binding Text, ElementName=txtSearch}" Value="">
                        <Setter Property="Visibility" Value="Visible"/>
                      </DataTrigger>
                    </Style.Triggers>
                  </Style>
                </TextBlock.Style>
              </TextBlock>
            </Grid>
            <StackPanel Orientation="Horizontal" DockPanel.Dock="Left" Margin="16,0,0,0" VerticalAlignment="Center">
              <RadioButton x:Name="fAll" Content="All" Tag="All" GroupName="flt" IsChecked="True"/>
              <RadioButton x:Name="fXbox" Content="Xbox" Tag="Xbox" GroupName="flt"/>
            </StackPanel>
            <Button x:Name="btnRefresh" Content="&#x21BB; Refresh" DockPanel.Dock="Right"/>
          </DockPanel>

          <DataGrid x:Name="gridApps" Grid.Row="1" AutoGenerateColumns="False" CanUserAddRows="False"
                    IsReadOnly="True" SelectionMode="Extended" SelectionUnit="FullRow"
                    GridLinesVisibility="None" HeadersVisibility="Column" RowHeight="38"
                    AlternationCount="2" Background="Transparent" BorderThickness="0"
                    HorizontalScrollBarVisibility="Disabled" CanUserResizeRows="False">
            <DataGrid.Columns>
              <DataGridTextColumn Header="App name" Binding="{Binding Name}" Width="*"/>
              <DataGridTextColumn Header="Version" Binding="{Binding Version}" Width="110"/>
              <DataGridTemplateColumn Header="Status" Width="110">
                <DataGridTemplateColumn.CellTemplate>
                  <DataTemplate>
                    <TextBlock Text="{Binding Status}" FontWeight="SemiBold" VerticalAlignment="Center">
                      <TextBlock.Style>
                        <Style TargetType="TextBlock">
                          <Setter Property="Foreground" Value="#F5A524"/>
                          <Style.Triggers>
                            <DataTrigger Binding="{Binding Status}" Value="Excluded"><Setter Property="Foreground" Value="#3DD68C"/></DataTrigger>
                            <DataTrigger Binding="{Binding Status}" Value="Xbox"><Setter Property="Foreground" Value="#3DD68C"/></DataTrigger>
                            <DataTrigger Binding="{Binding Status}" Value="Protected"><Setter Property="Foreground" Value="#FF5A63"/></DataTrigger>
                          </Style.Triggers>
                        </Style>
                      </TextBlock.Style>
                    </TextBlock>
                  </DataTemplate>
                </DataGridTemplateColumn.CellTemplate>
              </DataGridTemplateColumn>
              <DataGridTemplateColumn Header="" Width="150">
                <DataGridTemplateColumn.CellTemplate>
                  <DataTemplate>
                    <Button Content="{Binding KeepText}" IsEnabled="{Binding CanKeep}" Tag="keep" Padding="12,4" MinWidth="128"/>
                  </DataTemplate>
                </DataGridTemplateColumn.CellTemplate>
              </DataGridTemplateColumn>
              <DataGridTemplateColumn Header="" Width="56">
                <DataGridTemplateColumn.CellTemplate>
                  <DataTemplate>
                    <Button Content="&#xE74D;" FontFamily="Segoe MDL2 Assets" FontSize="14" Tag="rm" Style="{StaticResource Danger}" Padding="8,5" MinWidth="34" ToolTip="Uninstall"/>
                  </DataTemplate>
                </DataGridTemplateColumn.CellTemplate>
              </DataGridTemplateColumn>
            </DataGrid.Columns>
          </DataGrid>

          <DockPanel Grid.Row="2" Margin="14,10,14,12" LastChildFill="False">
            <TextBlock x:Name="txtCount" Foreground="#8A8AA0" VerticalAlignment="Center" DockPanel.Dock="Left"/>
            <Button x:Name="btnRemoveSel" Content="Uninstall selected" Style="{StaticResource Danger}" DockPanel.Dock="Right"/>
          </DockPanel>
        </Grid>
      </Border>

      <!-- sidebar -->
      <ScrollViewer Grid.Column="1" VerticalScrollBarVisibility="Auto" Margin="14,0,0,0">
        <StackPanel>
          <!-- primary action -->
          <Border Background="#1E1E2A" CornerRadius="10" Padding="16" Margin="0,0,0,12" BorderBrush="#7C5CFF" BorderThickness="1">
            <StackPanel>
              <TextBlock Text="1-Click Debloat" FontSize="20" FontWeight="Bold"/>
              <TextBlock Text="One click. Removes User apps except Windows essentials, protected apps, Xbox apps, and your exclusions."
                         TextWrapping="Wrap" Foreground="#8A8AA0" Margin="0,4,0,12"/>
              <Button x:Name="btnDebloat" Content="1-Click Debloat" Style="{StaticResource Accent}" FontSize="16" Padding="14,12"/>
              <TextBlock x:Name="txtHero" Foreground="#B8B8CC" HorizontalAlignment="Center" Margin="0,8,0,0"/>
            </StackPanel>
          </Border>

          <!-- keep-list -->
          <Border Background="#1E1E2A" CornerRadius="10" Padding="14,10" Margin="0,0,0,12">
            <Expander x:Name="expKeep" Header="Add exclusions" IsExpanded="False">
              <StackPanel Margin="0,8,0,0">
                <TextBlock Text="Apps listed here are never removed. Partial names work (e.g. Spotify), * is a wildcard, and commas add several at once."
                           TextWrapping="Wrap" Foreground="#8A8AA0" Margin="0,0,0,10"/>
                <DockPanel Margin="0,0,0,8">
                  <Button x:Name="btnKeepAdd" Content="Add" Style="{StaticResource Accent}" DockPanel.Dock="Right" Margin="8,0,0,0"/>
                  <TextBox x:Name="txtKeep"/>
                </DockPanel>
                <ListBox x:Name="lstKeep" MaxHeight="180" Background="Transparent" Foreground="#E8E8F0" BorderThickness="0">
                  <ListBox.ItemContainerStyle>
                    <Style TargetType="ListBoxItem">
                      <Setter Property="Template">
                        <Setter.Value>
                          <ControlTemplate TargetType="ListBoxItem"><ContentPresenter/></ControlTemplate>
                        </Setter.Value>
                      </Setter>
                    </Style>
                  </ListBox.ItemContainerStyle>
                  <ListBox.ItemTemplate>
                    <DataTemplate>
                      <DockPanel Margin="0,2">
                        <Button Content="&#x2715;" Tag="{Binding}" Style="{StaticResource Ghost}" Foreground="#FFFFFF" DockPanel.Dock="Right" ToolTip="Remove exclusion"/>
                        <TextBlock Text="{Binding}" Foreground="#E8E8F0" VerticalAlignment="Center" TextTrimming="CharacterEllipsis"/>
                      </DockPanel>
                    </DataTemplate>
                  </ListBox.ItemTemplate>
                </ListBox>
              </StackPanel>
            </Expander>
          </Border>

        </StackPanel>
      </ScrollViewer>
    </Grid>

    <!-- log -->
    <Border Grid.Row="2" Background="#1E1E2A" CornerRadius="10" Padding="14,10" Margin="0,14,0,0">
      <StackPanel>
        <TextBlock Text="Activity log" FontWeight="SemiBold"/>
        <TextBox x:Name="txtLog" Height="120" Margin="0,8,0,0" IsReadOnly="True" FontFamily="Consolas" FontSize="12"
                 VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Auto" TextWrapping="NoWrap"/>
        <ProgressBar x:Name="pbar" Height="6" Margin="0,10,0,0" Minimum="0" Maximum="100"
                     Background="#14141C" Foreground="#7C5CFF" BorderThickness="0"/>
      </StackPanel>
    </Border>
  </Grid>
</Window>
'@

$window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader ([xml]$xaml)))
foreach ($n in 'imgLogo','txtSearch','fAll','btnRefresh','gridApps','txtCount','btnRemoveSel',
               'btnKeepAdd','txtKeep','lstKeep','expKeep','fXbox',
               'btnDebloat','txtHero','txtLog','pbar') {
    Set-Variable -Name $n -Value $window.FindName($n)
}

if (Test-Path $IconPath) {
    try {
        $ico = [System.Windows.Media.Imaging.BitmapFrame]::Create([Uri]$IconPath)
        $window.Icon = $ico
        $imgLogo.Source = $ico
    } catch {}
}
$lstKeep.ItemsSource = $script:KeepList

# ------------------------------------------------------------------ state + helpers
$script:Packages   = @()
$script:Filter     = 'All'
$script:Busy       = $false
$script:UserCount = 0
$script:Loaded     = $false
$script:Async      = $null

function Write-Log([string]$m) {
    $txtLog.AppendText(("[{0}] {1}`r`n" -f (Get-Date -Format HH:mm:ss), $m))
    $txtLog.ScrollToEnd()
}

function Get-AppStatus($p) {
    # Protected apps are always System and are hidden from every list.
    if ($p.NonRemovable -or $p.Name -match $SafeApps) { return 'System' }
    # Anything containing Xbox gets its own category.
    if ($p.Name -match 'xbox') { return 'Xbox' }
    $kr = Get-KeepRegex
    if ($kr -and $p.Name -match $kr) { return 'Excluded' }
    if ($p.Name -match $GoodApps) { return 'Protected' }
    return 'User'
}

function Get-ExcludeRegex {
    $ex = $SafeApps
    $ex += '|Xbox|winget|Microsoft.AppInstaller|Microsoft.DesktopAppInstaller'
    $ex += "|$GoodApps"
    $kr = Get-KeepRegex
    if ($kr) { $ex += "|$kr" }
    return $ex
}

function Find-ScrollViewer($o) {
    if ($o -is [System.Windows.Controls.ScrollViewer]) { return $o }
    $n = [System.Windows.Media.VisualTreeHelper]::GetChildrenCount($o)
    for ($i = 0; $i -lt $n; $i++) {
        $r = Find-ScrollViewer ([System.Windows.Media.VisualTreeHelper]::GetChild($o, $i))
        if ($r) { return $r }
    }
}

function Update-View([switch]$KeepScroll) {
    $sv = $null; $off = 0
    if ($KeepScroll) {
        $sv = Find-ScrollViewer $gridApps
        if ($sv) { $off = $sv.VerticalOffset }
    }
    $q = $txtSearch.Text.Trim()
    $user = 0; $hidden = 0; $xbox = 0; $other = 0
    $rows = @(foreach ($p in $script:Packages) {
        $st = Get-AppStatus $p
        if ($st -eq 'System') { $hidden++ }
        if ($st -eq 'User') { $user++ }
        if ($st -eq 'Xbox') { $xbox++ } elseif ($st -ne 'System') { $other++ }
        if ($q -and $p.Name -notlike "*$q*") { continue }
        # Protected/System apps are always hidden.
        if ($st -eq 'System') { continue }
        # Xbox apps live only in the Xbox tab; everything else is in All.
        $show = switch ($script:Filter) {
            'Xbox'   { $st -eq 'Xbox' }
            default  { $st -ne 'System' -and $st -ne 'Xbox' }
        }
        if (-not $show) { continue }
        $kt = switch ($st) { 'User' { 'Add exclusion' } 'Excluded' { 'Remove exclusion' } default { 'Protected' } }
        [pscustomobject]@{
            Name     = $p.Name
            Version  = $p.Version
            Status   = $st
            KeepText = $kt
            CanKeep  = ($st -notin @('System','Xbox','Protected'))
        }
    })
    $gridApps.ItemsSource = @($rows | Sort-Object @{Expression={ switch ($_.Status) { 'User' { 0 }; 'Xbox' { 1 }; 'Excluded' { 2 }; 'Protected' { 3 }; 'System' { 4 }; default { 5 } } }}, Name)
    if ($sv -and $off -gt 0) { $gridApps.UpdateLayout(); $sv.ScrollToVerticalOffset($off) }

    $script:UserCount = $user
    $fAll.Content  = "All ($other)"
    $fXbox.Content = "Xbox ($xbox)"
    $txtCount.Text = "$($rows.Count) shown  |  $user User  |  $xbox Xbox  |  $hidden System (hidden)"
    $expKeep.Header = "Add exclusions ($($script:KeepList.Count))"
    $txtHero.Text = if ($user -gt 0) { "$user User apps will be removed" } else { 'Nothing left to remove' }
    $btnDebloat.IsEnabled = ($user -gt 0 -and -not $script:Busy)
}

function Load-Packages([switch]$KeepScroll) {
    $window.Cursor = [System.Windows.Input.Cursors]::Wait
    Write-Log 'Loading installed apps...'
    try {
        $script:Packages = @(
            Get-AppxPackage -AllUsers |
            Where-Object { -not $_.IsFramework -and -not $_.IsResourcePackage } |
            Group-Object Name |
            ForEach-Object {
                $p = $_.Group | Select-Object -First 1
                [pscustomobject]@{ Name = $p.Name; Version = [string]$p.Version; NonRemovable = [bool]$p.NonRemovable }
            } | Sort-Object Name
        )
        Write-Log "Found $($script:Packages.Count) apps."
    } catch {
        Write-Log "Could not list apps: $($_.Exception.Message)"
    }
    $window.Cursor = $null
    Update-View -KeepScroll:$KeepScroll
}

function Set-UiBusy([bool]$b) {
    $gridApps.IsEnabled     = -not $b
    $btnRefresh.IsEnabled   = -not $b
    $btnRemoveSel.IsEnabled = -not $b
    $btnDebloat.IsEnabled   = (-not $b) -and ($script:UserCount -gt 0)
}

# ------------------------------------------------------------------ background worker
$sync = [hashtable]::Synchronized(@{ Window = $window; Log = $txtLog; Bar = $pbar })

# Functions available inside the worker runspace
$Prelude = @'
function Log([string]$m) {
    $sync.Msg = $m
    $sync.Window.Dispatcher.Invoke([action]{
        $sync.Log.AppendText(("[{0}] {1}`r`n" -f (Get-Date -Format HH:mm:ss), $sync.Msg))
        $sync.Log.ScrollToEnd()
    })
}
function Prog([int]$v) {
    $sync.Val = $v
    $sync.Window.Dispatcher.Invoke([action]{ $sync.Bar.Value = $sync.Val })
}
function Remove-AppByName([string]$Name) {
    $ok = $true
    foreach ($p in @(Get-AppxPackage -AllUsers -Name $Name -ErrorAction SilentlyContinue)) {
        try { Remove-AppxPackage -Package $p.PackageFullName -AllUsers -ErrorAction Stop | Out-Null }
        catch {
            try { Remove-AppxPackage -Package $p.PackageFullName -ErrorAction Stop | Out-Null }
            catch { $ok = $false; Log "  failed: $($p.PackageFullName) - $($_.Exception.Message)" }
        }
    }
    foreach ($pp in @(Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -eq $Name })) {
        try { Remove-AppxProvisionedPackage -Online -PackageName $pp.PackageName -ErrorAction Stop | Out-Null } catch {}
    }
    return $ok
}
'@

$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(300)
$timer.Add_Tick({
    if (-not $script:Async.Handle.IsCompleted) { return }
    $timer.Stop()
    try { $script:Async.PS.EndInvoke($script:Async.Handle) } catch { Write-Log "Error: $($_.Exception.Message)" }
    foreach ($er in $script:Async.PS.Streams.Error) { Write-Log "Error: $er" }
    $script:Async.PS.Dispose(); $script:Async.RS.Close(); $script:Async.RS.Dispose()
    $script:Busy = $false
    $pbar.Value = 0
    Set-UiBusy $false
    Load-Packages -KeepScroll
})

function Start-Work([scriptblock]$Work, [hashtable]$Job) {
    if ($script:Busy) { return }
    $script:Busy = $true
    Set-UiBusy $true
    $sync.Job = $Job
    $rs = [runspacefactory]::CreateRunspace()
    $rs.ApartmentState = 'STA'
    $rs.ThreadOptions  = 'ReuseThread'
    $rs.Open()
    $rs.SessionStateProxy.SetVariable('sync', $sync)
    $ps = [powershell]::Create()
    $ps.Runspace = $rs
    [void]$ps.AddScript($Prelude + "`n" + $Work.ToString())
    $script:Async = @{ PS = $ps; RS = $rs; Handle = $ps.BeginInvoke() }
    $timer.Start()
}

# ------------------------------------------------------------------ actions
function Uninstall-Apps([string[]]$Names) {
    if (-not $Names -or $Names.Count -eq 0) { return }
    $msg = if ($Names.Count -eq 1) { "Uninstall $($Names[0]) for all users?" } else { "Uninstall $($Names.Count) selected apps for all users?" }
    if ([System.Windows.MessageBox]::Show($window, $msg, $AppTitle, 'YesNo', 'Question') -ne 'Yes') { return }
    Start-Work -Job @{ Names = $Names } -Work {
        $j = $sync.Job
        $total = $j.Names.Count; $i = 0; $fail = 0
        foreach ($n in $j.Names) {
            $i++
            Log "Uninstalling $n"
            if (-not (Remove-AppByName $n)) { $fail++ }
            Prog ([int](100 * $i / $total))
        }
        Log "Done. $($total - $fail) removed, $fail failed."
    }
}

function Add-Keep {
    foreach ($e in ($txtKeep.Text -split '[,;\r\n]+')) {
        $e = $e.Trim()
        if ($e -and -not ($script:KeepList -contains $e)) { $script:KeepList.Add($e) }
    }
    $txtKeep.Clear()
    Save-KeepList
    Update-View -KeepScroll
}

function Toggle-Keep([string]$Name, [string]$Status) {
    if ($Status -eq 'User') {
        if (-not ($script:KeepList -contains $Name)) { $script:KeepList.Add($Name) }
    } else {
        $m = @(Get-KeepMatches $Name)
        if ($m.Count -eq 0) { return }
        if (-not ($m.Count -eq 1 -and $m[0] -eq $Name)) {
            $ans = [System.Windows.MessageBox]::Show($window, "$Name is protected by these exclusions: $($m -join ', ')`n`nRemove them?", $AppTitle, 'YesNo', 'Question')
            if ($ans -ne 'Yes') { return }
        }
        foreach ($e in $m) { [void]$script:KeepList.Remove($e) }
    }
    Save-KeepList
    Update-View -KeepScroll
}

# ------------------------------------------------------------------ events
$btnRefresh.Add_Click({ Load-Packages -KeepScroll })
$txtSearch.Add_TextChanged({ Update-View })
foreach ($rb in $fAll, $fXbox) {
    $rb.Add_Checked({ param($s, $e) $script:Filter = [string]$s.Tag; Update-View })
}

$btnKeepAdd.Add_Click({ Add-Keep })
$txtKeep.Add_KeyDown({ param($s, $e) if ($e.Key -eq 'Return') { Add-Keep; $e.Handled = $true } })

$lstKeep.AddHandler([System.Windows.Controls.Primitives.ButtonBase]::ClickEvent, [System.Windows.RoutedEventHandler]{
    param($s, $e)
    $b = $e.OriginalSource
    if ($b -is [System.Windows.Controls.Button] -and $b.Tag) {
        [void]$script:KeepList.Remove([string]$b.Tag)
        Save-KeepList
        Update-View -KeepScroll
    }
})

$gridApps.AddHandler([System.Windows.Controls.Primitives.ButtonBase]::ClickEvent, [System.Windows.RoutedEventHandler]{
    param($s, $e)
    $b = $e.OriginalSource
    if ($b -is [System.Windows.Controls.Button] -and $b.DataContext -and $b.Tag) {
        $item = $b.DataContext
        if ($b.Tag -eq 'rm') { Uninstall-Apps @($item.Name) }
        elseif ($b.Tag -eq 'keep' -and $item.CanKeep) { Toggle-Keep $item.Name $item.Status }
    }
})

$btnRemoveSel.Add_Click({
    $names = @($gridApps.SelectedItems | ForEach-Object { $_.Name })
    if ($names.Count -eq 0) {
        [void][System.Windows.MessageBox]::Show($window, 'Select one or more apps first (Ctrl/Shift+click).', $AppTitle, 'OK', 'Information')
        return
    }
    Uninstall-Apps $names
})

$btnDebloat.Add_Click({
    $n = $script:UserCount
    if ($n -le 0) { return }

    $restore = [System.Windows.MessageBox]::Show($window,
        "Create a system restore point before running 1-Click Debloat?`n`nThis is recommended.",
        $AppTitle, 'YesNo', 'Question') -eq 'Yes'

    $msg = "1-Click Debloat will remove $n User apps for all users, including provisioned copies.`n`n" +
           "System apps, Xbox apps, protected apps, and your exclusions are skipped.`n`nContinue?"
    if ([System.Windows.MessageBox]::Show($window, $msg, $AppTitle, 'YesNo', 'Warning') -ne 'Yes') { return }

    Start-Work -Job @{ Exclude = (Get-ExcludeRegex); RestorePoint = $restore } -Work {
        $j = $sync.Job
        Log "Starting 1-Click Debloat..."
        if ($j.RestorePoint) {
            try {
                Enable-ComputerRestore -Drive "$env:SystemDrive\" -ErrorAction SilentlyContinue
                Checkpoint-Computer -Description "1-Click Debloat" -RestorePointType MODIFY_SETTINGS -ErrorAction Stop
                Log 'Restore point created.'
            } catch { Log "Restore point skipped: $($_.Exception.Message)" }
        } else {
            Log 'Restore point not created.'
        }
        $names = @(Get-AppxPackage -AllUsers |
                   Where-Object { $_.Name -notmatch $j.Exclude -and -not $_.IsFramework -and -not $_.NonRemovable } |
                   Select-Object -ExpandProperty Name -Unique)
        $prov  = @(Get-AppxProvisionedPackage -Online |
                   Where-Object { $_.DisplayName -notmatch $j.Exclude -and ($names -notcontains $_.DisplayName) })
        $total = $names.Count + $prov.Count
        $i = 0; $fail = 0
        foreach ($n in $names) {
            $i++
            Log "Removing $n"
            if (-not (Remove-AppByName $n)) { $fail++ }
            Prog ([int](100 * $i / [math]::Max($total, 1)))
        }
        foreach ($pp in $prov) {
            $i++
            Log "Removing provisioned $($pp.DisplayName)"
            try { Remove-AppxProvisionedPackage -Online -PackageName $pp.PackageName -ErrorAction Stop | Out-Null }
            catch { $fail++; Log "  failed: $($_.Exception.Message)" }
            Prog ([int](100 * $i / [math]::Max($total, 1)))
        }
        Log "Done. $($total - $fail) removed, $fail failed."
    }
})

$window.Add_ContentRendered({
    if (-not $script:Loaded) { $script:Loaded = $true; Load-Packages }
})

[void]$window.ShowDialog()
