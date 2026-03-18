//
//  SkyWayRoom.h
//  SkyWay
//
//  Created by sandabu on 2020/09/02.
//  Copyright © 2020 NTT DOCOMO BUSINESS, Inc. All rights reserved.
//

#import <Foundation/Foundation.h>
#define SKYWAY_ROOM

//! Project version number for SkyWayRoom.
FOUNDATION_EXPORT double SkyWayRoomVersionNumber;

//! Project version string for SkyWayRoom.
FOUNDATION_EXPORT const unsigned char SkyWayRoomVersionString[];

// In this header, you should import all the public headers of your framework using statements like #import "SkyWayRoom/PublicHeader.h"

////////////
/// Core ///
////////////
#import "SKWChannel.h"
#import "SKWLocalPerson.h"
#import "SKWPublication.h"
#import "SKWRemoteMember.h"
#import "SKWUnknownMember.h"
#import "SKWSubscription.h"

// Context
#import "SKWContext.h"

// Stream
#import "SKWLocalAudioStream.h"
#import "SKWLocalDataStream.h"
#import "SKWLocalStream.h"
#import "SKWLocalVideoStream.h"
#import "SKWRemoteAudioStream.h"
#import "SKWRemoteDataStream.h"
#import "SKWRemoteStream.h"
#import "SKWRemoteVideoStream.h"
#import "SKWStream.h"

// Plugin
#import "SKWPlugin.h"
#import "SKWRemotePerson.h"

// View
#import "SKWCameraPreviewView.h"
#import "SKWVideoView.h"

// Media
#import "SKWAudioSource.h"
#import "SKWCameraVideoSource.h"
#import "SKWCustomFrameVideoSource.h"
#import "SKWDataSource.h"
#import "SKWFileVideoSource.h"
#import "SKWMicrophoneAudioSource.h"
#import "SKWVideoSource.h"

// Type
#import "SKWCodec.h"
#import "SKWEncoding.h"
#import "SKWErrorFactory.h"
#import "SKWLogger.h"
#import "SKWPublicationOptions.h"
#import "SKWSubscriptionOptions.h"
#import "SKWWebRTCStats.h"
#import "SKWWebRTCStatsReport.h"
#import "Type.h"

// Setting
#import "SKWAudioSettings.h"

//////////////
/// SFUBot ///
//////////////
#import "SKWSFUBotPlugin.h"
#import "SKWSFUBotMember.h"
#import "SKWSFUBotPluginOptions.h"
