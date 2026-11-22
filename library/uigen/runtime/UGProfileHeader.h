#import <UIKit/UIKit.h>
#import "UGTableSlot.h"
#import "UGTableAvatarSource.h"
#import "UGPhotoViewer.h"

typedef NS_ENUM(NSInteger, UGProfileHeaderVariant) {
	UGProfileHeaderVariantUser = 0,
	UGProfileHeaderVariantGroup
};

typedef NS_ENUM(NSInteger, UGProfileBadgeTone) {
	UGProfileBadgeToneNormal = 0,
	UGProfileBadgeToneAccent,
	UGProfileBadgeToneDanger
};

UGProfileBadgeTone UGProfileBadgeToneFromText(NSString *text);

@interface UGProfileHeaderData : NSObject <UGTableSlotData>

+ (instancetype)profileHeaderWithVariant:(UGProfileHeaderVariant)variant;

@property (nonatomic, assign, readonly) UGProfileHeaderVariant variant;
@property (nonatomic, assign) int64_t userId;
@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, assign) BOOL chat;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *badge;
@property (nonatomic, assign) UGProfileBadgeTone badgeTone;
@property (nonatomic, strong) UIImage *badgeImage;
@property (nonatomic, strong) UIView *badgeAnimation;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, copy) NSString *status;
@property (nonatomic, assign) int64_t statusDate;
@property (nonatomic, assign) CGFloat height;
@property (nonatomic, assign) BOOL ring;
@property (nonatomic, assign) BOOL hidden;
@property (nonatomic, copy) dispatch_block_t avatarAction;
@property (nonatomic, copy) dispatch_block_t photoAction;
@property (nonatomic, copy) dispatch_block_t statusAction;

@end

@interface UGProfileHeaderCell : UITableViewCell <UGTableSlotCell, UGTablePhotoSource>

@property (nonatomic, strong) id<UGTableAvatarSource> avatarSource;

@end
