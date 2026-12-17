# FiveM__Bring_Vehicle 🚗💨

**Bring your last vehicle to you with an NPC chauffeur — just type `/bring` in chat.**

A lightweight FiveM client script for GTA V. When you hop out of your car and walk away, type `/bring` and an NPC driver will drive your car back to your location, park it, get out, and walk away.

## ✨ Features

- `/bring` command — summons your last driven vehicle to your location
- NPC chauffeur drives the car to you (with a minimap blip + route)
- Live distance updates while your car is on its way
- The driver parks, gets out, and walks away naturally
- Stuck detection — if the car gets stuck, the driver re-routes
- Clean-up built in: if you get in the car yourself, or the resource stops, everything is removed

## 🎬 See it in action

Watch the script in action — my own video, "self made npc car delivery script":

[![Script | GTA 5 | Self-Made NPC Car Delivery Script](https://img.youtube.com/vi/a5n18_CbtiQ/maxresdefault.jpg)](https://youtu.be/a5n18_CbtiQ?si=SABjDidyb42jp09Z)

## 📦 Installation

1. Download the latest release (`FiveM__Bring_Vehicle-v1.0.0.zip`) or clone this repo.
2. Drop the `FiveM__Bring_Vehicle` folder into your server's `resources` folder.
3. Add this line to your `server.cfg`:
   ```
   ensure FiveM__Bring_Vehicle
   ```
4. Restart your server — done.

## 🎮 Usage

1. Get in any vehicle and drive it (this becomes your "last vehicle").
2. Get out and walk away.
3. In game chat, type:
   ```
   /bring
   ```
4. Your car drives itself back to you. Wait for it to park, then hop in!

> The optional `server.lua` only logs when a player uses `/bring` — it is commented out in `fxmanifest.lua` by default.

## 📂 Files

| File | What it does |
| --- | --- |
| `fxmanifest.lua` | Resource manifest (fx_version `cerulean`, game `gta5`, version `1.0.0`) |
| `client.lua` | The whole `/bring` logic — tracking, driver, driving, arrival |
| `server.lua` | Optional server-side logging for `/bring` |
| `LICENSE` | Proprietary use-only licence |

## 🔒 Safety

Scanned on VirusTotal — **0 of 63 security vendors flagged this file as malicious**:
[View the VirusTotal report](https://www.virustotal.com/gui/file/1de0a4c7b91f86f0db717687e23cd161bacac49ff52c96890e3750b60df1c817)

SHA-256: `1de0a4c7b91f86f0db717687e23cd161bacac49ff52c96890e3750b60df1c817`

## 📜 Licence

Proprietary use-only — see [LICENSE](LICENSE). Free to use, please don't re-share, sell, or claim it as your own.

## 👤 Author

**Celeste** — [@llcheesecakell](https://github.com/llcheesecakell)

- 📸 Instagram: [@ll_cheesecake_ll](https://www.instagram.com/ll_cheesecake_ll)
- 🎬 AI stuff: [@ll__celeste__ll](https://www.instagram.com/ll__celeste__ll)
- ▶️ YouTube: [@ll_cheesecake_ll](https://www.youtube.com/@ll_cheesecake_ll)

---

*Built with AI assistance, finished with a human heart.* 🍓
