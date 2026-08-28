# no roblox on the go

<p align="center">
  <img src="Resources/icon-preview.png" width="128" alt="no roblox on the go icon">
</p>

A tiny macOS menu-bar app with one job: a switch that blocks **all** Roblox
access (`roblox.com`, `rbxcdn.com`, `rbxinfra.com`, and **every subdomain**)
system-wide. Flip it off to allow Roblox again. It can also block automatically
based on the network you're on, and it keeps working even when the app is closed.

Menu-bar only, native Swift/SwiftUI, open source. No browser extension, no
account, nothing phones home.

---

## Why block Roblox?

Roblox's automated systems flag accounts as **alternate accounts or "ban
evasion" by IP address**, and they get it wrong constantly. On a shared or
public network (school, library, cafe, college, office) you share one IP with
everyone else on it, including anyone who has ever been banned. Players
routinely report being **falsely banned as an "alt"** for nothing more than
logging in on public Wi-Fi, or getting tied to an account they never owned.
Your appeal is reviewed by AI too, and it usually rejects you almost instantly.
You can keep re-appealing for as long as you want, but it's a process you'd
rather never be in.

**no roblox on the go** keeps Roblox blocked on any network you haven't marked
as trusted, so you only connect from home and never get swept into a shared-IP
ban.

<sub>Background reading:
[Roblox dev forum, automatic ban wave / failing appeals](https://devforum.roblox.com/t/automatic-ban-wave-incorrectly-terminating-thousands-of-accounts-ai-handled-appeals-are-consistently-not-working-as-expected/4252249) ·
[Roblox dev forum, false bans](https://devforum.roblox.com/t/issues-in-roblox-moderation-are-causing-false-bans/3986195) ·
[PC Gamer, "humans still surpass machines"](https://www.pcgamer.com/software/ai/humans-still-surpass-machines-roblox-has-been-using-a-machine-learning-voice-chat-moderation-system-for-a-year-but-in-some-cases-you-just-cant-beat-real-people/) ·
[Rolling Stone, the "Schlep" ban](https://www.rollingstone.com/culture/culture-features/roblox-schlep-pedophile-vigilante-lawsuits-1235414218/) ·
[Bark, why parents ban Roblox](https://www.bark.us/blog/why-parents-are-banning-roblox/).
Some specifics (e.g. "thousands of accounts") are community-reported and not
officially confirmed by Roblox.</sub>

---

## Features

- 🛑 **Blocks everything Roblox**: the site, the desktop app, the CDN, and all
  subdomains, with one switch.
- 🔒 **No password after setup.** A one-time-approved background helper does the
  privileged work, so day-to-day toggling never prompts.
- 📶 **Network-aware ("on the go").** Optionally auto-block on any network that
  isn't on your trusted list (e.g. block everywhere except home), or always.
- 📊 **Stats.** See how many connection attempts it has blocked, this session and
  all-time.
- 🧩 **Menu-bar only**, no dock icon. Native, lightweight, and fully open source.
- 🕵️ **Private.** Everything stays on your Mac. Nothing is uploaded, ever.

---

## How it works

macOS lets you route DNS for a specific domain, and all its subdomains, to a
nameserver of your choice via files in `/etc/resolver/`. When blocking is on, a
tiny background helper writes one file per Roblox apex domain:

```
/etc/resolver/roblox.com
    nameserver 127.0.0.1
    port 5335
```

`mDNSResponder` then sends every `*.roblox.com` lookup to a small local responder
that answers `NXDOMAIN` (does-not-exist), so nothing can connect. The Roblox
client can't log in, load assets, or join a game. All non-Roblox traffic is
untouched.

The privileged writes are handled by a signed **helper daemon** registered with
`SMAppService`. You approve it once; after that, toggling (and automatic
network-based blocking) needs no password and keeps running even when the
menu-bar app is closed.

**Network-aware blocking** identifies "which network am I on?" by the **default
gateway's MAC address**, which needs no permissions. (Reading the Wi-Fi SSID
would require Location access, which a background daemon can't get.) You mark
your home network as trusted; anywhere else is treated as untrusted.

---

## Install

1. Download the latest `.dmg` from
   [Releases](https://github.com/jxri/no-roblox-on-the-go/releases).
2. Open it and drag **no roblox on the go** to **Applications**.
3. Launch it. A shield/prohibition icon appears in the menu bar.
4. Click it, flip **Block Roblox**, and **approve the background helper** once in
   the System Settings pane that opens (**Login Items & Extensions**, under
   **Allow in the Background**). After that, no more prompts.

> **Parent tip:** put the child on a **standard (non-admin) macOS account**.
> Approving/removing the helper and changing settings needs an administrator, so
> they can't just switch it off.

---

## Usage

- **Manual:** click the menu-bar icon and toggle **Block Roblox**.
- **Auto-block:** open **Settings → Auto-Block** and choose one:
  - **Manual only.** You control it.
  - **Block on untrusted networks.** Blocked everywhere except networks you've
    marked trusted. On your home network, click **Trust this network**.
  - **Always block.** Blocked on every network, all the time.
- **Stats & reset:** **Settings → Statistics**.

To verify blocking is active (note: `dig`/`nslookup` bypass `/etc/resolver`, so
use the system resolver):

```bash
ping -c1 auth.roblox.com    # should fail to resolve
```

---

## Troubleshooting

**Roblox still loads after I turn blocking on.**
- Your browser may have DNS-over-HTTPS (Secure DNS) turned on, which ignores the
  system resolver. Turn it off in the browser's settings. The Roblox desktop app
  and Safari are always covered.
- Flush the DNS cache: toggle blocking off and on, or run
  `sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder`.
- A VPN can route around it. Disconnect the VPN.
- Note: `dig` and `nslookup` bypass `/etc/resolver`, so they still resolve Roblox
  even when it's blocked. Test with `ping -c1 auth.roblox.com` or a browser.

**"Couldn't communicate with a helper application."**
- The background helper isn't approved yet. Open **System Settings → General →
  Login Items & Extensions** and turn on **no roblox on the go** under **Allow in
  the Background**, then flip the switch again.
- If it started right after updating the app, quit and reopen it (the app reloads
  the helper on launch). As a last resort: `sudo pkill -f NoRobloxHelper`, then
  reopen the app.

**The switch keeps asking for approval, or nothing happens.**
- Make sure the app is in **/Applications** and you launched it from there, not
  from the disk image or the Downloads folder.

**Auto-Block shows "Not connected" or no current network.**
- Give it a second and reopen the pane; the helper reads the gateway on the next
  network change. Some connections (cellular, certain VPNs) have no gateway to
  fingerprint and are treated as untrusted.

**macOS says the app "can't be opened because Apple cannot check it."**
- That appears on an un-notarized build. Right-click the app and choose **Open**,
  or use a notarized release.

**I deleted the app but Roblox is still blocked.**
- Enforcement lives in `/etc/resolver`, which persists on its own. Turn blocking
  off before deleting, or remove it manually:

```bash
sudo rm -f /etc/resolver/roblox.com /etc/resolver/rbxcdn.com \
           /etc/resolver/rbxinfra.com /etc/resolver/rbx.com /etc/resolver/roblox.cn
sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder
```

---

## Build from source

Requires macOS 13+ and the Swift toolchain (Xcode or Command Line Tools).

```bash
git clone https://github.com/jxri/no-roblox-on-the-go.git
cd no-roblox-on-the-go
swift build                 # NoRobloxCore + NoRobloxHelper + the app
scripts/build-app.sh        # assemble + sign dist/no roblox on the go.app
scripts/make-dmg.sh         # package dist/no roblox on the go 1.0.0.dmg
```

`build-app.sh` auto-detects a **Developer ID Application** identity in your
keychain and signs the app and helper with the hardened runtime. The helper
daemon (`SMAppService`) only registers on a properly signed build.

### Notarize (for distribution)

```bash
scripts/build-app.sh
scripts/make-dmg.sh
xcrun notarytool submit "dist/no roblox on the go 1.0.0.dmg" \
    --apple-id you@example.com --team-id TEAMID --password APP_SPECIFIC_PW --wait
xcrun stapler staple "dist/no roblox on the go 1.0.0.dmg"
```

The blocked domain list lives in
[`Sources/NoRobloxCore/RobloxDomains.swift`](Sources/NoRobloxCore/RobloxDomains.swift).
Each apex covers all its subdomains automatically.

---

## Limitations (be honest with yourself)

This is DNS-level blocking. It's effective for the normal case but **not**
unbypassable:

- A browser with **DNS-over-HTTPS / DNS-over-TLS** enabled resolves names itself
  and ignores the system resolver. (The Roblox **desktop app** and Safari use the
  system resolver, so they're still blocked.)
- A **VPN** or manually-changed DNS can route around it.
- Anyone with the **admin password** can turn it off, so don't give the child an
  admin account.
- It only covers this Mac, not phones, tablets, or other computers.

For tamper-proof, per-app filtering you'd need a NetworkExtension content filter
(a signed System Extension with an Apple-gated entitlement), a much heavier
build. This app deliberately stays lightweight.

---

## Privacy

Everything runs locally. Block statistics are stored on your Mac only. The
"network id" is a local fingerprint (your router's MAC) that never leaves the
machine. There is no server, no analytics, no account.

---

## Disclaimer

Not affiliated with, endorsed by, or connected to Roblox Corporation. "Roblox"
is a trademark of Roblox Corporation. This tool simply blocks network access to
Roblox on your own computer.

## License

MIT. See [LICENSE](LICENSE).