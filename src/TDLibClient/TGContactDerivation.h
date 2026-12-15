#import <Foundation/Foundation.h>
#import "TDCanSendMessageToUserResult.h"

@class TDAcceptedGiftTypes;
@class TDBlockList;

NS_ASSUME_NONNULL_BEGIN

BOOL TGContactAcceptsGifts(TDAcceptedGiftTypes *types);
BOOL TGContactAcceptsPremiumGift(TDAcceptedGiftTypes *types);
BOOL TGContactIsBlocked(TDBlockList *_Nullable blockList);
NSString *_Nullable TGContactCanSendBlockReason(TDCanSendMessageToUserResultKind kind);

NS_ASSUME_NONNULL_END
