# Swöösh 0.2.10

After each successful move, every connected screen shows the same direction indicator for 650 ms. A subsequent move replaces the indicators and restarts the timer.

Apple Silicon, macOS 27+. Run ./build.sh with Xcode 27 selected. To sign with your own identity, run SIGN_IDENTITY="Apple Development: Your Name (ID)" ./build.sh using your exact identity. Default signing is ad hoc. Extract outputs/Swöösh.zip into Applications and grant Accessibility in System Settings. Rebuilding with ad hoc signing may require granting access again. No notarization step is included.

Option Command plus arrows moves the focused window. Return with those modifiers sends it to the main display. Add Shift to bring all eligible windows there. The first screen in macOS screen order is the display with the primary menu bar. Settings uses UserDefaults. Login registration is optional.

Test on your displays with two normal Finder windows. Focus one via the Dock, move it across each boundary, check the arrow and type to verify focus. Check that the other stays put until you use Bring All. Repeat with negative display origins, different scale factors and an edge without a neighbor. A crossed-out arrow means there is no display in that direction. A beep indicates another move failure. Full-screen, minimized and hidden windows are excluded from bulk moves. Apps can constrain resizing or refuse Accessibility operations. Only displays still reported by macOS can participate.

Shortcut checks cover enabled symbolic shortcuts, selected standard combinations, registration failures and a best-effort scan of the previously active app's accessible menus during recording. Defaults do not scan apps. Conflicts may change as apps or settings change. Use Activity Monitor to measure CPU and memory with Settings closed.

## Installing Swöösh

Open Swöösh.pkg and follow Installer. Swöösh opens automatically for the signed-in user. If it does not, open it from Applications. Choose Open Accessibility Settings and enable Swöösh. Return to the app to confirm access. Choose Later to defer setup. The four-arrow menu lets you resume setup.

## Building the installer

Run ./build.sh followed by ./package.sh. The latter repackages the verified ZIP and checks the app signature inside the expanded package. For distribution, set SIGN_IDENTITY to your Developer ID Application identity for the build and INSTALLER_IDENTITY to your Developer ID Installer identity for packaging. Notarize and staple the resulting package before distribution. The default local test package is unsigned.

## License

Copyright © 2026 Vidar "blacktar" Andersen.

Swöösh is free software. You may redistribute and modify it under the [GNU General Public License, version 3 only](LICENSE) (GPL-3.0-only). It comes without warranty.
