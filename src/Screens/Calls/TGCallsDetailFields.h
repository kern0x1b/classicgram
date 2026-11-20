#import <Foundation/Foundation.h>

@class TGCallHistoryItem;
@class UIImage;

NSString *TGCallsDetailCallTitle(TGCallHistoryItem *call);
NSString *TGCallsDetailCallDate(TGCallHistoryItem *call);
UIImage *TGCallsDetailCallImage(TGCallHistoryItem *call);
BOOL TGCallsDetailCallMissed(TGCallHistoryItem *call);
BOOL TGCallsDetailCallAnswered(TGCallHistoryItem *call);
