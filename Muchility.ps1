#Requires -Version 5.1
<#
  MUCHILITY - GUI edition
  NO LIABILITY ACCEPTED, PROCEED WITH CAUTION!
  Switch ON  = apply the recommended setting
  Switch OFF = restore the Windows default
#>

# ---------------------------------------------------------------- admin check
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]'Administrator')) {
    try { Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File `"$PSCommandPath`"" -Verb RunAs; exit }
    catch { Add-Type -AssemblyName System.Windows.Forms; [void][Windows.Forms.MessageBox]::Show('Muchility needs administrator rights.', 'Muchility'); exit }
}

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class MuchiNative {
    [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
    [DllImport("user32.dll")]   public static extern bool ShowWindow(IntPtr h, int c);
    [DllImport("dwmapi.dll")]   public static extern int DwmSetWindowAttribute(IntPtr h, int a, ref int v, int s);
}
'@
[void][MuchiNative]::ShowWindow([MuchiNative]::GetConsoleWindow(), 0)

# ---------------------------------------------------------------- icon (local copy next to script wins, else download once)
$iconUrl  = 'https://github.com/Muchi404/muchi-pub/raw/refs/heads/main/muchi.ico'
$iconDir  = Join-Path $env:LOCALAPPDATA 'Muchility'
$iconPath = Join-Path $iconDir 'muchi.ico'
if ($PSScriptRoot -and (Test-Path "$PSScriptRoot\muchi.ico")) { $iconPath = "$PSScriptRoot\muchi.ico" }
elseif (-not (Test-Path $iconPath)) {
    try { New-Item $iconDir -ItemType Directory -Force | Out-Null
          [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
          Invoke-WebRequest $iconUrl -OutFile $iconPath -UseBasicParsing } catch {}
}

# ---------------------------------------------------------------- registry helpers
# Reg entry format:  'path|name|type|ON value|OFF value'   (OFF '-' = delete the value)
function Get-Typed($t, $v) {
    switch ($t) {
        'DWord'  { [int]$v }
        'Binary' { , [byte[]]($v -split ',' | ForEach-Object { [Convert]::ToByte($_, 16) }) }
        default  { [string]$v }
    }
}
function Set-Reg($p, $n, $t, $v) {
    if (-not (Test-Path -LiteralPath $p)) { New-Item -Path $p -Force | Out-Null }
    New-ItemProperty -LiteralPath $p -Name $n -PropertyType $t -Value (Get-Typed $t $v) -Force | Out-Null
}
function Del-Reg($p, $n) { Remove-ItemProperty -LiteralPath $p -Name $n -ErrorAction SilentlyContinue }

# ---------------------------------------------------------------- feature registry
$Features = New-Object System.Collections.ArrayList
function Feat {
    param($Cat, $Name, $Desc, $Kind = 'Toggle', [string[]]$Reg, [scriptblock]$Apply, [scriptblock]$Revert, [scriptblock]$Test,
          $B1 = 'Apply', $B2 = 'Restore', [bool]$All = $true, $Warn, $Min = 0, $Max = 100, $Val = 0, $Unit = '')
    [void]$Features.Add([pscustomobject]@{ Cat=$Cat; Name=$Name; Desc=$Desc; Kind=$Kind; Reg=$Reg; Apply=$Apply; Revert=$Revert; Test=$Test
                                           B1=$B1; B2=$B2; All=$All; Warn=$Warn; Min=$Min; Max=$Max; Val=$Val; Unit=$Unit })
}

$cA='Apps & Software'; $cP='Privacy & Security'; $cU='Windows Update'; $cR='System & Performance'
$cH='User Tweaks'; $cS='Services & Tasks'; $cW='Power'; $cM='Maintenance'
$pol = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows'
$cv  = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion'
$hk  = 'HKCU:\Software\Microsoft\Windows\CurrentVersion'
$mm  = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
$wu  = "$pol\WindowsUpdate"
$pwr = 'HKLM:\SYSTEM\CurrentControlSet\Control\Power'
$usb = 'HKLM:\System\ControlSet001\Control\Power\PowerSettings\2a737441-1930-4402-8d77-b2bebba308a3'
$dhKey = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\Orchestrator\UScheduler_Oobe\DevHomeUpdate'
$olKey = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\Orchestrator\UScheduler_Oobe\OutlookUpdate'
$ns3d1 = "$cv\Explorer\MyComputer\NameSpace\{0DB7E03F-FC29-4DC6-9020-FF41B59E513A}"
$ns3d2 = 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Explorer\MyComputer\NameSpace\{0DB7E03F-FC29-4DC6-9020-FF41B59E513A}'
$nsHome = "$cv\Explorer\Desktop\NameSpace\{f874310e-b6b7-47dc-bc84-b9e6b38f5903}"
$pinStart = 'HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Start'
$pinProv  = 'HKLM:\SOFTWARE\Microsoft\PolicyManager\providers\B5292708-1619-419B-9923-E5D9F3925E71\default\Device\Start'
$pinJson  = '{ "pinnedList": [] }'

# ----- Apps & Software
Feat $cA 'Disable Windows Copilot' 'Turns Copilot off system-wide via policy.' -Reg "$pol\WindowsCopilot|TurnOffWindowsCopilot|DWord|1|-"
Feat $cA 'Disable Cortana' 'Turns Cortana off via Windows Search policy.' -Reg "$pol\Windows Search|AllowCortana|DWord|0|-"
Feat $cA 'Disable Chat auto-install and taskbar icon' 'Stops Teams/Chat from installing itself and hides the icon.' -Reg "$cv\Communications|ConfigureChatAutoInstall|DWord|0|1", "$pol\Windows Chat|ChatIcon|DWord|3|1"
Feat $cA 'Block OneDrive folder backup prompts' 'Stops Windows nagging to back up Desktop/Documents/Pictures to OneDrive.' -Reg 'HKLM:\SOFTWARE\Policies\Microsoft\OneDrive|KFMBlockOptIn|DWord|1|-'
Feat $cA 'Disable "Push To Install"' 'Stops apps being pushed to this PC remotely.' -Reg 'HKLM:\SOFTWARE\Policies\Microsoft\PushToInstall|DisablePushToInstall|DWord|1|-'
Feat $cA 'Disable consumer features and suggested content' 'No auto-installed promo apps, cloud-optimized content or account-state ads.' -Reg "$pol\CloudContent|DisableWindowsConsumerFeatures|DWord|1|-", "$pol\CloudContent|DisableConsumerAccountStateContent|DWord|1|-", "$pol\CloudContent|DisableCloudOptimizedContent|DWord|1|-"
Feat $cA 'Block "manage my device" pop-ups' 'Blocks the "Allow my organization to manage my device" prompt.' -Reg "$pol\WorkplaceJoin|BlockAADWorkplaceJoin|DWord|1|-"
Feat $cA 'Disable Widgets / News and Interests' 'Removes the Widgets feed.' -Reg 'HKLM:\SOFTWARE\Microsoft\PolicyManager\default\NewsAndInterests\AllowNewsAndInterests|value|DWord|0|1'
Feat $cA 'Disable background apps' 'Store apps can no longer run in the background.' -Reg "$pol\AppPrivacy|LetAppsRunInBackground|DWord|2|-"
Feat $cA 'Disable automatic app archiving' 'Stops Windows archiving rarely used Store apps.' -Reg "$pol\Appx|AllowAutomaticAppArchiving|DWord|0|-"
Feat $cA 'Disable Microsoft Store auto-updates' 'Store apps only update when you tell them to.' -Reg 'HKLM:\SOFTWARE\Policies\Microsoft\WindowsStore|AutoDownload|DWord|2|-'
Feat $cA 'Block Dev Home and new Outlook installs' 'Removes the Windows Update orchestrator keys that trigger these installs.' -Apply {
        foreach ($k in $dhKey, $olKey) { Remove-Item -LiteralPath $k -Recurse -Force -ErrorAction SilentlyContinue } } -Revert {
        foreach ($k in $dhKey, $olKey) { New-Item -Path $k -Force | Out-Null } } -Test { -not ((Test-Path -LiteralPath $dhKey) -or (Test-Path -LiteralPath $olKey)) }
Feat $cA 'Disable Windows Recall' 'Disables the Recall optional feature (no restart forced; reboot to finish).' -Apply {
        Disable-WindowsOptionalFeature -Online -FeatureName Recall -NoRestart -ErrorAction SilentlyContinue | Out-Null } -Revert {
        Enable-WindowsOptionalFeature -Online -FeatureName Recall -NoRestart -ErrorAction SilentlyContinue | Out-Null }
Feat $cA 'Install Microsoft Store' 'Re-installs the Store if it is missing (needs internet).' 'Action' -B1 'Install' -All $false -Apply { Install-Store }
Feat $cA 'Uninstall OneDrive' 'Stops and removes OneDrive and its scheduled tasks.' 'Action' -B1 'Uninstall' -All $false -Apply { Remove-OneDrive }

# ----- Privacy & Security
Feat $cP 'Disable activity history' 'No activity feed, no publishing or uploading of user activities.' -Reg "$pol\System|EnableActivityFeed|DWord|0|-", "$pol\System|PublishUserActivities|DWord|0|-", "$pol\System|UploadUserActivities|DWord|0|-"
Feat $cP 'Disable location tracking' 'Denies location access and stops the location service.' -Reg "$cv\CapabilityAccessManager\ConsentStore\location|Value|String|Deny|-", 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Sensor\Overrides\{BFA794E4-F964-4FDB-90F6-51056BFE4B44}|SensorPermissionState|DWord|0|-', 'HKLM:\SYSTEM\CurrentControlSet\Services\lfsvc\Service\Configuration|Status|DWord|0|-'
Feat $cP 'Disable telemetry' 'Sets diagnostic data to the minimum and hides feedback prompts.' -Reg "$cv\Policies\DataCollection|AllowTelemetry|DWord|0|-", "$pol\DataCollection|AllowTelemetry|DWord|0|-", "$pol\DataCollection|DoNotShowFeedbackNotifications|DWord|1|-"
Feat $cP 'Disable advertising ID' 'Apps cannot use your advertising ID.' -Reg "$pol\AdvertisingInfo|DisabledByGroupPolicy|DWord|1|-"
Feat $cP 'Disable Windows Ink Workspace' 'Turns off the Ink Workspace.' -Reg 'HKLM:\SOFTWARE\Policies\Microsoft\WindowsInkWorkspace|AllowWindowsInkWorkspace|DWord|0|-'
Feat $cP 'Block account info access' 'Apps are denied access to your account information.' -Reg "$cv\CapabilityAccessManager\ConsentStore\userAccountInformation|Value|String|Deny|Allow"
Feat $cP 'Disable Maps auto-update' 'Offline maps stop updating in the background.' -Reg 'HKLM:\SYSTEM\Maps|AutoUpdateEnabled|DWord|0|1'
Feat $cP 'Disable Wi-Fi Sense' 'No hotspot reporting or auto-connect to suggested hotspots.' -Reg 'HKLM:\Software\Microsoft\PolicyManager\default\WiFi\AllowWiFiHotSpotReporting|Value|DWord|0|1', 'HKLM:\Software\Microsoft\PolicyManager\default\WiFi\AllowAutoConnectToWiFiSenseHotspots|Value|DWord|0|1'
Feat $cP 'Disable Windows Error Reporting' 'Stops "report problems" uploads.' -Reg "$pol\Windows Error Reporting|Disabled|DWord|1|-"
Feat $cP 'Disable Remote Assistance' 'Blocks inbound Remote Assistance invitations.' -Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance|fAllowToGetHelp|DWord|0|1'
Feat $cP 'Enable Windows Defender' 'Sets the Defender services back to their normal startup types (Tamper Protection may block this).' 'Action' -B1 'Enable' -All $false -Apply { Enable-Defender }

# ----- Windows Update
Feat $cU 'Feature update deferral' 'Delay feature updates by this many days (0 = no deferral policy).' 'Slider' -Min 0 -Max 365 -Val 365 -Unit 'days' -Apply {
        param($v); if ($v -gt 0) { Set-Reg $wu DeferFeatureUpdates DWord 1; Set-Reg $wu DeferFeatureUpdatesPeriodInDays DWord $v } else { Del-Reg $wu DeferFeatureUpdates; Del-Reg $wu DeferFeatureUpdatesPeriodInDays } }
Feat $cU 'Quality update deferral' 'Delay monthly quality updates by this many days (0 = no deferral policy).' 'Slider' -Min 0 -Max 30 -Val 7 -Unit 'days' -Apply {
        param($v); if ($v -gt 0) { Set-Reg $wu DeferQualityUpdates DWord 1; Set-Reg $wu DeferQualityUpdatesPeriodInDays DWord $v } else { Del-Reg $wu DeferQualityUpdates; Del-Reg $wu DeferQualityUpdatesPeriodInDays } }
Feat $cU 'Notify only, never auto-install' 'Windows will not download or install updates by itself.' -Reg "$wu\AU|NoAutoUpdate|DWord|1|-", "$wu\AU|AUOptions|DWord|2|-", "$wu\AU|AutoInstallMinorUpdates|DWord|0|-"
Feat $cU 'Disable Delivery Optimization (P2P)' 'Stops sharing/receiving update data with other PCs.' -Reg "$pol\DeliveryOptimization|DODownloadMode|DWord|0|-"
Feat $cU 'Pin to Windows 10 22H2' 'Locks feature updates to Windows 10 22H2. Only for Windows 10 PCs - excluded from "Apply recommended".' -All $false -Reg "$wu|TargetReleaseVersion|DWord|1|-", "$wu|TargetReleaseVersionInfo|String|22H2|-", "$wu|ProductVersion|String|Windows 10|-"

# ----- System & Performance
Feat $cR 'Gaming performance profile' 'Higher GPU/CPU priority for games and no network throttling.' -Reg "$mm\Tasks\Games|GPU Priority|DWord|8|2", "$mm\Tasks\Games|Priority|DWord|6|2", "$mm\Tasks\Games|Scheduling Category|String|High|Medium", "$mm|NetworkThrottlingIndex|DWord|10|-1"
Feat $cR 'Foreground app priority boost' 'Win32PrioritySeparation = 38 (best performance for programs).' -Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl|Win32PrioritySeparation|DWord|38|2'
Feat $cR 'Hardware-accelerated GPU scheduling' 'Lets the GPU manage its own memory scheduling.' -Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers|HwSchMode|DWord|2|-'
Feat $cR 'Enable long file paths' 'Allows paths longer than 260 characters.' -Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem|LongPathsEnabled|DWord|1|0'
Feat $cR 'Disable Xbox Game DVR (policy)' 'Turns off background game recording system-wide.' -Reg "$pol\GameDVR|AllowGameDVR|DWord|0|-"
Feat $cR 'Disable automatic maintenance' 'Stops scheduled idle maintenance.' -Reg 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Schedule\Maintenance|MaintenanceDisabled|DWord|1|-'
Feat $cR 'Disable Storage Sense' 'Windows will not clean files automatically.' -Reg "$pol\StorageSense|AllowStorageSenseGlobal|DWord|0|-"
Feat $cR 'Disable sign-in after restart' 'Does not reuse your sign-in info to finish setup after updates.' -Reg "$cv\Policies\System|DisableAutomaticRestartSignOn|DWord|1|-"
Feat $cR 'Disable Tablet Mode' 'Never switches to tablet mode; signs in to desktop.' -Reg "$cv\ImmersiveShell|TabletMode|DWord|0|1", "$cv\ImmersiveShell|SignInMode|DWord|1|0"
Feat $cR 'Disable Enhanced Storage TCG activation' 'Blocks TCG security activation on self-encrypting drives.' -Reg "$pol\EnhancedStorageDevices|TCGSecurityActivationDisabled|DWord|1|-"
Feat $cR 'Lock shared internet connection controls' 'Other network users cannot control/disable a shared connection.' -Reg 'HKLM:\System\ControlSet001\Control\Network\SharedAccessConnection|EnableControl|DWord|0|1'
Feat $cR 'Empty Start menu pins' 'Removes all pinned apps from the Start menu.' -Reg ($pinStart + '|ConfigureStartPins|String|' + $pinJson + '|-'), "$pinStart|ConfigureStartPins_ProviderSet|DWord|1|-", "$pinStart|ConfigureStartPins_WinningProvider|String|B5292708-1619-419B-9923-E5D9F3925E71|-", ($pinProv + '|ConfigureStartPins|String|' + $pinJson + '|-'), "$pinProv|ConfigureStartPins_LastWrite|DWord|1|-"
Feat $cR 'Hide 3D Objects and Home in Explorer' 'Removes the 3D Objects folder and the Home entry from File Explorer.' -Apply {
        foreach ($k in $ns3d1, $ns3d2, $nsHome) { Remove-Item -LiteralPath $k -Force -ErrorAction SilentlyContinue } } -Revert {
        foreach ($k in $ns3d1, $ns3d2, $nsHome) { New-Item -Path $k -Force | Out-Null }
        Set-ItemProperty -LiteralPath $nsHome -Name '(default)' -Value 'CLSID_MSGraphHomeFolder' } -Test { -not (Test-Path -LiteralPath $ns3d1) }
Feat $cR 'System responsiveness' 'Share of CPU reserved for background tasks (recommended 10, Windows default 20).' 'Slider' -Min 0 -Max 100 -Val 10 -Unit '%' -Apply { param($v); Set-Reg $mm SystemResponsiveness DWord $v }

# ----- User Tweaks (HKCU)
$xOn='00,00,00,00,00,00,00,00,C0,CC,0C,00,00,00,00,00,80,99,19,00,00,00,00,00,40,66,26,00,00,00,00,00,00,33,33,00,00,00,00,00'
$yOn='00,00,00,00,00,00,00,00,00,00,38,00,00,00,00,00,00,00,70,00,00,00,00,00,00,00,A8,00,00,00,00,00,00,00,E0,00,00,00,00,00'
$xOff='00,00,00,00,00,00,00,00,15,6e,00,00,00,00,00,00,00,40,01,00,00,00,00,00,29,dc,03,00,00,00,00,00,00,00,28,00,00,00,00,00'
$yOff='00,00,00,00,00,00,00,00,fd,11,01,00,00,00,00,00,00,24,04,00,00,00,00,00,00,fc,12,00,00,00,00,00,00,c0,bb,01,00,00,00,00'
$mouse='HKCU:\Control Panel\Mouse'; $mouseD='Registry::HKEY_USERS\.DEFAULT\Control Panel\Mouse'; $acc='HKCU:\Control Panel\Accessibility'
Feat $cH 'Disable mouse acceleration' 'Turns off Enhance Pointer Precision for you and the sign-in screen.' -Reg "$mouse|MouseSpeed|String|0|1", "$mouse|MouseThreshold1|String|0|6", "$mouse|MouseThreshold2|String|0|10", "$mouse|SmoothMouseXCurve|Binary|$xOn|$xOff", "$mouse|SmoothMouseYCurve|Binary|$yOn|$yOff", "$mouseD|MouseSpeed|String|0|1", "$mouseD|MouseThreshold1|String|0|6", "$mouseD|MouseThreshold2|String|0|10"
Feat $cH 'Disable accessibility shortcut prompts' 'No Sticky/Filter/Toggle Keys, Mouse Keys or High Contrast hotkey pop-ups.' -Reg "$acc\StickyKeys|Flags|String|2|510", "$acc\ToggleKeys|Flags|String|34|62", "$acc\Keyboard Response|Flags|String|2|126", "$acc\HighContrast|Flags|String|4194|126", "$acc\MouseKeys|Flags|String|130|62"
Feat $cH 'Disable Narrator hotkey and online services' 'Win+Enter no longer launches Narrator; no online speech services.' -Reg 'HKCU:\Software\Microsoft\Narrator\NoRoam|WinEnterLaunchEnabled|DWord|0|-', 'HKCU:\Software\Microsoft\Narrator\NoRoam|OnlineServicesEnabled|DWord|0|-', "$acc\SlateLaunch|LaunchAT|DWord|0|1"
Feat $cH 'Disable notifications and toasts' 'Turns off toasts, lock screen toasts and notification sounds.' -Reg "$hk\PushNotifications|ToastEnabled|DWord|0|-", "$hk\PushNotifications|LockScreenToastEnabled|DWord|0|-", "$hk\Notifications\Settings|NOC_GLOBAL_SETTING_ALLOW_NOTIFICATION_SOUND|DWord|0|-", "$hk\Notifications\Settings|NOC_GLOBAL_SETTING_ALLOW_TOASTS_ABOVE_LOCK|DWord|0|-", "$hk\Notifications\Settings|NOC_GLOBAL_SETTING_ALLOW_CRITICAL_TOASTS_ABOVE_LOCK|DWord|0|-"
Feat $cH 'Disable Game Bar and controller shortcut' 'Turns off Game Bar capture, keeps Game Mode on.' -Reg 'HKCU:\System\GameConfigStore|GameDVR_Enabled|DWord|0|-', 'HKCU:\Software\Microsoft\GameBar|UseNexusForGameBarEnabled|DWord|0|-', 'HKCU:\Software\Microsoft\GameBar|AutoGameModeEnabled|DWord|1|-'
Feat $cH 'Hide language list from websites' 'Websites cannot read your language list for local content.' -Reg 'HKCU:\Control Panel\International\User Profile|HttpAcceptLanguageOptOut|DWord|1|-'
Feat $cH 'Stop contact harvesting' 'Input personalization no longer harvests contacts.' -Reg 'HKCU:\Software\Microsoft\InputPersonalization\TrainedDataStore|HarvestContacts|DWord|0|1'
Feat $cH 'Decline personalization privacy policy' 'Marks the speech/inking personalization policy as not accepted.' -Reg 'HKCU:\Software\Microsoft\Personalization\Settings|AcceptedPrivacyPolicy|DWord|0|1'
Feat $cH 'Disable input app preload' 'Does not preload the Windows input experience.' -Reg 'HKCU:\Software\Microsoft\input|IsInputAppPreloadEnabled|DWord|0|-'
Feat $cH 'Disable DWM DPI scaling' 'UseDpiScaling = 0 for the desktop window manager.' -Reg 'HKCU:\SOFTWARE\Microsoft\Windows\DWM|UseDpiScaling|DWord|0|-'
$ms = 10; try { $ms = [int](Get-ItemPropertyValue -LiteralPath $mouse -Name MouseSensitivity -ErrorAction Stop) } catch {}
Feat $cH 'Mouse sensitivity' 'Pointer speed (Windows setting 1-20, default 10).' 'Slider' -Min 1 -Max 20 -Val $ms -Apply { param($v); Set-Reg $mouse MouseSensitivity String "$v" }

# ----- Services & Tasks
$svcDisabled = ('AJRouter AppVClient AssignedAccessManagerSvc DiagTrack DialogBlockingService NetTcpPortSharing RemoteAccess RemoteRegistry shpamsvc ssh-agent tzautoupdate uhssvc UevAgentService' -split '\s+')
$svcManual = (@'
ALG AppIDSvc AppMgmt AppReadiness AppXSvc Appinfo AxInstSV BDESVC BITS BTAGService BcastDVRUserService_* Browser CDPSvc CDPUserSvc_* COMSysApp CaptureService_*
CertPropSvc ClipSVC ConsentUxUserSvc_* CscService DcpSvc DevQueryBroker DeviceAssociationBrokerSvc_* DeviceAssociationService DeviceInstall DevicePickerUserSvc_*
DevicesFlowUserSvc_* DisplayEnhancementService DmEnrollmentSvc DoSvc DsSvc DsmSvc EFS EapHost EntAppSvc FDResPub Fax FrameServer FrameServerMonitor GraphicsPerfSvc
HomeGroupListener HomeGroupProvider HvHost IEEtwCollectorService IKEEXT InstallService InventorySvc IpxlatCfgSvc KtmRm LicenseManager LxpSvc MSDTC MSiSCSI MapsBroker
McpManagementService MessagingService_* MicrosoftEdgeElevationService MixedRealityOpenXRSvc MsKeyboardFilter NPSMSvc_* NaturalAuthentication NcaSvc NcbService
NcdAutoSetup Netman NgcCtnrSvc NgcSvc NlaSvc P9RdrService_* PNRPAutoReg PNRPsvc PcaSvc PeerDistSvc PenService_* PerfHost PhoneSvc PimIndexMaintenanceSvc_* PlugPlay
PolicyAgent PrintNotify PrintWorkflowUserSvc_* PushToInstall QWAVE RasAuto RasMan RetailDemo RmSvc RpcLocator SCPolicySvc SCardSvr SDRSVC SEMgrSvc SecurityHealthService
SensorDataService SensorService SensrSvc SessionEnv SharedAccess SharedRealitySvc SmsRouter SstpSvc StateRepository StiSvc StorSvc TabletInputService TapiSrv
TextInputManagementService TieringEngineService TimeBroker TimeBrokerSvc TokenBroker TroubleshootingSvc TrustedInstaller UI0Detect UdkUserSvc_* UmRdpService
UnistoreSvc_* UserDataSvc_* UsoSvc VSS VacSvc W32Time WEPHOSTSVC WFDSConMgrSvc WMPNetworkSvc WManSvc WPDBusEnum WSService WSearch WaaSMedicSvc WalletService
WarpJITSvc WbioSrvc WcsPlugInService WdiServiceHost WdiSystemHost WebClient Wecsvc WerSvc WiaRpc WinHttpAutoProxySvc WinRM WpcMonSvc WpnService WwanSvc XblAuthManager
XblGameSave XboxGipSvc XboxNetApiSvc autotimesvc bthserv camsvc cbdhsvc_* cloudidsvc dcsvc defragsvc diagnosticshub.standardcollector.service diagsvc dmwappushservice
dot3svc edgeupdate edgeupdatem embeddedmode fdPHost fhsvc hidserv icssvc lfsvc lltdsvc lmhosts msiserver netprofm p2pimsvc p2psvc perceptionsimulation pla seclogon
smphost spectrum sppsvc svsvc swprv upnphost vds vm3dservice vmicguestinterface vmicheartbeat vmickvpexchange vmicrdv vmicshutdown vmictimesync vmicvmsession vmicvss
wbengine wcncsvc webthreatdefsvc wercplsupport wisvc wlidsvc wlpasvc wmiApSrv workfolderssvc wuauserv wudfsvc
'@ -split '\s+' | Where-Object { $_ })
$taskList = @(
    'Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser', 'Microsoft\Windows\Application Experience\ProgramDataUpdater',
    'Microsoft\Windows\Autochk\Proxy', 'Microsoft\Windows\Customer Experience Improvement Program\Consolidator',
    'Microsoft\Windows\Customer Experience Improvement Program\UsbCeip', 'Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector',
    'Microsoft\Windows\Feedback\Siuf\DmClient', 'Microsoft\Windows\Feedback\Siuf\DmClientOnScenarioDownload', 'Microsoft\Windows\Windows Error Reporting\QueueReporting',
    'Microsoft\Windows\Application Experience\MareBackup', 'Microsoft\Windows\Application Experience\StartupAppTask',
    'Microsoft\Windows\Application Experience\PcaPatchDbTask', 'Microsoft\Windows\Maps\MapsUpdateTask')

Feat $cS 'Service startup types' 'Recommended: telemetry/remote services Disabled, ~250 others Manual. Restore sets every non-Automatic service to Automatic.' 'Action' -B1 'Recommended' -B2 'Default' `
     -Warn 'Default sets EVERY service that is not Automatic to Automatic (including ones Windows ships disabled). Continue?' -Apply { Set-RecServices } -Revert { Set-DefaultServices }
Feat $cS 'Telemetry scheduled tasks' 'Disables / re-enables 13 compatibility, CEIP, feedback, error-reporting and maps tasks.' 'Action' -B1 'Disable' -B2 'Enable' -Apply { Set-Tasks $true } -Revert { Set-Tasks $false }

# ----- Power
Feat $cW 'Ultimate Performance plan' 'Creates and activates Ultimate Performance, zeroes all sleep/disk/display/USB/PCIe power-saving, then deletes the other plans.' 'Action' -B1 'Apply' -B2 'Default' `
     -Warn 'This restores the default Windows power plans (your custom plans are lost). Continue?' -Apply { Set-UltimatePlan } -Revert { powercfg -restoredefaultschemes | Out-Null }
Feat $cW 'Disable hibernate' 'Turns hibernation off and frees hiberfil.sys.' -Reg "$pwr|HibernateEnabled|DWord|0|1", "$pwr|HibernateEnabledDefault|DWord|0|1" -Apply { powercfg /hibernate off | Out-Null } -Revert { powercfg /hibernate on | Out-Null }
Feat $cW 'Disable Fast Startup' 'Full shutdowns instead of hybrid boot.' -Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power|HiberbootEnabled|DWord|0|1'
Feat $cW 'Unpark CPU cores' 'Sets the core-parking maximum so all cores stay available.' -Reg 'HKLM:\SYSTEM\ControlSet001\Control\Power\PowerSettings\54533251-82be-4824-96c1-47b60b740d00\0cc5b647-c1df-4637-891a-dec35c318583|ValueMax|DWord|0|100'
Feat $cW 'Disable power throttling' 'Background apps are no longer throttled.' -Reg "$pwr\PowerThrottling|PowerThrottlingOff|DWord|1|-"
Feat $cW 'Hide Lock and Sleep from the power menu' 'Removes the Lock and Sleep entries.' -Reg "$cv\Explorer\FlyoutMenuSettings|ShowLockOption|DWord|0|1", "$cv\Explorer\FlyoutMenuSettings|ShowSleepOption|DWord|0|1"
Feat $cW 'Show hidden USB power options' 'Unhides USB hub suspend timeout and USB 3 link power management.' -Reg "$usb\0853a681-27c8-4100-a2fd-82013e970683|Attributes|DWord|2|1", "$usb\d4e98f31-5ffe-4ce1-be31-1b38b384c009|Attributes|DWord|2|1"

# ----- Maintenance
Feat $cM 'Create restore point' 'Makes a System Restore point first (System Protection must be on).' 'Action' -B1 'Create' -All $false -Apply {
        Enable-ComputerRestore -Drive "$env:SystemDrive\" -ErrorAction SilentlyContinue
        Checkpoint-Computer -Description 'Muchility restore point' -RestorePointType MODIFY_SETTINGS -ErrorAction Stop }
Feat $cM 'System repair' 'Opens a console running DISM ScanHealth, RestoreHealth, SFC /scannow and chkdsk C: /F /R /X.' 'Action' -B1 'Run' -All $false -Apply {
        Start-Process cmd.exe -ArgumentList '/K dism.exe /Online /Cleanup-Image /ScanHealth && dism.exe /Online /Cleanup-Image /RestoreHealth && sfc.exe /scannow && chkdsk C: /F /R /X' }
Feat $cM 'Clear Temp and Prefetch' 'Empties Windows Temp, your Temp folder and Prefetch, and reports the space freed.' 'Action' -B1 'Clear' -All $false -Apply { Clear-TempFiles }

# ---------------------------------------------------------------- action implementations
function Install-Store {
    try { [void][Net.Dns]::GetHostEntry('www.microsoft.com') } catch { throw 'No internet connection detected.' }
    Start-Process wsreset.exe -ArgumentList '-i' -WindowStyle Hidden
    Log 'Microsoft Store is installing in the background - give it a few minutes.'
}
function Remove-OneDrive {
    Stop-Process -Name OneDrive -Force -ErrorAction SilentlyContinue
    foreach ($s in "$env:SystemRoot\SysWOW64\OneDriveSetup.exe", "$env:SystemRoot\System32\OneDriveSetup.exe") {
        if (Test-Path $s) { Start-Process $s -ArgumentList '/uninstall' -WindowStyle Hidden -Wait -ErrorAction SilentlyContinue }
    }
    Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $_.TaskName -match 'OneDrive' } | Unregister-ScheduledTask -Confirm:$false -ErrorAction SilentlyContinue
    Remove-ItemProperty -LiteralPath 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run' -Name OneDriveSetup -ErrorAction SilentlyContinue
    foreach ($f in 'C:\Users\Default\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\OneDrive.lnk', "$env:SystemRoot\System32\OneDriveSetup.exe", "$env:SystemRoot\SysWOW64\OneDriveSetup.exe") {
        Remove-Item $f -Force -ErrorAction SilentlyContinue }
}
function Enable-Defender {
    $s = 'HKLM:\SYSTEM\CurrentControlSet\Services'
    foreach ($e in 'Sense|3', 'WdBoot|0', 'WdFilter|0', 'WdNisDrv|3', 'WdNisSvc|3', 'WinDefend|2') {
        $a = $e -split '\|'; Set-ItemProperty -LiteralPath "$s\$($a[0])" -Name Start -Value ([int]$a[1]) -ErrorAction Stop }
}
function Set-RecServices {
    $mode = @{}; Get-CimInstance Win32_Service | ForEach-Object { $mode[$_.Name] = $_.StartMode }
    $n = 0
    foreach ($pair in @(@('Disabled', $svcDisabled), @('Manual', $svcManual))) {
        foreach ($pat in $pair[1]) {
            foreach ($s in @(Get-Service -Name $pat -ErrorAction SilentlyContinue)) {
                if ($mode[$s.Name] -ne $pair[0]) { try { Set-Service -Name $s.Name -StartupType $pair[0] -ErrorAction Stop; $n++ } catch {} }
            }
        }
        Pump
    }
    Log "$n service startup types changed."
}
function Set-DefaultServices {
    $n = 0
    foreach ($s in @(Get-Service | Where-Object { $_.StartType -ne 'Automatic' })) {
        try { Set-Service -Name $s.Name -StartupType Automatic -ErrorAction Stop; $n++ } catch {}
        if ($n % 10 -eq 0) { Pump }
    }
    Log "$n services set to Automatic."
}
function Set-Tasks([bool]$disable) {
    $flag = if ($disable) { '/Disable' } else { '/Enable' }; $ok = 0
    foreach ($t in $taskList) { schtasks.exe /Change /TN $t $flag 2>&1 | Out-Null; if ($LASTEXITCODE -eq 0) { $ok++ } }
    Log "$ok of $($taskList.Count) tasks updated."
}
function Set-UltimatePlan {
    $g = '99999999-9999-9999-9999-999999999999'
    powercfg /duplicatescheme e9a42b02-d5df-448d-aa00-03f14749eb61 $g 2>&1 | Out-Null
    if (-not ((powercfg /L) -match $g)) { throw 'Ultimate Performance is not available on this edition of Windows - nothing was changed.' }
    powercfg /setactive $g | Out-Null
    foreach ($line in (powercfg /L)) {
        if ($line -match '([0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12})' -and $Matches[1] -ne $g) { powercfg /delete $Matches[1] 2>&1 | Out-Null } }
    $pairs = '0012ee47-9041-4b5d-9b77-535fba8b1442:6738e2c4-e8a5-4a42-b16a-e040e769756e', '0d7dbae2-4294-402a-ba8e-26777e8488cd:309dce9b-bef4-4119-9921-a851fb12f0f4',
             '19cbb8fa-5279-450e-9fac-8a3d5fedd0c1:12bbebe6-58d6-4636-95bb-3217ef867c1a', '238c9fa8-0aad-41ed-83f4-97be242c8f20:29f6c1db-86da-48c5-9fdb-f2b67b1f44da',
             '238c9fa8-0aad-41ed-83f4-97be242c8f20:94ac6d29-73ce-41a6-809f-6363ba21b47e', '238c9fa8-0aad-41ed-83f4-97be242c8f20:9d7815a6-7ee4-497e-8888-515a05f02364',
             '238c9fa8-0aad-41ed-83f4-97be242c8f20:bd3b718a-0680-4d9d-8ab2-e1d2b4ac806d', '2a737441-1930-4402-8d77-b2bebba308a3:0853a681-27c8-4100-a2fd-82013e970683',
             '2a737441-1930-4402-8d77-b2bebba308a3:48e6b7a6-50f5-4782-a5d4-53bb8f07e226', '2a737441-1930-4402-8d77-b2bebba308a3:d4e98f31-5ffe-4ce1-be31-1b38b384c009',
             '501a4d13-42af-4429-9fd1-a8218c268e20:ee12f906-d277-404b-b6da-e5fa1a576df5', '7516b95f-f776-4464-8c53-06167f40cc99:3c0bc021-c8a8-4e07-a973-6b14cbcb2b7e'
    foreach ($p in $pairs) { $a = $p -split ':'; foreach ($m in 'ac', 'dc') { powercfg "/set${m}valueindex" $g $a[0] $a[1] 0 | Out-Null } }
}
function Clear-TempFiles {
    $targets = @(@('Windows Temp', "$env:SystemRoot\Temp"), @('User Temp', [Environment]::GetFolderPath('LocalApplicationData') + '\Temp'), @('Prefetch', "$env:SystemRoot\Prefetch"))
    $sz = { param($p) $b = (Get-ChildItem -LiteralPath $p -Recurse -Force -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum; if ($b) { $b } else { 0 } }
    foreach ($t in $targets) {
        if (-not (Test-Path $t[1])) { continue }
        $before = & $sz $t[1]
        Get-ChildItem -LiteralPath $t[1] -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
        $after = & $sz $t[1]
        Log ("Cleared {0} - freed {1} MB" -f $t[0], [math]::Round(($before - $after) / 1MB, 2)); Pump
    }
}

# ---------------------------------------------------------------- engine
function Test-F($f) {
    try {
        if ($f.Test) { return [bool](& $f.Test) }
        if (-not $f.Reg) { return $false }
        foreach ($e in $f.Reg) {
            $p = $e -split '\|'
            $cur = Get-ItemPropertyValue -LiteralPath $p[0] -Name $p[1] -ErrorAction Stop
            if ((((Get-Typed $p[2] $p[3]) -join ',') -ne ($cur -join ','))) { return $false }
        }
        return $true
    } catch { return $false }
}
function Invoke-F($f, [bool]$on) {
    try {
        foreach ($e in $f.Reg) {
            $p = $e -split '\|'
            if ($on) { Set-Reg $p[0] $p[1] $p[2] $p[3] }
            elseif ($p[4] -eq '-') { Del-Reg $p[0] $p[1] }
            else { Set-Reg $p[0] $p[1] $p[2] $p[4] }
        }
        if ($on -and $f.Apply) { & $f.Apply | Out-Null } elseif (-not $on -and $f.Revert) { & $f.Revert | Out-Null }
        Log ("{0}: {1}" -f $(if ($on) { 'Applied ' } else { 'Restored' }), $f.Name)
        return $true
    } catch { Log "[ERR] $($f.Name): $($_.Exception.Message)"; return $false }
}
function Pump { $w.Dispatcher.Invoke([Action]{}, [Windows.Threading.DispatcherPriority]::Background) }
function Log($m) { $ui.LogBox.AppendText(("[{0:HH:mm:ss}] {1}`r`n" -f (Get-Date), $m)); $ui.LogBox.ScrollToEnd(); Pump }
function Ask($t) { [Windows.MessageBox]::Show($w, $t, 'Muchility', 'YesNo', 'Warning') -eq 'Yes' }
function Run-Ops([scriptblock]$body) {
    if ($script:busy) { Log 'Still working - please wait.'; return $false }
    $script:busy = $true; $ui.Prog.IsIndeterminate = $true; $w.Cursor = [Windows.Input.Cursors]::Wait
    try { & $body | Out-Null } catch { Log "[ERR] $($_.Exception.Message)" }
    finally { $ui.Prog.IsIndeterminate = $false; $w.Cursor = $null; $script:busy = $false }
    return $true
}
function Invoke-Bulk($list, [bool]$on) {
    [void](Run-Ops {
        foreach ($f in $list) {
            if (-not $f.All -or $f.Kind -eq 'Slider') { continue }
            if ($f.Kind -eq 'Action' -and -not $on -and -not $f.Revert) { continue }
            [void](Invoke-F $f $on)
        }
        Log 'Finished - a restart is recommended.'
    })
    Show-Page $script:cur
}

# ---------------------------------------------------------------- UI
$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Muchility" Width="1120" Height="780" MinWidth="920" MinHeight="580" WindowStartupLocation="CenterScreen"
        Background="#13131A" FontFamily="Segoe UI" UseLayoutRounding="True" TextOptions.TextFormattingMode="Display">
<Window.Resources>
  <LinearGradientBrush x:Key="Rainbow" StartPoint="0,0" EndPoint="1,0">
    <GradientStop Color="#FFB6C1" Offset="0"/><GradientStop Color="#FFE2AC" Offset="0.25"/><GradientStop Color="#FAFFAA" Offset="0.45"/>
    <GradientStop Color="#B4FFD0" Offset="0.65"/><GradientStop Color="#ACF4FF" Offset="0.82"/><GradientStop Color="#C0B9FF" Offset="1"/>
  </LinearGradientBrush>
  <Style TargetType="Button">
    <Setter Property="Foreground" Value="#E8E8F2"/><Setter Property="Cursor" Value="Hand"/><Setter Property="FontSize" Value="12.5"/><Setter Property="FocusVisualStyle" Value="{x:Null}"/>
    <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
      <Border x:Name="B" Background="#262636" BorderBrush="#3A3A50" BorderThickness="1" CornerRadius="8" Padding="14,7"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
      <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Background" Value="#34344C"/></Trigger>
      <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.45"/></Trigger></ControlTemplate.Triggers>
    </ControlTemplate></Setter.Value></Setter>
  </Style>
  <Style x:Key="Btn" TargetType="Button">
    <Setter Property="Foreground" Value="#12121A"/><Setter Property="Cursor" Value="Hand"/><Setter Property="FontSize" Value="12.5"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="FocusVisualStyle" Value="{x:Null}"/>
    <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
      <Border x:Name="B" Background="{DynamicResource Rainbow}" CornerRadius="8" Padding="16,7"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
      <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Opacity" Value="0.85"/></Trigger>
      <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.45"/></Trigger></ControlTemplate.Triggers>
    </ControlTemplate></Setter.Value></Setter>
  </Style>
  <Style x:Key="Switch" TargetType="CheckBox">
    <Setter Property="Cursor" Value="Hand"/><Setter Property="FocusVisualStyle" Value="{x:Null}"/>
    <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox">
      <Grid Width="48" Height="26" Background="Transparent">
        <Border x:Name="Tr" CornerRadius="13" Background="#3A3A4D"/>
        <Ellipse x:Name="Th" Width="20" Height="20" Fill="#E8E8F2" HorizontalAlignment="Left" Margin="3,0,0,0"/>
      </Grid>
      <ControlTemplate.Triggers><Trigger Property="IsChecked" Value="True">
        <Setter TargetName="Tr" Property="Background" Value="{DynamicResource Rainbow}"/><Setter TargetName="Th" Property="HorizontalAlignment" Value="Right"/>
        <Setter TargetName="Th" Property="Margin" Value="0,0,3,0"/><Setter TargetName="Th" Property="Fill" Value="#12121A"/></Trigger></ControlTemplate.Triggers>
    </ControlTemplate></Setter.Value></Setter>
  </Style>
  <Style x:Key="Nav" TargetType="RadioButton">
    <Setter Property="Foreground" Value="#A8A8BE"/><Setter Property="FontSize" Value="13.5"/><Setter Property="Cursor" Value="Hand"/><Setter Property="FocusVisualStyle" Value="{x:Null}"/>
    <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
      <Grid Margin="0,1"><Border x:Name="Bd" CornerRadius="8" Padding="16,10" Background="Transparent"><ContentPresenter/></Border>
        <Border x:Name="Bar" Width="3" CornerRadius="2" HorizontalAlignment="Left" Margin="0,9" Background="{DynamicResource Rainbow}" Visibility="Collapsed"/></Grid>
      <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Bd" Property="Background" Value="#1D1D2A"/></Trigger>
      <Trigger Property="IsChecked" Value="True"><Setter TargetName="Bd" Property="Background" Value="#252538"/><Setter TargetName="Bar" Property="Visibility" Value="Visible"/><Setter Property="Foreground" Value="#FFFFFF"/></Trigger></ControlTemplate.Triggers>
    </ControlTemplate></Setter.Value></Setter>
  </Style>
  <Style TargetType="Slider"><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Slider">
    <Grid Height="24" Background="Transparent"><Border Height="4" CornerRadius="2" Background="#3A3A4D" VerticalAlignment="Center"/>
      <Track x:Name="PART_Track">
        <Track.DecreaseRepeatButton><RepeatButton Command="Slider.DecreaseLarge" Opacity="0" Focusable="False"/></Track.DecreaseRepeatButton>
        <Track.Thumb><Thumb Width="16" Height="16" Focusable="False"><Thumb.Template><ControlTemplate TargetType="Thumb"><Ellipse Fill="{DynamicResource Rainbow}"/></ControlTemplate></Thumb.Template></Thumb></Track.Thumb>
        <Track.IncreaseRepeatButton><RepeatButton Command="Slider.IncreaseLarge" Opacity="0" Focusable="False"/></Track.IncreaseRepeatButton>
      </Track></Grid></ControlTemplate></Setter.Value></Setter></Style>
  <Style TargetType="ScrollBar"><Setter Property="Width" Value="9"/><Setter Property="Background" Value="Transparent"/>
    <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ScrollBar"><Track x:Name="PART_Track" IsDirectionReversed="True">
      <Track.DecreaseRepeatButton><RepeatButton Command="ScrollBar.PageUpCommand" Opacity="0"/></Track.DecreaseRepeatButton>
      <Track.Thumb><Thumb><Thumb.Template><ControlTemplate TargetType="Thumb"><Border CornerRadius="4" Background="#4A4A60" Margin="1"/></ControlTemplate></Thumb.Template></Thumb></Track.Thumb>
      <Track.IncreaseRepeatButton><RepeatButton Command="ScrollBar.PageDownCommand" Opacity="0"/></Track.IncreaseRepeatButton></Track></ControlTemplate></Setter.Value></Setter></Style>
</Window.Resources>
<Grid>
  <Grid.ColumnDefinitions><ColumnDefinition Width="235"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
  <Border Background="#0E0E14">
    <DockPanel Margin="14">
      <StackPanel DockPanel.Dock="Top" Orientation="Horizontal" Margin="6,6,6,24">
        <Image x:Name="Logo" Width="40" Height="40" Margin="0,0,11,0" RenderOptions.BitmapScalingMode="HighQuality"/>
        <StackPanel VerticalAlignment="Center">
          <TextBlock Text="MUCHILITY" FontSize="20" FontWeight="Bold" Foreground="{DynamicResource Rainbow}"/>
          <TextBlock Text="Windows tweak toolkit" FontSize="11" Foreground="#7C7C92"/>
        </StackPanel>
      </StackPanel>
      <TextBlock DockPanel.Dock="Bottom" Text="GUI edition" FontSize="11" Foreground="#555568" Margin="8,0,0,0"/>
      <StackPanel x:Name="Nav"/>
    </DockPanel>
  </Border>
  <Grid Grid.Column="1" Margin="26,20,26,14">
    <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
    <Grid Margin="0,0,0,12">
      <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
      <StackPanel>
        <TextBlock x:Name="Title" FontSize="26" FontWeight="Bold" Foreground="#F4F4FC"/>
        <TextBlock x:Name="Sub" FontSize="12.5" Foreground="#85859C" Margin="0,2,0,0" TextWrapping="Wrap"/>
      </StackPanel>
      <StackPanel x:Name="HeadBtns" Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center"/>
    </Grid>
    <Border Grid.Row="1" Background="#2E1620" BorderBrush="#7A2E40" BorderThickness="1" CornerRadius="8" Padding="12,7" Margin="0,0,0,14">
      <TextBlock Text="NO LIABILITY ACCEPTED, PROCEED WITH CAUTION!" FontWeight="Bold" FontSize="12" Foreground="#FF8A9C"/>
    </Border>
    <ScrollViewer x:Name="Scroll" Grid.Row="2" VerticalScrollBarVisibility="Auto"><StackPanel x:Name="Page" Margin="0,0,12,0"/></ScrollViewer>
    <Border Grid.Row="3" Background="#0E0E14" CornerRadius="10" Margin="0,12,0,0">
      <StackPanel>
        <ProgressBar x:Name="Prog" Height="3" Minimum="0" Maximum="100" BorderThickness="0" Background="#1B1B26" Foreground="{DynamicResource Rainbow}"/>
        <TextBox x:Name="LogBox" Height="120" IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto" Background="Transparent" Foreground="#A8A8C0"
                 BorderThickness="0" FontFamily="Consolas" FontSize="11.5" Padding="12,8"/>
      </StackPanel>
    </Border>
  </Grid>
</Grid>
</Window>
'@
$w = [Windows.Markup.XamlReader]::Parse($xaml)
$ui = @{}; foreach ($n in 'Nav', 'Logo', 'Title', 'Sub', 'HeadBtns', 'Scroll', 'Page', 'Prog', 'LogBox') { $ui[$n] = $w.FindName($n) }
$script:busy = $false; $script:cur = 'Dashboard'

if (Test-Path $iconPath) {
    try {
        $dec = [Windows.Media.Imaging.BitmapDecoder]::Create([Uri]$iconPath, 'None', 'OnLoad')
        $big = $dec.Frames | Sort-Object PixelWidth -Descending | Select-Object -First 1
        $w.Icon = $big; $ui.Logo.Source = $big
    } catch { $ui.Logo.Visibility = 'Collapsed' }
} else { $ui.Logo.Visibility = 'Collapsed' }
$w.Add_SourceInitialized({ $h = (New-Object Windows.Interop.WindowInteropHelper $w).Handle; $v = 1; [void][MuchiNative]::DwmSetWindowAttribute($h, 20, [ref]$v, 4) })

$Pages = [ordered]@{
    'Dashboard'          = 'Apply everything at once, or take a restore point first.'
    $cA = 'Remove the Windows extras you never asked for.'
    $cP = 'Telemetry, tracking and permission switches.'
    $cU = 'Control how and when Windows updates itself.'
    $cR = 'Machine-wide registry tweaks for speed and tidiness.'
    $cH = 'Per-user tweaks: mouse, notifications, accessibility prompts.'
    $cS = 'Service startup types and scheduled tasks.'
    $cW = 'Power plan and power-saving behaviour.'
    $cM = 'Backup, repair and clean-up tools.'
}

function New-Card($title, $desc, $right) {
    $x = '<Border xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Background="#1B1B26" BorderBrush="#26263A" BorderThickness="1" CornerRadius="10" Padding="16,13" Margin="0,0,0,8"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><StackPanel Margin="0,0,18,0" VerticalAlignment="Center"><TextBlock Text="@T" FontSize="14" FontWeight="SemiBold" Foreground="#F0F0FA" TextWrapping="Wrap"/><TextBlock Text="@D" FontSize="12" Foreground="#85859C" TextWrapping="Wrap" Margin="0,3,0,0"/></StackPanel>@R</Grid></Border>'
    $x = $x.Replace('@T', [Security.SecurityElement]::Escape($title)).Replace('@D', [Security.SecurityElement]::Escape($desc)).Replace('@R', $right)
    [Windows.Markup.XamlReader]::Parse($x)
}
function New-Row($f) {
    $b1 = [Security.SecurityElement]::Escape($f.B1); $b2 = [Security.SecurityElement]::Escape($f.B2)
    $right = switch ($f.Kind) {
        'Toggle' { '<CheckBox x:Name="Ctl" Grid.Column="1" Style="{DynamicResource Switch}" VerticalAlignment="Center"/>' }
        'Action' {
            $s = '<StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center">'
            if ($f.Revert) { $s += '<Button x:Name="B2" Margin="0,0,8,0" Content="' + $b2 + '"/>' }
            $s + '<Button x:Name="B1" Style="{DynamicResource Btn}" Content="' + $b1 + '"/></StackPanel>'
        }
        'Slider' { '<StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center"><Slider x:Name="Sl" Width="190" VerticalAlignment="Center" Minimum="' + $f.Min + '" Maximum="' + $f.Max + '" Value="' + $f.Val + '" SmallChange="1" LargeChange="5" IsSnapToTickEnabled="True" TickFrequency="1"/><TextBlock x:Name="Lb" Width="84" Margin="10,0" VerticalAlignment="Center" Foreground="#C8C8DC" TextAlignment="Right"/><Button x:Name="B1" Style="{DynamicResource Btn}" Content="Set"/></StackPanel>' }
    }
    $row = New-Card $f.Name $f.Desc $right
    switch ($f.Kind) {
        'Toggle' {
            $c = $row.FindName('Ctl'); $c.Tag = $f; $c.IsChecked = [bool](Test-F $f)
            $c.Add_Click({ param($s, $e)
                $f2 = $s.Tag; $on = [bool]$s.IsChecked; $script:lastOk = $true
                if (-not (Run-Ops { $script:lastOk = Invoke-F $f2 $on })) { $s.IsChecked = -not $on }
                elseif (-not $script:lastOk) { $s.IsChecked = -not $on } })
        }
        'Action' {
            $a = $row.FindName('B1'); $a.Tag = @{ F = $f; On = $true }
            $a.Add_Click({ param($s, $e) $t = $s.Tag; [void](Run-Ops { [void](Invoke-F $t.F $true) }) })
            if ($f.Revert) {
                $r = $row.FindName('B2'); $r.Tag = $f
                $r.Add_Click({ param($s, $e) $t = $s.Tag; if ($t.Warn -and -not (Ask $t.Warn)) { return }; [void](Run-Ops { [void](Invoke-F $t $false) }) })
            }
        }
        'Slider' {
            $sl = $row.FindName('Sl'); $lb = $row.FindName('Lb'); $lb.Text = "$($f.Val) $($f.Unit)"
            $sl.Tag = @{ Lb = $lb; U = $f.Unit }
            $sl.Add_ValueChanged({ param($s, $e) $s.Tag.Lb.Text = "$([int]$s.Value) $($s.Tag.U)" })
            $a = $row.FindName('B1'); $a.Tag = @{ F = $f; Sl = $sl }
            $a.Add_Click({ param($s, $e) $t = $s.Tag; $v = [int]$t.Sl.Value
                [void](Run-Ops { try { & $t.F.Apply $v; Log "Set: $($t.F.Name) = $v $($t.F.Unit)" } catch { Log "[ERR] $($t.F.Name): $($_.Exception.Message)" } }) })
        }
    }
    $row
}
function Add-HeadBtn($text, $primary, $tag, $handler) {
    $b = New-Object Windows.Controls.Button; $b.Content = $text; $b.Tag = $tag; $b.Margin = New-Object Windows.Thickness(8, 0, 0, 0)
    if ($primary) { $b.Style = $w.FindResource('Btn') }
    $b.Add_Click($handler); [void]$ui.HeadBtns.Children.Add($b)
}
function Show-Page($name) {
    $script:cur = $name; $ui.Page.Children.Clear(); $ui.HeadBtns.Children.Clear()
    $ui.Title.Text = $name; $ui.Sub.Text = $Pages[$name]; $ui.Scroll.ScrollToTop()
    if ($name -eq 'Dashboard') {
        $c = New-Card 'Apply all recommended' "Turns every switch ON (recommended settings), disables telemetry tasks and applies the service/power recommendations. $(@($Features | Where-Object { $_.Kind -eq 'Toggle' }).Count) switches in total." '<Button x:Name="B1" Grid.Column="1" Style="{DynamicResource Btn}" Content="Apply all"/>'
        $c.FindName('B1').Add_Click({ if (Ask 'Apply ALL recommended settings? Consider creating a restore point first.') { Invoke-Bulk @($Features) $true } })
        [void]$ui.Page.Children.Add($c)
        $c = New-Card 'Reset everything to Windows defaults' 'Turns every switch OFF and restores default services, tasks and power plans.' '<Button x:Name="B1" Grid.Column="1" Content="Reset all"/>'
        $c.FindName('B1').Add_Click({ if (Ask 'Reset ALL settings to Windows defaults? This includes setting every non-Automatic service to Automatic.') { Invoke-Bulk @($Features) $false } })
        [void]$ui.Page.Children.Add($c)
        $c = New-Card 'Create a restore point' 'Strongly recommended before applying anything.' '<Button x:Name="B1" Grid.Column="1" Content="Create"/>'
        $c.FindName('B1').Add_Click({ $rp = $Features | Where-Object { $_.Name -eq 'Create restore point' } | Select-Object -First 1; [void](Run-Ops { [void](Invoke-F $rp $true) }) })
        [void]$ui.Page.Children.Add($c)
        return
    }
    $list = @($Features | Where-Object { $_.Cat -eq $name })
    foreach ($f in $list) { [void]$ui.Page.Children.Add((New-Row $f)) }
    if (@($list | Where-Object { $_.All -and $_.Kind -ne 'Slider' }).Count) {
        Add-HeadBtn 'Restore defaults' $false $name { param($s, $e) if (Ask "Restore Windows defaults for everything on this page?") { Invoke-Bulk @($Features | Where-Object { $_.Cat -eq $s.Tag }) $false } }
        Add-HeadBtn 'Apply recommended' $true $name { param($s, $e) Invoke-Bulk @($Features | Where-Object { $_.Cat -eq $s.Tag }) $true }
    }
}

foreach ($p in $Pages.Keys) {
    $rb = New-Object Windows.Controls.RadioButton
    $rb.Content = $p; $rb.GroupName = 'nav'; $rb.Tag = $p; $rb.Style = $w.FindResource('Nav')
    $rb.Add_Checked({ param($s, $e) Show-Page $s.Tag })
    [void]$ui.Nav.Children.Add($rb)
}
Log 'Muchility ready. Switch ON = recommended, OFF = Windows default.'
$ui.Nav.Children[0].IsChecked = $true
[void]$w.ShowDialog()
