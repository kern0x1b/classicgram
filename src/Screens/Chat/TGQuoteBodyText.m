#import "TGQuoteBodyText.h"

#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGQuoteBodyText(NSString *inlineFragment,
	NSString *fetchedText,
	BOOL originalMissing) {
	if ([inlineFragment isKindOfClass:NSString.class] && [inlineFragment length])
		return inlineFragment;
	if (originalMissing)
		return TGStr_Message_DeletedMessage();
	if ([fetchedText isKindOfClass:NSString.class] && [fetchedText length])
		return fetchedText;
	return @"...";
}
