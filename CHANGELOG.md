# Changelog

## [1.0.2] - 2026-12-26

### Added
- **Official Syntex Labs Branding & Credits:** Added Syntex Labs attribution in `manifest.json`, `main.lua`, `PoliceHUD.lua` footer, and `README.md`.

## [1.0.1] - 2026-12-26

### Fixed & Improved
- **Native Watch Dogs 2 Weapons (`WD2_Weapon.*`):** Replaced `WD1_Weapon.*` keys with 100% native Watch Dogs 2 weapons (`DedSecTaser`, `P9mm`, `1911`, `SG590`, `R2000`, `Goblin`, `SMG11`, `DedSecSpecOps`, `ACS12`, `DedSecSniperTaser_DLC3`, `ACE`) so loadouts work natively in both Vanilla WD2 and WD2 Extended.
- **Fixed Criminal Pursuit Vehicle Spawn:** Removed invalid `"Speed_01"` key from `CRIMINAL_VEHICLES`, keeping 100% verified `VehicleArchetype` keys (`Tezcas` / `Bratva`).
- **5 Distinct Rank Uniforms + 4 Rank-Exclusive Tactical Abilities:**
  - Rank 1 (*Cadete SFPD*): `ULC_Police` · 10-11 Traffic Stop, Arrest, Code 3.
  - Rank 2 (*Oficial de Patrulla*): `CorruptCops.Gunman_M_01` · Unlocks **SFPD AI Backup Patrol**.
  - Rank 3 (*Sargento Interceptor*): `CorruptCops.ArmoredGunman_M_01` · Unlocks **Roadblock / Traffic Freeze (40m)** (`roadblock`).
  - Rank 4 (*Detective / FBI*): `BRONZE_PrivateEye` · Unlocks **ctOS Police Scanner (`TagAllEnemies`)** (`scan`).
  - Rank 5 (*Comandante SWAT*): `GOLD_BlackOps` · Unlocks **Full SWAT Operation** (`swat`) + `Police.SWAT.SWAT_Oak` (12 official vehicles total).
- **UI Polish (`PoliceHUD.lua`):** Added `X / Y` item counter badge and vertical scrollbar when scrolling through long menus.

## [1.0.0] - 2026-12-26

### Added
- **Standalone SFPDFR (SFPD First Response) Police Mod** for Watch Dogs 2 (Nomad ScriptHook r185).
- **4 Interactive Police Stations** (SFPD Civic Center HQ, SFPD Downtown Precinct, Oakland PD HQ, SFPD Mission Station) with on-screen `[E]` proximity prompt and 3D GPS routing.
- **5 Progressive SFPD Ranks** (*Cadete → Oficial → Sargento Interceptor → Detective/FBI → Comandante SWAT*) persisted in `ScriptHook/data/sfpd_career.lua` with rank-based uniforms, weapons, and 11 emergency vehicles.
- **5 Live Radio Callout Types** (`10-80`, `10-71`, `10-32`, `10-54`, `10-66`) with Auto-Dispatch, 3D GPS, and pulsing Blue/Red Police Radio HUD.
- **Tactical Actions & Hotkeys:** `[F5]` SFPD Menu, `[E]` Station Interact, `[Y]` Callout, `[N]` Cancel, `[G]` Contextual 10-11 Traffic Stop / Arrest, `[K]` Code 3 Lights & Siren, and AI SFPD Backup Patrols.
- **1-Click Installer (`Install_SFPDFR.bat`)**, pre-release validator (`scripts/validate_sfpdfr.ps1`), and automated GitHub Releases workflow.
