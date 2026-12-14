#import <UIKit/UIKit.h>
#import <CoreText/CoreText.h>

@class TGEmojiGlyphs;

@protocol TGRichTextCustomEmojiSource <NSObject>

- (UIImage *)imageForCustomEmojiId:(long long)customEmojiId;
- (void)requestImageForCustomEmojiId:(long long)customEmojiId;

@end

@interface TGRichBlockSpec : NSObject
@property (nonatomic, assign) BOOL code;
@property (nonatomic, copy) NSString *language;
@property (nonatomic, assign) BOOL collapsible;
@property (nonatomic, assign) NSInteger index;
@property (nonatomic, strong) UIColor *tint;
@end

@interface TGRichLineBox : NSObject
@property (nonatomic, strong) id line;
@property (nonatomic, strong) NSAttributedString *source;
@property (nonatomic, assign) CGFloat left;
@property (nonatomic, assign) CGFloat available;
@property (nonatomic, assign) CGFloat top;
@property (nonatomic, assign) CGFloat height;
@property (nonatomic, assign) CGFloat ascent;
@property (nonatomic, assign) CGFloat width;
@property (nonatomic, assign) CGFloat rightLimit;
@property (nonatomic, assign) BOOL rightAligned;
@property (nonatomic, assign) NSUInteger globalOffset;
@property (nonatomic, assign) NSUInteger globalLength;
@end

@interface TGRichBlockBox : NSObject
@property (nonatomic, assign) CGRect frame;
@property (nonatomic, strong) TGRichBlockSpec *spec;
@property (nonatomic, assign) BOOL collapsed;
@end

CTFontRef TGRichCreateFont(UIFont *font, CTFontSymbolicTraits traits);

@interface TGRichTextLayout : NSObject

+ (TGRichTextLayout *)layoutWithText:(NSAttributedString *)text
							   width:(CGFloat)width
							maxLines:(NSInteger)maxLines
						   alignment:(NSTextAlignment)alignment
					  expandedBlocks:(NSSet *)expandedBlocks
						  emojiSource:(id<TGRichTextCustomEmojiSource>)emojiSource
							  glyphs:(TGEmojiGlyphs *)glyphs;

@property (nonatomic, readonly) CGSize size;
@property (nonatomic, readonly) BOOL carriesSpoilers;
@property (nonatomic, readonly) BOOL carriesCollapsedBlocks;
@property (nonatomic, readonly) id<TGRichTextCustomEmojiSource> customEmojiSource;
@property (nonatomic, readonly) NSAttributedString *text;
@property (nonatomic, readonly) NSArray *lines;
@property (nonatomic, readonly) NSArray *blocks;
@property (nonatomic, readonly) NSTextAlignment alignment;
@property (nonatomic, readonly) UIColor *defaultInk;

- (CGFloat)shiftForRect:(CGRect)rect;
- (CGFloat)verticalSlackIn:(CGRect)rect;
- (CGFloat)xOfLine:(TGRichLineBox *)box shift:(CGFloat)shift;
- (BOOL)rangeIsHidden:(NSRange)range in:(TGRichLineBox *)box;

@end
