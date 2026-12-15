#import "TGLoginPhoneFormat.h"
#import "TGPhoneFormat.h"

@implementation TGLoginPhoneFormat

+ (NSString *)groupDigits:(NSString *)digits groups:(const int *)groups groupCount:(int)groupCount separator:(NSString *)separator parenthesiseFirst:(BOOL)parenthesiseFirst {
	NSMutableString *result = [NSMutableString string];
	NSInteger position = 0;
	for (NSInteger i = 0; i < groupCount && position < digits.length; i++) {
		NSInteger length = (NSUInteger)groups[i];
		if (position + length > digits.length)
			length = digits.length - position;
		NSString *chunk = [digits substringWithRange:NSMakeRange(position, length)];
		if (i == 0 && parenthesiseFirst) {
			[result appendFormat:@"(%@", chunk];
			if (position + length < digits.length || length == (NSUInteger)groups[0])
				[result appendString:@")"];
		} else {
			if (result.length > 0)
				[result appendString:i == 1 ? @" " : separator];
			[result appendString:chunk];
		}
		position += length;
	}
	if (position < digits.length)
		[result appendFormat:@"%@%@", separator, [digits substringFromIndex:position]];
	return result;
}

+ (NSString *)digitsOf:(NSString *)string {
	if (string.length == 0)
		return @"";
	NSMutableString *result = [NSMutableString stringWithCapacity:string.length];
	for (NSInteger i = 0; i < string.length; i++) {
		unichar c = [string characterAtIndex:i];
		if (c >= '0' && c <= '9')
			[result appendFormat:@"%C", c];
	}
	return result;
}

+ (NSString *)nationalFromPhoneFormatsForDialDigits:(NSString *)dialDigits nationalDigits:(NSString *)nationalDigits {
	if (dialDigits.length == 0)
		return nil;
	TGPhoneFormat *formatter = [TGPhoneFormat instance];
	if (formatter == nil)
		return nil;

	NSString *full = [formatter format:[NSString stringWithFormat:@"+%@%@", dialDigits, nationalDigits]
						  implicitPlus:NO];
	if (![full hasPrefix:@"+"])
		return nil;

	NSString *body = [full substringFromIndex:1];
	NSInteger consumed = 0;
	NSInteger index = 0;
	while (index < body.length && consumed < dialDigits.length) {
		unichar c = [body characterAtIndex:index];
		if (c >= '0' && c <= '9')
			consumed++;
		index++;
	}
	if (consumed != dialDigits.length)
		return nil;

	NSString *rest = [[body substringFromIndex:index]
		stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@" -"]];
	if (![[self digitsOf:rest] isEqualToString:nationalDigits])
		return nil;
	return rest;
}

+ (NSString *)formatNationalNumber:(NSString *)nationalDigits dialDigits:(NSString *)dialDigits {
	if (nationalDigits.length == 0)
		return @"";
	NSString *fromData = [self nationalFromPhoneFormatsForDialDigits:dialDigits nationalDigits:nationalDigits];
	if (fromData.length != 0)
		return fromData;
	if ([dialDigits isEqualToString:@"1"]) {
		static const int groups[] = {3, 3, 4};
		return [self groupDigits:nationalDigits groups:groups groupCount:3 separator:@"-" parenthesiseFirst:YES];
	}
	if ([dialDigits isEqualToString:@"7"]) {
		static const int groups[] = {3, 3, 2, 2};
		return [self groupDigits:nationalDigits groups:groups groupCount:4 separator:@"-" parenthesiseFirst:NO];
	}
	return nationalDigits;
}

@end
