#import <Foundation/Foundation.h>
@class TGMessageLayout;

@class TGMessageItem;
@class TGChatLayoutContext;

@interface TGMessageLayoutBuilder : NSObject

+ (TGMessageLayout *)layoutForItem:(TGMessageItem *)item
						   context:(TGChatLayoutContext *)context;

@end
