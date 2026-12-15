#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, TGAvatarPickerReturnKey) {
	TGAvatarPickerReturnKeyDone = 0,
	TGAvatarPickerReturnKeyNext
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
