<p align="center">
  <img src="website/assets/kept-icon.png" alt="Kept" width="96">
</p>

<h1 align="center">Kept</h1>

<p align="center">
  A local-first capture library for macOS with a built-in MCP server.<br>
  Save screenshots, links, images and notes in one place.
</p>

<p align="center">
  <a href="https://github.com/yc-codes/Kept/releases">Download Kept</a> ·
  <a href="docs/guide.md">Documentation</a>
</p>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="website/assets/library-dark.webp">
  <img src="website/assets/library-light.webp" alt="Kept library on macOS" width="1160">
</picture>

## Features

- Capture any region of your screen and paste it immediately.
- Save images, links and text from the clipboard or Share menu.
- Search saved content, including text inside screenshots.
- Organize your library with favorites, titles and notes.
- Import bookmarks from GitHub Stars, Raindrop.io and RSS feeds.
- Bring saved captures into Claude Code, Codex, Cursor and other MCP clients.

Your library stays on your Mac, and text recognition runs locally.

## Installation

Requires macOS 14 Sonoma or later.

Download the build for your Mac from [Releases](https://github.com/yc-codes/Kept/releases), unzip it, and move Kept to Applications. Release builds are not notarized. If macOS blocks the app, you can build from source.

| Shortcut | Action |
| --- | --- |
| `⌃ ⌥ S` | Capture a region |
| `⌃ ⌥ K` | Open Quick Search |

## Build from source

Requires Xcode Command Line Tools with Swift 6 or later.

```sh
git clone https://github.com/yc-codes/Kept.git
cd Kept
scripts/build-app.sh
open build/Kept.app
```

See the [documentation](docs/guide.md) for setup, integrations and development.

## License

[MIT](LICENSE)
