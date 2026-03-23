# TOOYN — The Only Organiser You Need

A native macOS app that keeps your Downloads folder clean and helps you hunt down and delete files across your system.

## Features

### Organize Downloads
- Automatically sorts files in `~/Downloads` into categorised folders: Photos, Videos, Audio, Documents, Archives, Torrents, Installers, Code, and Other
- Optional **year grouping** — files are placed into subfolders like `Photos/Photos 2025/` based on creation date
- Optional **extension subfolders** for Documents (e.g. `Documents/Documents 2025/PDF/`)
- **Preview mode** — see exactly what will be moved before anything changes
- Safe collision handling — duplicate filenames are automatically renamed

### Find & Delete
- Search for files by extension (`.torrent`, `.pdf`, `.dmg`, etc.) or exact filename
- Scope your search to Downloads, custom folders, or your entire home directory
- Results table with file path, size, and modified date
- **Move to Trash** (default, recoverable) or **Permanent Delete** (with extra confirmation)
- Select/deselect individual files before deleting

### File Categories

| Category   | Extensions                                                  |
|------------|-------------------------------------------------------------|
| Torrents   | torrent                                                     |
| Documents  | pdf, txt, md, rtf, csv, log, doc, docx, xls, xlsx, ppt, pptx, odt, pages, numbers, keynote |
| Photos     | jpg, jpeg, png, gif, heic, webp, tiff, bmp, svg, ico, raw, cr2, nef |
| Videos     | mp4, mov, mkv, avi, m4v, webm, flv, wmv, mpg, mpeg         |
| Audio      | mp3, wav, m4a, flac, aac, ogg, wma, aiff                   |
| Archives   | zip, rar, 7z, tar, gz, bz2, xz, tgz                        |
| Installers | dmg, pkg, app, iso                                          |
| Code       | py, js, ts, html, css, json, yaml, yml, xml, sh, swift, java, c, cpp, h, rb, go, rs, sql, r, lua, pl |
| Other      | Everything else                                             |

## Requirements

- macOS 14.0 (Sonoma) or later
- Apple Silicon (arm64)

## Installation

1. Download `The.Only.Organiser.You.Need.app.zip` from the [latest release](https://github.com/fletcherholt/Tooyn/releases/latest)
2. Unzip and drag the app to your Applications folder (or run it from anywhere)
3. On first launch, macOS may ask you to allow the app — go to System Settings > Privacy & Security and click Open Anyway

## Building from Source

Requires Xcode Command Line Tools.

```bash
cd DownloadOrganizer
swiftc -parse-as-library -target arm64-apple-macosx14.0 \
  -sdk $(xcrun --show-sdk-path) \
  -framework SwiftUI -framework AppKit -framework UniformTypeIdentifiers \
  -o "The Only Organiser You Need.app/Contents/MacOS/DownloadOrganizer" \
  DownloadOrganizer/**/*.swift
```

## License

MIT
