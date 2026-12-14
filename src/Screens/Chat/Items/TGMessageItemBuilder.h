#import <Foundation/Foundation.h>
#import "TGMessage.h"

@class TGMessageItem;
@class TGMessageItemResolvedInputs;
@class TGMessagePresentation;

TGMessageContentKind TGMessageItemBuilderKind(NSString *kind, NSString *restrictionReason, BOOL isService);

@interface TGMessageItemBuilder : NSObject

+ (TGMessageItem *)itemFromPresentation:(TGMessagePresentation *)presentation
								 chatId:(int64_t)chatId
						reuseIdentifier:(NSString *)reuseIdentifier
						   albumMembers:(NSArray *)albumMembers
							   resolved:(TGMessageItemResolvedInputs *)resolved;

@end
