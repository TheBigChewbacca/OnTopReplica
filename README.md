# OnTopReplica

**A real-time always-on-top “replica” of a window of your choice, for Windows 10 and 11.**

This simple utility application shows a blank always-on-top window by default.
Users can pick any other window of the system to have an always up-to-date clone of the target window shown always-on-top.
Very useful for monitoring background processes, wrangling with complex multi-window games or tools, watching Youtube videos while working, and so on.

**📢 Features:**

* Clone any of your windows and keep it *always-on-top* while working with other windows,
* Select a subregion of the cloned window, which:
  * Can be stored for future use,
  * Can use relative coordinates from the target window’s borders.
* Auto-resizing (fit the original window, half, quarter and fullscreen mode),
* Position lock on any corner of your screen,
* Adjustable opacity,
* “Click forwarding”: allows to interact with the cloned window,
* “Click-through”: makes the replica ignore any mouse interaction (turns **OnTopReplica** into an overlay if set together with partial opacity),
* “Group switch”-mode automatically switches through a group of windows while you use them.

## Requirements

* 64-bit Windows 10 (1809 or later) or Windows 11 (the application makes use of native DWM&nbsp;Thumbnails to create replicas).

Older Windows versions (Vista, 7, 8) are not supported by current .NET; use [v3.5.1](https://github.com/LorenzCK/OnTopReplica/releases/tag/v3.5.1) on those.

## Installation

Get the [latest version](https://github.com/LorenzCK/OnTopReplica/releases) from the releases section. Each release has three downloads:

| File | What it is |
|---|---|
| `OnTopReplica-x.y.z-Setup.exe` | Installer (per-user, no admin rights, Start Menu shortcut). Nothing else to install. |
| `OnTopReplica-x.y.z-win-x64-portable.zip` | A single self-contained `OnTopReplica.exe`. Unzip and run. |
| `OnTopReplica-x.y.z-win-x64-framework-dependent.zip` | Small (~2&nbsp;MB) exe that needs the [.NET&nbsp;10 Desktop Runtime](https://dotnet.microsoft.com/download/dotnet/10.0) installed. |

## Building

Requires the [.NET&nbsp;10 SDK](https://dotnet.microsoft.com/download/dotnet/10.0). Visual Studio, Rider, or the plain command line all work.

```bash
dotnet build src/OnTopReplica.sln -c Release
```

Portable single-file build:

```bash
dotnet publish src/OnTopReplica/OnTopReplica.csproj -c Release -r win-x64 -p:SelfContained=true -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -p:EnableCompressionInSingleFile=true -o publish/installer
```

The project also builds (but doesn't run) on Linux/macOS. GitHub Actions builds every push; pushing a `v*` tag (e.g. `v3.6.0`) publishes a GitHub Release with all three downloads. The installer is built from `Installer/script.nsi` with [NSIS](https://nsis.sourceforge.io/).

## Contributions

…are very welcome. Fork away! 🍽️

Submitting [issues](https://github.com/LorenzCK/OnTopReplica/issues) and other feedback is also appreciated.

### Roadmap

1. ✅&nbsp;Update to the newest [WindowsFormsAero](https://github.com/LorenzCK/WindowsFormsAero) version.
1. ✅&nbsp;Migrate to .NET 4.7.
1. ✅&nbsp;Migrate to .NET 10 (SDK-style projects, GitHub Actions builds and releases).
1. Improve/add **High DPI** support (per-monitor DPI aware, needs polish)!
1. “Stored scenarios” that, just like stored regions, automatically clone a window (based on title or window class criteria), select a region, and set other options. Ideally to be used as Taskbar shortlinks.
1. Move to the Windows Store, via Centennial. 🤞

## License

**OnTopReplica** is licensed under the [MS-RL (Microsoft Reciprocal License)](https://github.com/LorenzCK/OnTopReplica/blob/master/LICENSE).
