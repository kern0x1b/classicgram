#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, TGCallEndReason) {
	TGCallEndReasonNone,
	TGCallEndReasonDeclined,
	TGCallEndReasonNoAnswer,
	TGCallEndReasonDisconnected,
	TGCallEndReasonCallEnded,
	TGCallEndReasonMovedToGroupCall,
	TGCallEndReasonFailed,
};
