#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, TGCallEndReason) {
	TGCallEndReasonNone,
	TGCallEndReasonFailed,
	TGCallEndReasonMissed,
	TGCallEndReasonDeclined,
	TGCallEndReasonDisconnected,
	TGCallEndReasonHungUp,
	TGCallEndReasonMovedToGroupCall,
};
