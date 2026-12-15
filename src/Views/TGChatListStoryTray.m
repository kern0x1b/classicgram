#import "TGChatListStoryTray.h"
#import "TGEmojiLabel.h"
#import "TGChatListHelpers.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGEmoji.h"
#import "TGStringTruncation.h"

@interface TGChatListStoryTray ()

@property (nonatomic, copy) NSArray *posters;
@property (nonatomic, copy) NSArray *photos;

@end

@implementation TGChatListStoryTray

- (instancetype)initWithWidth:(CGFloat)width top:(CGFloat)top posters:(NSArray *)posters photos:(NSArray *)photos {
	self = [super initWithFrame:CGRectMake(0, top, width, kStoryTrayHeight)];
	if (!self)
		return nil;
	_posters = posters;
	_photos = photos;
	UIImage *plateImage = TGScopeBarBackgroundImage();
	if (plateImage) {
		UIImageView *plate = [[UIImageView alloc] initWithImage:plateImage];
		plate.frame = self.bounds;
		[self addSubview:plate];
	} else {
		self.backgroundColor = [UIColor colorWithRed:0xE4 / 255.0f green:0xE9 / 255.0f
												blue:0xF0 / 255.0f
											   alpha:1.0f];
	}

	UIScrollView *tray = [[UIScrollView alloc] initWithFrame:self.bounds];
	tray.backgroundColor = [UIColor clearColor];
	tray.showsHorizontalScrollIndicator = NO;
	[self addSubview:tray];

	CGFloat x = 8;
	for (NSInteger i = 0; i < (NSInteger)posters.count; i++) {
		UIView *cell = [self cellForPosterAtIndex:i left:x];
		[tray addSubview:cell];
		x += kStoryCellWidth;
	}
	tray.contentSize = CGSizeMake(x + 8, kStoryTrayHeight);

	if (!plateImage) {
		UIView *hair = [[UIView alloc] initWithFrame:
				CGRectMake(0, kStoryTrayHeight - 0.5f, width, 0.5f)];
		hair.backgroundColor = [[TGTheme shared] separatorColour];
		[self addSubview:hair];
	}
	return self;
}

- (UIView *)cellForPosterAtIndex:(NSInteger)index left:(CGFloat)x {
	NSDictionary *poster = self.posters[index];
	TGTheme *theme = [TGTheme shared];
	BOOL unread = [poster[@"unread"] boolValue];

	UIView *cell = [[UIView alloc] initWithFrame:CGRectMake(x, 0, kStoryCellWidth, kStoryTrayHeight)];
	cell.backgroundColor = [UIColor clearColor];
	cell.tag = index;

	UIView *ring = [[UIView alloc] initWithFrame:CGRectMake(4, 4, kStoryAvatar + 4, kStoryAvatar + 4)];
	ring.backgroundColor = [UIColor clearColor];
	ring.layer.cornerRadius = 7;
	ring.layer.borderWidth = 2;
	ring.layer.borderColor = unread
		? [theme accentColour].CGColor
		: [UIColor colorWithRed:0xC3 / 255.0f green:0xCB / 255.0f
						   blue:0xD6 / 255.0f
						  alpha:1.0f]
			  .CGColor;
	[cell addSubview:ring];

	UIImageView *avatar = [[UIImageView alloc] initWithFrame:
			CGRectMake(6, 6, kStoryAvatar, kStoryAvatar)];
	avatar.layer.cornerRadius = 5;
	avatar.clipsToBounds = YES;
	avatar.contentMode = UIViewContentModeScaleAspectFill;
	id photo = self.photos[index];
	if ([photo isKindOfClass:[UIImage class]]) {
		avatar.image = photo;
	} else {
		NSString *title = TGReplyString(poster[@"title"]);
		NSString *initial = title.length ? TGSafeFirstCharacter(title).uppercaseString : @"?";
		avatar.image = [TGIcons avatarWithInitials:initial
											  size:kStoryAvatar
										  colourId:[poster[@"chatId"] longLongValue]];
	}
	[cell addSubview:avatar];

	UILabel *name = [[TGEmojiLabel alloc] initWithFrame:CGRectMake(0, 64, kStoryCellWidth, 13)];
	name.backgroundColor = [UIColor clearColor];
	name.font = [UIFont systemFontOfSize:11];
	name.textAlignment = NSTextAlignmentCenter;
	name.lineBreakMode = NSLineBreakByTruncatingTail;
	name.textColor = unread ? [theme primaryTextColour] : [theme secondaryTextColour];
	name.text = TGReplyString(poster[@"title"]);
	[cell addSubview:name];

	[cell addGestureRecognizer:[[UITapGestureRecognizer alloc]
								   initWithTarget:self
										   action:@selector(cellTapped:)]];
	return cell;
}

- (void)cellTapped:(UITapGestureRecognizer *)tap {
	[self.delegate storyTray:self didSelectPosterAtIndex:tap.view.tag];
}

@end
