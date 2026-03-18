//
//  SKWContext_h
//  SkyWay
//
//  Created by sandabu on 2022/02/04.
//  Copyright © 2022 NTT DOCOMO BUSINESS, Inc. All rights reserved.
//

#ifndef SKWContext_h
#define SKWContext_h

#import <Foundation/Foundation.h>
#import "SKWContextOptions.h"
#import "SKWPlugin.h"
#import "Type.h"

/// Contextイベントデリゲート
NS_SWIFT_NAME(ContextDelegate)
@protocol SKWContextDelegate <NSObject>
@optional

/// SkyWayサーバと再接続開始後にコールされるイベント
- (void)startReconnecting;

/// SkyWayサーバと再接続成功後にコールされるイベント
- (void)reconnectingSucceeded;

/// トークンが期限切れにより失効した後にコールされるイベント
- (void)tokenExpired;

/// トークンの失効が切れる前にコールされるイベント
///
/// このイベントがどの程度前にコールされるかの時間は`ContextOptions`の`token`から設定できます。
- (void)shouldUpdateToken;

/// SkyWay内部で回復不能なエラーが発生した後にコールされるイベント
///
/// 再度ご利用いただくためには、インターネット接続状況を確認した上で`dispose(completion:)`をコールして完了コールバックを待った後、再度`setup(withToken:options:completion:)`をコールし直してください。
///
/// また、`dispose(completion:)`をコール後はそれまでSDKで生成されたリソースにアクセスしないでください。クラッシュする可能性があります。
///
/// @param error エラー
- (void)fatalErrorOccurred:(NSError* _Nonnull)error;

@end

/// SkyWay全体の設定、取得を行うStaticなコンテキスト
NS_SWIFT_NAME(Context)
@interface SKWContext : NSObject

typedef void (^SKWContextSetupCompletion)(NSError* _Nullable);
typedef void (^SKWContextDisposeCompletion)(NSError* _Nullable);

// NoiseCanceller module使うためSKWContextの方に定義
@property(class, nonatomic, copy, readonly, nullable) NSString* authToken;
@property(class, nonatomic, copy, readonly, nullable) NSString* appID;
@property(class, nonatomic, assign, readonly) BOOL isSetup;
@property(class, nonatomic, readonly) BOOL isTokenSfuEnabled;

@property(class, nonatomic, readonly) NSArray<SKWPlugin*>* _Nonnull plugins;

- (id _Nonnull)init NS_UNAVAILABLE;

/// イベントデリゲート
@property(class, weak, nonatomic) id<SKWContextDelegate> _Nullable delegate;

/// SkyWayの初期化をします。
///
/// SkyWayを利用するためには必ずこのAPIをコールする必要があります。
///
/// @param token JWT形式のSkyWayAuthToken
/// @param options 初期化オプション
/// @param completion 完了コールバック
+ (void)setupWithToken:(NSString* _Nonnull)token
               options:(SKWContextOptions* _Nullable)options
            completion:(SKWContextSetupCompletion _Nullable)completion;

/// SkyWayの初期化をします。
///
/// - Warning:
/// このメソッドは、クイックスタートなどアプリの動作を確認する際に利用するためのものです。
/// 認証情報の漏洩を防ぐため、このメソッドをリリース版アプリで利用することは控えてください。
///
/// @param appId アプリケーションID
/// @param secretKey シークレットキー
/// @param options 初期化オプション
/// @param completion 完了コールバック
+ (void)setupForDevWithAppId:(NSString* _Nonnull)appId
                   secretKey:(NSString* _Nonnull)secretKey
                     options:(SKWContextOptions* _Nullable)options
                  completion:(SKWContextSetupCompletion _Nullable)completion;

/// SkyWayAuthTokenを更新します。
///
/// @param token 新しいSkyWayAuthToken
/// @return 更新成功かどうか
+ (bool)updateToken:(NSString* _Nonnull)token;

/// [内部向けAPI]
///
/// このAPIは内部向けのものであり、サポート対象外です。
+ (void)_updateRTCConfig:(SKWContextOptionsRTCConfig* _Nonnull)config;

/// プラグインを登録します。
///
/// @param plugin プラグイン
+ (void)registerPlugin:(SKWPlugin* _Nonnull)plugin;

/// コンテキストを破棄し、全ての接続を切断します。
///
/// SkyWayの利用が不要になった時にコールしてください。
///
/// Dispose完了後にSDKで生成されたリソースにアクセスしないでください。
///
/// `setup(withToken:options:completion)`を再度コールすることで利用可能になります。
///
/// @param completion 完了コールバック
+ (void)disposeWithCompletion:(SKWContextDisposeCompletion _Nullable)completion;

@end

#endif /* SKWContext_h */
