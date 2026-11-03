#import "TGBotSearchScreenBridge.h"
#import "TGBotSearchContent.h"
#import "TGStrings.h"

@interface TGBotSearchResultRow : NSObject <TGBotSearchItem>

@property (nonatomic, copy) NSString *rowId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *subtitle;

@end

@implementation TGBotSearchResultRow

@end

@implementation TGBotSearchScreenBridge

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	completion(nil);
}

- (TGBotSearchContent *)content {
	TGBotSearchContent *content = [[TGBotSearchContent alloc] init];
	content.footerText = [self footerForState];
	content.isSearching = self.state == TGBotSearchStateSearching;
	content.resultRows = [self resultRowsForState];
	return content;
}

- (NSString *)footerForState {
	switch (self.state) {
		case TGBotSearchStateNotFound:
			return TGStr_ChatbotSetup_BotNotFoundStatus();
		case TGBotSearchStateLookupFailed:
			return TGStr_ChatbotSetup_BotLookupFailed();
		case TGBotSearchStateNotBot:
			return TGStr_ChatbotSetup_UsernameIsNotBot();
		case TGBotSearchStateNotEligible:
			return TGStr_ChatbotSetup_BotCannotConnect();
		default:
			return nil;
	}
}

- (NSArray *)resultRowsForState {
	if (self.state != TGBotSearchStateFound)
		return @[];
	NSString *name = self.resultName;
	NSString *username = self.resultUsername;
	TGBotSearchResultRow *row = [[TGBotSearchResultRow alloc] init];
	row.rowId = @"botSearch.result";
	row.title = name.length ? name : username;
	row.subtitle = [NSString stringWithFormat:@"@%@", username];
	return @[ row ];
}

- (void)setQuery:(NSString *)value {
	if (self.onQueryChanged)
		self.onQueryChanged(value);
}

- (void)selectItem:(id<TGBotSearchItem>)item {
	if (self.onPick)
		self.onPick(self.resultUserId, self.resultName);
}

@end
