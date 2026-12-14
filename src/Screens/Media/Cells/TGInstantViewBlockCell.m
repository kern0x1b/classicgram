#import "TGInstantViewBlockCell.h"

#import "TGInstantViewBlockData.h"
#import "TGInstantViewItem.h"
#import "TGRichText.h"
#import "TGRichTextRenderer.h"

@implementation TGInstantViewBlockCell

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	TGInstantViewBlockData *block = (TGInstantViewBlockData *)data;
	self.linkAction = block.linkAction;
	self.textRow = block.view.kind == TGInstantViewRowKindText;
	[self applyItem:block.view image:block.photo];
}

- (void)touchesEnded:(NSSet *)touches withEvent:(UIEvent *)event {
	[super touchesEnded:touches withEvent:event];
	if (!self.lastTouchKnown)
		return;
	self.lastTouchKnown = NO;
	if (!self.linkAction)
		return;
	if (!self.textRow) {
		self.linkAction(nil);
		return;
	}
	TGRichTextLayout *layout = self.body.richLayout;
	if (!layout || self.body.hidden)
		return;
	CGPoint point = [self.body convertPoint:self.lastTouchInCell fromView:self.contentView];
	NSDictionary *link = [[TGRichTextRenderer rendererWithLayout:layout] linkAtPoint:point inRect:self.body.bounds];
	if (link)
		self.linkAction(link);
}

@end
