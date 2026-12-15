# Build and release

[← Contents](README.md) · [Русский](../ru/build.md)

`./build.sh` builds everything on a Mac with Xcode or the Command Line Tools; the game is not needed for the build.
`./build.sh install` also installs the built library into the game after the build — the same as the “Install in Game”
menu item; handy during development.

## Build steps

1. **Signing certificate** ([signing](#signing)).
2. **An empty stub** with the install name `@loader_path/steam_api_orig/libsteam_api.dylib`: the re-export of the real
   library is linked against it.
3. **The library** (arm64, macOS 13 or later) with the log translations in `__TEXT,__l10n_<code>` sections, signed.
4. **The app**: the library, the translations and the icon are put into it; signed.
5. **DMG**: `dist/PoE2Pad-macos-arm64.dmg` ([DMG](#dmg)).

## Signing

The app and the library are signed with one persistent self-signed certificate named “PoE2Pad”, both in local builds
and in GitHub Actions. With it the App Management permission survives rebuilds and updates.

- **Local build.** The first build creates the keychain `~/Library/Keychains/poe2pad-sign.keychain-db` (its password is
  in `~/.config/poe2pad/sign.pass`) and a certificate valid for 20 years. The certificate with its private key is saved
  to `~/.config/poe2pad/sign.p12`.
- **GitHub Actions.** The certificate comes from the repository secrets `SIGN_P12` (`sign.p12` in base64) and
  `SIGN_P12_PASS` (the password from `sign.pass`). The temporary keychain is added to the search list, otherwise
  `codesign` does not find the certificate in it. Without the secrets `build.sh` signs ad hoc (this is how forks are
  built), but `release.yml` does not build such a release.

The secrets are set once, by hand in the repository settings or with these commands:

```
base64 -i ~/.config/poe2pad/sign.p12 | gh secret set SIGN_P12
tr -d '\n' < ~/.config/poe2pad/sign.pass | gh secret set SIGN_P12_PASS
```

> [!WARNING]
> `sign.p12` is a private key: anyone who has it can sign a program that macOS will take for PoE2Pad. It is not in the
> repository. A new certificate means a new signature, and users will have to grant the permission again.

> [!NOTE]
> The certificate does not replace notarization: on first launch macOS warns that it cannot verify the developer, and
> the app has to be opened manually (README, “Installation” section).

## DMG

The image window shows the app, a link to “Applications” and a background with an arrow between them
(`assets/dmg/background.tiff`, drawn by `assets/dmg.swift`).

- **Finder lays out the window.** Finder sets the window size, the icon positions and the background on the mounted
  volume through `osascript`, as `create-dmg` does. Finder refers to the background by its file on that very volume, so
  a layout made on another volume does not work.
- **Permission.** Locally over ssh this needs the Automation permission for Finder.
- **Volume name.** Finder refers to the volume by the name `PoE2Pad`, so an already mounted volume with that name is
  unmounted first.
- **No user name.** Finder writes the path of the image it lays out into the reference to the background. So that
  image is built in `/tmp/poe2pad-dmg`, not in the project folder, whose path holds the user name.

## Release

1. Increase `CFBundleShortVersionString` in `Info.plist` and commit the change.
2. Push the tag `v<version>`. The tag alone does not start a build.
3. Build the release in GitHub Actions or locally (below).

### Build in GitHub Actions

On the Actions page choose `release`, click “Run workflow” and choose the tag in the “Use workflow from” list.
`.github/workflows/release.yml` checks that it was run from a tag and that the tag matches the version, runs `build.sh`
and creates a GitHub release with the DMG.

### Local build

1. Build the DMG locally from the tagged commit: `./build.sh`.
2. Create a release for this tag on the Releases page and attach `dist/PoE2Pad-macos-arm64.dmg` under the same name:
   the download button in the README points to it.
