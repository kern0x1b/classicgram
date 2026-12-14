#import "UGTableRow.h"
#import "UGTableOption.h"

@interface UGTableRow ()
@property (nonatomic, copy, readwrite) NSString *identifier;
@property (nonatomic, assign, readwrite) UGTableRowKind kind;
@property (nonatomic, copy, readwrite) NSString *title;
@end

@implementation UGTableRow

+ (instancetype)rowWithIdentifier:(NSString *)identifier kind:(UGTableRowKind)kind title:(NSString *)title {
	UGTableRow *row = [[self alloc] init];
	row.identifier = identifier;
	row.kind = kind;
	row.title = title;
	row.enabled = YES;
	row.titleLines = 1;
	row.detailLines = 1;
	return row;
}

+ (instancetype)valueRowWithIdentifier:(NSString *)identifier
								 title:(NSString *)title
								detail:(NSString *)detail
							  copyable:(BOOL)copyable {
	UGTableRow *row = [self rowWithIdentifier:identifier kind:UGTableRowKindValue title:title];
	row.detail = detail;
	row.copyable = copyable;
	return row;
}

+ (instancetype)disclosureRowWithIdentifier:(NSString *)identifier
									  title:(NSString *)title
									 detail:(NSString *)detail
									 action:(dispatch_block_t)action {
	UGTableRow *row = [self rowWithIdentifier:identifier kind:UGTableRowKindDisclosure title:title];
	row.detail = detail;
	row.action = action;
	return row;
}

+ (instancetype)switchRowWithIdentifier:(NSString *)identifier
								  title:(NSString *)title
									 on:(BOOL)on
								changed:(void (^)(BOOL on))changed {
	UGTableRow *row = [self rowWithIdentifier:identifier kind:UGTableRowKindSwitch title:title];
	row.on = on;
	row.switchChanged = changed;
	return row;
}

+ (instancetype)choiceRowWithIdentifier:(NSString *)identifier
								  title:(NSString *)title
								current:(NSInteger)current
								options:(NSArray *)options
								 choose:(void (^)(NSInteger value))choose {
	UGTableRow *row = [self rowWithIdentifier:identifier kind:UGTableRowKindChoice title:title];
	row.choiceOptions = options;
	row.choiceCurrent = current;
	row.choose = choose;
	for (UGTableOption *option in options) {
		if (option.value == current)
			row.detail = option.title;
	}
	return row;
}

+ (instancetype)linkRowWithIdentifier:(NSString *)identifier
								title:(NSString *)title
								 tone:(UGTableRowTone)tone
							   action:(dispatch_block_t)action {
	UGTableRow *row = [self rowWithIdentifier:identifier kind:UGTableRowKindLink title:title];
	row.tone = tone;
	row.action = action;
	return row;
}

+ (instancetype)actionRowWithIdentifier:(NSString *)identifier
								  title:(NSString *)title
								enabled:(BOOL)enabled
								 action:(dispatch_block_t)action {
	UGTableRow *row = [self rowWithIdentifier:identifier kind:UGTableRowKindAction title:title];
	row.enabled = enabled;
	row.action = action;
	return row;
}

+ (instancetype)subtitleRowWithIdentifier:(NSString *)identifier
									title:(NSString *)title
								 subtitle:(NSString *)subtitle
								   action:(dispatch_block_t)action {
	UGTableRow *row = [self rowWithIdentifier:identifier kind:UGTableRowKindSubtitle title:title];
	row.detail = subtitle;
	row.action = action;
	return row;
}

+ (instancetype)imageRowWithIdentifier:(NSString *)identifier
								 title:(NSString *)title
							  subtitle:(NSString *)subtitle
								 image:(UIImage *)image
								action:(dispatch_block_t)action {
	UGTableRow *row = [self rowWithIdentifier:identifier kind:UGTableRowKindImage title:title];
	row.detail = subtitle;
	row.image = image;
	row.action = action;
	return row;
}

+ (instancetype)avatarRowWithIdentifier:(NSString *)identifier
								  title:(NSString *)title
							   subtitle:(NSString *)subtitle
								 userId:(int64_t)userId
								 action:(dispatch_block_t)action {
	UGTableRow *row = [self rowWithIdentifier:identifier kind:UGTableRowKindAvatar title:title];
	row.detail = subtitle;
	row.avatarUserId = userId;
	row.action = action;
	return row;
}

+ (instancetype)chatAvatarRowWithIdentifier:(NSString *)identifier
									  title:(NSString *)title
								   subtitle:(NSString *)subtitle
									 chatId:(int64_t)chatId
									 action:(dispatch_block_t)action {
	UGTableRow *row = [self rowWithIdentifier:identifier kind:UGTableRowKindAvatar title:title];
	row.detail = subtitle;
	row.avatarIsChat = YES;
	row.avatarChatId = chatId;
	row.action = action;
	return row;
}

- (instancetype)checkedWhen:(BOOL)checked {
	self.checked = checked;
	return self;
}

- (instancetype)markedWhen:(BOOL)marked tappedWith:(dispatch_block_t)tap {
	self.marked = marked;
	self.markerAction = tap;
	return self;
}

- (instancetype)destructiveTitleWhen:(BOOL)destructive {
	return [self withTitleTone:destructive ? UGTableRowToneDestructive : UGTableRowToneNormal];
}

- (instancetype)withTitleTone:(UGTableRowTone)tone {
	self.tone = tone;
	return self;
}

- (instancetype)withDetailTone:(UGTableRowTone)tone {
	self.detailTone = tone;
	return self;
}

- (instancetype)wrappingTitleToLines:(NSInteger)titleLines {
	self.titleLines = titleLines;
	return self;
}

- (instancetype)emailKeyboardWhen:(BOOL)email {
	self.emailText = email;
	return self;
}

- (instancetype)disabledWhen:(BOOL)disabled {
	self.disabled = disabled;
	return self;
}

- (instancetype)multilineWhen:(BOOL)multiline {
	self.multilineText = multiline;
	return self;
}

- (instancetype)enabledWhen:(BOOL)enabled {
	self.enabled = enabled;
	return self;
}

- (instancetype)busyWhen:(BOOL)busy {
	self.busy = busy;
	return self;
}

- (instancetype)prefixedWith:(NSString *)prefix {
	self.textPrefix = prefix;
	return self;
}

- (instancetype)withoutCorrection {
	self.exactText = YES;
	return self;
}

- (instancetype)accessoryTappedWith:(void (^)(NSIndexPath *indexPath))tap {
	self.accessoryAction = tap;
	return self;
}

- (instancetype)removableWhen:(BOOL)removable title:(NSString *)title action:(dispatch_block_t)action {
	if (removable) {
		self.removeTitle = title;
		self.removeAction = action;
	}
	return self;
}

- (instancetype)tappedWith:(dispatch_block_t)tap {
	self.action = tap;
	return self;
}

- (instancetype)sanitizedWith:(UGTableTextSanitizer)sanitizer {
	self.textSanitizer = sanitizer;
	return self;
}

- (instancetype)debouncedWithDelay:(NSTimeInterval)delay action:(dispatch_block_t)action {
	self.debounceDelay = delay;
	self.debounceAction = action;
	return self;
}

- (instancetype)limitedToLength:(NSInteger)length {
	self.textLimit = length;
	return self;
}

- (instancetype)returningToNext {
	self.returnsToNext = YES;
	return self;
}

- (instancetype)capitalizedAs:(UGTableTextCapitalization)capitalization {
	self.overridesCapitalization = YES;
	self.textCapitalization = capitalization;
	return self;
}

- (instancetype)styledTextWith:(UGTableTextStyle)style {
	self.textFieldStyle = style;
	return self;
}

- (instancetype)fillingRow {
	self.fillsRow = YES;
	return self;
}

- (instancetype)focusingOnShow {
	self.focusesOnShow = YES;
	return self;
}

- (instancetype)focusingOnShowWhen:(BOOL)focus {
	self.focusesOnShow = focus;
	return self;
}

- (instancetype)submittingWith:(dispatch_block_t)submit {
	self.submitAction = submit;
	return self;
}

- (instancetype)focusedWith:(dispatch_block_t)focus {
	self.focusAction = focus;
	return self;
}

- (instancetype)blurredWith:(dispatch_block_t)blur {
	self.blurAction = blur;
	return self;
}

- (instancetype)prefilledWith:(NSString *)text {
	self.prefillText = text;
	return self;
}

- (instancetype)withTitleColumn {
	self.titleColumn = YES;
	return self;
}

- (instancetype)withRemoveControl {
	self.removeControl = YES;
	return self;
}

- (instancetype)withTrailingText:(NSString *)text {
	self.trailingText = text;
	return self;
}

- (instancetype)withUnreadBadge:(NSInteger)count {
	self.unreadBadge = count;
	return self;
}

- (instancetype)dismissedWith:(dispatch_block_t)dismiss {
	self.dismissAction = dismiss;
	return self;
}

- (instancetype)longPressedWith:(dispatch_block_t)longPress {
	self.longPressAction = longPress;
	return self;
}

- (instancetype)withDetail:(NSString *)detail {
	self.detail = detail;
	return self;
}

- (instancetype)withChoiceTitle:(NSString *)title {
	self.choiceTitle = title;
	return self;
}

- (instancetype)displayedWith:(dispatch_block_t)display {
	self.displayAction = display;
	return self;
}

- (instancetype)endDisplayedWith:(dispatch_block_t)endDisplay {
	self.endDisplayAction = endDisplay;
	return self;
}

- (instancetype)styledWithTitleStyle:(UGTableTextStyle)titleStyle
						 detailStyle:(UGTableTextStyle)detailStyle
						 detailLines:(NSInteger)detailLines
						   disclosed:(BOOL)disclosed {
	self.titleStyle = titleStyle;
	self.detailStyle = detailStyle;
	self.detailLines = detailLines;
	self.disclosed = disclosed;
	return self;
}

+ (instancetype)textRowWithIdentifier:(NSString *)identifier
								title:(NSString *)title
								 text:(NSString *)text
						  placeholder:(NSString *)placeholder
							  numeric:(BOOL)numeric
							   secure:(BOOL)secure
							  changed:(void (^)(NSString *text))changed {
	UGTableRow *row = [self rowWithIdentifier:identifier kind:UGTableRowKindText title:title];
	row.textValue = text;
	row.placeholder = placeholder;
	row.numericText = numeric;
	row.secureText = secure;
	row.textChanged = changed;
	return row;
}

+ (instancetype)componentRowWithIdentifier:(NSString *)identifier
									height:(NSInteger)height
									  data:(id<UGTableSlotData>)data {
	UGTableRow *row = [self rowWithIdentifier:identifier kind:UGTableRowKindComponent title:nil];
	row.componentHeight = height;
	row.componentData = data;
	return row;
}

+ (NSString *)sanitizedText:(NSString *)text sanitizer:(UGTableTextSanitizer)sanitizer {
	if (sanitizer == UGTableTextSanitizerUsername) {
		NSCharacterSet *allowed = [NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_"];
		return [[text componentsSeparatedByCharactersInSet:[allowed invertedSet]] componentsJoinedByString:@""];
	}
	if (sanitizer == UGTableTextSanitizerPhone) {
		NSMutableString *clean = [NSMutableString string];
		for (NSUInteger index = 0; index < text.length; index++) {
			unichar c = [text characterAtIndex:index];
			if ((c >= '0' && c <= '9') || (c == '+' && index == 0))
				[clean appendFormat:@"%C", c];
		}
		return clean;
	}
	return text;
}

+ (instancetype)destructiveRowWithIdentifier:(NSString *)identifier
									   title:(NSString *)title
									 enabled:(BOOL)enabled
									  action:(dispatch_block_t)action {
	UGTableRow *row = [self rowWithIdentifier:identifier kind:UGTableRowKindDestructiveAction title:title];
	row.enabled = enabled;
	row.action = action;
	return row;
}

@end
