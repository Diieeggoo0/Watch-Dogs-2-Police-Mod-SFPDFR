# SFPDFR — Watch Dogs 2 Police Mod (LSPDFR for Watch Dogs 2) — by Syntex Labs

[![Syntex Labs](https://img.shields.io/badge/Made%20by-Syntex%20Labs-00D98E?style=flat&logo=github&logoColor=white)](https://github.com/Diieeggoo0)
[![Release](https://img.shields.io/github/v/release/Diieeggoo0/Watch-Dogs-2-Police-Mod-SFPDFR?label=Download%20Release&color=00D98E)](https://github.com/Diieeggoo0/Watch-Dogs-2-Police-Mod-SFPDFR/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-Windows%20PC-lightgrey.svg)](#installation)
[![Mode](https://img.shields.io/badge/Mode-Offline%20Single--Player%20Only-green.svg)](#disclaimer)
[![ScriptHook](https://img.shields.io/badge/Requires-Nomad%20ScriptHook%20r185-orange.svg)](#requirements)

**Play as a real San Francisco Police Department (SFPD), FBI, or SWAT officer in Watch Dogs 2!**  
**SFPDFR (SFPD First Response) v1.1.0** is a standalone, open-source **LSPDFR-inspired police mod for Watch Dogs 2 (PC)** built for Nomad ScriptHook r185. Walk up to interactive SFPD & Oakland PD precincts (`[E]`), go on duty, climb a **5-rank police career**, accept or decline **real Dispatch alerts (`[Y]`/`[N]`)**, interact with **legal & illegal NPCs** (MDT ID check, **non-lethal surrender without killing**, cuff/custody, lethal engagement order, tickets, civilian evacuation), request **7 types of AI backup units**, and unlock **12 official emergency vehicles**.

> **Español:** ¿Buscas un **mod de policía para Watch Dogs 2** estilo **LSPDFR**? Lee la [Guía en Español más abajo](#guia-en-espanol).  
> **Compatible with:** Vanilla Watch Dogs 2 (Offline `-eac_launcher`), **WATCH_DOGS 2 Extended (WD2E)**, and **[DedSec Trainer Pro](https://github.com/Diieeggoo0/WD2-Extended-Spanish-Mods)** (uses `F5` / `E` / `Y` / `N` / `G` / `K` — zero keybind conflicts!).

---

## Key Features

- **4 Interactive Police Stations (Precincts):** Approach **SFPD Civic Center HQ**, **SFPD Downtown Precinct**, **Oakland PD Headquarters**, or **SFPD Mission Station** (`< 16m`) and press **`[E]`** on the on-screen prompt to open the Station Duty Menu (or set a 3D GPS route to the nearest precinct).
- **Real On-Duty / Off-Duty Law Enforcement:**
  - Automatically equips your rank's official **uniform**, **service weapons** (including non-lethal **Taser**), and **patrol cruiser**.
  - Sets **SFPD as allies** (`RelationShips["Friend"]` + felony immunity while on duty) and marks **criminal gangs** (Tezcas, Bratva, Auntie Shu Boys, 580s, Sons of Ragnarok, Prime_Eight) as hostiles.
- **Persistent 5-Rank SFPD Career (`ScriptHook/data/sfpd_career.lua`):**
  - Every resolved callout, traffic stop (`10-11`), and arrest awards **SFPD XP**, **Cash**, and **WD2E Good Reputation** (`AddReputationPoints`), automatically promoting you and unlocking higher-tier gear and vehicles!
- **6 Live Dispatch Callout Types + Real Accept/Decline Queue (`[Y]` / `[N]`):**
  - Incoming Dispatch alerts appear on your top HUD with a 25-second response timer — press **`[Y]`** to respond (Code 3 + 3D GPS) or **`[N]`** to decline so another unit takes it.
  - **`[10-80]`** Stolen Vehicle / High-Speed AI Pursuit
  - **`[10-71]`** Gang Assault / Shots Fired
  - **`[10-32]`** Suspicious Vehicle / Contraband Inspection
  - **`[10-54]`** High-Speed Sports Car Fugitive (Code 3)
  - **`[10-15]`** Disturbance / Armed Suspect in Area (Non-Lethal Surrender or Arrest)
  - **`[10-66]`** Officer Needs Assistance / Active Ambush
- **Real Legal & Illegal NPC Interactions & Target Marking:**
  - **MDT ctOS ID Check (`idcheck`):** Inspects any aimed NPC to determine if they are **LEGAL (Civilian)** or **ILEGAL (Wanted/Hostile)**.
  - **Mark / Lock Target (`mark`):** Tags the suspect with 3D GPS and displays a live **Marked Target Pill** on the HUD.
  - **Non-Lethal Surrender (`surrender` / `[G]`):** Disarms, stops fleeing, makes the suspect immune to death, and holds them alive for safe custody — **Cuff & Transport (`cuff`)** awards **+60 XP & +40 Rep**!
  - **Authorize Lethal Fire (`engage`):** Orders all active AI backup/partners to engage and neutralize the marked target.
  - **Legal Citizen Actions:** Issue traffic/civic tickets (`ticket`), release stopped vehicles (`release`), and evacuate bystanders within 25m (`evac`).
- **Multi-Unit Backup Dispatch (7 Units):** Request **SFPD Patrol**, **On-Foot AI Partner** (follows & fires on marked target), **High-Speed Interceptor**, **FBI Tactical SUV**, **Heavy SWAT Van**, **EMS Ambulance**, or **SFFD Firetruck**.
- **Rounded Syntex Labs Police HUD:** Curved obsidian matte UI with bold readable vector typography, pulsing Blue/Red radio bar, Dispatch Queue banner, and Marked Target status pill.

---

## 5 Progressive SFPD Ranks

| Rank | Title | Required XP | Uniform | Patrol Vehicle | Native WD2 Loadout | Signature Rank Ability |
| :-: | :--- | :---: | :--- | :--- | :--- | :--- |
| 1 | **Cadete SFPD** | `0 XP` | SFPD Officer (`ULC_Police`) | `Police.01` | DedSecTaser + P9mm | 10-11 Traffic Stop, Arrest, Code 3 |
| 2 | **Oficial de Patrulla** | `150 XP` | Tactical Officer SFPD | `Police.01.01_Oak` + Van | DedSecTaser + 1911 + SG590 | **SFPD AI Backup Patrol** (`backup`) |
| 3 | **Sargento Interceptor** | `400 XP` | Armored SFPD Sergeant | `Police.02` Interceptor | DedSecTaser + R2000 + Goblin | **Roadblock Traffic Freeze 40m** (`roadblock`) |
| 4 | **Detective / FBI** | `800 XP` | Detective Trenchcoat | `Offroad.05.05_FBI` + Van | DedSecTaser + SMG11 + DedSecSpecOps | **ctOS Police Scanner** (`scan`) |
| 5 | **Comandante SWAT** | `1400 XP` | BlackOps Tactical SWAT | `Police.SWAT` + Boat | DedSecTaser + ACS12 + SniperTaser + ACE | **Full SWAT Operation** (`swat`) |

*(12 official emergency vehicles total — Ambulance and Firetruck are also unlocked from Rank 1!)*

---

## Controls

| Key | Action |
| :--- | :--- |
| **`E`** | Interact at any Police Station (`< 16m`) to open the **SFPD Station Menu** |
| **`F5`** | Open / close the **SFPDFR Radio & Tactical Menu** anywhere |
| **`Y`** | Accept incoming **Dispatch Alert** (or request a new Dispatch callout) |
| **`N`** | Decline incoming Dispatch alert or cancel active callout (`10-22`) |
| **`G`** | Contextual action: **`10-11 Traffic Stop`** (vehicle), **Non-Lethal Surrender** (suspect), or **Cuff/Custody** (surrendered suspect) |
| **`K`** | Toggle **Code 3** (Siren + Emergency Lights + Spotlight) in your patrol car |
| **`F1`** | Console commands: `sfpd`, `duty`, `dispatch`, `call`, `mark`, `idcheck`, `surrender`, `cuff`, `engage`, `ticket`, `release`, `evac`, `backup`, `partner`, `code3`, `station` |

---

## Requirements & Installation

### Requirements
1. **Watch Dogs 2 (PC)** launched in **Offline Single-Player mode** with `-eac_launcher`.
2. **Nomad ScriptHook r185** installed in `WATCH_DOGS2\bin\` (`dinput8.dll` + `ScriptHook\`).

### Quick Install (1-Click)
1. Download the latest ZIP from **[Releases](https://github.com/Diieeggoo0/Watch-Dogs-2-Police-Mod-SFPDFR/releases/latest)**.
2. Extract and run **`Install_SFPDFR.bat`** — it automatically detects Watch Dogs 2 and copies `sfpd-first-response\` into `bin\ScriptHook\data\scripts\sfpd-first-response\`.
3. Launch Watch Dogs 2 offline (`-eac_launcher`). Press **`F5`** anywhere or drive to any Police Station and press **`E`**!

---

## Guía en Español

**SFPDFR (SFPD First Response)** es un **mod independiente de policía para Watch Dogs 2** inspirado en **LSPDFR (GTA V)**:
- **4 Comisarías Interactivas** (*SFPD Civic Center HQ*, *Downtown Precinct*, *Oakland PD HQ* y *Mission Station*): acércate y pulsa **`[E]`** para abrir la Central SFPD, entrar de servicio, cambiar de patrulla o equipar tu armamento reglamentario.
- **5 Rangos Progresivos guardados en disco** (`Cadete → Oficial → Sargento Interceptor → Detective FBI → Comandante SWAT`) con desbloqueo de uniformes, armas y **11 vehículos oficiales**.
- **5 Tipos de Avisos por Radio (`[Y]` o automáticos)** con **GPS 3D**, **Banner de Radio azul/rojo pulsante**, **Control de Tráfico `10-11` (`[G]`)**, **Arrestos (`[G]`)**, **Código 3 (`[K]`)** y **Refuerzos SFPD**.
- **100 % compatible** con **[WATCH_DOGS 2 Extended + DedSec Trainer Pro](https://github.com/Diieeggoo0/WD2-Extended-Spanish-Mods)** sin conflictos de teclas (`F4` Trainer / `F5` SFPDFR).

---

## Credits & Disclaimer
- **Created & maintained by:** **Syntex Labs** ([Diieeggoo0](https://github.com/Diieeggoo0))
- **Companion Mod:** [DedSec Trainer Pro by Syntex Labs](https://github.com/Diieeggoo0/WD2-Extended-Spanish-Mods)
- **Engine:** Nomad ScriptHook r185 for Watch Dogs 2

This is a non-profit community modification designed **strictly for offline single-player** (`-eac_launcher`). It is not affiliated with Ubisoft and redistributes zero copyrighted game files or third-party binaries.
