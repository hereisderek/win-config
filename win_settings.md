# Windows Settings Reference

This document lists the system settings and tweaks that can be managed via `config.yaml` and the `SystemTweaker` module.

## 1. Global Preferences
These settings are typically defined in the `preferences` block of `config.yaml`.

| Setting | Description | Implementation |
| :--- | :--- | :--- |
| `show_hidden_files` | Shows hidden files and folders in File Explorer. | Registry: `HKCU\...\Explorer\Advanced\Hidden` |
| `show_file_extensions` | Shows file extensions for known file types. | Registry: `HKCU\...\Explorer\Advanced\HideFileExt` |
| `set_dark_mode` | Enables Dark Mode for both Windows System and Applications. | Registry: `Personalize\AppsUseLightTheme` |
| `enable_telemetry` | Disables Windows telemetry and data collection (Planned). | Registry: `DataCollection\AllowTelemetry` |
| `disable_search_web_results` | Removes Bing search results from the Start Menu. | Registry: `Explorer\DisableSearchBoxSuggestions` |

## 2. System Features & Flags
These can be assigned to specific roles or defined globally.

| Flag | Description | Action |
| :--- | :--- | :--- |
| `enable_wsl` | Installs WSL2 and Virtual Machine Platform features. | DISM / Enable-Feature |
| `enable_clipboard_history` | Enables the `Win+V` clipboard history feature. | Registry: `HKCU\Software\Microsoft\Clipboard` |
| `enable_game_mode` | Ensures Windows Game Mode is active for performance. | Registry: `HKCU\Software\Microsoft\GameBar` |
| `disable_mouse_acceleration`| Disables "Enhance pointer precision" for consistent movement. | Registry: `Control Panel\Mouse` |

## 3. Path & Environment Management
Configured in the `paths` block.

| Path Key | Environment Variable | Description |
| :--- | :--- | :--- |
| `install_root` | N/A | Used as the `--location` argument for WinGet installs. |
| `library_root` | `LIB_ROOT` | Target for JDKs, SDKs, and binary tools. |
| `workspace_root` | `WORKSPACE` | Target for git clones and code projects. |
| `user_data_root` | N/A | Base directory for User Shell Folder redirection. |

## 4. Folder Redirection
When `redirect_user_folders: true` is set, the following folders are moved to `user_data_root`:
- Desktop
- Documents
- Downloads
- Pictures
- Music
- Videos

## 5. Debloat Configuration
Located in the `system_settings` block (or `preferences`).
- `debloat_win11`: Boolean flag to trigger removal.
- `remove_preinstalled_apps`: A list of Appx package patterns to remove (e.g., `*CandyCrush*`, `*ZuneVideo*`).
