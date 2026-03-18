//
//  SKWLocalDataStream_h
//  SkyWay
//
//  Created by sandabu on 2022/03/22.
//  Copyright © 2022 NTT DOCOMO BUSINESS, Inc. All rights reserved.
//

#ifndef SKWLocalDataStream_h
#define SKWLocalDataStream_h

#import "SKWErrorFactory.h"
#import "SKWLocalStream.h"

/// LocalDataStreamクラス
///
/// Sourceの`createStream()`から生成してください。
NS_SWIFT_NAME(LocalDataStream)
@interface SKWLocalDataStream : SKWLocalStream

typedef void (^SKWLocalDataStreamCompletion)(NSError* _Nullable error);

/// 文字列を送信します。
///
/// Subscribe側で受け取ることができるのは、データ通信の接続完了以降に書き込まれたデータであることに注意してください。
/// 接続完了のタイミングを検知したい場合は以下のイベントをご利用ください。
///
/// Core SDKをご利用の場合:
/// [SKWPublicationDelegate.publication:connectionStateDidChange:](../Protocols/SKWPublicationDelegate.html#/c:objc(pl)SKWPublicationDelegate(im)publication:connectionStateDidChange:)
///
/// Room SDKをご利用の場合:
/// [RoomPublicationDelegate.publication(_:connectionStateDidChange:)](../../room/Protocols/RoomPublicationDelegate.html#/c:@M@SkyWayRoom@objc(pl)RoomPublicationDelegate(im)publication:connectionStateDidChange:)
///
/// @param string 送信する文字列
- (void)writeString:(NSString* _Nonnull)string
    __attribute__((deprecated("SkyWayRoom "
                              "v3.0.0で非推奨となりました。`LocalDataStream.writeString(_:"
                              "completion:)`をご利用ください。")));

/// データを送信します。
///
/// Subscribe側で受け取ることができるのは、データ通信の接続完了以降に書き込まれたデータであることに注意してください。
/// 接続完了のタイミングを検知したい場合は以下のイベントをご利用ください。
///
/// Core SDKをご利用の場合:
/// [SKWPublicationDelegate.publication:connectionStateDidChange:](../Protocols/SKWPublicationDelegate.html#/c:objc(pl)SKWPublicationDelegate(im)publication:connectionStateDidChange:)
///
/// Room SDKをご利用の場合:
/// [RoomPublicationDelegate.publication(_:connectionStateDidChange:)](../../room/Protocols/RoomPublicationDelegate.html#/c:@M@SkyWayRoom@objc(pl)RoomPublicationDelegate(im)publication:connectionStateDidChange:)
///
/// @param data 送信するデータ
- (void)writeData:(NSData* _Nonnull)data
    __attribute__((deprecated("SkyWayRoom "
                              "v3.0.0で非推奨となりました。`LocalDataStream.writeData(_:completion:"
                              ")`をご利用ください。")));

/// 文字列を送信します。
///
/// Subscribe側で受け取ることができるのは、データ通信の接続完了以降に書き込まれたデータであることに注意してください。
/// 接続完了のタイミングを検知したい場合は以下のイベントをご利用ください。
///
/// Core SDKをご利用の場合:
/// [SKWPublicationDelegate.publication:connectionStateDidChange:](../Protocols/SKWPublicationDelegate.html#/c:objc(pl)SKWPublicationDelegate(im)publication:connectionStateDidChange:)
///
/// Room SDKをご利用の場合:
/// [RoomPublicationDelegate.publication(_:connectionStateDidChange:)](../../room/Protocols/RoomPublicationDelegate.html#/c:@M@SkyWayRoom@objc(pl)RoomPublicationDelegate(im)publication:connectionStateDidChange:)
///
/// @param string 送信する文字列
/// @param completion 完了コールバック
- (void)writeString:(NSString* _Nonnull)string
         completion:(SKWLocalDataStreamCompletion _Nullable)completion;

/// データを送信します。
///
/// Subscribe側で受け取ることができるのは、データ通信の接続完了以降に書き込まれたデータであることに注意してください。
/// 接続完了のタイミングを検知したい場合は以下のイベントをご利用ください。
///
/// Core SDKをご利用の場合:
/// [SKWPublicationDelegate.publication:connectionStateDidChange:](../Protocols/SKWPublicationDelegate.html#/c:objc(pl)SKWPublicationDelegate(im)publication:connectionStateDidChange:)
///
/// Room SDKをご利用の場合:
/// [RoomPublicationDelegate.publication(_:connectionStateDidChange:)](../../room/Protocols/RoomPublicationDelegate.html#/c:@M@SkyWayRoom@objc(pl)RoomPublicationDelegate(im)publication:connectionStateDidChange:)
///
/// @param data 送信するデータ
/// @param completion 完了コールバック
- (void)writeData:(NSData* _Nonnull)data
       completion:(SKWLocalDataStreamCompletion _Nullable)completion;

@end

#endif /* SKWLocalDataStream_h */
