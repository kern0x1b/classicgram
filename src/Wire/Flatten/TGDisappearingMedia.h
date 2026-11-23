#import <Foundation/Foundation.h>

@class TDMessage;
@class TDMessageContent;

BOOL TGMediaContentDisappears(TDMessageContent *content);

BOOL TGMessageDisappears(NSDictionary *message);
BOOL TGMessageDisappearsTyped(TDMessage *message);

NSString *TGDisappearingMediaLabel(TDMessageContent *content);
