#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "TGMessageLayout.h"

UIImage *TGMessageLayoutBubbleArtwork(BOOL tall, BOOL outgoing);

@class TGMessageItem;
@class TGChatLayoutContext;

@interface TGMessageLayoutBuilder : NSObject

+ (TGMessageLayout *)layoutForItem:(TGMessageItem *)item
						   context:(TGChatLayoutContext *)context;

@end
