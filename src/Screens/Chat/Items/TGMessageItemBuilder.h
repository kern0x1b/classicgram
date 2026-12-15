#import <Foundation/Foundation.h>
#import "TDLib.h"
#import "TGMessage.h"
#import "TGBubbleReuseIdentifier.h"

@class TGMessageItem;
@class TGMessageItemResolvedInputs;
@class TGMessagePresentation;

TGMessageContentKind TGMessageItemBuilderKind(TDMessageContentKind kind, NSString *restrictionReason, BOOL isService);

@interface TGMessageItemBuilder : NSObject

+ (TGMessageItem *)itemFromPresentation:(TGMessagePresentation *)presentation
								 chatId:(int64_t)chatId
						cellKind:(TGBubbleCellKind)cellKind
							  cellClass:(Class)cellClass
						   albumMembers:(NSArray *)albumMembers
							   resolved:(TGMessageItemResolvedInputs *)resolved;

@end
