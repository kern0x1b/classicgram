#import <Foundation/Foundation.h>

#import "TDLib.h"

NS_ASSUME_NONNULL_BEGIN

extern NSString *const TGMessageModelKey;

TDMessage * _Nullable TGMessageModel(id _Nullable message);
TDPoll *_Nullable TGMessagePoll(id _Nullable message);
TDFormattedText *_Nullable TGMessageContentFormattedText(TDMessageContent *_Nullable content);
NSArray<TDTextEntity *> *TGMessageTextEntities(TDMessage *_Nullable message, NSString *_Nullable text);
NSArray<TDTextEntity *> *TGMessageReplyEntities(TDMessage *_Nullable message);
NSArray<TDTextEntity *> *TGMessageFactCheckEntities(TDMessage *_Nullable message);
NSArray<TDTextEntity *> *TGMessagePollExplanationEntities(id _Nullable message);

NSDictionary *TGTextEntityTypeJSON(NSString *typeName, NSDictionary *_Nullable fields);
NSArray<TDTextEntity *> *TGTypedEntitiesFromWire(id _Nullable raw);
NSArray<TDTextEntity *> *TGShiftedTypedEntities(NSArray<TDTextEntity *> *entities, NSInteger shift);
TDTextEntity *_Nullable TGTypedEntityMake(NSInteger offset, NSInteger length, NSDictionary *typeJSON);

NSNumber *_Nullable TGMessagePinnedTargetId(id _Nullable message);
NSNumber *_Nullable TGMessageOldBackgroundId(id _Nullable message);
NSNumber *_Nullable TGMessageBackgroundId(id _Nullable message);
BOOL TGMessageBackgroundOnlyForSelf(id _Nullable message);
NSInteger TGMessageDestructTimer(id _Nullable message);
NSString *TGSavedPreview(TDMessage *_Nullable message);
NSString *TGMessageSuggestedPostPrice(id _Nullable message);
BOOL TGMessagePaidMediaUnlocked(id _Nullable content);
int64_t TGMessageSenderUserId(id _Nullable message);
int64_t TGMessageSenderChatId(id _Nullable message);

NS_ASSUME_NONNULL_END
