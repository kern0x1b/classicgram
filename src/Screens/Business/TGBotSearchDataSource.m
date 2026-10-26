#import "TGBotSearchDataSource.h"
#import "TGTableRow.h"
#import "TGStrings.h"

@implementation TGBotSearchDataSource

- (BOOL)isSearching {
	return self.state == TGBotSearchStateSearching;
}

- (void)setQuery:(NSString *)text {
	if (self.onQueryChanged)
		self.onQueryChanged(text);
}

- (NSString *)footerText {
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

- (NSArray *)resultRows {
	if (self.state != TGBotSearchStateFound)
		return @[];
	int64_t userId = self.resultUserId;
	NSString *name = self.resultName;
	NSString *username = self.resultUsername;
	NSString *title = name.length ? name : username;
	NSString *subtitle = [NSString stringWithFormat:@"@%@", username];
	__weak typeof(self) weakSelf = self;
	TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:@"botSearch.result"
		title:title
		subtitle:subtitle
		action:^{
			TGBotSearchDataSource *strongSelf = weakSelf;
			if (strongSelf.onPick)
				strongSelf.onPick(userId, name);
		}];
	return @[ row ];
}

@end
