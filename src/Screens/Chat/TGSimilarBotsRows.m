#import "TGSimilarBotsRows.h"
#import "TGSimilarBotsRow.h"
#import "TGBotDerivation.h"
#import "TGStrings.h"
#import "TDLib.h"

TGSimilarBotsRow *TGSimilarBotRowFromUser(TDUser *user) {
	NSDictionary *bot = TGBotUserSummary(user);
	NSString *username = bot[@"username"];
	NSString *name = bot[@"name"];
	if (!name.length)
		name = username;
	if (!name.length)
		name = TGStr_Attachment_Bot();
	TGSimilarBotsRow *row = [[TGSimilarBotsRow alloc] init];
	row.title = name;
	row.subtitle = username.length ? [NSString stringWithFormat:@"@%@", username] : nil;
	row.userId = user.identifier;
	return row;
}
