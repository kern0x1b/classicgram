#import <Foundation/Foundation.h>
#import "TDLib.h"

NS_ASSUME_NONNULL_BEGIN

@class TDMessage;
@class TDMessageContent;
@class TGFlattenContext;

NSString *TGMessagePreview(TDMessage *message, TGFlattenContext *context);
NSString *_Nullable TGMessageContentKindLabel(TDMessageContent *_Nullable content);
NSString *_Nullable TGMessageKindLabel(TDMessageContentKind kind);
BOOL TGMessageKindTakesCaption(TDMessageContentKind kind);

NS_ASSUME_NONNULL_END
