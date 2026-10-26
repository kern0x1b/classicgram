#import "TGChatActionPhraseComposer.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGChatActionTypingVerb(void) {
	return TGStr_Chat_TypingVerb();
}

NSString *TGComposeChatActionDisplayPhrase(NSArray<NSString *> *displayNames, NSArray<NSString *> *allPhrases) {
	if (!allPhrases.count)
		return @"";

	NSString *firstName = displayNames.firstObject ?: @"";
	NSString *firstPhrase = allPhrases.firstObject ?: @"";
	if (allPhrases.count == 1)
		return TGStr_Chat_TypingSingleUserFormat(firstName, firstPhrase);

	BOOL sameKind = YES;
	for (NSString *phrase in allPhrases) {
		if (![phrase isEqualToString:firstPhrase]) {
			sameKind = NO;
			break;
		}
	}
	NSString *verb = sameKind ? firstPhrase : TGChatActionTypingVerb();

	if (allPhrases.count == 2) {
		NSString *secondName = displayNames.count > 1 ? displayNames[1] : @"";
		return TGStr_Chat_TypingTwoUsersFormat(firstName, secondName, verb);
	}

	NSInteger othersCount = (NSInteger)allPhrases.count - 1;
	return TGStr_Chat_TypingUserAndOthersFormat(firstName, [@(othersCount) stringValue], verb);
}
