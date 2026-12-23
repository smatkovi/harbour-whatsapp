# harbour-whatsapp

Native WhatsApp client for Sailfish OS using whatsmeow library.

## Requirements

- Sailfish OS 4.5+ device (tested on 5.1, Xperia 10 V)
- For building: Go **1.26 or newer** (the whatsmeow dependency requires it)

## Installing (prebuilt RPM)

Download the RPM for your architecture (aarch64 for most modern devices,
armv7hl for older 32-bit ones) from OpenRepos or the GitHub releases, then:

```bash
devel-su rpm -U ~/Downloads/harbour-whatsapp-*.rpm
```

On first start, pair the app as a linked device: WhatsApp on your phone →
Settings → Linked devices → Link with phone number, and enter the pairing
code the app shows. The app ships with minimal sandbox permissions
(Internet, Secrets); optional features are enabled by copy-paste commands
found in the app's Settings page:
- **Media storage** access (save/pick files outside the sandbox)
- **Location** (send your position / share live location)
- **Contacts** (address book suggestions, opt-in inside the app as well)
- **Audio** and **Microphone** (voice calls: earpiece/speaker routing and the microphone; without them a call connects but stays silent)

Encryption of the local database strictly requires Sailfish Secrets - the
app refuses to run unencrypted and will guide you through a reset if an
old unencrypted database is found.

## Building from source

### Sailfish SDK

Use a Linux x86-64 host with Go 1.26+, `sfdk` and a checkout in the SDK
workspace. Default tooling is `SailfishOS-5.1.0.11`.

```bash
./build-sdk.sh          # aarch64, armv7hl, i486
./build-sdk.sh aarch64  # app and voicecall plugin
```

The script installs `glibc-static` in the selected targets and builds statically
linked backends. RPMs land in `RPMS/<arch>/`.
`SFDK` overrides the executable path and `SAILFISH_TOOLING` selects a different
installed tooling. App and backend versions come from `rpm/harbour-whatsapp.spec`.

### Native build on Sailfish

Requires Go 1.26+, `gcc` and `rpm-build`.

```bash
./build.sh  # app RPM in ~/rpmbuild/RPMS/
```

### Backend checks

```bash
cd backend
go test -mod=readonly ./...
go vet -mod=readonly ./...
```

## Structure
```
harbour-whatsapp-src/
├── backend/           # Go source files
│   ├── main.go
│   ├── secrets.go
│   ├── go.mod
│   └── go.sum
├── qml/               # QML UI
│   └── harbour-whatsapp.qml
├── icons/             # App icons
│   └── hicolor/
├── rpm/               # RPM spec
│   └── harbour-whatsapp.spec
├── harbour-whatsapp.desktop
├── build.sh
├── build-sdk.sh
└── README.md
```

## License

MIT
