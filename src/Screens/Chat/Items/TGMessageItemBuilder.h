#import <Foundation/Foundation.h>

@class TGMessageItem;
@class TGMessageItemResolvedInputs;
@class TGMessagePresentation;

@interface TGMessageItemBuilder : NSObject

+ (TGMessageItem *)itemFromPresentation:(TGMessagePresentation *)presentation
								 chatId:(int64_t)chatId
						reuseIdentifier:(NSString *)reuseIdentifier
						   albumMembers:(NSArray *)albumMembers
							   resolved:(TGMessageItemResolvedInputs *)resolved;

+ (TGMessageItem *)itemFromFlatMessage:(NSDictionary *)flat
								chatId:(int64_t)chatId
					   reuseIdentifier:(NSString *)reuseIdentifier
						  albumMembers:(NSArray *)albumMembers
							  resolved:(TGMessageItemResolvedInputs *)resolved;

@end
