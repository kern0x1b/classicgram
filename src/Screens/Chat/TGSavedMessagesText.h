#import <Foundation/Foundation.h>
#import "TDLib.h"

@class TDSearchMessagesFilter;
@class TDSavedMessagesTag;
@class TDSavedMessagesTopic;

TDSearchMessagesFilter *TGSavedFilterForScope(NSInteger scope);
NSString *TGSavedEmptyTitleForScope(NSInteger scope);
NSString *TGSavedEmptyTextForScope(NSInteger scope);
NSString *TGSavedKindLabel(TDMessageContentKind kind);
NSString *TGSavedShortText(NSDictionary *message, NSUInteger limit);
NSString *TGSavedTopicKind(TDSavedMessagesTopic *topic);
NSString *TGSavedTagEmoji(TDSavedMessagesTag *tag);
int64_t TGSavedTagCustomEmojiId(TDSavedMessagesTag *tag);
