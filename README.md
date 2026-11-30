<div align="center">
  <img src=".github/assets/logo.png" width="144" height="144" alt="Kronoer" />
  <h1>Kronoer</h1>

  <p><strong>A private place to write things down and keep what you find.</strong></p>

  <p>Kronoer is a mobile app for your own writing and what you save from the web. Write text with photos, share a post or link into Kronoer from any app, and keep it all in Books. Everything is encrypted on your phone before it is stored, with keys kept in the phone's secure hardware.</p>

  <p>
    <img src="https://img.shields.io/badge/Flutter-3.50.0-02569B?logo=flutter" alt="Flutter" />
    <img src="https://img.shields.io/badge/Rust-1.99.1-CE422B?logo=rust" alt="Rust" />
    <img src="https://img.shields.io/badge/Platform-Android-3DDC84?logo=android" alt="Android" />
    <a href="LICENSE"><img src="https://img.shields.io/badge/License-AGPL--3.0-blue" alt="License" /></a>
    <a href="https://github.com/kronoer/kronoer/releases"><img src="https://img.shields.io/github/v/release/kronoer/kronoer?include_prereleases&label=Preview" alt="Latest Preview" /></a>
  </p>

  <p>
    <a href="#features">Features</a> ·
    <a href="#screenshots">Screenshots</a> ·
    <a href="#kronoer-preview">Kronoer Preview</a> ·
    <a href="#security--privacy">Security & Privacy</a> ·
    <a href="#development">Development</a> ·
    <a href="#contributing">Contributing</a>
  </p>
</div>

---

<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/assets/bento-dark.png" />
  <img src=".github/assets/bento-light.png" alt="What Kronoer does: Save what you find in other apps, Every Book day by day, Find it again, Styles show as you type, Encrypted on your phone, App lock and Locked Books, Export and Import" />
</picture>

## Features

Available features run on Android. It works offline: only Link previews and Kronoer Preview's check for a new version go online, and both can be turned off in Settings.

| Feature                  | What it does                                                                      | Status        |
| ------------------------ | --------------------------------------------------------------------------------- | ------------- |
| **Books**                | Keep your Entries in Books. Book has a name, description, and cover.              | ✅ Available   |
| **Entries**              | Write text with up to 20 photos; their location is removed.                       | ✅ Available   |
| **Entry date**           | Set when it happened, or use the time the photo was taken.                        | ✅ Available   |
| **Text styles**          | Make text bold, italic. Write lists, quotes, etc. The styles show as you type.    | ✅ Available   |
| **Autosave**             | Everything is saved as you type.                                                  | ✅ Available   |
| **Timeline**             | See every Entry from every Book, day by day.                                      | ✅ Available   |
| **Search**               | Find words across all Books or in one.                                            | ✅ Available   |
| **Stars**                | Star the Entries that matter to you.                                              | ✅ Available   |
| **Trash**                | Deleted Books and Entries wait in the Trash for a while, so you can restore them. | ✅ Available   |
| **Writing reminder**     | Get a daily reminder to write, at your chosen time.                               | ✅ Available   |
| **Languages and themes** | Use it in Indonesian or English, light or dark.                                   | ✅ Available   |
| **App lock**             | Lock the app with your phone's own lock: fingerprint, face, or PIN.               | ✅ Available   |
| **Locked Books**         | Hide Books from the rest of the app; pull the Book list down to open them.        | ✅ Available   |
| **Export and import**    | Save everything you wrote as an archive.                                          | ✅ Available   |
| **Save from other apps** | Share links, text, or pictures to Kronoer from any app.                           | ✅ Available   |
| **Link cards**           | The first link in an Entry gets a card with the page's title, site, and picture.  | ✅ Available   |
| **Account and sync**     | Keep your Books on all your devices, end-to-end encrypted.                        | 🔜 Coming soon |
| **Shared Books**         | Write together with family and friends.                                           | 🔜 Coming soon |

## Screenshots

<div align="center">
<table>
  <tr>
    <td align="center"><img src=".github/assets/screenshots/1-welcome.png" width="260" alt="Welcome: a private place to write things down and keep what you find" /><br /><sub><b>Welcome</b></sub></td>
    <td align="center"><img src=".github/assets/screenshots/2-books.png" width="260" alt="Book list: four Books, each with its newest Entry, and search across all Books" /><br /><sub><b>Book list</b></sub></td>
    <td align="center"><img src=".github/assets/screenshots/3-book.png" width="260" alt="A Book: its Entries, newest first, with text and photos" /><br /><sub><b>Book</b></sub></td>
  </tr>
  <tr>
    <td align="center"><img src=".github/assets/screenshots/4-editor.png" width="260" alt="Writing an Entry: its date and time, the text, and a photo" /><br /><sub><b>Editor</b></sub></td>
    <td align="center"><img src=".github/assets/screenshots/5-timeline.png" width="260" alt="Timeline: Entries from every Book, newest first" /><br /><sub><b>Timeline</b></sub></td>
    <td align="center"><img src=".github/assets/screenshots/6-search.png" width="260" alt="Search across all Books: matches highlighted and grouped by Book" /><br /><sub><b>Search</b></sub></td>
  </tr>
</table>
</div>

Screenshots of the app on Android, in light mode, with sample data.

## Kronoer Preview

Kronoer is not on the Play Store yet. Until it is, you can try it as **Kronoer Preview**, from the [pre-releases on GitHub](https://github.com/kronoer/kronoer/releases). Each release's notes say what changed, and [CHANGELOG.md](CHANGELOG.md) lists every release.

- **It is not the app from the Play Store.** Kronoer Preview is a separate app (`app.kronoer.preview`) that sits next to Kronoer from the Play Store, and it never updates into it.
- **Export is your only backup.** If you uninstall the Preview, reset your phone, or lose it, what you wrote is gone unless you exported it.
- **Moving to Kronoer from the Play Store.** Export from the Preview and import the Archive into Kronoer: Kronoer imports an Archive from any Preview. Nothing else moves over.
- **Which APK:** `arm64-v8a` for almost every phone; `armeabi-v7a` only if Android says "App not installed" or "not compatible".
- **Installing:** Kronoer Preview does not come from a verified developer yet. Where Android requires one, as in Indonesia, it installs only through the advanced flow (turn on Developer options, then allow apps from unverified developers; Android makes you wait 24 hours the first time) or with `adb install`.
- **Checking for a new version:** once a day the Preview asks GitHub whether a newer one is out. The request carries only your IP address and the app's User-Agent, and you can turn it off in Settings.
- **Checking the download:** every release lists the SHA-256 of its APKs and the fingerprint of the Preview's signing certificate, with how to check them.

## Repository

| Folder     | Contents                                                              |
| ---------- | --------------------------------------------------------------------- |
| `app/`     | Flutter app                                                           |
| `core/`    | Rust core: all cryptography, the reference implementation of `spec/`  |
| `spec/`    | Format and protocol specifications                                    |
| `server/`  | Go server: stores encrypted Entries and checks their readable headers |
| `proto/`   | API definitions for the server, in Protobuf (Connect-RPC)             |
| `docs/`    | Architecture: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)            |
| `.github/` | CI workflows                                                          |

## Documentation

> [!NOTE]
> Our living documentation (vision, decisions, glossary, epics, stories) is written in a private Notion workspace and cannot be published yet. The Notion links below only open for the maintainers.

The Notion docs start from [Vision & Product](https://app.notion.com/p/419eb5d71fdd813cb5e4d54521ef4b82).
How we work is in the [Working Agreement](https://app.notion.com/p/419eb5d71fdd8160893dfe0949417ba0).

This repo only holds what rarely changes: this summary, [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md), [SECURITY.md](SECURITY.md), and `spec/`.

## Development

Every task runs through [just](https://just.systems/): `just` lists the recipes in `justfile`, and the server's run from here as `just server <recipe>` (see `server/justfile`).

### Prerequisites

For the app and the Rust core:

- [FVM](https://fvm.app/): Flutter is pinned in `.fvmrc`
- [rustup](https://rustup.rs/): Rust and its Android targets are pinned in `rust-toolchain.toml`
- Android SDK with NDK `28.2.13676358`, and `adb` on `PATH`
- `cargo install flutter_rust_bridge_codegen --version 2.13.0 --locked`, the version pinned in `app/rust/Cargo.toml`

On Windows, also:

- [Strawberry Perl](https://strawberryperl.com/) on `PATH`, for host builds (`cargo test`) that compile the vendored OpenSSL
- [MSYS2](https://www.msys2.org/) in `C:\msys64` with Perl and make (`pacman -S perl make`), for Android builds. OpenSSL's build for Android needs a Unix-style Perl, so the Android build takes Perl and make from there by itself. If MSYS2 is elsewhere, set `MSYS2_ROOT`

For the server: Go (the version in `server/go.mod`) and Docker, which runs inside WSL on Windows.

### Run the app

On an emulator or device; extra arguments go to `flutter run`:

```sh
just run
```

On sample Books and Entries instead of your own, in a throwaway store whose changes are gone at the next launch (debug builds only):

```sh
just run-sample
```

The component gallery instead of the app, to check the base components against the design (debug builds only):

```sh
just run-gallery
```

`just dark` switches the connected device to dark mode, and `just light` back.

### Generated code

- After changing `app/rust/src/api/`, regenerate the Dart bindings with `just gen`.
- After changing an SVG in `app/vectors/`, compile it with `just vectors`.
- After adding an icon to `app/tool/keyline_icons.dart`, download and compile the icons with `just icons`.

### Format, test, and check

`just fmt` formats Rust and Dart. Then run the tests, and everything CI checks for Rust and the app (formatting, lints, and tests):

```sh
just test
just check
```

### Build an APK

A debug APK, or a release APK for 64-bit ARM phones, both into `app/build/app/outputs/flutter-apk/`:

```sh
just apk-debug
just apk-release
```

Install the release APK on the connected device over the old one, keeping its data:

```sh
just install-release
```

The Kronoer Preview APKs, one per ABI:

```sh
just apk-preview
```

Local release builds are signed with the debug key: fine for your own phone, never for a release. Only the release workflow signs with the Preview key.

### Release a Preview

1. Set `version` in `app/pubspec.yaml`, and in `CHANGELOG.md` turn `## [Unreleased]` into `## [x.y.z] - YYYY-MM-DD` with its compare link, above a new empty `## [Unreleased]`.
2. Push the tag `vx.y.z` on that commit. The `Preview release` workflow checks the tag against both files, builds and signs both APKs, and drafts a GitHub pre-release with the notes from `.github/release/preview-notes.md`.
3. Install both APKs from the draft, then publish it.

The workflow needs two repository secrets: `PREVIEW_KEYSTORE_BASE64`, the Preview keystore (PKCS12, key alias `kronoer-preview`) in base64, and `PREVIEW_KEYSTORE_PASSWORD`. The keystore is never in the repository; losing it means no Preview can be updated again.

### Server

Start PostgreSQL and RustFS, apply the migrations, and run the server:

```sh
just server up
just server migrate
just server run
```

`just server test` runs its tests (the database tests need `just server up`), `just server lint` lints Go and the proto files, and `just server down` stops the services and keeps their data.

## Security & Privacy

Kronoer encrypts everything on your device before it is stored.

> [!NOTE]
> **Why encrypt on the phone, when Android already encrypts its storage?**
>
> - **For sync without trust.** Your phone and the server will keep the same encrypted Entries, so when sync comes, the server stores only what it cannot read. That works only if encryption starts on the phone.
> - **For when the phone's own protection fails.** If the phone is rooted, infected, or its storage is copied, what you wrote stays unreadable: the key is kept in the phone's secure hardware and cannot be taken to another device.
> - **With no password to remember.** The key is random, not made from a password, so there is nothing to type and nothing to forget.
>
> It does not protect against someone who opens Kronoer on your unlocked phone; that is what App lock and Locked Books are for. And because the key never leaves the phone, there is no Google backup: Export is your backup.

The cryptography is implemented in Rust in `core/` using standard primitives:

- **Encryption:** [XChaCha20-Poly1305](https://en.wikipedia.org/wiki/ChaCha20-Poly1305) for all entries, images, and book records.
- **Key derivation:** [HKDF-SHA256](https://en.wikipedia.org/wiki/HKDF) derives one subkey per purpose from the master key — no key is reused across roles.
- **Master key:** random, stored wrapped by an **Android Keystore** hardware key. Never derived from a password; never leaves the device in plaintext.
- **Per-entry keys:** a fresh random key on every save, sealed with the Book key as associated data.
- **Local database:** [SQLCipher](https://www.zetetic.net/sqlcipher/) with pinned cipher settings and WAL mode.
- **Photo metadata:** stripped before storage — no GPS, EXIF, or XMP survives.

Full details about cryptography are in [docs/ARCHITECTURE.md § Cryptography](docs/ARCHITECTURE.md) and the format specification in `spec/`.

Kronoer does not collect personal data. No account is needed to use the app. The check for a new Preview version sends only your IP address and the app's version; it can be turned off in Settings. Link previews ask the linked site itself for the page's title and picture, with no Kronoer server in between and nothing else you wrote; they can be turned off in Settings > Security & privacy.

> [!WARNING]
> **The cryptography has not been reviewed by experts.** Kronoer's encryption design and its implementation were made without a cryptographer and have had no independent audit. They use standard primitives, but how those are put together may have flaws. Until it is reviewed, do not rely on Kronoer to protect anything whose exposure would harm you. Reviews are welcome: see [SECURITY.md](SECURITY.md).

## Contributing

Issues and pull requests are welcome from anyone. See [CONTRIBUTING.md](CONTRIBUTING.md).
Report security problems privately as described in [SECURITY.md](SECURITY.md).

## License

[AGPL-3.0-only](LICENSE) by default; `core/` and `spec/` are `MIT OR Apache-2.0`. [LICENSING.md](LICENSING.md) lists every exception, including third-party code and icons. The Kronoer name and logo are not covered by these licenses.
