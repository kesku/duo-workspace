# Build and run

Install Xcode 27.3 through `xcodes`. For simulator tests, install the iOS 27.1 runtime and use an iPhone Duo. Editing targets also needs `xcodegen`.

Set `DEVELOPER_DIR` to your Xcode installation, then build:

```sh
git clone https://github.com/kesku/duo-workspace.git DuoWorkspace
cd DuoWorkspace
export DEVELOPER_DIR=/Applications/Xcode-27.3.0-Beta.app/Contents/Developer
Scripts/build.sh
```

The script tests the packages and builds both apps. For client tests, use only the iOS 27.1 iPhone Duo. Find its identifier with `xcrun simctl list devices available`.

```sh
export DUO_TEST_DESTINATION='platform=iOS Simulator,id=<UUID>'
Scripts/build.sh
```

The current build is checked on Apple Silicon with macOS 27.3. The deployment targets are iOS 17 and macOS 14; those older systems still need testing.

Edit `project.yml` when adding files or changing targets, then run `xcodegen generate`.

## Signing and installation

The default build creates and reuses a local host-signing identity in `.secrets/`. The simulator client uses ad-hoc signing. This mode requires no Apple Developer account and leaves native touch unavailable.

Keep `.secrets/` when moving the checkout, or point `DUO_SIGNING_DIR` at the existing signing folder. If signing files are damaged or incomplete, the build stops. Restore the originals; replacing the identity requires new Mac permissions.

For Apple Development signing, create `.secrets/AppleDevelopment.xcconfig` with your team and registered Mac host App ID:

```xcconfig
DEVELOPMENT_TEAM = YOUR_TEAM_ID
PRODUCT_BUNDLE_IDENTIFIER = YOUR_HOST_APP_ID
CODE_SIGN_STYLE = Automatic
CODE_SIGN_IDENTITY = Apple Development
CODE_SIGNING_ALLOWED = YES
DUO_LOCAL_SIGNING = NO
```

The host target reads this file in Xcode and `Scripts/build.sh`. For Native touch, enable **HID Virtual Device (development)** on the host App ID. Xcode requests a matching Mac development profile during the scripted build. The profile must authorize the virtual-HID entitlement and include your Mac. Regenerate profiles after changing capabilities.

For a physical device, open `DuoWorkspace.xcodeproj`, choose your team and a unique client bundle identifier in Signing & Capabilities, then run. Personal Team installs need periodic reprovisioning. Keep personal signing settings out of commits.

Allow Duo Workspace Host under Screen & System Audio Recording and Accessibility. Reopen the host if macOS asks. Native touch also needs virtual HID access; see [its setup](NativeTouch.md#running-it).

For Developer ID distribution, `Scripts/package-host.sh` leaves native touch off by default. To enable it, install the approved Developer ID provisioning profile for the host App ID and set `DUO_DEVELOPER_ID_PROFILE` to the profile's name. The script verifies that the archive claims the entitlement and that its embedded profile authorizes it for all Macs before creating the ZIP.

For notarization, set `DUO_NOTARY_PROFILE` to a saved `notarytool` Keychain profile and `DUO_DEVELOPER_ID_INSTALLER` to a Developer ID Installer identity. The packaging script signs and timestamps the microphone driver and installer before submitting the host.

## Testing

Run `/usr/bin/python3 Scripts/test-local-signing.py` to check signing with disposable keychains.

The Debug host's Open input test window records clicks, releases and text. Choose Use as Display when the host and simulator run on the same Mac, so keyboard input targets the remote workspace.

On the same Mac, mute the simulator's playback to avoid feedback. Keep an input device selected for microphone tests. Close Device Hub when testing a physical phone.

Use `--simulate-keychain-write-failure` to test persistence errors, then relaunch without it.

Build output goes in `.artifacts/`, or the folder set by `DUO_BUILD_ROOT`. Keep `.secrets/`, Keychain records and the revocation journal when cleaning up.

## Duo Microphone

The host bundles a Core Audio input-device installer. Choose **Install microphone device** in Duo Workspace Host and approve the macOS installer. The plug-in is installed at `/Library/Audio/Plug-Ins/HAL/DuoMicrophone.driver`; installation briefly restarts Mac audio. It doesn't change the Mac's default input.

`Scripts/build-microphone-driver.sh` builds the universal driver and installer. `Scripts/test-microphone-driver.sh` checks the driver with address and undefined-behavior sanitizers. The installed-device check is `Tests/DriverTests/MicrophoneDeviceCheck.c`.

To uninstall, remove `DuoMicrophone.driver` from that HAL folder with administrator access and restart Mac audio or reboot.

## Temporary display identity experiment

With one Mac display active, run `Scripts/test-display-identity.sh`. It creates two disposable client serials, places their test displays on opposite sides of the main screen and alternates landscape and portrait sizes. Each subsequent attachment runs in a fresh probe process. The final two samples use the host's random-serial policy. The script opens its own test window and checks the original display layout after each removal.

On macOS 27.3, both fixed serials recovered their distinct display UUIDs and positions after recreation. Both kept their UUID through resizing. The random-serial samples received different UUIDs. At removal the probe window's center was on the remaining screen. This run covered one login session, synthetic client identities and probe restarts. Persistence across logout, reboot and physical fold transitions still needs testing.
