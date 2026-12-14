#import <Foundation/Foundation.h>

@class TGMessageItem;
@class TGMessageItemResolvedInputs;
@class TGMessagePresentation;

@interface TGMessageItemBuilder : NSObject

+ (TGMessageItem *)itemFromPresentation:(TGMessagePresentation *)presentation
								 chatId:(int64_t)chatId
						reuseIdentifier:(NSString *)reuseIdentifier
							  cellClass:(Class)cellClass
						   albumMembers:(NSArray *)albumMembers
							   resolved:(TGMessageItemResolvedInputs *)resolved;

@end
