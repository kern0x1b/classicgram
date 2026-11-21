#import <UIKit/UIKit.h>
#import "UGTableSlot.h"

typedef NS_ENUM(NSInteger, UGAvatarPickerPlaceholder) {
	UGAvatarPickerPlaceholderProfile = 0,
	UGAvatarPickerPlaceholderGeneric
};

typedef NS_ENUM(NSInteger, UGAvatarPickerReturnKey) {
	UGAvatarPickerReturnKeyDone = 0,
	UGAvatarPickerReturnKeyNext
};

@interface UGAvatarPickerField : NSObject

+ (instancetype)fieldWithIdentifier:(NSString *)identifier value:(NSString *)value placeholder:(NSString *)placeholder;

@property (nonatomic, copy, readonly) NSString *identifier;
@property (nonatomic, copy) NSString *value;
@property (nonatomic, copy) NSString *placeholder;
@property (nonatomic, assign) UGAvatarPickerReturnKey returnKey;
@property (nonatomic, assign) NSInteger maxLength;
@property (nonatomic, copy) void (^valueChanged)(NSString *text);

@end

@interface UGAvatarPickerData : NSObject <UGTableSlotData>

+ (instancetype)avatarPickerWithPlaceholder:(UGAvatarPickerPlaceholder)placeholder;

@property (nonatomic, assign, readonly) UGAvatarPickerPlaceholder placeholder;
@property (nonatomic, strong) UIImage *image;
@property (nonatomic, copy) NSString *addCaption;
@property (nonatomic, copy) NSString *photoCaption;
@property (nonatomic, copy) NSArray *sourceTitles;
@property (nonatomic, copy) NSArray *sourceTypes;
@property (nonatomic, assign) CGFloat height;
@property (nonatomic, assign) BOOL hidden;
@property (nonatomic, copy) NSArray *fields;
@property (nonatomic, copy) void (^pickAction)(UIImage *image);

@end

@interface UGAvatarPickerCell : UITableViewCell <UGTableSlotCell>

@end
