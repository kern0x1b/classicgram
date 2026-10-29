#import <Foundation/Foundation.h>

@class TDMessageContent;

BOOL TGMediaContentDisappears(TDMessageContent *content);

BOOL TGMessageDisappears(NSDictionary *message);

NSString *TGDisappearingMediaLabel(TDMessageContent *content);
