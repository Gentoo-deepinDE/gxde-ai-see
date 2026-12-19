# GXDE AI See · 小埃同学 (DTK 6 port)

> **Drag once, and the world lands at your fingertips.**

**GXDE AI See** is the resident AI assistant and drag-and-drop hub of the GXDE
desktop. It turns dragging into a desktop-wide action: drop a payload on the
**Portal** and choose a window, and the content lands in that window's input
field; drop it on the **Content Factory** to tokenize, extract links, translate,
OCR, create a todo or ask the assistant; drop it in the **Staging Area** to keep
it around and drag it out again later.

This tree is a fork of
[GXDE-OS/gxde-ai-see](https://github.com/GXDE-OS/gxde-ai-see) whose UI and
dependencies were ported from GXTK 7 (`GxdeBerneseQt6`/`gxtk7`) and
`dtk2widget` to **DTK 6** (`dtk6widget`, `dtk6gui`, `dtk6declarative`), so it
builds and runs as a native application on the DDE 6.3.x / Deepin desktop stack
used by the `Gentoo-deepinDE` packages.

## Acknowledgements

GXDE AI See and GXDE AI Core were created by the **GXDE OS Team** and are part
of [GXDE](https://github.com/GXDE-OS), a community project that preserves and
modernises the classic **Deepin 15 (DDE 15)** desktop experience as a Qt 6
implementation. Many thanks to the GXDE developers for AI See, AI Core and
their work on the GXDE desktop, and to the Deepin, DTK and KDE/Qt communities
whose libraries and tools make this stack possible. This fork only adapts the
UI layer and packaging for DTK 6 / DDE 6.3; the application design, translations
and AI backend remain the work of the GXDE team.

## What it does

- **Portal** — while dragging files, text or images, a compact Qt Quick panel
  fades in at the bottom-right corner. Dropping on the Portal opens the
  compositor overview on GXDE/Treeland (`org.gxde.Portal`, provided by the
  patched `treeland` in this stack), or lists the open windows in a grid on X11
  and other wlroots compositors. Choose a window and the payload is delivered as
  a real native drop at the pointer position, not via the clipboard.
- **Staging Area** — keep files, text and images; check, pin, reorder, remove
  or drag them out again. Entries are persisted across restarts, cleaned up
  when files disappear, and the list height follows its content up to one third
  of the screen.
- **Content Factory** — type-aware actions for the dragged payload: open,
  tokenize, extract links, translate, read aloud, OCR, extract text/dominant
  colour/description, transcribe audio, create a todo, or ask the assistant.
- **Todo** — an optional always-on-top, draggable todo list that stays out of
  the taskbar.
- **Chat (小埃同学)** — a tray-backed chat window using Qt WebEngine Quick with
  the GXDE AI Core (`gxde-ai-core --acp`) as its backend. It supports accounts
  for OpenAI-compatible, Anthropic and Gemini providers, streaming replies,
  tool approval cards, sub-agents, task boards, memory and Skills management,
  multiple parallel conversations, attachments, history editing/retry/fork and
  file rewind for Code sessions.
- **AI Core** — the companion backend `gxde-ai-core` (a fork of Gemini CLI /
  Hachimi CLI by the GXDE team) provides model calls, provider accounts, ACP
  sessions, tool execution, memory and Skills. It is packaged separately; AI
  See launches `gxde-ai-core --acp --skip-trust`.

## DTK 6 port notes

The upstream application depended on GXTK 7 (`QML` style
`QtQuick.Controls.Gxde`, `GxdeTheme`, `GxdePalette`, `GXDialog`,
`GXMainWindow`, `GXSettingsDialog`, ...), `GxdeBerneseQt6`
(`bernese/window_effects.h`) and `dtk2widget`. This fork replaces them with
components from the DDE 6.3 / DTK 6 stack:

- **QML controls** — every panel imports `org.deepin.dtk 1.0` directly
  (`D.Label`, `D.Button`, `D.TextField`, `D.TextArea`, `D.ComboBox`,
  `D.CheckBox`, `D.ScrollBar`, `D.BusyIndicator`, `D.Menu`, `D.MenuItem`, ...).
  The Qt Quick Controls style falls back to DTK's `Chameleon` style.
- **Dialogs** — `AiAbstractDialog` is built on `D.DialogWindow` (native DTK
  title bar, close button, rounded frame and background blur) and `AiDialog`
  provides the accept/reject/standard-button interface used by the memory,
  Skills, account, history and workspace dialogs. They accept both this tree's
  compact button flags and Qt `DialogButtonBox` standard-button flags.
- **Chat window** — `D.ApplicationWindow` with a `D.TitleBar` header,
  `D.AboutDialog`, `D.DWindow` rounded frame and `D.Menu` title-bar menu. The
  chat settings window is a direct DTK layout with the same account, search-key
  and general pages, no longer relying on GXTK's DSettings-style shell.
- **Memory and Skills panels** — use DTK labels, inputs, checkboxes, list
  delegates and scrollbars; they remain embedded FocusScopes in the main chat
  window so switching panels keeps the WebEngine conversation mounted.
- **Portal window effects** — blur behind the portal panel is requested through
  `Dtk::Gui::DPlatformHandle::setWindowBlurAreaByWM()` (supported by Treeland
  and Deepin/KWin-compatible X11 window managers). `LayerShellQt` is optional;
  when present it anchors the panel to the bottom-right corner on Wayland.
- **C++ dependencies** — `DApplication`, `DAboutDialog` and
  `DBlurEffectWidget` come from `dtk6widget`; `dtk2widget`, `GxdeBerneseQt6` and
  GXTK 7 are no longer required. `Qt6::WebEngineQuick` and `Qt6::WebChannel`
  are used for the chat WebUI.

Qt 6 WebEngine must be built with QML/Quick support (`QtWebEngineQuick` and the
`QtWebEngine` QML module). A portable Node.js with npm is needed at build time
to build the bundled Vite/React web UI.

## Building

### Dependencies

- CMake 3.20+, Ninja, pkg-config, Python 3.12+
- Qt 6: Core, Gui, Widgets, Network, DBus, Svg, Qml, Quick, QuickControls2,
  WebEngineQuick, WebChannel, optional WaylandClient/WaylandScannerTools
- DTK 6: `dtk6widget`, `dtk6gui`, `dtk6core`, `dtk6declarative` (QML modules)
- ICU (`icu-i18n`, `icu-uc`), Wayland client, optionally XCB/XCB-XFixes and
  LayerShellQt
- Node.js + npm (for `src/web_ui`)
- Java 21 JDK for the bundled Java memory manager. By default the build uses
  GraalVM Native Image on x86-64/ARM64 and a private Java 21 runtime on other
  architectures. Distribution packages (as built here for Gentoo and Ubuntu)
  pass `-DGXDE_MEMORY_BUILD_MODE=runtime` to bundle a private runtime from the
  system OpenJDK 21 and avoid downloading GraalVM. Gradle resolves its wrapper
  and Maven build inputs over the network on the first build.

### Compile and install

```sh
cmake -S . -B build -G Ninja \
    -DCMAKE_BUILD_TYPE=RelWithDebInfo \
    -DCMAKE_INSTALL_PREFIX=/usr
cmake --build build
sudo cmake --install build
```

This installs:

- `gxde-ai-see` (portal panel, todo, tray/chat application)
- `gxde-ai-controller` (bounded CLI / stdio MCP bridge)
- `gxde-ai-see-wayland-input` (bundled Wayland computer-control skill client)
- the Java memory manager under `lib/gxde-ai-see/memory` and the
  `gxde-ai-mem-mgr` launcher
- desktop entries and hicolor icons for `gxde-ai-see`, `gxde-ai-see-portal` and `gxde-ai-see-todo`

Run `ctest --test-dir build --output-on-failure` to exercise the bundled tests.
Some tests need a working `gxde-ai-core` binary; those skip or fail gracefully
when it is not installed.

### Distribution packaging

- **Gentoo**: `dde-base/gxde-ai-see` in
  [Gentoo-deepinDE/dde-overlay](https://github.com/Gentoo-deepinDE/dde-overlay),
  together with `dde-base/gxde-ai-core` and the `treeland` portal patches.
- **Ubuntu 26.04**: `packages/gxde-ai-see` in
  [Gentoo-deepinDE/ubuntu-dde](https://github.com/Gentoo-deepinDE/ubuntu-dde),
  served from the `ubuntu-deepinde` APT repository.

## Desktop entries

- `gxde-ai-see.desktop` — `gxde-ai-see --chat`: the chat window and tray icon,
  using the character-in-box logo.  Pin this one to the dock for a persistent
  AI See launcher.
- `gxde-ai-see-portal.desktop` — `gxde-ai-see --show`: show or hide the portal
  panel manually; uses its own dedicated portal icon.
- `gxde-ai-see-todo.desktop` — `gxde-ai-see --todo`: floating todo list.

The portal and todo windows intentionally use `Qt::Tool` and skip the taskbar,
matching upstream design; the chat window provides the dock/tray presence.
`gxde-k9` can keep `gxde-ai-see --daemon` alive after login using
`/usr/share/gxde-k9/slimy/gxde-ai-see.slimy` when `gxde-k9` is installed.

## Persistent memory

AI See builds and installs the original Java memory program as part of the
package. By default x86-64/ARM64 use GraalVM Native Image and other
architectures bundle a private Java runtime; the Gentoo and Ubuntu packages
select runtime mode with OpenJDK 21 so both bundle a private Java runtime.
Users do not need a system JVM. New chats receive global
memories and Code sessions also receive workspace memories. The sidebar
**Memory** entry opens an embedded DTK panel for searching, adding, editing
and deleting global or workspace memories. Manual changes refresh existing
conversations on their next turn. See [docs/memory.md](docs/memory.md).

## Skills

The sidebar **技能管理 / Skill Manager** entry opens an embedded DTK panel that
registers skills from local folders (including a selected `SKILL.md`), `.skill`
packages or Git repository URLs with an optional subdirectory. Registration
copies the skill and its resources into Core's global directory, or the current
Code workspace when selected. Skills can be enabled, disabled or removed with
confirmation; the original source is preserved. Duplicate names are rejected.
`.agents/skills` entries can be toggled but stay managed at their source. Scope
toggles do not bypass Core's workspace trust or administrative policies.
Changes reach existing conversations on the next turn without resetting history
or interrupting running work.

The bundled `skills/gxde-wayland-computer-control` skill installs under
`${prefix}/share/gxde-ai-see/skills` and its native C++ client under
`${prefix}/libexec/gxde-ai-see`. It targets FlakeWM's optional
`gxde_ai_input_use_manager_v1` protocol, checks availability and local-user
authorization at runtime, and never requests an input seat or sends desktop
input during installation.

## Translations and documentation

Translations use the shared GXDE `translations/translation.conf` format:
one readable message key per line, with per-language JSON-string values for
`ar_sa`, `en_us`, `es_es`, `fr_fr`, `ja_jp`, `ko_kr`, `ru_ru`, `zh_cn`, `zh_hk`
and English fallback. The same catalog serves both native Qt widgets/QML and
the WebView. Arabic uses right-to-left layout.

- [Design plan (v0.2)](docs/PLAN.md)
- [Memory setup](docs/memory.md)

## License

GPL-3.0-or-later. See [LICENSE](LICENSE). Original work © GXDE OS Team;
DTK 6 port and packaging changes © their respective contributors.

## Related links

- Upstream: <https://github.com/GXDE-OS/gxde-ai-see>
- This fork: <https://github.com/Gentoo-deepinDE/gxde-ai-see>
- GXDE AI Core: <https://github.com/GXDE-OS/gxde-ai-core>
- GXDE OS: <https://github.com/GXDE-OS>
- Gentoo overlay: <https://github.com/Gentoo-deepinDE/dde-overlay>
- Ubuntu packages: <https://github.com/Gentoo-deepinDE/ubuntu-dde>
