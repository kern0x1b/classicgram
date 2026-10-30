#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class TGMessagePresentation;

BOOL TGMessageIsChatUpgradeMarker(TGMessagePresentation *_Nullable message);
NSArray<TGMessagePresentation *> *TGMessagesWithChatUpgradeMarkersRemoved(NSArray<TGMessagePresentation *> *messages);

NS_ASSUME_NONNULL_END
