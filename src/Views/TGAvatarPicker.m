#import "TGAvatarPicker.h"
#import "TGHexColour.h"
#import "TGTableKit.h"
#import <objc/runtime.h>

static const CGFloat kTGAvatarSide = 70;
static const CGFloat kTGAvatarTop = 14;
static const CGFloat kTGAvatarGap = 14;
static const CGFloat kTGAvatarRow = 44;
static const CGFloat kTGAvatarNarrowInset = 10;
static const CGFloat kTGAvatarWideInsetMin = 31;
static const CGFloat kTGAvatarWideInsetMax = 45;
static const CGFloat kTGAvatarFieldInset = 15;
static const CGFloat kTGAvatarCaptionHeight = 17;
static const unsigned int kTGAvatarCaptionShadow = 0x47586c;

static char TGAvatarPickerImageDelegateKey;

@interface TGAvatarPickerImageDelegate : NSObject <UIImagePickerControllerDelegate, UINavigationControllerDelegate>

@property (nonatomic, copy) void (^completion)(UIImage *image);

@end

@implementation TGAvatarPickerImageDelegate

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
	UIImage *image = info[UIImagePickerControllerEditedImage] ?: info[UIImagePickerControllerOriginalImage];
	[picker dismissViewControllerAnimated:YES completion:nil];
	if (self.completion)
		self.completion(image);
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
	[picker dismissViewControllerAnimated:YES completion:nil];
	if (self.completion)
		self.completion(nil);
}

@end

static UIImagePickerControllerSourceType TGAvatarPickerSourceType(TGAvatarPickerSource source) {
	return source == TGAvatarPickerSourceCamera
		? UIImagePickerControllerSourceTypeCamera : UIImagePickerControllerSourceTypePhotoLibrary;
}

static BOOL TGAvatarPickerSourceAvailable(TGAvatarPickerSource source) {
	return [UIImagePickerController isSourceTypeAvailable:TGAvatarPickerSourceType(source)];
}

static void TGAvatarPickerPresentImagePicker(TGAvatarPickerSource source, void (^completion)(UIImage *image)) {
	UIImagePickerController *picker = [[UIImagePickerController alloc] init];
	picker.sourceType = TGAvatarPickerSourceType(source);
	picker.allowsEditing = YES;
	TGAvatarPickerImageDelegate *delegate = [[TGAvatarPickerImageDelegate alloc] init];
	delegate.completion = completion;
	picker.delegate = delegate;
	objc_setAssociatedObject(picker, &TGAvatarPickerImageDelegateKey, delegate, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
	UIViewController *presenter = [[[UIApplication sharedApplication] keyWindow] rootViewController];
	while (presenter.presentedViewController)
		presenter = presenter.presentedViewController;
	[presenter presentViewController:picker animated:YES completion:nil];
}

static CGFloat TGAvatarPickerInset(CGFloat width) {
	if (width <= 20)
		return 0;
	if (UI_USER_INTERFACE_IDIOM() != UIUserInterfaceIdiomPad || width <= 400)
		return kTGAvatarNarrowInset;
	return MAX(kTGAvatarWideInsetMin, MIN(kTGAvatarWideInsetMax, width * 0.06f));
}

static BOOL TGAvatarPickerSameText(NSString *left, NSString *right) {
	return left == right || [left isEqualToString:right];
}

static UIView *TGAvatarPickerBackground(BOOL top) {
	UIImage *art = [UIImage imageNamed:top ? @"GroupedCellTop.png" : @"GroupedCellBottom.png"];
	if (art) {
		UIImage *stretched = [art stretchableImageWithLeftCapWidth:(NSInteger)(art.size.width / 2) topCapHeight:0];
		return [[UIImageView alloc] initWithImage:stretched];
	}
	UIView *view = [[UIView alloc] initWithFrame:CGRectZero];
	view.backgroundColor = [UIColor whiteColor];
	UIView *hairline = [[UIView alloc] initWithFrame:CGRectMake(0, top ? kTGAvatarRow - 1 : 0, 0, 1)];
	hairline.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	hairline.backgroundColor = [[TGTableKit environment] separatorColour];
	[view addSubview:hairline];
	return view;
}

@interface TGAvatarPickerCell () <UITextFieldDelegate>

@property (nonatomic, strong) TGAvatarPicker *data;

@end

@implementation TGAvatarPicker

+ (instancetype)avatarPicker {
	TGAvatarPicker *picker = [[self alloc] init];
	picker.height = 112;
	return picker;
}

- (Class)slotCellClass {
	return [TGAvatarPickerCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)slotData {
	if (![slotData isKindOfClass:[TGAvatarPicker class]])
		return NO;
	TGAvatarPicker *other = slotData;
	return self.placeholder == other.placeholder && self.image == other.image && self.height == other.height
		&& self.hidden == other.hidden && [self.sourceTypes isEqualToArray:other.sourceTypes]
		&& TGAvatarPickerSameText(self.addCaption, other.addCaption) && TGAvatarPickerSameText(self.photoCaption, other.photoCaption)
		&& [self.sourceTitles isEqualToArray:other.sourceTitles] && [self.fields isEqualToArray:other.fields];
}

@end

@implementation TGAvatarPickerField

+ (instancetype)fieldWithIdentifier:(NSString *)identifier {
	TGAvatarPickerField *field = [[self alloc] init];
	field->_identifier = [identifier copy];
	field.maxLength = -1;
	return field;
}

- (BOOL)isEqual:(id)object {
	if (object == self)
		return YES;
	if (![object isKindOfClass:[TGAvatarPickerField class]])
		return NO;
	TGAvatarPickerField *other = object;
	return self.returnKey == other.returnKey && self.maxLength == other.maxLength
		&& TGAvatarPickerSameText(self.identifier, other.identifier) && TGAvatarPickerSameText(self.value, other.value)
		&& TGAvatarPickerSameText(self.placeholder, other.placeholder);
}

- (NSUInteger)hash {
	return self.identifier.hash;
}

@end

@implementation TGAvatarPickerCell {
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
		_addLabel.frame = CGRectMake(0, 16 + retina, kTGAvatarSide, kTGAvatarCaptionHeight);
		[_button addSubview:_addLabel];
		_photoLabel = [self captionViewWithRetina:retina];
		_photoLabel.frame = CGRectMake(0, 33, kTGAvatarSide, kTGAvatarCaptionHeight);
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
	label.shadowColor = [TGColourFromHex(kTGAvatarCaptionShadow) colorWithAlphaComponent:0.5f];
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
		TGAvatarPickerField *field = self.data.fields[index];
		UIView *background = TGAvatarPickerBackground(index == 0);
		[_nameContainer addSubview:background];
		[_backgrounds addObject:background];
		UITextField *textField = [[UITextField alloc] initWithFrame:CGRectZero];
		textField.font = [UIFont boldSystemFontOfSize:16];
		textField.backgroundColor = [UIColor clearColor];
		textField.contentMode = UIViewContentModeLeft;
		textField.clearButtonMode = UITextFieldViewModeWhileEditing;
		textField.autocorrectionType = UITextAutocorrectionTypeNo;
		textField.returnKeyType = field.returnKey == TGAvatarPickerReturnKeyNext ? UIReturnKeyNext : UIReturnKeyDone;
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

- (void)configureWithSlotData:(id<TGTableSlotData>)slotData {
	self.data = (TGAvatarPicker *)slotData;
	self.hidden = self.data.hidden;
	NSString *normal = self.data.placeholder == TGAvatarPickerPlaceholderGeneric
		? @"ProfilePhotoPlaceholderGeneric.png" : @"ProfilePhotoPlaceholder.png";
	UIImage *art = [UIImage imageNamed:normal];
	[_button setBackgroundImage:[art stretchableImageWithLeftCapWidth:(NSInteger)(art.size.width / 2) topCapHeight:0]
					   forState:UIControlStateNormal];
	NSString *pressed = self.data.placeholder == TGAvatarPickerPlaceholderProfile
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
		TGAvatarPickerSource source = [self.data.sourceTypes[index] integerValue];
		if (!TGAvatarPickerSourceAvailable(source))
			continue;
		[titles addObject:self.data.sourceTitles[index]];
		[types addObject:self.data.sourceTypes[index]];
	}
	if (titles.count == 0)
		return;
	[self endEditing:YES];
	__weak typeof(self) weakSelf = self;
	[[TGTableKit environment] presentChoiceWithTitle:nil titles:titles target:self
		fromRect:CGRectMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds), 1, 1) inView:self selected:^(NSInteger index) {
		if (index < 0 || (NSUInteger)index >= types.count)
			return;
		TGAvatarPickerPresentImagePicker([types[index] integerValue], ^(UIImage *image) {
			if (image && weakSelf.data.pickAction)
				weakSelf.data.pickAction(image);
		});
	}];
}

- (void)fieldChanged:(UITextField *)textField {
	NSUInteger index = [_textFields indexOfObject:textField];
	if (index == NSNotFound || index >= self.data.fields.count)
		return;
	TGAvatarPickerField *field = self.data.fields[index];
	field.value = textField.text;
	if (field.valueChanged)
		field.valueChanged(textField.text);
}

- (BOOL)textField:(UITextField *)textField shouldChangeCharactersInRange:(NSRange)range replacementString:(NSString *)string {
	NSUInteger index = [_textFields indexOfObject:textField];
	if (index == NSNotFound || index >= self.data.fields.count)
		return YES;
	NSInteger limit = ((TGAvatarPickerField *)self.data.fields[index]).maxLength;
	if (limit < 0)
		return YES;
	NSString *next = [textField.text stringByReplacingCharactersInRange:range withString:string];
	return next.length <= (NSUInteger)limit;
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
	NSUInteger index = [_textFields indexOfObject:textField];
	if (index != NSNotFound && index + 1 < _textFields.count
		&& ((TGAvatarPickerField *)self.data.fields[index]).returnKey == TGAvatarPickerReturnKeyNext) {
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
	CGFloat inset = TGAvatarPickerInset(width);
	CGRect avatar = CGRectMake(inset, kTGAvatarTop, kTGAvatarSide, kTGAvatarSide);
	_button.frame = avatar;
	_avatar.frame = avatar;
	if (_textFields.count == 0) {
		_nameContainer.hidden = YES;
		return;
	}
	_nameContainer.hidden = NO;
	CGFloat nameLeft = CGRectGetMaxX(avatar) + kTGAvatarGap;
	CGFloat nameWidth = MAX(1.0f, width - nameLeft - inset);
	_nameContainer.frame = CGRectMake(nameLeft, kTGAvatarTop, nameWidth, kTGAvatarRow * _textFields.count);
	for (NSUInteger index = 0; index < _textFields.count; index++) {
		CGFloat top = kTGAvatarRow * index;
		((UIView *)_backgrounds[index]).frame = CGRectMake(0, top, nameWidth, kTGAvatarRow);
		((UITextField *)_textFields[index]).frame = CGRectMake(kTGAvatarFieldInset, top + 12,
			MAX(1.0f, nameWidth - kTGAvatarFieldInset * 2), 22);
	}
}

@end
