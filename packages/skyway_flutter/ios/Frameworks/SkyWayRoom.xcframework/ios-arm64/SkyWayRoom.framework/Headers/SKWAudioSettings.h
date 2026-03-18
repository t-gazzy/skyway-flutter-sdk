//
//  SKWAudioSettings.h
//  SkyWay
//
//  Created by takemasa kaji on 2025/01/17.
//  Copyright © 2025 NTT DOCOMO BUSINESS, Inc. All rights reserved.
//
#import <AVFoundation/AVAudioSession.h>
#import <Foundation/Foundation.h>

/// 音声入出力の設定クラス
NS_SWIFT_NAME(AudioSettings)
@interface SKWAudioSettings : NSObject

/// 現在使用されている`AVAudioSessionCategoryOptions`設定を返します。
///
/// @return 現在使用されている`AVAudioSessionCategoryOptions`
+ (AVAudioSessionCategoryOptions)currentCategoryOptions;

/// 音声出力先についての設定ができます。任意のタイミングで設定が可能です。
///
/// デフォルトの値は`AVAudioSessionCategoryOptionMixWithOthers`ですが、音声が疎通すると`AVAudioSessionCategoryOptionAllowBluetooth`となります。
///
/// ビルトインスピーカに切り替えたい場合は、`AVAudioSessionCategoryOptionsDefaultToSpeaker`を指定してください。
///
/// @param options AVAudioSessionCategoryOptions
/// @return 設定の更新に成功したかどうか
+ (BOOL)setCategoryOptions:(AVAudioSessionCategoryOptions)options;

/// 現在設定されている優先サンプルレートを返します。
///
/// @return 現在設定されている優先サンプルレート
+ (double)currentPreferredSampleRate;

/// 音声の優先サンプルレートを設定します。音声が疎通するタイミングで設定されている値が使用されます。
///
/// ノイズ抑制機能をご利用の場合、通話品質および処理の最適化のために16000を指定するのが望ましいです。
///
/// 特定のデバイスを使用する場合等、実際のサンプルレートは異なる場合があります。
///
/// @param preferredSampleRate 優先サンプルレート
/// @return 設定の更新に成功したかどうか
+ (BOOL)setPreferredSampleRate:(double)preferredSampleRate;

@end
