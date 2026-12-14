#import <UIKit/UIKit.h>
#import "TGTableSlot.h"
#import "TGTableAvatarSource.h"
#import "TGPhotoViewer.h"

typedef NS_ENUM(NSInteger, TGProfileHeaderVariant) {
	TGProfileHeaderVariantUser = 0,
	TGProfileHeaderVariantGroup
};

typedef NS_ENUM(NSInteger, TGProfileBadgeTone) {
	TGProfileBadgeToneNormal = 0,
	TGProfileBadgeToneAccent,
	TGProfileBadgeToneDanger
};

TGProfileBadgeTone TGProfileBadgeToneFromText(NSString *text);

@interface TGProfileHeaderData : NSObject <TGTableSlotData>

+ (instancetype)profileHeaderWithVariant:(TGProfileHeaderVariant)variant;

@property (nonatomic, assign, readonly) TGProfileHeaderVariant variant;
@property (nonatomic, assign) int64_t userId;
@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, assign) BOOL chat;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *badge;
@property (nonatomic, assign) TGProfileBadgeTone badgeTone;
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
