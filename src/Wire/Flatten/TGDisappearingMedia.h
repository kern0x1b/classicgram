#import <Foundation/Foundation.h>

@class TDMessage;
@class TDMessageContent;

BOOL TGMediaContentDisappears(TDMessageContent *content);

BOOL TGMessageDisappearsTyped(TDMessage *message);

NSString *TGDisappearingMediaLabel(TDMessageContent *content);
