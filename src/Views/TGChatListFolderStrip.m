#import "TGChatListFolderStrip.h"
#import "TGChatListHelpers.h"
#import "TGTheme.h"
#import "TGLocalization.h"
#import "TGLocalizedLayout.h"

@interface TGChatListFolderStrip ()

@property (nonatomic, assign) NSInteger selectedListId;

@end

@implementation TGChatListFolderStrip

- (instancetype)initWithWidth:(CGFloat)width top:(CGFloat)top entries:(NSArray *)entries selectedListId:(NSInteger)selectedListId {
	self = [super initWithFrame:CGRectMake(0, top, width, kFolderStripHeight)];
	if (!self)
		return nil;
	_selectedListId = selectedListId;
	self.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	UIImage *background = TGScopeBarBackgroundImage();
	if (background) {
		UIImageView *plate = [[UIImageView alloc] initWithImage:background];
		plate.frame = self.bounds;
		plate.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		[self addSubview:plate];
	} else {
		self.backgroundColor = [[TGTheme shared] listBackgroundColour];
	}

	UIScrollView *scroller = [[UIScrollView alloc] initWithFrame:self.bounds];
	scroller.backgroundColor = [UIColor clearColor];
	scroller.showsHorizontalScrollIndicator = NO;
	scroller.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	[self addSubview:scroller];

	UIImage *normalPlate = [[UIImage imageNamed:@"SearchBarScopeButton.png"]
		stretchableImageWithLeftCapWidth:6
							topCapHeight:11];
	UIImage *selectedPlate = [[UIImage imageNamed:@"SearchBarScopeButton_Highlighted.png"]
		stretchableImageWithLeftCapWidth:6
							topCapHeight:11];

	UIFont *font = [UIFont boldSystemFontOfSize:12];
	CGFloat x = kFolderChipGap;
	for (NSDictionary *entry in entries) {
		UIButton *button = [self buttonForEntry:entry font:font left:x normalPlate:normalPlate selectedPlate:selectedPlate];
		[scroller addSubview:button];
		x += button.frame.size.width + kFolderChipGap;
	}

	scroller.contentSize = CGSizeMake(MAX(x, width), kFolderStripHeight);

	if (!background) {
		UIView *hair = [[UIView alloc] initWithFrame:
				CGRectMake(0, kFolderStripHeight - 0.5f, width, 0.5f)];
		hair.backgroundColor = [[TGTheme shared] separatorColour];
		[self addSubview:hair];
	}
	return self;
}

- (UIButton *)buttonForEntry:(NSDictionary *)entry
						font:(UIFont *)font
						left:(CGFloat)left
				 normalPlate:(UIImage *)normalPlate
			   selectedPlate:(UIImage *)selectedPlate {
	NSInteger listId = [entry[@"folder"] integerValue];
	NSString *caption = entry[@"caption"];
	BOOL selected = (listId == self.selectedListId);

	CGFloat textWidth = ceil([caption sizeWithFont:font].width);
	CGFloat buttonWidth = textWidth + kFolderChipPadding * 2;
	UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
	button.exclusiveTouch = YES;
	button.adjustsImageWhenHighlighted = NO;
	button.frame = CGRectMake(left, (int)((kFolderStripHeight - kFolderChipHeight) / 2),
		buttonWidth, kFolderChipHeight);
	[button setBackgroundImage:(selected ? selectedPlate : normalPlate)
					  forState:UIControlStateNormal];
	[button setBackgroundImage:(selectedPlate ?: normalPlate)
					  forState:UIControlStateHighlighted];

	UILabel *label = [[UILabel alloc] initWithFrame:
			CGRectMake(kFolderChipPadding, 0, textWidth, kFolderChipHeight)];
	label.text = caption;
	label.font = font;
	label.textAlignment = TGLocalizedLeadingTextAlignment();
	label.backgroundColor = [UIColor clearColor];
	label.userInteractionEnabled = NO;
	[self styleLabel:label selected:selected];
	[button addSubview:label];
	button.tag = listId;
	[button addTarget:self action:@selector(buttonTapped:)
		forControlEvents:UIControlEventTouchUpInside];
	[button addGestureRecognizer:[[UILongPressGestureRecognizer alloc]
									 initWithTarget:self
											 action:@selector(buttonHeld:)]];
	return button;
}

- (void)styleLabel:(UILabel *)label selected:(BOOL)selected {
	if (selected) {
		label.textColor = [UIColor whiteColor];
		label.shadowColor = [UIColor colorWithRed:0x11 / 255.0f
											green:0x2e / 255.0f
											 blue:0x5c / 255.0f
											alpha:0.2f];
		label.shadowOffset = CGSizeMake(0, -1);
	} else {
		label.textColor = [UIColor colorWithRed:0x4a / 255.0f green:0x65 / 255.0f
										   blue:0x87 / 255.0f
										  alpha:1.0f];
		label.shadowColor = nil;
		label.shadowOffset = CGSizeZero;
	}
}

- (void)buttonHeld:(UILongPressGestureRecognizer *)hold {
	if (hold.state != UIGestureRecognizerStateBegan)
		return;
	UIView *button = hold.view;
	if (!button)
		return;
	CGRect anchor = [button.superview convertRect:button.frame toView:self];
	[self.delegate folderStrip:self didHoldListId:button.tag anchor:anchor];
}

- (void)buttonTapped:(UIButton *)button {
	[self.delegate folderStrip:self didSelectListId:button.tag];
}

@end
