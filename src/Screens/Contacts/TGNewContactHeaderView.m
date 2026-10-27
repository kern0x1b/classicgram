#import "TGNewContactHeaderView.h"
#import "TGTextFieldStyle.h"
#import "TGStrings.h"
#import "TGTheme.h"

const CGFloat TGNewContactHeaderHeight = 112.0f;

static const CGFloat kNewContactAvatarSide = 70.0f;
static const CGFloat kNewContactAvatarGap = 14.0f;
static const CGFloat kNewContactHeaderTop = 14.0f;
static const CGFloat kNewContactNameRow = 44.0f;
static const CGFloat kNewContactNarrowInset = 10.0f;
static const CGFloat kNewContactWideInsetMin = 31.0f;
static const CGFloat kNewContactWideInsetMax = 45.0f;

static UIColor *TGNewContactColour(int rgb, CGFloat alpha) {
	return [UIColor colorWithRed:((rgb >> 16) & 0xff) / 255.0f
						   green:((rgb >> 8) & 0xff) / 255.0f
							blue:(rgb & 0xff) / 255.0f
						   alpha:alpha];
}

static CGFloat TGNewContactGroupedInset(CGFloat width) {
	if (width <= 20.0f)
		return 0.0f;
	if (UI_USER_INTERFACE_IDIOM() != UIUserInterfaceIdiomPad || width <= 400.0f)
		return kNewContactNarrowInset;
	return MAX(kNewContactWideInsetMin, MIN(kNewContactWideInsetMax, width * 0.06f));
}

static UIImage *TGNewContactStretchedImage(NSString *name) {
	UIImage *raw = [UIImage imageNamed:name];
	if (!raw)
		return nil;
	return [raw stretchableImageWithLeftCapWidth:(int)(raw.size.width / 2) topCapHeight:0];
}

static UIImage *TGNewContactPlaceholderImage(CGFloat side, UIColor *colour) {
	UIGraphicsBeginImageContextWithOptions(CGSizeMake(side, side), NO, 0.0f);
	UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(0, 0, side, side) cornerRadius:4.0f];
	[colour setFill];
	[path fill];
	UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();
	return image;
}

static UIView *TGNewContactNameBackground(BOOL top) {
	UIImage *art = [UIImage imageNamed:top ? @"GroupedCellTop.png" : @"GroupedCellBottom.png"];
	if (art) {
		UIImage *stretched = [art stretchableImageWithLeftCapWidth:(int)(art.size.width / 2) topCapHeight:0];
		return [[UIImageView alloc] initWithImage:stretched];
	}
	UIView *view = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 0, kNewContactNameRow)];
	view.backgroundColor = [UIColor whiteColor];
	UIView *hairline = [[UIView alloc] initWithFrame:CGRectMake(0, top ? kNewContactNameRow - 1 : 0, 0, 1)];
	hairline.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	hairline.backgroundColor = [[TGTheme shared] separatorColour];
	[view addSubview:hairline];
	return view;
}

@interface TGNewContactHeaderView () <UITextFieldDelegate>

@property (nonatomic, strong) UIButton *addPhotoButton;
@property (nonatomic, strong) UIImageView *avatarView;
@property (nonatomic, strong) UIView *nameContainer;
@property (nonatomic, strong) UIView *firstNameBackground;
@property (nonatomic, strong) UIView *lastNameBackground;

@end

@implementation TGNewContactHeaderView

- (instancetype)initWithFrame:(CGRect)frame {
	self = [super initWithFrame:frame];
	if (!self)
		return nil;
	self.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	self.backgroundColor = [UIColor clearColor];
	self.clipsToBounds = NO;
	self.showsPhoto = YES;

	self.addPhotoButton = [UIButton buttonWithType:UIButtonTypeCustom];
	self.addPhotoButton.exclusiveTouch = YES;
	UIImage *placeholder = TGNewContactStretchedImage(@"ProfilePhotoPlaceholder.png");
	UIImage *placeholderPressed = TGNewContactStretchedImage(@"ProfilePhotoPlaceholder_Highlighted.png");
	if (placeholder) {
		[self.addPhotoButton setBackgroundImage:placeholder forState:UIControlStateNormal];
		if (placeholderPressed)
			[self.addPhotoButton setBackgroundImage:placeholderPressed forState:UIControlStateHighlighted];
	} else {
		[self.addPhotoButton setBackgroundImage:TGNewContactPlaceholderImage(kNewContactAvatarSide, TGNewContactColour(0x9aa7b6, 1.0f))
									   forState:UIControlStateNormal];
		[self.addPhotoButton setBackgroundImage:TGNewContactPlaceholderImage(kNewContactAvatarSide, TGNewContactColour(0x7f8d9d, 1.0f))
									   forState:UIControlStateHighlighted];
	}
	[self.addPhotoButton addTarget:self action:@selector(photoButtonPressed) forControlEvents:UIControlEventTouchUpInside];
	[self addSubview:self.addPhotoButton];

	CGFloat retinaPixel = ([UIScreen mainScreen].scale > 1.0f) ? 0.5f : 0.0f;
	UILabel *addLabel = [self photoCaptionWithText:TGStr_NewContact_PhotoAdd() retinaPixel:retinaPixel];
	addLabel.frame = CGRectMake(0, 16 + retinaPixel, kNewContactAvatarSide, addLabel.frame.size.height);
	[self.addPhotoButton addSubview:addLabel];
	UILabel *photoLabel = [self photoCaptionWithText:TGStr_NewContact_PhotoPhoto() retinaPixel:retinaPixel];
	photoLabel.frame = CGRectMake(0, 33, kNewContactAvatarSide, photoLabel.frame.size.height);
	[self.addPhotoButton addSubview:photoLabel];

	self.avatarView = [[UIImageView alloc] initWithFrame:CGRectZero];
	self.avatarView.contentMode = UIViewContentModeScaleAspectFill;
	self.avatarView.clipsToBounds = YES;
	self.avatarView.layer.cornerRadius = 4.0f;
	self.avatarView.hidden = YES;
	self.avatarView.userInteractionEnabled = NO;
	[self addSubview:self.avatarView];

	self.nameContainer = [[UIView alloc] initWithFrame:CGRectZero];
	self.nameContainer.backgroundColor = [UIColor clearColor];
	self.firstNameBackground = TGNewContactNameBackground(YES);
	self.lastNameBackground = TGNewContactNameBackground(NO);
	for (UIView *background in @[ self.firstNameBackground, self.lastNameBackground ]) {
		background.userInteractionEnabled = YES;
		[self.nameContainer addSubview:background];
	}
	[self.firstNameBackground addGestureRecognizer:[[UITapGestureRecognizer alloc]
		initWithTarget:self action:@selector(focusFirstName)]];
	[self.lastNameBackground addGestureRecognizer:[[UITapGestureRecognizer alloc]
		initWithTarget:self action:@selector(focusLastName)]];

	_firstNameField = [self makeFieldWithPlaceholder:TGStr_UserInfo_FirstNamePlaceholder()];
	_firstNameField.returnKeyType = UIReturnKeyNext;
	_lastNameField = [self makeFieldWithPlaceholder:TGStr_UserInfo_LastNamePlaceholder()];
	_lastNameField.returnKeyType = UIReturnKeyDefault;
	[self.nameContainer addSubview:_firstNameField];
	[self.nameContainer addSubview:_lastNameField];
	[self addSubview:self.nameContainer];
	return self;
}

- (UILabel *)photoCaptionWithText:(NSString *)text retinaPixel:(CGFloat)retinaPixel {
	UILabel *label = [[UILabel alloc] init];
	label.text = text;
	label.font = [UIFont boldSystemFontOfSize:14 + retinaPixel];
	label.backgroundColor = [UIColor clearColor];
	label.textColor = [UIColor whiteColor];
	label.shadowColor = TGNewContactColour(0x47586c, 0.5f);
	label.shadowOffset = CGSizeMake(0, -1);
	label.textAlignment = NSTextAlignmentCenter;
	[label sizeToFit];
	return label;
}

- (UITextField *)makeFieldWithPlaceholder:(NSString *)placeholder {
	UITextField *field = [[UITextField alloc] init];
	field.placeholder = placeholder;
	field.font = [UIFont boldSystemFontOfSize:16];
	field.backgroundColor = [UIColor clearColor];
	TGStyleTextField(field);
	field.contentMode = UIViewContentModeLeft;
	field.clearButtonMode = UITextFieldViewModeWhileEditing;
	field.delegate = self;
	field.autocorrectionType = UITextAutocorrectionTypeNo;
	[field addTarget:self action:@selector(nameFieldChanged) forControlEvents:UIControlEventEditingChanged];
	return field;
}

- (void)setShowsPhoto:(BOOL)showsPhoto {
	_showsPhoto = showsPhoto;
	self.addPhotoButton.hidden = !showsPhoto;
	[self setNeedsLayout];
}

- (void)setAvatarImage:(UIImage *)image {
	self.avatarView.image = image;
	self.avatarView.hidden = image == nil;
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGFloat width = self.bounds.size.width;
	CGFloat inset = TGNewContactGroupedInset(width);
	CGRect avatar = CGRectMake(inset, kNewContactHeaderTop, kNewContactAvatarSide, kNewContactAvatarSide);
	self.addPhotoButton.frame = avatar;
	self.avatarView.frame = avatar;

	CGFloat nameLeft = self.showsPhoto ? CGRectGetMaxX(avatar) + kNewContactAvatarGap : inset;
	CGFloat nameWidth = MAX(1.0f, width - nameLeft - inset);
	self.nameContainer.frame = CGRectMake(nameLeft, kNewContactHeaderTop, nameWidth, kNewContactNameRow * 2);
	self.firstNameBackground.frame = CGRectMake(0, 0, nameWidth, kNewContactNameRow);
	self.lastNameBackground.frame = CGRectMake(0, kNewContactNameRow, nameWidth, kNewContactNameRow);

	CGFloat fieldWidth = MAX(1.0f, nameWidth - 30.0f);
	self.firstNameField.frame = CGRectMake(15, 12, fieldWidth, 22);
	self.lastNameField.frame = CGRectMake(15, kNewContactNameRow + 11, fieldWidth, 22);
}

- (void)photoButtonPressed {
	if (self.photoTapped)
		self.photoTapped();
}

- (void)nameFieldChanged {
	if (self.nameChanged)
		self.nameChanged();
}

- (void)focusFirstName {
	[self.firstNameField becomeFirstResponder];
}

- (void)focusLastName {
	[self.lastNameField becomeFirstResponder];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
	if (textField == self.firstNameField)
		[self.lastNameField becomeFirstResponder];
	else
		[textField resignFirstResponder];
	return YES;
}

@end
