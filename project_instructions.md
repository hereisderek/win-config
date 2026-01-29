# Windows Configuration Automation Project

## Overview
This project provides a robust, modular, and automated solution for configuring Windows 11 environments based on specific user roles (e.g., Gaming, Android Dev, Backend Dev). It is designed to be executed via a simple PowerShell one-liner on a fresh installation.

## Usage

### One-Liner (Remote)
Designed for fresh installs. It auto-detects your fork's URL from the command itself:
```powershell
Set-ExecutionPolicy Bypass -Scope Process -Force; iex (irm 'https://raw.githubusercontent.com/YOUR_USER/win-config/main/bootstrap.ps1')
```

### Local Execution (Manual Clone)
If you have already cloned the repository:
1. Run `.\setup.ps1` as Administrator.
2. Optionally pass roles: `.\setup.ps1 -Roles common,gaming -Interactive`.

## Architecture

### 1. Configuration (`config.yaml`)
A single YAML file defines:
- **Paths**: Centralized location management (Programs, Workspace, Library, User Data).
- **Roles**: Collections of apps and settings (e.g., `gaming`, `productivity`, `android-dev`).
- **Apps**: List of software to install (Package IDs, override arguments).
- **System Settings**: Registry tweaks, Windows features (WSL, Hyper-V).
- **Preferences**: Global install locations, debloat intensity.

### 2. Entry Point (`bootstrap.ps1`)
Designed for the "one-liner" execution.
- Checks prerequisites (Admin rights, Internet).
- Installs Git/WinGet if missing (bootstrapping the bootstraper).
- Clones the repository to a temporary location.
- Invokes the main orchestrator.

### 3. Orchestrator (`setup.ps1`)
The main script that:
- Loads the `config.yaml`.
- Prompts user for Roles (defaults can be passed via args).
- Resolves dependencies (merges lists from multiple roles).
- Executes installation phases in order:
  1. System Prep (Debloat, Windows Features).
  2. Core Tools (Git, CLI utils).
  3. App Installation.
  4. Configuration (Git creds, Dotfiles).

### 4. Modules (`modules/*.psm1`)
- **AppInstaller**: Wraps `winget`. Handles success validation, retries, and custom install arguments.
- **SystemTweaker**: Contains functions for Registry edits, Service management, and Feature enablement.
- **RoleManager**: Logic to parse YAML and merge role definitions.

## Requirements

### Usability
- **One-Liner**: Must be runnable via `iex (irm ...)` style command.
- **Interactive/Non-Interactive**: Supports CLI flags for unattended runs.
- **Robustness**: Handles restarts (resume after reboot - *future scope*), retries failed network calls.

### Features
- **App Installation**:
  - Support `winget` as primary source.
  - Support custom install locations where possible.
  - Update apps if `update` parameter is present.
- **Roles**:
  - `common`: Base utilities (Browser, Terminal, 7zip).
  - `gaming`: Steam, Epic, GPU drivers, Optimizations.
  - `android-dev`: JDK, Android Studio, ADB, JetBrains Toolbox.
  - `backend-dev`: Docker, WSL2, Node.js, Python, VS Code.
  - `productivity`: Office/LibreOffice, Zoom, Slack.
- **System Configuration**:
  - Unhide files/extensions.
  - Debloat Windows 11 (Remove Candy Crush, specific Appx).
  - Setup WSL2 and Docker.
  - Setup Git Credentials.

## Directory Structure
```
/
├── config.yaml           # User configuration
├── bootstrap.ps1         # One-liner target
├── setup.ps1             # Main logic
├── README.md             # Usage guide
└── modules/
    ├── AppInstaller.psm1
    ├── SystemTweaker.psm1
    └── RoleManager.psm1
```

## Customization Strategy
This project is built to be **Forked**.
1. **Fork the Repo**: Create your own version on GitHub.
2. **Edit `config.yaml`**: Define your own paths, add your favorite apps to `common` or new roles.
3. **Modify Modules**: Extend `SystemTweaker.psm1` for your specific registry hacks.
4. **Run**: Use `bootstrap.ps1` pointing to your fork.

## Supported Custom Paths
- `install_root`: Default target for Winget apps (e.g., D:\Programs).
- `library_root`: For SDKs/JDKs (e.g., D:\Library). Sets `LIB_ROOT` env var.
- `workspace_root`: For code repositories (e.g., D:\Workspace). Sets `WORKSPACE` env var.
- `user_data_root`: Relocates Desktop, Documents, etc. to a separate drive/folder (e.g., D:\Data).
