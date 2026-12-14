#import "TGPasscodeKeyButton.h"
#import "TGPasscodeArtwork.h"

@implementation TGPasscodeKeyButton

- (void)setFrame:(CGRect)frame {
	BOOL resized = !CGSizeEqualToSize(frame.size, self.frame.size);
	[super setFrame:frame];
	if (resized)
		[self refreshArt];
}

- (void)refreshArt {
	CGSize size = self.bounds.size;
	if (size.width < 2 || size.height < 2)
		return;
	[self setBackgroundImage:TGPasscodeKeyArt(size, self.digit, self.letters, NO)
					forState:UIControlStateNormal];
	[self setBackgroundImage:TGPasscodeKeyArt(size, self.digit, self.letters, YES)
					forState:UIControlStateHighlighted];
}

@end
