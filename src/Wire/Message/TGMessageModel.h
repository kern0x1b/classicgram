#import <Foundation/Foundation.h>

@class TDMessage;

NS_ASSUME_NONNULL_BEGIN

extern NSString *const TGMessageModelKey;

TDMessage * _Nullable TGMessageModel(id _Nullable message);

NSNumber *_Nullable TGMessagePinnedTargetId(id _Nullable message);
NSNumber *_Nullable TGMessageOldBackgroundId(id _Nullable message);
NSNumber *_Nullable TGMessageBackgroundId(id _Nullable message);
BOOL TGMessageBackgroundOnlyForSelf(id _Nullable message);
NSString *TGMessageSuggestedPostPrice(id _Nullable message);
BOOL TGMessagePaidMediaUnlocked(id _Nullable content);

NS_ASSUME_NONNULL_END
