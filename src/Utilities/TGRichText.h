#import <UIKit/UIKit.h>

#import <CoreText/CoreText.h>

extern NSString *const TGRichLinkAttribute;
extern NSString *const TGRichSpoilerAttribute;
extern NSString *const TGRichBlockAttribute;
extern NSString *const TGRichStrikeAttribute;
extern NSString *const TGRichCodeAttribute;
extern NSString *const TGRichCustomEmojiAttribute;

extern NSString *const TGRichLinkKindKey;
extern NSString *const TGRichLinkValueKey;

#import "TGRichTextPalette.h"

@protocol TGRichTextCustomEmojiSource <NSObject>

- (UIImage *)imageForCustomEmojiId:(long long)customEmojiId;
- (void)requestImageForCustomEmojiId:(long long)customEmojiId;

@end

@class TDTextEntity;

NSAttributedString *TGRichTextBuild(NSString *text, NSArray<TDTextEntity *> *entities,
	TGRichTextPalette *palette,
	BOOL spoilersRevealed);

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
