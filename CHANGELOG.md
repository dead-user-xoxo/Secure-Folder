# Changelog

All notable changes to Secure Folder are listed here. The newest version is at the top.

## v1.0 (first release)
- Turn a folder into an AES-256 encrypted disk image with a password typed twice
- Default image type grows with your files (sparse bundle, hidden file ending)
- Double-click an image to open it with the normal macOS password box, with full read and write
- Optional image types: fixed size `.dmg` (read and write) and compressed read-only `.dmg`, with APFS or HFS+ inside
- Extract an image back into a folder
- Shrink a growing image after deleting files
- Change an image's password
- Open Image from the menu
- Drag and drop a folder onto the window
- Password strength meter and show/hide switch
- Themes: Black, White, Match System
- Free disk space check before every job
- Error pop-up, plus a full error log in a `Logs` folder next to the app (passwords are never logged)
- Checks GitHub for a newer release on launch, shows a small Update button, and replaces itself in place
- Runs on Apple silicon and Intel, macOS 13 or newer
- Styled installer window: drag the app onto Applications
- Safe with unusual folder names (for example names with `:`), deleted folders, and missing images
- Clear macOS permission messages for the Desktop, Documents, Downloads, external drive and network drive folders
