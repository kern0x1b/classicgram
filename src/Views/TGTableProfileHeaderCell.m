#import "TGTableProfileHeaderCell.h"

#import "TGEmoji.h"
#import "TGFileDownloadService.h"
#import "TGHexColour.h"
#import "TGIcons.h"
#import "TGImageDecode.h"
#import "TGLocalization.h"
#import "TGSettingsService.h"
#import "TGStringTruncation.h"
#import "TGTableProfileHeaderData.h"
#import "TGThemeGeometry.h"

static const CGFloat kTGTableProfileAvatarSize = 70;
static const CGFloat kTGTableProfileAvatarX = 9;
static const CGFloat kTGTableProfileAvatarY = 14;
static const CGFloat kTGTableProfileTextX = 94;
static const CGFloat kTGTableProfileTextRight = 9;
static const CGFloat kTGTableProfileNameY = 24;
static const CGFloat kTGTableProfileStatusY = 52;
static const CGFloat kTGTableProfileLineHeight = 24;

@interface TGTableProfileHeaderCell ()

@property (nonatomic, strong) UIImageView *avatarView;
@property (nonatomic, strong) TGEmojiLabel *nameLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) TGTableProfileHeaderData *profile;

@end

@implementation TGTableProfileHeaderCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (self) {
		self.selectionStyle = UITableViewCellSelectionStyleNone;
		self.backgroundColor = [UIColor clearColor];
		self.contentView.backgroundColor = [UIColor clearColor];

		UIColor *shadow = [UIColor colorWithRed:0xed / 255.0f green:0xf0 / 255.0f blue:0xf5 / 255.0f alpha:0.28f];

		_avatarView = [[UIImageView alloc] init];
		_avatarView.layer.cornerRadius = 10.0f;
		_avatarView.clipsToBounds = YES;
		_avatarView.contentMode = UIViewContentModeScaleAspectFill;
		_avatarView.userInteractionEnabled = YES;
		_avatarView.exclusiveTouch = YES;
		[_avatarView addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(avatarTapped)]];

		_nameLabel = [[TGEmojiLabel alloc] init];
		_nameLabel.font = [UIFont boldSystemFontOfSize:19];
		_nameLabel.textColor = TGColourFromHex(0x222932);
		_nameLabel.backgroundColor = [UIColor clearColor];
		_nameLabel.shadowColor = shadow;
		_nameLabel.shadowOffset = CGSizeMake(0, 1);

		_statusLabel = [[UILabel alloc] init];
		_statusLabel.font = [UIFont systemFontOfSize:14];
		_statusLabel.textColor = TGColourFromHex(0x6d7d90);
		_statusLabel.backgroundColor = [UIColor clearColor];
		_statusLabel.shadowColor = shadow;
		_statusLabel.shadowOffset = CGSizeMake(0, 1);

		[self.contentView addSubview:_avatarView];
		[self.contentView addSubview:_nameLabel];
		[self.contentView addSubview:_statusLabel];
	}
	return self;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	self.profile = (TGTableProfileHeaderData *)data;
	self.nameLabel.text = self.profile.name;
	self.statusLabel.text = self.profile.status;
	self.avatarView.image = [TGIcons avatarWithInitials:[self initials] size:kTGTableProfileAvatarSize colourId:self.profile.userId];
	[self loadPhoto];
	[self setNeedsLayout];
}

- (NSString *)initials {
	NSString *name = self.profile.name;
	return name.length ? [TGSafeFirstCharacter(name) uppercaseString] : @"#";
}

- (void)loadPhoto {
	int64_t userId = self.profile.userId;
	NSNumber *fileId = [TGSettingsService photoFileIdForUserId:userId];
	if (!fileId)
		return;
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:fileId.longLongValue completion:^(NSString *path) {
		if (!path.length)
			return;
		dispatch_async(TGImageDecodeQueue(), ^{
			UIImage *photo = nil;
			@autoreleasepool {
				photo = TGDecodeSquareThumbnail(path, kTGTableProfileAvatarSize);
			}
			if (!photo)
				return;
			dispatch_async(dispatch_get_main_queue(), ^{
				TGTableProfileHeaderCell *strongSelf = weakSelf;
				if (strongSelf && strongSelf.profile.userId == userId)
					strongSelf.avatarView.image = photo;
			});
		});
	}];
}

- (void)avatarTapped {
	[[UIApplication sharedApplication] sendAction:@selector(changeProfilePhoto:) to:nil from:self forEvent:nil];
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGFloat width = self.contentView.bounds.size.width;
	CGFloat inset = TGGroupedCommentInset(width);
	CGFloat labelWidth = MAX(20.0f, width - kTGTableProfileTextX - kTGTableProfileTextRight - inset * 2);
	CGFloat avatarX = kTGTableProfileAvatarX + inset;
	CGFloat textX = kTGTableProfileTextX + inset;
	BOOL rtl = TGLocalizedIsRTL();
	if (rtl) {
		avatarX = width - avatarX - kTGTableProfileAvatarSize;
		textX = width - textX - labelWidth;
	}
	self.avatarView.frame = CGRectMake(avatarX, kTGTableProfileAvatarY, kTGTableProfileAvatarSize, kTGTableProfileAvatarSize);
	self.nameLabel.frame = CGRectMake(textX, kTGTableProfileNameY, labelWidth, kTGTableProfileLineHeight);
	self.statusLabel.frame = CGRectMake(textX, kTGTableProfileStatusY, labelWidth, kTGTableProfileLineHeight);
	NSTextAlignment alignment = rtl ? NSTextAlignmentRight : NSTextAlignmentLeft;
	self.nameLabel.textAlignment = alignment;
	self.statusLabel.textAlignment = alignment;
}

@end
