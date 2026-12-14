#import "TGMessageTextFormat.h"

NSString *TGFoldLineBreaks(NSString *text) {
	if ([text rangeOfString:@"\n"].location == NSNotFound)
		return text;
	NSArray *pieces = [text componentsSeparatedByCharactersInSet:
			[NSCharacterSet newlineCharacterSet]];
	NSMutableArray *kept = [NSMutableArray array];
	for (NSString *piece in pieces) {
		NSString *trimmed = [piece stringByTrimmingCharactersInSet:
				[NSCharacterSet whitespaceCharacterSet]];
		if (trimmed.length)
			[kept addObject:trimmed];
	}
	return [kept componentsJoinedByString:@" "];
}

BOOL TGTextIsRightToLeft(NSString *text) {
	NSInteger length = text.length;
	for (NSInteger i = 0; i < length; i++) {
		unichar c = [text characterAtIndex:i];
		if (c >= 0xD800 && c <= 0xDBFF) {
			i++;
			continue;
		}
		if ((c >= 0x0590 && c <= 0x08FF) ||
			(c >= 0xFB1D && c <= 0xFDFF) ||
			(c >= 0xFE70 && c <= 0xFEFF))
			return YES;
		if ((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
			(c >= 0x00C0 && c <= 0x058F) ||
			(c >= 0x0900 && c <= 0x1FFF) ||
			(c >= 0x2C00 && c <= 0xD7FF) ||
			(c >= 0xF900 && c <= 0xFB17))
			return NO;
	}
	return NO;
}
