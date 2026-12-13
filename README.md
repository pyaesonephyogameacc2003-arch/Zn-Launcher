# ZN’s Launcher

**ZN’s Launcher V-6.3Astra** is a portrait-first iOS-style app launcher built on LiveContainer, with bundled SideStore support.

The launcher is being redesigned around one experience: an iOS Home Screen. The Cinematic, Big Picture and other alternate launcher interfaces are no longer selectable.

## Home Screen

- iOS-style portrait app grid, dock, pages, folders and search.
- Custom app icons, display names, wallpapers and page layouts.
- Home Screen widgets in small, medium and large sizes.
- Built-in Photos, Clock, Calendar and Batteries widgets.
- Liquid Glass surfaces on iOS 26 and later, with a material fallback on earlier supported iOS versions.
- Long-press editing, app placement, widget resizing and page management.

## Settings

- Compact, grouped settings without long explanatory paragraphs.
- Background controls include seamless app switching and keep-alive behavior.
- Performance tools include JIT, memory controls, frame generation and storage.
- Certificate and Jitless diagnostics remain available.
- App identity shown to users: **ZN’s Launcher**.
- Product version label: **V-6.3Astra**.

## JIT and memory

JIT preparation uses the existing pairing-record and LocalDevVPN workflow. Runtime behavior and script compatibility depend on the installed iOS version, signing profile and guest app.

Memory capability requests are subject to Apple signing-profile authorization and iOS limits. A successful request does not guarantee a specific memory allocation.

## Build from source

```sh
git clone --recurse-submodules https://github.com/pyaesonephyogameacc2003-arch/Zn-Launcher.git
cd Zn-Launcher
python3 Scripts/fetch-bundled-dependencies.py
xcodebuild -project LiveContainer.xcodeproj -scheme LiveContainer \
  -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO build
```

Use a compatible Xcode 27 installation with the iPhoneOS SDK. The target and internal runtime identifiers remain compatible with the LiveContainer-based project structure. Sign unsigned builds before installing them.

## Credits and permissions

See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and the retained [LiveContainer license](LICENSE) for dependency notices, attribution and redistribution terms. ZN’s Launcher is an independent project and is not affiliated with Apple.