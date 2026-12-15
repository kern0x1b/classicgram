#import "TGMentionSuggestionFields.h"
#import "TDLib.h"
#import "TGGroupsDerivation.h"

@implementation TGMentionSuggestionRow
@end

static NSString *TGMentionSuggestionName(TGMentionSuggestionRow *row) {
	if ([row.candidate isKindOfClass:TDQuickReplyShortcut.class])
		return ((TDQuickReplyShortcut *)row.candidate).name;
	return TGMentionCandidateName(row.candidate);
}

static NSString *TGMentionSuggestionUsername(TGMentionSuggestionRow *row) {
	return [row.candidate isKindOfClass:TDUser.class] ? TGMentionCandidateUsername(row.candidate) : @"";
}

NSString *TGMentionSuggestionTitle(TGMentionSuggestionRow *row) {
	NSString *name = TGMentionSuggestionName(row);
	if (name.length)
		return name;
	NSString *username = TGMentionSuggestionUsername(row);
	return username.length ? [NSString stringWithFormat:@"@%@", username] : @"";
}

NSString *TGMentionSuggestionSubtitle(TGMentionSuggestionRow *row) {
	NSString *username = TGMentionSuggestionUsername(row);
	if (!username.length || !TGMentionSuggestionName(row).length)
		return @"";
	return [NSString stringWithFormat:@"@%@", username];
}
