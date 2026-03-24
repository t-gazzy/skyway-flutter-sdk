# skyway_flutter

SkyWay Flutter plugin (Android/iOS) for minimal context initialization.

## Features

- `setup(token: ...)` -> calls native `Context.setup` / `SkyWayContext.setup`
- `isSetup()` -> returns native context setup state

## Install (path dependency)

```yaml
dependencies:
	skyway_flutter:
		path: packages/skyway_flutter
```

## Usage

```dart
import 'package:skyway_flutter/skyway_flutter.dart';

Future<void> initSkyWay(String jwtToken) async {
	final ok = await Context.setup(token: jwtToken);
	if (!ok) {
		throw Exception('SkyWay setup failed');
	}
}
```

## Example apps

- `example/`
	- Manual sample app for interactive checks.

## Platform notes

- Android:
	- This plugin uses `com.ntt.skyway:room:3.5.0` from Maven Central.
	- The `skyway/android-sdk` release page currently does not provide AAR assets,
		so the official dependency method is used.

- iOS:
	- Preferred path: Swift Package Manager via `https://github.com/skyway/ios-sdk.git`.
	- `SkyWayRoom` is resolved from SPM, so `WebRTC` is pulled transitively by the upstream package.
	- CocoaPods fallback is still kept for non-SPM Flutter projects by vendoring `SkyWayRoom.xcframework`.
	- Minimum iOS version is `14.0`.

