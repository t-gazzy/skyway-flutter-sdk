//
//  SKWRemoteAudioStream_h
//  SkyWay
//
//  Created by sandabu on 2022/03/22.
//  Copyright © 2022 NTT DOCOMO BUSINESS, Inc. All rights reserved.
//

#ifndef SKWRemoteAudioStream_h
#define SKWRemoteAudioStream_h

#import "SKWRemoteStream.h"

/// RemoteAudioStreamクラス
NS_SWIFT_NAME(RemoteAudioStream)
@interface SKWRemoteAudioStream : SKWRemoteStream

//@property(nonatomic) double volume;

/// 直近100msにおける最大音量を取得します（値の範囲：0.0-1.0）。
- (double)getAudioLevel;

@end

#endif /* SKWRemoteAudioStream_h */
