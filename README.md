# 🛠️ IT Helpdesk Tool

A powerful all-in-one PowerShell utility for IT helpdesk technicians. Run it with a single command — no installation needed.

```powershell
irm https://raw.githubusercontent.com/YOUR_USER/HelpdeskTool/main/HelpdeskTool.ps1 | iex
```

> ⚠️ **Must be run as Administrator** — the script will auto-elevate if needed.

---

## ✨ Features

| # | Tab | What It Does |
|---|-----|-------------|
| 1 | **Antivirus Management** | Detect & uninstall third-party antivirus / security software |
| 2 | **Network Tools** | Flush DNS, full network reset (winsock, IP, DNS) |
| 3 | **Game Management** | Find & uninstall Steam/Epic/GOG/EA games |
| 4 | **Driver Management** | Export all/specific drivers, mass install from backup |
| 5 | **System Info Snapshot** | One-page view: CPU, RAM, disk, network, domain, uptime |
| 6 | **Temp File Cleaner** | Clean Windows temp, browser caches, prefetch, recycle bin |
| 7 | **New PC Setup** | Office shortcuts, Chrome install + defaults, AZ keyboard |
| 8 | **Smart Startup Manager** | List startup items with impact rating & recommendations |
| 9 | **Disk Space Analyzer** | Find largest files, storage by file type, delete bloat |

---

## 🚀 Quick Start

### Option 1: One-Liner (Recommended)
Open **PowerShell as Administrator** and run:
```powershell
irm https://raw.githubusercontent.com/YOUR_USER/HelpdeskTool/main/HelpdeskTool.ps1 | iex
```

### Option 2: Download & Run
```powershell
# Download
Invoke-WebRequest -Uri "https://raw.githubusercontent.com/YOUR_USER/HelpdeskTool/main/HelpdeskTool.ps1" -OutFile "$env:TEMP\HelpdeskTool.ps1"

# Run
Set-ExecutionPolicy Bypass -Scope Process -Force
& "$env:TEMP\HelpdeskTool.ps1"
```

---

## 📸 Screenshot

```
  ╔══════════════════════════════════════════╗
  ║                                          ║
  ║      IT HELPDESK TOOL  v2.0              ║
  ║      github.com/YOUR_USER/HelpdeskTool   ║
  ║                                          ║
  ╚══════════════════════════════════════════╝

  ┌──────────────────────────────────────────┐
  │  MAIN MENU                               │
  └──────────────────────────────────────────┘

     [1] Antivirus Management
     [2] Network Tools
     [3] Game Management
     [4] Driver Management
     [5] System Info Snapshot
     [6] Temp File Cleaner
     [7] New PC Setup
     [8] Smart Startup Manager
     [9] Disk Space Analyzer

     [Q] Quit
```

---

## 🖥️ Requirements

- Windows 10 / 11 / Server 2016+
- PowerShell 5.1 or newer (comes with Windows)
- Administrator privileges

---

## 📝 License

MIT License — free to use, modify, and distribute.

---

## 🙏 Credits

Inspired by the style of [massgravel/Microsoft-Activation-Scripts](https://github.com/massgravel/Microsoft-Activation-Scripts).

Made with ❤️ for IT helpdesk teams.
