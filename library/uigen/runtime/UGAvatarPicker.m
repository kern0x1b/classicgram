#import "UGAvatarPicker.h"
#import "UGHexColour.h"
#import "UGTableKit.h"

static const CGFloat kUGAvatarSide = 70;
static const CGFloat kUGAvatarTop = 14;
static const CGFloat kUGAvatarGap = 14;
static const CGFloat kUGAvatarRow = 44;
static const CGFloat kUGAvatarNarrowInset = 10;
static const CGFloat kUGAvatarWideInsetMin = 31;
static const CGFloat kUGAvatarWideInsetMax = 45;
static const CGFloat kUGAvatarFieldInset = 15;
static const CGFloat kUGAvatarCaptionHeight = 17;
static const unsigned int kUGAvatarCaptionShadow = 0x47586c;

static CGFloat UGAvatarInset(CGFloat width) {
	if (width <= 20)
		return 0;
	if (UI_USER_INTERFACE_IDIOM() != UIUserInterfaceIdiomPad || width <= 400)
		return kUGAvatarNarrowInset;
	return MAX(kUGAvatarWideInsetMin, MIN(kUGAvatarWideInsetMax, width * 0.06f));
}

static BOOL UGAvatarSameText(NSString *left, NSString *right) {
	return left == right || [left isEqualToString:right];
}

static UIView *UGAvatarBackground(BOOL top) {
	UIImage *art = [UIImage imageNamed:top ? @"GroupedCellTop.png" : @"GroupedCellBottom.png"];
	if (art) {
		UIImage *stretched = [art stretchableImageWithLeftCapWidth:(NSInteger)(art.size.width / 2) topCapHeight:0];
		return [[UIImageView alloc] initWithImage:stretched];
	}
	UIView *view = [[UIView alloc] initWithFrame:CGRectZero];
	view.backgroundColor = [UIColor whiteColor];
	UIView *hairline = [[UIView alloc] initWithFrame:CGRectMake(0, top ? kUGAvatarRow - 1 : 0, 0, 1)];
	hairline.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	hairline.backgroundColor = [[UGTableKit environment] separatorColour];
	[view addSubview:hairline];
	return view;
}

@interface UGAvatarPickerCell () <UITextFieldDelegate>

@property (nonatomic, strong) UGAvatarPickerData *data;

@end

@implementation UGAvatarPickerData

+ (instancetype)avatarPickerWithPlaceholder:(UGAvatarPickerPlaceholder)placeholder {
	UGAvatarPickerData *data = [[self alloc] init];
	data->_placeholder = placeholder;
	data.height = 112;
	return data;
}

- (Class)slotCellClass {
	return [UGAvatarPickerCell class];
}

- (BOOL)isEqualToSlotData:(id<UGTableSlotData>)slotData {
	if (![slotData isKindOfClass:[UGAvatarPickerData class]])
		return NO;
	UGAvatarPickerData *other = slotData;
	return self.placeholder == other.placeholder && self.image == other.image && self.height == other.height
		&& self.hidden == other.hidden && [self.sourceTypes isEqualToArray:other.sourceTypes]
		&& UGAvatarSameText(self.addCaption, other.addCaption) && UGAvatarSameText(self.photoCaption, other.photoCaption)
		&& [self.sourceTitles isEqualToArray:other.sourceTitles] && [self.fields isEqualToArray:other.fields];
}

@end

@implementation UGAvatarPickerField

+ (instancetype)fieldWithIdentifier:(NSString *)identifier value:(NSString *)value placeholder:(NSString *)placeholder {
	UGAvatarPickerField *field = [[self alloc] init];
	field->_identifier = [identifier copy];
	field.value = value;
	field.placeholder = placeholder;
	field.maxLength = -1;
	return field;
}

- (BOOL)isEqual:(id)object {
	if (object == self)
		return YES;
	if (![object isKindOfClass:[UGAvatarPickerField class]])
		return NO;
	UGAvatarPickerField *other = object;
	return self.returnKey == other.returnKey && self.maxLength == other.maxLength
		&& UGAvatarSameText(self.identifier, other.identifier) && UGAvatarSameText(self.value, other.value)
		&& UGAvatarSameText(self.placeholder, other.placeholder);
}

- (NSUInteger)hash {
	return self.identifier.hash;
}

@end

@implementation UGAvatarPickerCell {
	UIButton *_button;
	UIImageView *_avatar;
	UILabel *_addLabel;
	UILabel *_photoLabel;
	UIView *_nameContainer;
	NSMutableArray *_backgrounds;
	NSMutableArray *_textFields;
}

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (self) {
		self.selectionStyle = UITableViewCellSelectionStyleNone;
		self.backgroundColor = [UIColor clearColor];
		self.contentView.backgroundColor = [UIColor clearColor];
		_button = [UIButton buttonWithType:UIButtonTypeCustom];
		_button.exclusiveTouch = YES;
		_button.imageView.contentMode = UIViewContentModeScaleAspectFill;
		[_button addTarget:self action:@selector(photoTapped) forControlEvents:UIControlEventTouchUpInside];
		[self.contentView addSubview:_button];
		_avatar = [[UIImageView alloc] initWithFrame:CGRectZero];
		_avatar.contentMode = UIViewContentModeScaleAspectFill;
		_avatar.clipsToBounds = YES;
		_avatar.layer.cornerRadius = 4.0f;
		_avatar.userInteractionEnabled = NO;
		[self.contentView addSubview:_avatar];
		CGFloat retina = [UIScreen mainScreen].scale > 1.0f ? 0.5f : 0.0f;
		_addLabel = [self captionViewWithRetina:retina];
		_addLabel.frame = CGRectMake(0, 16 + retina, kUGAvatarSide, kUGAvatarCaptionHeight);
		[_button addSubview:_addLabel];
		_photoLabel = [self captionViewWithRetina:retina];
		_photoLabel.frame = CGRectMake(0, 33, kUGAvatarSide, kUGAvatarCaptionHeight);
		[_button addSubview:_photoLabel];
		_nameContainer = [[UIView alloc] initWithFrame:CGRectZero];
		_nameContainer.backgroundColor = [UIColor clearColor];
		[self.contentView addSubview:_nameContainer];
		_backgrounds = [NSMutableArray array];
		_textFields = [NSMutableArray array];
	}
	return self;
}

- (UILabel *)captionViewWithRetina:(CGFloat)retina {
	UILabel *label = [[UILabel alloc] init];
	label.font = [UIFont boldSystemFontOfSize:14 + retina];
	label.backgroundColor = [UIColor clearColor];
	label.textColor = [UIColor whiteColor];
	label.shadowColor = [UGColourFromHex(kUGAvatarCaptionShadow) colorWithAlphaComponent:0.5f];
	label.shadowOffset = CGSizeMake(0, -1);
	label.textAlignment = NSTextAlignmentCenter;
	return label;
}

- (void)rebuildFields {
	for (UIView *view in _backgrounds)
		[view removeFromSuperview];
	for (UIView *view in _textFields)
		[view removeFromSuperview];
	[_backgrounds removeAllObjects];
	[_textFields removeAllObjects];
	NSUInteger count = self.data.fields.count;
	for (NSUInteger index = 0; index < count; index++) {
		UGAvatarPickerField *field = self.data.fields[index];
		UIView *background = UGAvatarBackground(index == 0);
		[_nameContainer addSubview:background];
		[_backgrounds addObject:background];
		UITextField *textField = [[UITextField alloc] initWithFrame:CGRectZero];
		textField.font = [UIFont boldSystemFontOfSize:16];
		textField.backgroundColor = [UIColor clearColor];
		textField.contentMode = UIViewContentModeLeft;
		textField.clearButtonMode = UITextFieldViewModeWhileEditing;
		textField.autocorrectionType = UITextAutocorrectionTypeNo;
		textField.returnKeyType = field.returnKey == UGAvatarPickerReturnKeyNext ? UIReturnKeyNext : UIReturnKeyDone;
		textField.placeholder = field.placeholder;
		textField.text = field.value;
		textField.delegate = self;
		[textField addTarget:self action:@selector(fieldChanged:) forControlEvents:UIControlEventEditingChanged];
		[_nameContainer addSubview:textField];
		[_textFields addObject:textField];
	}
}

- (void)prepareForReuse {
	[super prepareForReuse];
	self.data = nil;
	[_button setBackgroundImage:nil forState:UIControlStateNormal];
	[_button setBackgroundImage:nil forState:UIControlStateHighlighted];
	_avatar.image = nil;
	for (UIView *view in _backgrounds)
		[view removeFromSuperview];
	for (UIView *view in _textFields)
		[view removeFromSuperview];
	[_backgrounds removeAllObjects];
	[_textFields removeAllObjects];
}

- (void)configureWithSlotData:(id<UGTableSlotData>)slotData {
	self.data = (UGAvatarPickerData *)slotData;
	self.hidden = self.data.hidden;
	NSString *normal = self.data.placeholder == UGAvatarPickerPlaceholderGeneric
		? @"ProfilePhotoPlaceholderGeneric.png" : @"ProfilePhotoPlaceholder.png";
	UIImage *art = [UIImage imageNamed:normal];
	[_button setBackgroundImage:[art stretchableImageWithLeftCapWidth:(NSInteger)(art.size.width / 2) topCapHeight:0]
					   forState:UIControlStateNormal];
	NSString *pressed = self.data.placeholder == UGAvatarPickerPlaceholderProfile
		? @"ProfilePhotoPlaceholder_Highlighted.png" : nil;
	UIImage *pressedArt = [UIImage imageNamed:pressed];
	if (pressedArt)
		[_button setBackgroundImage:[pressedArt stretchableImageWithLeftCapWidth:(NSInteger)(pressedArt.size.width / 2) topCapHeight:0]
						   forState:UIControlStateHighlighted];
	_addLabel.text = self.data.addCaption;
	_photoLabel.text = self.data.photoCaption;
	_addLabel.hidden = self.data.addCaption.length == 0 || self.data.image != nil;
	_photoLabel.hidden = self.data.photoCaption.length == 0 || self.data.image != nil;
	_avatar.image = self.data.image;
	_avatar.hidden = self.data.image == nil;
	[self rebuildFields];
	[self setNeedsLayout];
}

- (void)photoTapped {
	if (!self.data)
		return;
	NSMutableArray *titles = [NSMutableArray array];
	NSMutableArray *types = [NSMutableArray array];
	for (NSUInteger index = 0; index < self.data.sourceTitles.count && index < self.data.sourceTypes.count; index++) {
		UGAvatarImageSource source = [self.data.sourceTypes[index] integerValue];
		if (![[UGTableKit environment] isImageSourceAvailable:source])
			continue;
		[titles addObject:self.data.sourceTitles[index]];
		[types addObject:self.data.sourceTypes[index]];
	}
	if (titles.count == 0)
		return;
	[self endEditing:YES];
	__weak typeof(self) weakSelf = self;
	[[UGTableKit environment] presentChoiceWithTitle:nil titles:titles target:self
		fromRect:CGRectMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds), 1, 1) inView:self selected:^(NSInteger index) {
		if (index < 0 || (NSUInteger)index >= types.count)
			return;
		[[UGTableKit environment] presentImagePickerForSource:[types[index] integerValue] anchorRect:weakSelf.bounds inView:weakSelf completion:^(UIImage *image) {
			if (image && weakSelf.data.pickAction)
				weakSelf.data.pickAction(image);
		}];
	}];
}

- (void)fieldChanged:(UITextField *)textField {
	NSUInteger index = [_textFields indexOfObject:textField];
	if (index == NSNotFound || index >= self.data.fields.count)
		return;
	UGAvatarPickerField *field = self.data.fields[index];
	field.value = textField.text;
	if (field.valueChanged)
		field.valueChanged(textField.text);
}

- (BOOL)textField:(UITextField *)textField shouldChangeCharactersInRange:(NSRange)range replacementString:(NSString *)string {
	NSUInteger index = [_textFields indexOfObject:textField];
	if (index == NSNotFound || index >= self.data.fields.count)
		return YES;
	NSInteger limit = ((UGAvatarPickerField *)self.data.fields[index]).maxLength;
	if (limit < 0)
		return YES;
	NSString *next = [textField.text stringByReplacingCharactersInRange:range withString:string];
	return next.length <= (NSUInteger)limit;
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
	NSUInteger index = [_textFields indexOfObject:textField];
	if (index != NSNotFound && index + 1 < _textFields.count
		&& ((UGAvatarPickerField *)self.data.fields[index]).returnKey == UGAvatarPickerReturnKeyNext) {
		[_textFields[index + 1] becomeFirstResponder];
	} else {
		[textField resignFirstResponder];
	}
	return YES;
}

- (void)layoutSubviews {
	[super layoutSubviews];
	if (!self.data)
		return;
	CGFloat width = self.contentView.bounds.size.width;
	CGFloat inset = UGAvatarInset(width);
	CGRect avatar = CGRectMake(inset, kUGAvatarTop, kUGAvatarSide, kUGAvatarSide);
	_button.frame = avatar;
	_avatar.frame = avatar;
	if (_textFields.count == 0) {
		_nameContainer.hidden = YES;
		return;
	}
	_nameContainer.hidden = NO;
	CGFloat nameLeft = CGRectGetMaxX(avatar) + kUGAvatarGap;
	CGFloat nameWidth = MAX(1.0f, width - nameLeft - inset);
	_nameContainer.frame = CGRectMake(nameLeft, kUGAvatarTop, nameWidth, kUGAvatarRow * _textFields.count);
	for (NSUInteger index = 0; index < _textFields.count; index++) {
		CGFloat top = kUGAvatarRow * index;
		((UIView *)_backgrounds[index]).frame = CGRectMake(0, top, nameWidth, kUGAvatarRow);
		((UITextField *)_textFields[index]).frame = CGRectMake(kUGAvatarFieldInset, top + 12,
			MAX(1.0f, nameWidth - kUGAvatarFieldInset * 2), 22);
	}
}

@end
