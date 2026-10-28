#import <UIKit/UIKit.h>

@class TGCallHistoryItem;

NSString *TGCallsInitials(NSString *name);
NSString *TGCallsDisplayName(NSString *name);
UIColor *TGCallsMissedColour(void);
NSString *TGCallsDurationText(NSInteger seconds);
NSString *TGCallsKindText(TGCallHistoryItem *call);
NSString *TGCallsSubtitleText(TGCallHistoryItem *call);
