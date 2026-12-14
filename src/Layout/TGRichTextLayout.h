#import <UIKit/UIKit.h>
#import <CoreText/CoreText.h>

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

CTFontRef TGRichCreateFont(UIFont *font, CTFontSymbolicTraits traits);

@interface TGRichTextLayout : NSObject

+ (TGRichTextLayout *)layoutWithText:(NSAttributedString *)text
							   width:(CGFloat)width
							maxLines:(NSInteger)maxLines
						   alignment:(NSTextAlignment)alignment
					  expandedBlocks:(NSSet *)expandedBlocks
						  emojiSource:(id<TGRichTextCustomEmojiSource>)emojiSource;

@property (nonatomic, readonly) CGSize size;
@property (nonatomic, readonly) BOOL carriesSpoilers;
@property (nonatomic, readonly) BOOL carriesCollapsedBlocks;

- (void)drawInRect:(CGRect)rect;

- (NSDictionary *)linkAtPoint:(CGPoint)point inRect:(CGRect)rect;

- (NSUInteger)stringIndexAtPoint:(CGPoint)point inRect:(CGRect)rect;

- (NSArray *)rectsForRange:(NSRange)range inRect:(CGRect)rect;

- (BOOL)spoilerAtPoint:(CGPoint)point inRect:(CGRect)rect;

- (NSNumber *)collapsibleBlockAtPoint:(CGPoint)point inRect:(CGRect)rect;

@end
