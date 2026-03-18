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

final skyway = SkywayFlutter();

Future<void> initSkyWay(String jwtToken) async {
	final ok = await skyway.setup(token: jwtToken);
	if (!ok) {
		throw Exception('SkyWay setup failed');
	}
}
```

## Platform notes

- Android:
	- This plugin uses `com.ntt.skyway:room:3.5.0` from Maven Central.
	- The `skyway/android-sdk` release page currently does not provide AAR assets,
		so the official dependency method is used.

- iOS:
	- This plugin vendors `SkyWayRoom.xcframework` from:
		`https://github.com/skyway/ios-sdk/releases/download/3.3.0/SkyWayRoom.xcframework.zip`
	- Minimum iOS version is `14.0`.

