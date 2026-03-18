//
//  SKWLocalAudioStream_h
//  SkyWay
//
//  Created by sandabu on 2022/03/10.
//  Copyright © 2022 NTT DOCOMO BUSINESS, Inc. All rights reserved.
//

#ifndef SKWLocalAudioStream_h
#define SKWLocalAudioStream_h

#import <AVFoundation/AVFoundation.h>

#import "SKWLocalStream.h"

/// LocalAudioStreamクラス
///
/// Sourceの`createStream()`から生成してください。
NS_SWIFT_NAME(LocalAudioStream)
@interface SKWLocalAudioStream : SKWLocalStream

/// 直近100msにおける最大音量を取得します（値の範囲：0.0-1.0）。
///
/// 対向側にSubscribeされるまでは 0.0 を返します。
- (double)getAudioLevel;

@end

#endif /* SKWLocalAudioStream_h */
