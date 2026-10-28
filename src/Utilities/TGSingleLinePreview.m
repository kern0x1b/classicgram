#import "TGSingleLinePreview.h"

NSString *TGSingleLinePreviewText(NSString *text) {
	if (![text isKindOfClass:[NSString class]] || !text.length)
		return text;

	NSMutableArray *words = [NSMutableArray array];
	for (NSString *word in [text componentsSeparatedByCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]]) {
		if (word.length)
			[words addObject:word];
	}
	return [words componentsJoinedByString:@" "];
}
