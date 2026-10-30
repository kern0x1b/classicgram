#ifndef TG_HOST_TESTS_FLATTEN_MESSAGE_FIXTURE_H
#define TG_HOST_TESTS_FLATTEN_MESSAGE_FIXTURE_H

#import "../../src/Wire/Flatten/TGFlattenContext.h"
#import "TGMessageItem.h"
#import "TGMessageItemBuilder.h"
#import "TGMessageItemResolvedInputs.h"
#import "TGMessagePresentation.h"

TGFlattenContext *TGFlattenMessageFixtureContext(void);
NSDictionary *TGFlattenMessageFixtureWithTypedMessage(NSDictionary *flat);
TDMessage *TGFlattenMessageFixtureMessage(NSDictionary *json);
TGMessagePresentation *TGFlattenMessageFixturePresentation(NSDictionary *flat);

@interface TGMessageItemBuilder (TGFlatFixture)
+ (TGMessageItem *)itemFromFlatMessage:(NSDictionary *)flat
								chatId:(int64_t)chatId
					   reuseIdentifier:(NSString *)reuseIdentifier
						  albumMembers:(NSArray *)albumMembers
							  resolved:(TGMessageItemResolvedInputs *)resolved;
@end

#endif
