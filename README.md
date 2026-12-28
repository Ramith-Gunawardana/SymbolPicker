<p align="center">
  <img src="SymbolPicker/Assets.xcassets/AppIcon.appiconset/icon_256.png" width="128" alt="Symbol Picker app icon">
</p>

<h1 align="center">Symbol Picker</h1>

<p align="center">Insert symbols from any font into the app you're typing in, from the Mac menu bar.</p>

<p align="center">
  <a href="#requirements"><img src="https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white" alt="macOS 14 or later"></a>
  <a href="https://developer.apple.com/swiftui/"><img src="https://img.shields.io/badge/Swift-SwiftUI-F05138?logo=swift&logoColor=white" alt="Built with Swift and SwiftUI"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT license"></a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/symbols-dark.png">
    <img src="docs/images/symbols-light.png" width="400" alt="The Symbol Picker panel showing Wingdings symbols, with favourites and recent symbols at the top">
  </picture>
</p>

Symbol Picker works like the Symbol dialog in Microsoft Word, but for your whole Mac. Open the panel, choose a font and click a symbol. It appears at your text cursor in that font.

## Features

- **Every installed font**, showing only the characters each one contains, including Wingdings-style and icon fonts
- **Search** by name (`arrow`), code (`2192`) or by pasting a character
- **Categories** to jump between, or one continuous list
- **Recent symbols and favourites** at the top of the panel
- **A global shortcut**, `⌃⌥S` by default, which you can change
- **Your clipboard is restored** after each symbol is inserted
- **Light, dark or system theme**, adjustable symbol sizes, and an option to open at login

## Screenshots

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/fonts-dark.png">
    <img src="docs/images/fonts-light.png" width="360" alt="The font list, with a preview of each font">
  </picture>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/guide-dark.png">
    <img src="docs/images/guide-light.png" width="360" alt="The setup guide, with illustrated steps">
  </picture>
</p>

## Requirements

- macOS 14 or later
- Xcode, to build the app (the project was made with Xcode 27.3)

Symbol Picker has only been tested on macOS 27.3.

## Install

There is no ready-made download yet, so build it from source:

1. Clone the repository and open the project in Xcode:

   ```sh
   git clone https://github.com/Ramith-Gunawardana/SymbolPicker.git
   cd SymbolPicker
   open SymbolPicker.xcodeproj
   ```

2. Select the **SymbolPicker** target. Under **Signing & Capabilities**, choose your own team. A free Apple Account works.
3. Choose **Product > Archive**, then **Distribute App > Custom > Copy App**.
4. Move `SymbolPicker.app` to your Applications folder and open it.

To update later, run this in the `SymbolPicker` folder, then repeat steps 3 and 4:

```sh
git pull
```

## Set up

Symbol Picker needs your permission to insert symbols into other apps. A guide in the app walks you through this the first time you open it.

**macOS 27.3 or later**

1. Open **System Settings > Privacy & Security > System & App Protection Override**.
2. Click **+** and choose **SymbolPicker**.
3. Click **Choose Apps**, add the apps you type in, and set each one to **Always**.

You don't need **Bypass System Protections**. It gives far more access than Symbol Picker uses.

**Earlier versions**

Open **System Settings > Privacy & Security > Accessibility** and turn on **SymbolPicker**.

## Use

1. Click where you want the symbol in your document.
2. Press `⌃⌥S` or click the menu bar icon.
3. Click a symbol. The panel stays open so you can insert more.

Right-click a symbol to copy it or add it to favourites. Right-click the menu bar icon to quit.

## Good to know

- **Fonts:** apps that accept formatted text can keep the symbol's font. Plain-text apps receive only the character, so symbols from Wingdings-style fonts may look different there.
- **Text size:** the symbol matches the text at your cursor when the app reports its size. Otherwise it uses the size in settings, which is 12 pt by default.
- **Apps you haven't allowed:** the symbol is copied instead, so you can paste it with `⌘V`.

## Privacy

Symbol Picker makes no network connections. Your favourites, recent symbols and settings stay on your Mac.

To insert a symbol, it briefly places it on the clipboard, uses the app's Paste command, then puts your previous clipboard contents back. It also checks the text size at your cursor.

The app doesn't run in the macOS App Sandbox, because the sandbox can block inserting into other apps.

## License

Symbol Picker is available under the [MIT License](LICENSE).
