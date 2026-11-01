#import "TGDecodeFaultLog.h"

static const NSUInteger TGDecodeFaultLogCapacityBytes = 64 * 1024;

@implementation TGDecodeFaultLog {
	NSString *_path;
	NSString *_text;
}

- (instancetype)initWithPath:(NSString *)path {
	self = [super init];
	if (self) {
		_path = [path copy];
		_text = [self storedText];
	}
	return self;
}

- (NSString *)storedText {
	if (![[NSFileManager defaultManager] fileExistsAtPath:_path])
		return @"";
	NSError *error = nil;
	NSString *stored = [NSString stringWithContentsOfFile:_path encoding:NSUTF8StringEncoding error:&error];
	if (!stored) {
		NSLog(@"TGDecodeFaultLog: could not read %@: %@", _path, error);
		return @"";
	}
	return stored;
}

- (void)appendLine:(NSString *)line {
	NSString *grown = [_text stringByAppendingFormat:@"%@\n", line];
	while ([grown lengthOfBytesUsingEncoding:NSUTF8StringEncoding] > TGDecodeFaultLogCapacityBytes) {
		NSRange firstLineEnd = [grown rangeOfString:@"\n"];
		grown = firstLineEnd.location == NSNotFound ? @"" : [grown substringFromIndex:NSMaxRange(firstLineEnd)];
	}
	_text = grown;
	NSError *error = nil;
	if (![grown writeToFile:_path atomically:YES encoding:NSUTF8StringEncoding error:&error])
		NSLog(@"TGDecodeFaultLog: could not write %@: %@", _path, error);
}

- (NSString *)contents {
	return _text;
}

@end
