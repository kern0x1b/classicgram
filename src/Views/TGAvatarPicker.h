#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

typedef NS_ENUM(NSInteger, TGAvatarPickerPlaceholder) {
	TGAvatarPickerPlaceholderProfile = 0,
	TGAvatarPickerPlaceholderGeneric
};

typedef NS_ENUM(NSInteger, TGAvatarPickerReturnKey) {
	TGAvatarPickerReturnKeyDone = 0,
	TGAvatarPickerReturnKeyNext
};

typedef NS_ENUM(NSInteger, TGAvatarPickerSource) {
	TGAvatarPickerSourceCamera = 0,
	TGAvatarPickerSourceLibrary
};

@interface TGAvatarPickerField : NSObject

+ (instancetype)fieldWithIdentifier:(NSString *)identifier;

@property (nonatomic, copy, readonly) NSString *identifier;
@property (nonatomic, copy) NSString *value;
@property (nonatomic, copy) NSString *placeholder;
@property (nonatomic, assign) TGAvatarPickerReturnKey returnKey;
@property (nonatomic, assign) NSInteger maxLength;
@property (nonatomic, copy) void (^valueChanged)(NSString *text);

@end

@interface TGAvatarPicker : NSObject <TGTableSlotData>

+ (instancetype)avatarPicker;

@property (nonatomic, assign) TGAvatarPickerPlaceholder placeholder;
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

@interface TGAvatarPickerCell : UITableViewCell <TGTableSlotCell>

@end
