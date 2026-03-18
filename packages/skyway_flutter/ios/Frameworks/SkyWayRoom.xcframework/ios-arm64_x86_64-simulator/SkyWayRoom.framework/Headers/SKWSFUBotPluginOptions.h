//
//  SKWSFUBotPluginOption.h
//  SkyWay
//
//  Created by takemasa kaji on 2025/07/23.
//  Copyright © 2025 NTT Communications. All rights reserved.
//

#import <Foundation/Foundation.h>

/// SFUBotPluginオプション
NS_SWIFT_NAME(SFUBotPluginOptions)
@interface SKWSFUBotPluginOptions : NSObject

/// SFUサーバの宛先ドメインを指定できます。
///
/// 指定のない場合はデフォルトの値が指定されて接続されます。
@property(nonatomic) NSString* _Nullable domain;

/// APIのバージョンを指定できます。
///
/// 指定のない場合または0が指定された場合は、デフォルトの値が使用されます。
@property(nonatomic) int version;

/// セキュアな通信を行うかどうかを指定できます。
///
/// 指定のない場合は`true`が設定されます。
@property(nonatomic) bool secure;

/// イニシャライザ
- (id _Nonnull)init;

@end
