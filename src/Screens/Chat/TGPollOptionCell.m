#import "TGPollOptionCell.h"
#import "TGPollOptionRow.h"
#import "TGTheme.h"

static const NSUInteger kTGPollOptionCellLengthMax = 100;

@interface TGPollOptionCell ()

@property (nonatomic, strong) TGPollOptionRow *row;

- (void)editingChanged;

@end

@implementation TGPollOptionCell

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier];
	if (self == nil)
		return nil;

	self.backgroundColor = [[TGTheme shared] listBackgroundColour];
	_textField = [[UITextField alloc] initWithFrame:CGRectZero];
	_textField.font = [UIFont systemFontOfSize:17];
	_textField.textColor = [UIColor blackColor];
	_textField.returnKeyType = UIReturnKeyNext;
	_textField.delegate = self;
	_textField.backgroundColor = [UIColor clearColor];
	_textField.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	_textField.clearButtonMode = UITextFieldViewModeWhileEditing;
	[_textField addTarget:self action:@selector(editingChanged) forControlEvents:UIControlEventEditingChanged];
	[self.contentView addSubview:_textField];

	_checkView = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"ListCheck.png"]];
	_checkView.backgroundColor = [UIColor clearColor];
	[self.contentView addSubview:_checkView];

	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGSize size = self.contentView.bounds.size;
	_textField.frame = CGRectMake(15, floor((size.height - 22) / 2), MAX(10.0f, size.width - 59), 22);
	_checkView.frame = CGRectMake(size.width - 38, floor((size.height - 34) / 2), 34, 34);
}

- (void)configureWithSlotData:(id<TGTableSlotData>)slotData {
	self.row = (TGPollOptionRow *)slotData;
	_textField.text = self.row.text;
	_textField.placeholder = self.row.placeholder;
	_checkView.hidden = !self.row.showsCheck;
	_checkView.alpha = self.row.checked ? 1.0f : 0.22f;
	[self setNeedsLayout];
}

- (void)editingChanged {
	self.row.text = self.textField.text;
	if (self.row.changed)
		self.row.changed(0);
}

- (BOOL)textField:(UITextField *)textField shouldChangeCharactersInRange:(NSRange)range replacementString:(NSString *)string {
	NSString *result = [textField.text stringByReplacingCharactersInRange:range withString:string];
	return result.length <= kTGPollOptionCellLengthMax;
}

@end
