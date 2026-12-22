<p align="center">
  <a href="./README.md">简体中文</a> |
  <span>English</span>
</p>

# ClipShare

ClipShare is a cross-platform clipboard synchronization tool based on Flutter, supporting synchronization of text, images, files, SMS, and other content across multiple devices.

- Official website: [https://clipshare.coclyun.top](https://clipshare.coclyun.top)
- Related repositories
  + Relay service: [ForwardServer](https://github.com/aa2013/ClipShareForwardServer)
  + UI component library: [clipshare_ui](https://github.com/aa2013/clipshare_ui)
  + Clipboard listener plugin: [ClipboardListener](https://github.com/aa2013/ClipboardListener)

## Project Origin

This project started because I wanted a clipboard synchronization tool on Android, but basically none could provide seamless background sync on Android 10+ and in public network environments (I am a bit lazy), so I decided to build it myself.

The iOS version has been added to the build process, but it has not been fully tested yet.

## Tech Stack

- Flutter + Dart
- State management: Riverpod 3
- Routing: go_router
- Database: drift
- Native platform capabilities: Android / Windows / Linux / macOS
- A custom analyzer plugin enforcing the layered dependency direction

## Core Capabilities

- Multi-device clipboard synchronization (text, images, files, SMS)
- LAN device discovery and direct synchronization
- Public network relay synchronization (Forward Server)
- WebDAV / S3 object storage relay
- History management (search, filtering, tags, statistics, Excel export)
- File drag-and-drop sending and sync progress tracking
- Security capabilities: app password, re-authentication, encryption key configuration, etc.
- Rule management: regex matching and custom Lua scripts

## Sync Schemes

ClipShare currently supports three synchronization schemes:

+ Intranet:
  + Devices in the same subnet are auto-discovered and synchronized via Socket communication.
+ Public network:
  + Relay service: data forwarding through a relay service.
  + WebDAV / S3 as storage relay, with a notification service to trigger change notifications.

> Note: WebDAV/S3 storage relay is still an experimental feature

Relay service repository: [ForwardServer](https://github.com/aa2013/ClipShareForwardServer)

## Android Clipboard Listening Notes

There are currently two main listening paths on Android:

1. System log method: available on most systems, but in some ROMs (such as some OriginOS), usable logs may not be available.
2. System hidden API method: hidden APIs are invoked via reflection in shell/root processes. Compatibility is broader, but it may still be limited on deeply customized systems.

## Supported Platforms

| Platform | Status | Notes |
| --- | --- | --- |
| Android | ✅ | Supported |
| Windows | ✅ | Supported |
| Linux | ✅ | Supported |
| macOS | ✅ | Supported |
| iOS | ✅ | Supported, but not fully tested yet |

## Project Structure

### Top-level Directories

```text
assets/      # Static resources (images, built-in markdown, scripts, etc.)
docs/        # Documentation resources
go/          # Go service (notification service)
lib/         # Flutter main code
tools/       # Local tools (custom analyzer plugin, code generation scripts)
scripts/     # Local build and packaging scripts
android/     # Native Android project, usually modified only when native mixed development is needed
windows/     # Native Windows project, usually modified only when native mixed development is needed
macos/       # Native macOS project, usually modified only when native mixed development is needed
linux/       # Native Linux project, usually modified only when native mixed development is needed
ios/         # Native iOS project, usually modified only when native mixed development is needed
```

### Flutter Layered Structure (`lib/`)

The code is strictly layered along a one-way dependency direction (A → B means A depends on B, enforced by the custom analyzer plugin's `dependency_direction` lint):

```text
lib/
  features/    # Feature layer: pages, providers, widgets, domain models (depends on core and shared)
  core/        # Core layer: global services, database, settings, scheduler (depends only on shared)
  shared/      # Shared layer: common constants, models, enums, utils, widgets (depends on no upper layer)
  routing/     # go_router route definitions
  scripts/     # Built-in scripts (Lua templates)
  l10n/        # Internationalization
  theme/       # Theme
  main.dart    # Application entry
```

### `core/` Directory

```text
core/
  constants/   # Global constants
  database/    # drift database (tables/, dao/, views/)
  services/    # Core runtime services, grouped by domain
  settings/    # Settings providers, grouped by configuration domain
  scheduler/   # Scheduled task orchestration
  startup/     # Startup flow
  platform/    # Platform channels and native interaction
  runtime/     # Runtime state
  extensions/  # Common extensions
```

### `features/` Feature Domains

Each feature domain directory is organized into subdirectories such as `pages/`, `providers/`, `widgets/`, `models/`, `enums/`, `utils/`, `constants/`:

| Domain | Purpose |
| --- | --- |
| `home` | Main page entry and navigation (wide/compact layouts) |
| `history` | History display, search, filtering, and operations |
| `device` | Device discovery, pairing, and connection management |
| `settings` | Application settings page (wide nav shell + level-2 pages) |
| `file_transfer` | File transfer related pages |
| `rules` | Rule management and Lua scripts |
| `tags` | Tag management |
| `auth` | App authentication and password protection |
| `data_cleanup` | Data cleanup |
| `app_selection` | App selection (sources / rule targets) |
| `app_update` | App update |
| `logs` | Log viewing and troubleshooting |
| `qr_scanner` | QR code scanner page |
| `guide` | First-time user guide |
| `working_mode_selection` | Android working mode selection (e.g., Shizuku/Root/Ignore) |
| `segment_words` | Word segmentation page |
| `popup_window` | Standalone popup windows invoked by hotkeys (history, file sending, etc.) |
| `splash` | Splash page |
| `db_editor` | Database debugging and SQL execution |
| `update_log` | Update log display |
| `licenses` | License page |
| `debug` | Debug page: only visible in debug builds, for manually verifying components and dialogs |

### `tools/` Directory

- `tools/clipshare_dependency_lint/`: a custom analyzer plugin enforcing the features → core → shared layered dependency direction via the `dependency_direction` rule with ERROR severity.
- `tools/scripts/`: code generation scripts (Lua template generation, etc.).

## Internationalization (i18n) Notes

Project i18n is built on Flutter gen-l10n:

- Translation files live in `lib/l10n/arb/`; wording originates from `app_zh.arb`, with `app_en.arb` as the English translation. The gen-l10n template is `app_en.arb`.
- `@key` metadata is maintained per language file: `app_zh.arb` holds Chinese `@key.description` values and `app_en.arb` holds English ones; never merge both languages into a single `description`. Every message key must have a `description` in each locale ARB, describing the entry's current usage and display location in the code and staying in sync with code changes. `placeholders` is structural metadata and is maintained only in the template `app_en.arb`.
- Generated classes are written to `lib/l10n/gen/`; application code imports `lib/l10n/l10n.dart` and uses `l10n.xxx`.
- Call sites without a `BuildContext` use the global `l10n`, which is reassigned by `appLocalizationsProvider` when the language configuration is loaded or changed.

To add a new language, the recommended steps are:

1. Add the corresponding ARB file under `lib/l10n/arb/` with the same keys as `app_en.arb`, and add `@key.description` in that language for every key (`placeholders` is maintained only in `app_en.arb`).
2. Add the enum value, storage value and locale to `AppLanguage` in `lib/l10n/app_language.dart`, and include it in `supportedValues`.
3. Register the language in `preferred-supported-locales` in `l10n.yaml` if needed.
4. Run `flutter gen-l10n` to regenerate `lib/l10n/gen/`.

This ensures a consistent key space across all languages, making missing-key checks and maintenance easier.

## Database

This project is based on `sqlite` and uses the [drift](https://pub.dev/packages/drift) framework. The code lives in `lib/core/database/`:

- `tables/`: table entity definitions
- `dao/`: data access objects
- `views/`: drift views (`.drift` files)
- Generated artifacts (`.g.dart`) are maintained by build_runner and committed to Git

Code generation steps:

1. Add/modify table, DAO, or view definitions under `lib/core/database/`.
2. Update the version: increment the database schema version in `lib/core/database/app_database.dart` and add the corresponding migration to the migration logic. Note that DDL should be compatible with downgrade-then-upgrade cases, for example by using `IF NOT EXISTS` syntax or checking field existence.
3. Run build_runner to generate/update the corresponding `.g.dart` files (using `--build-filter` to generate only target files is recommended, to avoid unrelated artifacts being accidentally deleted or modified):

```bash
dart run build_runner build --delete-conflicting-outputs --build-filter="lib/core/database/**"
```

## Lua Script Templates

Custom scripts of the rule system are based on Lua. The built-in template sources live in `lib/scripts/lua/`:

- Edit the `.lua` files under the [lib/scripts/lua/src](lib/scripts/lua/src/) subdirectory; the `.dart` files in the `lib/scripts/lua/` root are maintained by the generator and read synchronously by the application code.
- All Lua sources and editor declarations live in `src/`, not side by side with the Dart artifacts.

Generation commands:

```sh
dart run tools/scripts/generate_lua_templates.dart
dart run tools/scripts/generate_lua_templates.dart --check
```

The generator has no third-party dependencies and automatically scans `lib/scripts/*/src`, leaving room for other script languages in the future. Artifacts are committed to Git, so building the app requires no extra Lua asset reading. Run the generation command after modifying source files; `--check` and the generator tests detect out-of-sync artifacts.

### Generation Directives

A `.lua` source file that needs an artifact declares the output path and constant name at the top:

```lua
-- @output script_template.dart
-- @const scriptTemplateLua
```

All directives usable inside source files (all in Lua comment form; the generator strips directive lines when generating):

Directives usable inside source files (all in Lua comment form; the generator strips directive lines when generating):

| Directive | Purpose |
| --- | --- |
| `-- @output <file>` | Declares the artifact Dart file path, relative to the language directory |
| `-- @const <name>` | Declares the generated Dart constant name, globally unique |
| `-- @include <name>` | Expands another source file's content in place, e.g. `-- @include luaSandboxEnv` |
| `__TPL_<name>__` | Placeholder, restored to `{{<name>}}` at generation time and handled by the Lua side at runtime |

Rules:

- `@output` and `@const` must appear as a pair; duplicate `@const` names are an error.
- `@include` supports nesting; circular includes are an error. Do not use these directive texts inside ordinary comments or strings.
- One target file can receive multiple constants contributed by multiple source files; `.lua` files without any directives do not participate in generation and only serve as editor declarations or auxiliary files.
- Generated Dart artifacts are raw triple-quoted multiline strings (a `//language=lua` marker for IDE highlighting), so Lua sources must not contain `'''`.

### Template Conventions

- Dynamic parameters are passed into Lua at runtime (strings are base64 encoded); the Dart side does not replace template placeholders.
- In included snippets, `scope` and `log` are expanded after the outer function declares the local variables `isTest` and `funcName`. The editor does not execute include directives; type declarations only assist analysis.

### Editor Support

Opening the `.lua` source files with a Lua-capable plugin provides syntax highlighting and diagnostics; LuaLS / EmmyLua can read the declarations in `editor_types.lua`. Declaration files do not participate in generation or execution. Cross-file includes are not automatically expanded by the Lua language server, so completions do not equal runtime validation.

Full runtime validation still requires the app's Lua runtime.

See `docs/rules_lua_script_guide.md` for rule script development.

## Development Environment Requirements

- Flutter `3.50.3`
- Dart SDK `>=3.14.0 <4.0.0`
- JDK 17 is required for Android builds
- Linux desktop builds require GTK and related dependencies

## Run Locally

```bash
flutter pub get
flutter run
```

## Scripts

The project provides related scripts (located in `scripts/`):

### Build and Package

> Windows, Linux, and macOS require [Fastforge](https://fastforge.dev/getting-started)

- Android APK: `scripts/build_apk.bat`
- Windows Release (portable): `scripts/build_windows.bat`
- Windows EXE packaging (Fastforge): `scripts/build_windows_exe.bat`
- Linux packaging (Fastforge, deb/appimage/rpm): `scripts/build_linux.sh pack`
- macOS DMG packaging (Fastforge): `scripts/build_macos.sh`
- iOS packaging (unsigned): `scripts/build_ios_nosign.sh`

GitHub Actions also provides corresponding platform pipelines, see `.github/workflows/`:

- `build-all.yml`
- `build-android.yml`
- `build-windows.yml`
- `build-linux.yml`
- `build-macos.yml`
- `build-ios-nosign.yml`
- `build-notify-docker-image.yml`

### Code Generation

- App icon generation: `scripts/icon_gen.bat`
- Lua template generation: `dart run tools/scripts/generate_lua_templates.dart`

### Dependency Direction Check

- The custom analyzer plugin takes effect automatically in the IDE / `dart analyze`; for an offline batch check run `scripts/check_dependency_direction.dart`.

## Optional: Self-host Notification Service (for Object Storage Relay)

The repository includes a Go implementation of the notification service: `go/notification`.

- Default listening port: `8083`
- Docker Compose example: `go/notification/docker-compose.yml`

Start (local Go):

```bash
cd go/notification
go run . -port 8083
```

## License

This project is licensed under [GPL-3.0](./LICENSE).
