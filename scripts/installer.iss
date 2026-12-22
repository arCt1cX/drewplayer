; DrewPlayer installer (Inno Setup 6). Built by scripts\package.ps1, which passes AppVersion, SourceDir and OutputDir.
; Per-user install, no admin rights: same folder and Start menu shortcut as scripts\install.ps1.

#ifndef AppVersion
  #error Run scripts\package.ps1 instead of compiling this file directly
#endif
; overridable so that a test build can live next to the real app
#ifndef AppName
  #define AppName "DrewPlayer"
#endif
#ifndef AppGuid
  #define AppGuid "7D0B5C4E-3A52-4B8E-9C1F-6E2D8A94B713"
#endif

[Setup]
AppId={{{#AppGuid}}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher=arCt1cX
AppPublisherURL=https://github.com/arCt1cX/drewplayer
AppSupportURL=https://github.com/arCt1cX/drewplayer/issues
AppUpdatesURL=https://github.com/arCt1cX/drewplayer/releases/latest
VersionInfoVersion={#AppVersion}
PrivilegesRequired=lowest
DefaultDirName={autopf}\{#AppName}
DisableProgramGroupPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
CloseApplications=yes
RestartApplications=no
OutputDir={#OutputDir}
OutputBaseFilename={#AppName}-{#AppVersion}-setup
SetupIconFile=..\src\DrewPlayer\Assets\drewplayer.ico
UninstallDisplayIcon={app}\DrewPlayer.exe
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern

[Languages]
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "zh"; MessagesFile: "ChineseSimplified.isl"

[CustomMessages]
en.SetDefault=Set DrewPlayer as the default player (opens Windows Settings)
zh.SetDefault=将 DrewPlayer 设为默认播放器（会打开 Windows 设置）
en.DotNetTitle=.NET 8 Desktop Runtime
zh.DotNetTitle=.NET 8 桌面运行时
en.DotNetText=DrewPlayer needs this free Microsoft component. Downloading it from microsoft.com...
zh.DotNetText=DrewPlayer 需要这个免费的 Microsoft 组件。正在从 microsoft.com 下载...
en.DotNetFailed=The .NET 8 Desktop Runtime could not be installed.%n%nInstall DrewPlayer anyway? It will not start until you install the runtime from:%nhttps://dotnet.microsoft.com/download/dotnet/8.0
zh.DotNetFailed=无法安装 .NET 8 桌面运行时。%n%n仍要安装 DrewPlayer 吗？在您从以下网址安装该运行时之前，DrewPlayer 将无法启动：%nhttps://dotnet.microsoft.com/download/dotnet/8.0

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\DrewPlayer.exe"; WorkingDir: "{app}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\DrewPlayer.exe"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
; already registered by a previous version: refresh file icons and associations
Filename: "{app}\DrewPlayer.exe"; Parameters: "--sync-icons"; Check: HasDotNet
Filename: "{app}\DrewPlayer.exe"; Parameters: "--register"; Description: "{cm:SetDefault}"; Flags: postinstall skipifsilent unchecked; Check: HasDotNet
Filename: "{app}\DrewPlayer.exe"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: postinstall nowait skipifsilent; Check: HasDotNet

[UninstallRun]
Filename: "{app}\DrewPlayer.exe"; Parameters: "--unregister-self"; RunOnceId: "Unregister"; Check: HasDotNet

[Code]
var
  DownloadPage: TDownloadWizardPage;

function HasDotNet: Boolean;
var
  Rec: TFindRec;
begin
  Result := FindFirst(ExpandConstant('{commonpf64}\dotnet\shared\Microsoft.WindowsDesktop.App\8.*'), Rec);
  if Result then FindClose(Rec);
end;

procedure InitializeWizard;
begin
  DownloadPage := CreateDownloadPage(CustomMessage('DotNetTitle'), CustomMessage('DotNetText'), nil);
end;

function InstallDotNet: Boolean;
var
  Code: Integer;
begin
  Result := False;
  DownloadPage.Clear;
  DownloadPage.Add('https://aka.ms/dotnet/8.0/windowsdesktop-runtime-win-x64.exe', 'windowsdesktop-runtime.exe', '');
  DownloadPage.Show;
  try
    try
      DownloadPage.Download;
      // Microsoft's own installer: shows its progress and asks for admin rights by itself
      if ShellExec('', ExpandConstant('{tmp}\windowsdesktop-runtime.exe'), '/install /passive /norestart', '',
                   SW_SHOW, ewWaitUntilTerminated, Code) then
        Result := HasDotNet;
    except
      Log('.NET runtime: ' + GetExceptionMessage);
    end;
  finally
    DownloadPage.Hide;
  end;
end;

function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
  if (CurPageID = wpReady) and not HasDotNet then
    if not InstallDotNet then
      Result := SuppressibleMsgBox(CustomMessage('DotNetFailed'), mbError, MB_YESNO, IDYES) = IDYES;
end;
