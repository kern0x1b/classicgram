#import "TGTableRow.h"
#import "TGTableOption.h"

@interface TGTableRow ()
@property (nonatomic, copy, readwrite) NSString *identifier;
@property (nonatomic, assign, readwrite) TGTableRowKind kind;
@property (nonatomic, copy, readwrite) NSString *title;
@end

@implementation TGTableRow

+ (instancetype)rowWithIdentifier:(NSString *)identifier kind:(TGTableRowKind)kind title:(NSString *)title {
	TGTableRow *row = [[self alloc] init];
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
	TGTableRow *row = [self rowWithIdentifier:identifier kind:TGTableRowKindValue title:title];
	row.detail = detail;
	row.copyable = copyable;
	return row;
}

+ (instancetype)disclosureRowWithIdentifier:(NSString *)identifier
									  title:(NSString *)title
									 detail:(NSString *)detail
									 action:(dispatch_block_t)action {
	TGTableRow *row = [self rowWithIdentifier:identifier kind:TGTableRowKindDisclosure title:title];
	row.detail = detail;
	row.action = action;
	return row;
}

+ (instancetype)switchRowWithIdentifier:(NSString *)identifier
								  title:(NSString *)title
									 on:(BOOL)on
								changed:(void (^)(BOOL on))changed {
	TGTableRow *row = [self rowWithIdentifier:identifier kind:TGTableRowKindSwitch title:title];
	row.on = on;
	row.switchChanged = changed;
	return row;
}

+ (instancetype)choiceRowWithIdentifier:(NSString *)identifier
								  title:(NSString *)title
								current:(NSInteger)current
								options:(NSArray *)options
								 choose:(void (^)(NSInteger value))choose {
	TGTableRow *row = [self rowWithIdentifier:identifier kind:TGTableRowKindChoice title:title];
	row.choiceOptions = options;
	row.choiceCurrent = current;
	row.choose = choose;
	for (TGTableOption *option in options) {
		if (option.value == current)
			row.detail = option.title;
	}
	return row;
}

+ (instancetype)linkRowWithIdentifier:(NSString *)identifier
								title:(NSString *)title
								 tone:(TGTableRowTone)tone
							   action:(dispatch_block_t)action {
	TGTableRow *row = [self rowWithIdentifier:identifier kind:TGTableRowKindLink title:title];
	row.tone = tone;
	row.action = action;
	return row;
}

+ (instancetype)actionRowWithIdentifier:(NSString *)identifier
								  title:(NSString *)title
								enabled:(BOOL)enabled
								 action:(dispatch_block_t)action {
	TGTableRow *row = [self rowWithIdentifier:identifier kind:TGTableRowKindAction title:title];
	row.enabled = enabled;
	row.action = action;
	return row;
}

+ (instancetype)subtitleRowWithIdentifier:(NSString *)identifier
									title:(NSString *)title
								 subtitle:(NSString *)subtitle
								   action:(dispatch_block_t)action {
	TGTableRow *row = [self rowWithIdentifier:identifier kind:TGTableRowKindSubtitle title:title];
	row.detail = subtitle;
	row.action = action;
	return row;
}

+ (instancetype)imageRowWithIdentifier:(NSString *)identifier
								 title:(NSString *)title
							  subtitle:(NSString *)subtitle
								 image:(UIImage *)image
								action:(dispatch_block_t)action {
	TGTableRow *row = [self rowWithIdentifier:identifier kind:TGTableRowKindImage title:title];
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
	TGTableRow *row = [self rowWithIdentifier:identifier kind:TGTableRowKindAvatar title:title];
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
	TGTableRow *row = [self rowWithIdentifier:identifier kind:TGTableRowKindAvatar title:title];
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
	return [self withTitleTone:destructive ? TGTableRowToneDestructive : TGTableRowToneNormal];
}

- (instancetype)withTitleTone:(TGTableRowTone)tone {
	self.tone = tone;
	return self;
}

- (instancetype)withDetailTone:(TGTableRowTone)tone {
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

- (instancetype)tappedWith:(dispatch_block_t)tap {
	self.action = tap;
	return self;
}

- (instancetype)sanitizedWith:(TGTableTextSanitizer)sanitizer {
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

- (instancetype)fillingRow {
	self.fillsRow = YES;
	return self;
}

- (instancetype)focusingOnShow {
	self.focusesOnShow = YES;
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

- (instancetype)styledWithTitleStyle:(TGTableTextStyle)titleStyle
						 detailStyle:(TGTableTextStyle)detailStyle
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
	TGTableRow *row = [self rowWithIdentifier:identifier kind:TGTableRowKindText title:title];
	row.textValue = text;
	row.placeholder = placeholder;
	row.numericText = numeric;
	row.secureText = secure;
	row.textChanged = changed;
	return row;
}

+ (instancetype)componentRowWithIdentifier:(NSString *)identifier
									height:(NSInteger)height
									  data:(id<TGTableSlotData>)data {
	TGTableRow *row = [self rowWithIdentifier:identifier kind:TGTableRowKindComponent title:nil];
	row.componentHeight = height;
	row.componentData = data;
	return row;
}

+ (NSString *)sanitizedText:(NSString *)text sanitizer:(TGTableTextSanitizer)sanitizer {
	if (sanitizer == TGTableTextSanitizerUsername) {
		NSCharacterSet *allowed = [NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_"];
		return [[text componentsSeparatedByCharactersInSet:[allowed invertedSet]] componentsJoinedByString:@""];
	}
	if (sanitizer == TGTableTextSanitizerPhone) {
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
	TGTableRow *row = [self rowWithIdentifier:identifier kind:TGTableRowKindDestructiveAction title:title];
	row.enabled = enabled;
	row.action = action;
	return row;
}

@end
