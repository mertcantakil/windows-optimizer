# Fresh Windows Setup

A small Windows app for setting up a PC after a clean install. It applies useful settings, removes apps you do not use and installs the programs you choose. The interface is available in English and Turkish.

![Recommended settings](docs/recommended.png)

- Nothing changes until you confirm. The app shows what it will do first.
- The previous value of every setting is backed up, so you can undo settings one by one or all at once.
- Risky settings are on a separate page and explain their effect before you can select them.
- It does not run in the background. The app itself goes online only when you install programs.

## Getting started

You need Windows 10 or 11. Nothing else has to be installed.

1. On this page, choose **Code > Download ZIP**.
2. Right-click the ZIP and choose **Extract All**. Do not run it from inside the ZIP.
3. In the extracted folder, double-click **`Start.cmd`**.

Windows may show a warning because the files came from the internet. All of the code is in this repository, so you can read it before you run it.

Switch between **TR** and **EN** at the bottom left. The app remembers your choice.

## After a clean install

1. Finish Windows Update and restart.
2. Install the graphics and motherboard drivers from the manufacturer's site. There are links on the **Install programs** page.
3. Open `Start.cmd` and choose **Open as administrator**.
4. **Recommended:** tick the restore point box, then choose **Select all > Preview > Apply**.
5. **Optional:** choose what suits you.
6. **Remove apps** and **Install programs:** choose what you want to remove and add.
7. Restart the PC.

You can skip the **Advanced** page. Most people do not need anything on it.

## Settings

### Recommended

| Setting | What it does | Administrator |
|---|---|---|
| High performance power setting | Keeps the processor from slowing down under load. Already set if the Windows power mode is "Best performance". Laptops run out of battery sooner. | No |
| Turn off USB sleep | Stops USB ports used by your mouse, keyboard and headset from going to sleep. Applies to the active power plan. | No |
| Game Mode on | Holds back driver installs and restart notices from Windows Update while you play. | No |
| Turn off mouse acceleration | Turns off "Enhance pointer precision", so the pointer always moves the same distance as your hand. | No |
| Turn off the Sticky Keys shortcut | Stops the window that appears when you press Shift five times. Skip this if you use Sticky Keys. | No |
| Turn off Windows Recall | Blocks the feature that takes and stores screenshots on supported PCs. The Copilot app can be removed on the Remove apps page. | Yes |
| Turn off the Edge sidebar and background activity | Removes the Edge sidebar and stops Edge from preloading or staying open in the background. Edge itself stays installed. | Yes |
| Turn off Windows suggestions | Turns off suggestions in Start and Settings, tip notifications and silent installs of promoted apps. | No |
| Turn off the advertising ID | Turns off the ID apps use to show you targeted ads, along with personalized offers. | No |
| Limit diagnostic data | Windows sends only required diagnostic data. Home and Pro editions cannot turn it off completely. | Yes |
| Turn off activity history | Stops Windows from recording which apps and documents you open. | Yes |
| Turn off web results in Start | Start search shows only apps and files on your PC, without Bing results. | Yes |
| Turn off widgets | Turns off the weather and news panel and its background parts. | Yes |
| Turn off promotions in Start | Turns off app promotions and tips in the Recommended section of Start. | No |
| "End task" on the taskbar | Lets you close a frozen app by right-clicking it on the taskbar. | No |
| Show file extensions | Makes fake files such as "photo.jpg.exe" easier to spot. | No |
| Do not share updates with other PCs | Stops Windows from uploading downloaded updates to other PCs. Updates still arrive as usual. | Yes |

### Optional

| Setting | What it does | Administrator |
|---|---|---|
| Turn off Game Bar recording | Turns off Xbox Game Bar screen recording. Skip this if you use it for clips. NVIDIA and OBS recording are not affected. | No |
| Hardware-accelerated GPU scheduling | Results differ from PC to PC. Undo it if you see stutter. Has no effect if the graphics card does not support it. | Yes |
| Keep Store apps from running in the background | Only affects Microsoft Store apps. Their notifications may be late or missing. | Yes |
| Turn off Fast Startup | Makes the PC shut down fully every time; starting takes a little longer. Helps when driver problems survive a shutdown. | Yes |
| Hide the Task View button | Only removes the button; Windows + Tab still works. | No |
| Hide search on the taskbar | You can still search by pressing the Windows key and typing. | No |
| Align the taskbar to the left | Puts the Start button on the left, as in Windows 10. Windows 11 only. | No |
| Open File Explorer to This PC | File Explorer opens with your drives instead of the Home page. | No |
| Classic right-click menu | Shows every option in Windows 11 without choosing "Show more options" first. | No |
| Dark theme | Switches Windows and supported apps to dark colors. | No |
| Turn off transparency effects | Removes transparency from the taskbar and menus. The gain is very small and mostly helps weak graphics hardware. | No |
| Keep Windows Update from installing drivers | Prevents Windows from replacing your drivers. Make sure every driver is installed before you choose this. | Yes |
| Turn off Ethernet power saving | Can prevent short dropouts on some network cards. Not needed if your connection is stable; it does not lower ping. | Yes |

### Advanced

Each of these opens a warning first and can be selected only after you accept it. All of them need administrator rights.

| Setting | What it does | How it can affect your PC |
|---|---|---|
| Turn off Memory integrity | Can raise performance on some PCs, mostly with older processors. | Windows no longer isolates the checks that keep malicious drivers out of the system core. Malware that gets in can take full control and is harder to detect. Some games with anti-cheat may refuse to start. |
| Turn off virtualization-based security | Turns off the isolated area that Windows uses for its security features. The gain depends on the PC. | Memory integrity and the protection of stored sign-in data stop working with it. Malware can reach passwords and the system core more easily. Some games with anti-cheat may refuse to start. If it is locked in the firmware, this has no effect. |
| Turn off Spectre and Meltdown protection | Can speed up disk-heavy work on old processors. Newer processors gain little or nothing. | Programs, and possibly web pages, may be able to read data from other programs, including passwords. Do not use this on a PC with banking, work or other important accounts. |
| Turn off administrator prompts (UAC) | Programs that need administrator rights start without asking you. | Any program you run, including malware, can take full control of the PC without a prompt. You lose the last warning before a harmful change. |
| Turn off SmartScreen for apps and files | Removes the "Windows protected your PC" warning for unknown downloads. | Windows no longer warns you about unknown or known-harmful programs from the internet. Opening a fake installer by mistake becomes much easier. |
| Turn off automatic Windows updates | Windows installs updates only when you check for them in Settings. | Security fixes no longer arrive on their own, and known holes stay open until you update by hand. Defender updates may also fall behind. |
| Turn off OneDrive | Stops OneDrive from running and syncing. Does not uninstall it or delete files. | Your files are no longer backed up to the cloud. Files that exist only online cannot be opened until you undo this. |
| Turn off search indexing | Stops the background service that indexes your files. | Searching in Start, File Explorer and Outlook becomes slow or incomplete. Start may miss some apps and settings. |
| Turn off SysMain (Superfetch) | Stops the service that preloads apps you use often. Can help if it keeps an old hard disk busy. | Apps may open more slowly. Memory compression can also stop working, which makes PCs with little memory stutter. |
| Turn off printing | Stops the print service. Only for PCs that never print. | Printers disappear and you cannot print from any app. "Print to PDF" stops working too. |

![Warning for an advanced setting](docs/warning.png)

Do not expect a big jump in speed. Most of these settings are about a clean, quiet and predictable Windows.

Some settings are saved as Windows policies. Settings may then say that some options are managed by your organization. That message goes away when you undo them.

## Remove apps

- **Recommended:** Copilot, Bing Search, News, Solitaire, Microsoft 365 (promo app), Feedback Hub, Dev Home, LinkedIn
- **Optional:** Clipchamp, Power Automate, Weather, Microsoft To Do, Outlook (new), Microsoft Teams, Phone Link, Quick Assist, Get Help, Maps, Sticky Notes, Sound Recorder

Only apps that are on your PC are listed. They are removed from your account only, and their data is deleted. **Undo all** does not bring them back; use **Open in Store** at the bottom of the page to reinstall them.

## Install programs

- **Recommended:** Visual C++ (x64), Visual C++ (x86), 7-Zip
- **Optional:** Google Chrome, Brave, Firefox, VLC, Spotify, Discord, Telegram, LibreOffice, Notepad++, Visual Studio Code, PowerToys, OBS Studio, Steam, Epic Games, SteelSeries GG, Logitech G HUB

Programs are installed in a separate window by `winget`, the Windows package manager. Programs you already have are marked as installed.

## System

This page only reads. It shows the processor, graphics card, refresh rate, memory, disk space, Secure Boot, TPM, Memory integrity, Defender and the apps using the most memory.

## Left out on purpose

| Change | Why |
|---|---|
| Turning off Microsoft Defender | Windows protects it against changes by other programs. Getting around that is what malware does. |
| Turning off the firewall | It leaves the PC open to the network and does not make it faster. |
| Removing Edge, WebView, the Store or Xbox components | Other apps and games depend on them. |
| Removing every built-in app at once | Photos, Calculator and other useful apps would go too. |
| Turning off services in bulk | Updates, network, Bluetooth or sound can break in ways that are hard to trace. |

## Backup and undo

Backups are in `%LOCALAPPDATA%\FreshWindowsSetup\backup.json`. The first value is kept, so applying a setting twice does not damage the backup. If you delete this file, the app cannot restore the old values. A setting that was already set before you used the app has no backup, so it has no **Undo** button.

To uninstall, choose **Undo all** in the app, then delete the folder. If you delete the folder first, your settings stay changed.

## Development

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -STA -File tests\Run-Tests.ps1
```

The tests do not change real settings. They use a temporary registry key, a temporary copy of a power plan and fake app packages.

---

Use at your own risk. This project is not affiliated with Microsoft.
