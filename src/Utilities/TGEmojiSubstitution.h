#import <UIKit/UIKit.h>
#import <CoreText/CoreText.h>

@interface TGEmojiGlyphs : NSObject

+ (TGEmojiGlyphs *)glyphsWithFontAvailable:(BOOL)fontAvailable
									 draws:(BOOL (^)(const UTF32Char *scalars, NSInteger count))draws
								  hasImage:(BOOL (^)(NSString *key))hasImage;

@property (nonatomic, readonly) BOOL fontAvailable;

- (BOOL)drawsScalars:(const UTF32Char *)scalars count:(NSInteger)count;
- (BOOL)hasImageForKey:(NSString *)key;

@end

NSUInteger TGEmojiAppendScalar(UTF32Char code, unichar *units);

BOOL TGEmojiHasImage(NSString *key);

NSString *TGEmojiDirectory(void);

BOOL TGEmojiTextCarriesSymbols(NSString *text);

NSString *TGEmojiMatchAt(const unichar *units, NSInteger length, NSInteger i, NSInteger size,
	UTF32Char code, NSInteger *consumed, BOOL *replaceable, TGEmojiGlyphs *glyphs);

NSAttributedString *TGEmojiSubstituteInString(NSAttributedString *source, TGEmojiGlyphs *glyphs);

void TGEmojiDrawImagesInLine(CTLineRef line, CGFloat left, CGFloat baseline);

NSUInteger TGEmojiImagesDrawn(void);

void TGEmojiPurgeImages(void);
