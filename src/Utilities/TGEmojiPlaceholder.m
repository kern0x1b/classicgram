#import "TGEmojiPlaceholder.h"
#import <CoreText/CoreText.h>
#import <libkern/OSAtomic.h>
#import <stdlib.h>
#import <string.h>
#import <math.h>

NSString *const TGEmojiKeyAttribute = @"TGEmojiKey";
static const unichar kTGEmojiPlaceholder = 0xFFFC;

typedef struct {
	CGFloat ascent;
	CGFloat descent;
	CGFloat width;
} TGEmojiBox;

static void TGEmojiBoxRelease(void *ref) {
	free(ref);
}

static CGFloat TGEmojiBoxAscent(void *ref) {
	return ((TGEmojiBox *)ref)->ascent;
}

static CGFloat TGEmojiBoxDescent(void *ref) {
	return ((TGEmojiBox *)ref)->descent;
}

static CGFloat TGEmojiBoxWidth(void *ref) {
	return ((TGEmojiBox *)ref)->width;
}

static CTRunDelegateCallbacks TGEmojiBoxCallbacks(void) {
	CTRunDelegateCallbacks callbacks;
	memset(&callbacks, 0, sizeof(callbacks));
	callbacks.version = kCTRunDelegateVersion1;
	callbacks.dealloc = TGEmojiBoxRelease;
	callbacks.getAscent = TGEmojiBoxAscent;
	callbacks.getDescent = TGEmojiBoxDescent;
	callbacks.getWidth = TGEmojiBoxWidth;
	return callbacks;
}

static volatile int64_t gTGEmojiPlaceholdersBuilt = 0;

NSUInteger TGEmojiPlaceholdersBuilt(void) {
	return (NSUInteger)OSAtomicAdd64(0, &gTGEmojiPlaceholdersBuilt);
}

NSAttributedString *TGEmojiPlaceholderWithMetrics(NSString *key, CGFloat ascent,
	CGFloat descent, NSDictionary *plain) {
	TGEmojiBox *box = malloc(sizeof(TGEmojiBox));
	if (!box)
		return nil;
	box->ascent = ascent;
	box->descent = descent;
	box->width = ceil(ascent + descent);

	CTRunDelegateCallbacks callbacks = TGEmojiBoxCallbacks();
	id delegate = CFBridgingRelease(CTRunDelegateCreate(&callbacks, box));
	if (!delegate) {
		free(box);
		return nil;
	}

	NSMutableDictionary *attributes = plain ? [plain mutableCopy]
											: [NSMutableDictionary dictionary];
	[attributes setObject:(__bridge id)[UIColor clearColor].CGColor
				   forKey:(__bridge NSString *)kCTForegroundColorAttributeName];
	[attributes removeObjectForKey:NSForegroundColorAttributeName];
	[attributes setObject:delegate
				   forKey:(__bridge NSString *)kCTRunDelegateAttributeName];
	[attributes setObject:key forKey:TGEmojiKeyAttribute];

	OSAtomicIncrement64(&gTGEmojiPlaceholdersBuilt);
	return [[NSAttributedString alloc]
		initWithString:[NSString stringWithCharacters:&kTGEmojiPlaceholder length:1]
			attributes:attributes];
}

NSAttributedString *TGEmojiPlaceholder(NSString *key, UIFont *font, NSDictionary *plain) {
	TGEmojiBox *box = malloc(sizeof(TGEmojiBox));
	if (!box)
		return nil;
	box->ascent = font.ascender;
	box->descent = -font.descender;
	box->width = ceil(font.ascender - font.descender);

	CTRunDelegateCallbacks callbacks = TGEmojiBoxCallbacks();
	id delegate = CFBridgingRelease(CTRunDelegateCreate(&callbacks, box));
	if (!delegate) {
		free(box);
		return nil;
	}

	NSMutableDictionary *attributes = [plain mutableCopy];
	[attributes setObject:(__bridge id)[UIColor clearColor].CGColor
				   forKey:(__bridge NSString *)kCTForegroundColorAttributeName];
	[attributes setObject:delegate
				   forKey:(__bridge NSString *)kCTRunDelegateAttributeName];
	[attributes setObject:key forKey:TGEmojiKeyAttribute];

	OSAtomicIncrement64(&gTGEmojiPlaceholdersBuilt);
	return [[NSAttributedString alloc]
		initWithString:[NSString stringWithCharacters:&kTGEmojiPlaceholder length:1]
			attributes:attributes];
}
