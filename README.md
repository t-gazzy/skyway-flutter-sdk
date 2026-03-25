# SkyWay Flutter SDK

SkyWay iOS/Android-SDK を Flutter に非公式に対応させた SDK です。 iOS/Android-SDK と API はほとんど同じですが、一部機能に対応していません。

## インポート方法
```yaml
// pubspec.yaml

dependencies:
	skyway_flutter:
        url: https://github.com/t-gazzy/skyway-flutter-sdk.git
		path: packages/skyway_flutter
```

## 実装API
- Context
    - setup
    - setupForDev
    - dispose
    - handlers
- P2P/SFURoom
    - findOrCreate
    - join
    - leave
    - properties
    - events
- LocalRoomMember
    - publish
    - subscribe
    - unpublish
    - unsubscribe
- Publication
    - properties
- Subscription
    - properties
- Stream Type
    - Video
        - Camera
    - Audio
        - Microphone
    - Data
        - Text

## ユーザガイド
https://skyway.ntt.com/ja/docs/

## API リファレンス
https://android-sdk.api-reference.skyway.ntt.com/room/

## 内部で使用しているSkyWay SDKバージョン
- iOS: 3.3.0
- Android: 3.5.0