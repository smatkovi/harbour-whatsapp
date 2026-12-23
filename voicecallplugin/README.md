# harbour-whatsapp voicecall plugin

Registers WhatsApp voice calls with `voicecall-manager`, so the Sailfish
system call UI shows them - over the lock screen, with answer, decline, mute
and speaker - and relays those controls to the app's backend over its
loopback HTTP API (`/events`, `/call/state`, `/call/*`). The backend detects
the plugin by the `X-WhatsApp-Voicecall-Plugin` request header and then
leaves ringing and audio routing to the call engine.

From the repository root, run `./build-sdk.sh aarch64` to build the plugin
and the app for aarch64. The RPMs are written to `RPMS/aarch64/`.

To build only the plugin with the Sailfish SDK:

    cd voicecallplugin
    sfdk -c target=SailfishOS-5.1.0.11-aarch64 build
    # RPM lands in RPMS/

The plugin ships the public voicecall headers (LGPL 2.1, from
github.com/sailfishos/voicecall) and links the device's `libvoicecall.so.1`,
so only `voicecall-qt5` is needed in the target - no -devel package.
Install the RPM on the device; `%post` restarts `voicecall-manager`.
Check with: `journalctl --user -u voicecall-manager | grep WA-VOICECALL`.
