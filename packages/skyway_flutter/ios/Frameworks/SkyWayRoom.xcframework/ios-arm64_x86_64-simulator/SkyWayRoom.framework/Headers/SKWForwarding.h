//
//  SKWForwarding_h
//  SkyWay
//
//  Created by sandabu on 2022/03/23.
//  Copyright © 2022 NTT DOCOMO BUSINESS, Inc. All rights reserved.
//

#ifndef SKWForwarding_h
#define SKWForwarding_h

#ifdef SKYWAY_ROOM
#import "SKWPublication.h"
#else
#import "SkyWayCore.h"
#endif

/// フォワーディング状態
typedef NS_ENUM(NSUInteger, SKWForwardingState) {
    /// フォワード状態
    SKWForwardingStateStarted,
    /// フォワード停止状態
    SKWForwardingStateStopped,
} NS_SWIFT_NAME(ForwardingState);

/// フォワードコンフィグ
NS_SWIFT_NAME(ForwardingConfigure)
@interface SKWForwardingConfigure : NSObject

/// フォワードしたPublicationをSubscribeできる最大人数
///
/// デフォルトは10人で、最大値は99です。詳しくはこちらをご覧ください。
///
/// https://skyway.ntt.com/ja/docs/user-guide/sfu/
@property(nonatomic) int maxSubscribers;

/// イニシャライザ
- (id _Nonnull)init;

@end

@class SKWForwarding;
/// フォワーディングイベントデリゲート
NS_SWIFT_NAME(ForwardingDelegate)
@protocol SKWForwardingDelegate <NSObject>
@optional

/// フォワーディングが停止した後にコールされるイベント
/// @param forwarding 停止したフォワーディング
- (void)forwardingDidStop:(SKWForwarding* _Nonnull)forwarding;
@end

/// フォワーディング
///
/// Botがフォワードした時に取得できます。
NS_SWIFT_NAME(Forwarding)
@interface SKWForwarding : NSObject

/// Forwarding識別子
///
/// RelayingPublicationのidと同じです。
@property(nonatomic, readonly) NSString* _Nonnull identifier;

/// Forwardingの状態
@property(nonatomic, readonly) SKWForwardingState state;

/// コンフィグ
@property(nonatomic, readonly) SKWForwardingConfigure* _Nonnull configure;

/// Forwarding対象(オリジナル)のPublication
@property(nonatomic, readonly) SKWPublication* _Nonnull originPublication;

/// Forwardingを表すPublication
@property(nonatomic, readonly) SKWPublication* _Nonnull relayingPublication;

/// イベントデリデート
@property(weak, nonatomic) id<SKWForwardingDelegate> _Nullable delegate;

- (id _Nonnull)init NS_UNAVAILABLE;

@end

#endif /* SKWForwarding_h */
