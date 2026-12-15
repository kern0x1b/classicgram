#import "TGVersionedCache.h"

NSDictionary *TGVersionedEnvelopeForPayload(id payload, NSInteger format) {
	return @{@"format" : @(format), @"payload" : payload};
}

id TGVersionedPayloadAtPath(NSString *path, NSInteger format, NSString *label) {
	NSData *data = [NSData dataWithContentsOfFile:path];
	if (!data.length)
		return nil;
	id envelope = [NSPropertyListSerialization propertyListWithData:data options:NSPropertyListImmutable format:NULL error:NULL];
	NSNumber *found = [envelope isKindOfClass:NSDictionary.class] && [envelope[@"format"] isKindOfClass:NSNumber.class]
		? envelope[@"format"]
		: nil;
	if (found && found.integerValue == format)
		return envelope[@"payload"];
	NSLog(@"TGDiskCache: %@ discarded (format %@, expected %ld), starting normally",
		label, found ? [found stringValue] : @"missing", (long)format);
	[[NSFileManager defaultManager] removeItemAtPath:path error:NULL];
	return nil;
}
