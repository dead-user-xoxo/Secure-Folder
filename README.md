<div align="center">

<img src="Info/AppIcon-1024.png" width="128" alt="Secure Folder icon">

# Secure Folder

**Lock any folder with a password.**

![macOS](https://img.shields.io/badge/macOS-13%2B-black?logo=apple)
![Apple silicon](https://img.shields.io/badge/Apple%20silicon-supported-2ea44f)
![Intel](https://img.shields.io/badge/Intel-supported-0071c5)
![Swift](https://img.shields.io/badge/Swift-SwiftUI-F05138?logo=swift&logoColor=white)
![Encryption](https://img.shields.io/badge/encryption-AES--256-blueviolet)
![License](https://img.shields.io/badge/license-MIT-lightgrey)

</div>

---

Secure Folder turns a folder into an **encrypted disk image**. To open it, double-click it, type your password into the normal macOS password box, and use it like any other drive. You can read, write, add and delete files. The image **grows as you add files**, so you never have to guess a size.

It uses only Apple's own built-in disk image tools (`hdiutil`). Nothing extra is installed, and your files never leave your Mac.

## Features

- **One-click encryption.** Choose a folder (or drag it onto the window), press **Secure**, and type a password twice.
- **Grows with your files.** The default image starts at about 40 MB and expands as needed.
- **Native unlock.** Double-click the image and macOS shows its own password prompt. It also offers to save the password in Keychain.
- **Full read and write.** Once unlocked, it works like a USB drive.
- **Extract.** Turn an image back into a normal folder.
- **Shrink.** Get disk space back after you delete files from a growing image.
- **Change password.** Change an image's password without re-encrypting the files.
- **Password strength meter** and a show/hide password switch.
- **Settings:** AES-256 or AES-128, image type (growing, fixed-size `.dmg`, or compressed read-only `.dmg`), APFS or HFS+, where to save, and an option to move the original folder to the Trash.
- **Themes:** Black, White or Match System.
- **Clear errors.** Every error shows a pop-up and saves a full log file. Passwords are never logged.
- **Universal.** Runs natively on Apple silicon and Intel Macs.
- **Updates in one click.** When a new version is out, a small **Update** button appears. Press it and the app replaces itself and reopens.

## Download

Get the newest version from the [**Releases page**](https://github.com/dead-user-xoxo/Secure-Folder/releases/latest).

| Your Mac | Download |
|---|---|
| Apple silicon (M1, M2, M3, M4 and newer) | `Secure Folder V1 ARM.DMG` |
| Intel | `Secure Folder V1 X86.DMG` |

Not sure which you have? Click the Apple menu › **About This Mac**. "Chip: Apple M…" means Apple silicon; "Processor: Intel" means Intel.

Open the DMG and drag **Secure Folder** onto **Applications**.

### First launch (one time only)
Secure Folder is free and not notarised by Apple, so macOS asks you to confirm it the first time:

1. Open **Secure Folder** from Applications. macOS says it can't verify it. Click **Done** (or **Cancel**).
2. Open **System Settings › Privacy & Security**, scroll down, and click **Open Anyway** next to "Secure Folder".
3. Confirm with your password or Touch ID, then click **Open**.

On macOS 13 or 14 you can also right-click the app, choose **Open**, then click **Open** again.

After that it opens normally, and later updates install without asking again.

## How to use

1. Open **Secure Folder**.
2. Click **Choose Folder…**, or drop a folder onto the window.
3. Click **Secure** and type a password twice.
4. Your encrypted image appears next to the folder.
5. **Double-click** it, type the password, and use it like a normal drive.
6. When you're done, **eject** it in Finder to lock it again.

Extract, Shrink and Change Password are in the **Extract** menu at the top of the screen. All settings are in the **Options** menu and in **Secure Folder › Settings…** (⌘,).

## Security

- AES-256 encryption (default) through Apple's `hdiutil`. This is the same technology macOS uses for encrypted disk images.
- Your password is sent to `hdiutil` privately through standard input. It never appears in command arguments, logs or files.
- If you forget the password, **the files cannot be recovered.** There is no back door.

## Updates

Each time it opens, the app checks this repo's latest release. If a newer version exists, a small **Update to vX.Y** button appears in the top right. Pressing it downloads the right DMG for your Mac, replaces the app in the same place, and reopens it. The old version goes to the Trash. If there's no internet, nothing happens.


---

<div align="center">
Made with SwiftUI · No tracking · No accounts · MIT License

See [CHANGELOG](Info/CHANGELOG.md) · [PRIVACY](Info/PRIVACY.md) · [SECURITY](Info/SECURITY.md) · [CREDITS](Info/CREDITS.md)
</div>
