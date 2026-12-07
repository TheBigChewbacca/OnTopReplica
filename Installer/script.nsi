# OnTopReplica installer (NSIS 3)
#
# Build the inputs first (from the repository root):
#   dotnet publish src/OnTopReplica/OnTopReplica.csproj -c Release -r win-x64 -p:SelfContained=true -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -p:EnableCompressionInSingleFile=true -o publish/installer
#   dotnet build src/PostInstaller/PostInstaller.csproj -c Release -o publish/postinstaller
# Then:
#   makensis /DVERSION=3.6.0 Installer/script.nsi
#
# The app is published self-contained, so no .NET runtime needs to be installed.

# INCLUDES
!include MUI2.nsh ;Modern interface
!include LogicLib.nsh
!include x64.nsh

!ifndef VERSION
  !define VERSION "3.6.0"
!endif

# INIT
Name "OnTopReplica"
InstallDir "$LOCALAPPDATA\OnTopReplica"
OutFile "OnTopReplica-${VERSION}-Setup.exe"
RequestExecutionLevel user
Unicode true
ManifestDPIAware true

VIProductVersion "${VERSION}.0"
VIAddVersionKey "ProductName" "OnTopReplica"
VIAddVersionKey "FileDescription" "OnTopReplica installer"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "ProductVersion" "${VERSION}"
VIAddVersionKey "LegalCopyright" "Lorenz Cuno Klopfenstein"

# REFS
!define REG_UNINSTALL "Software\Microsoft\Windows\CurrentVersion\Uninstall\OnTopReplica"
!define START_LINK_DIR "$SMPROGRAMS\OnTopReplica"
!define START_LINK_RUN "$SMPROGRAMS\OnTopReplica\OnTopReplica.lnk"
!define START_LINK_UNINSTALLER "$SMPROGRAMS\OnTopReplica\Uninstall OnTopReplica.lnk"
!define UNINSTALLER_NAME "OnTopReplica-Uninstall.exe"
!define WEBSITE_LINK "https://github.com/LorenzCK/OnTopReplica"
!define APP_USER_MODEL_ID "LorenzCunoKlopfenstein.OnTopReplica.MainForm"

!define PUBLISH_DIR "..\publish\installer"
!define POSTINSTALLER_DIR "..\publish\postinstaller"

# GRAPHICS
!define MUI_ICON "..\OriginalAssets\new-flat-icon.ico"
!define MUI_UNICON "..\OriginalAssets\new-flat-icon.ico"
!define MUI_HEADERIMAGE
!define MUI_HEADERIMAGE_RIGHT
!define MUI_HEADERIMAGE_BITMAP "header.bmp"
!define MUI_HEADERIMAGE_UNBITMAP "header.bmp"

# TEXT AND SETTINGS
!define MUI_PAGE_HEADER_TEXT "OnTopReplica"
!define MUI_FINISHPAGE_RUN "$INSTDIR\OnTopReplica.exe"

;Do not skip to finish automatically
!define MUI_FINISHPAGE_NOAUTOCLOSE
!define MUI_UNFINISHPAGE_NOAUTOCLOSE

# PAGE DEFINITIONS
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH

!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

# LANGUAGES
!insertmacro MUI_LANGUAGE "English"

# INITIALIZATION AND ERROR CHECKING
Function .onInit
  ${IfNot} ${RunningX64}
    MessageBox MB_OK|MB_ICONSTOP "This build of OnTopReplica requires 64-bit Windows 10 or later."
    Abort
  ${EndIf}
FunctionEnd

# CALLBACKS
Function RegisterApplication
	;Register uninstaller into Add/Remove panel (for local user only)
	WriteRegStr HKCU "${REG_UNINSTALL}" "DisplayName" "OnTopReplica"
	WriteRegStr HKCU "${REG_UNINSTALL}" "DisplayIcon" "$\"$INSTDIR\OnTopReplica.exe$\""
	WriteRegStr HKCU "${REG_UNINSTALL}" "Publisher" "Lorenz Cuno Klopfenstein"
	WriteRegStr HKCU "${REG_UNINSTALL}" "DisplayVersion" "${VERSION}"
	WriteRegStr HKCU "${REG_UNINSTALL}" "HelpLink" "${WEBSITE_LINK}"
	WriteRegStr HKCU "${REG_UNINSTALL}" "URLInfoAbout" "${WEBSITE_LINK}"
	WriteRegStr HKCU "${REG_UNINSTALL}" "InstallLocation" "$\"$INSTDIR$\""
	WriteRegStr HKCU "${REG_UNINSTALL}" "InstallSource" "$\"$EXEDIR$\""
	WriteRegDWord HKCU "${REG_UNINSTALL}" "NoModify" 1
	WriteRegDWord HKCU "${REG_UNINSTALL}" "NoRepair" 1
	WriteRegStr HKCU "${REG_UNINSTALL}" "UninstallString" "$\"$INSTDIR\${UNINSTALLER_NAME}$\""
	WriteRegStr HKCU "${REG_UNINSTALL}" "Comments" "Uninstalls OnTopReplica."

	;Start menu links
	SetShellVarContext current
	CreateDirectory "${START_LINK_DIR}"
	CreateShortCut "${START_LINK_RUN}" "$INSTDIR\OnTopReplica.exe"
	CreateShortCut "${START_LINK_UNINSTALLER}" "$INSTDIR\${UNINSTALLER_NAME}"

	;Stamp the shortcut with the app's AppUserModelID (taskbar grouping/pinning)
	ExecWait '"$INSTDIR\PostInstaller.exe" "${START_LINK_RUN}" "${APP_USER_MODEL_ID}"' $0
	DetailPrint "Post installation shortcut fix (returned $0)."
FunctionEnd

Function un.DeregisterApplication
	;Deregister uninstaller from Add/Remove panel
	DeleteRegKey HKCU "${REG_UNINSTALL}"

	;Start menu links
	SetShellVarContext current
	RMDir /r "${START_LINK_DIR}"
FunctionEnd

# INSTALL SECTIONS
Section "!OnTopReplica" OnTopReplica
	SectionIn RO

	SetOutPath $INSTDIR
	SetOverwrite on

	;Remove files left by older (.NET Framework) versions; the new build is a single self-contained exe
	Delete "$INSTDIR\VistaControls.dll"
	Delete "$INSTDIR\WindowsFormsAero.dll"
	Delete "$INSTDIR\OnTopReplica.exe.config"
	Delete "$INSTDIR\PostInstaller.exe.config"
	!macro RemoveOldSatellite LANG
		Delete "$INSTDIR\${LANG}\OnTopReplica.resources.dll"
		RMDir "$INSTDIR\${LANG}"
	!macroend
	!insertmacro RemoveOldSatellite "cs"
	!insertmacro RemoveOldSatellite "da"
	!insertmacro RemoveOldSatellite "de"
	!insertmacro RemoveOldSatellite "es"
	!insertmacro RemoveOldSatellite "it"
	!insertmacro RemoveOldSatellite "pl"

	;Main application (translations are embedded in the single-file exe)
	File "${PUBLISH_DIR}\OnTopReplica.exe"
	File "${PUBLISH_DIR}\OnTopReplica.dll.config"

	;Text
	File "${PUBLISH_DIR}\CREDITS.txt"
	File "${PUBLISH_DIR}\LICENSE.txt"

	;Post installer
	File "${POSTINSTALLER_DIR}\PostInstaller.exe"
	File "${POSTINSTALLER_DIR}\PostInstaller.exe.config"

	;Uninstaller
	WriteUninstaller "$INSTDIR\${UNINSTALLER_NAME}"
	Call RegisterApplication
SectionEnd

Section "Uninstall"
	;Remove whole directory (no data is stored there anyway)
	RMDir /r "$INSTDIR"

	;Remove roaming AppData folder (settings, logs)
	RMDir /r "$APPDATA\OnTopReplica"

	Call un.DeregisterApplication
SectionEnd
