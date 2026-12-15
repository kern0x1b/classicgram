#import "TGTableRichFooterView.h"
#import "TGRichText.h"
#import "TGRichTextRenderer.h"
#import "TGCustomEmojiImageSource.h"
#import "TGEmoji.h"

static const CGFloat kTGTableRichFooterInsetX = 15;
static const CGFloat kTGTableRichFooterInsetY = 7;
static const CGFloat kTGTableRichFooterPadding = 14;

static CGFloat TGTableRichFooterContentWidth(CGFloat width) {
	return MAX(40.0f, width - 30.0f);
}

static TGRichTextLayout *TGTableRichFooterLayout(NSAttributedString *text, CGFloat width) {
	return [TGRichTextLayout layoutWithText:text
									  width:TGTableRichFooterContentWidth(width)
								   maxLines:0
								  alignment:NSTextAlignmentLeft
							 expandedBlocks:nil emojiSource:[TGCustomEmojiImageSource new]
									 glyphs:TGEmojiSystemGlyphs()];
}

CGFloat TGTableRichFooterHeight(NSAttributedString *text, CGFloat width) {
	return TGTableRichFooterLayout(text, width).size.height + kTGTableRichFooterPadding;
}

@interface TGTableRichFooterView ()
@property (nonatomic, strong) TGRichTextLayout *richLayout;
@property (nonatomic, assign) CGRect textFrame;
@property (nonatomic, copy) void (^onLink)(NSDictionary *link);
@end

@implementation TGTableRichFooterView

+ (instancetype)viewWithText:(NSAttributedString *)text
					   width:(CGFloat)width
						link:(void (^)(NSDictionary *link))link {
	TGTableRichFooterView *view = [[TGTableRichFooterView alloc]
		initWithFrame:CGRectMake(0, 0, width, TGTableRichFooterHeight(text, width))];
	view.richLayout = TGTableRichFooterLayout(text, width);
	view.textFrame = CGRectMake(kTGTableRichFooterInsetX, kTGTableRichFooterInsetY,
								TGTableRichFooterContentWidth(width), view.richLayout.size.height);
	view.onLink = link;
	view.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	return view;
}

- (instancetype)initWithFrame:(CGRect)frame {
	self = [super initWithFrame:frame];
	if (self) {
		self.backgroundColor = [UIColor clearColor];
		self.userInteractionEnabled = YES;
		UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleTap:)];
		[self addGestureRecognizer:tap];
	}
	return self;
}

- (void)drawRect:(CGRect)rect {
	[[TGRichTextRenderer rendererWithLayout:self.richLayout] drawInRect:self.textFrame];
}

- (void)handleTap:(UITapGestureRecognizer *)recognizer {
	if (!self.onLink)
		return;
	NSDictionary *link = [[TGRichTextRenderer rendererWithLayout:self.richLayout] linkAtPoint:[recognizer locationInView:self] inRect:self.textFrame];
	if (link)
		self.onLink(link);
}

@end
