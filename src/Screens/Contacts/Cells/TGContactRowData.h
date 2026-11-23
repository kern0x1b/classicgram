#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

@class TDUser;

@interface TGContactRowData : NSObject <TGTableSlotData>

@property (nonatomic, strong) TDUser *user;
@property (nonatomic, assign) int64_t userId;
@property (nonatomic, copy) NSString *primaryName;
@property (nonatomic, copy) NSString *secondaryName;
@property (nonatomic, assign) BOOL primaryBold;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, assign) BOOL subtitleOnline;
@property (nonatomic, assign) BOOL subtitleFlagged;
@property (nonatomic, strong) UIImage *premiumImage;
@property (nonatomic, assign) BOOL verified;
@property (nonatomic, assign) BOOL closeFriend;
@property (nonatomic, strong) UIImage *avatar;
@property (nonatomic, strong) NSNumber *photoFileId;
@property (nonatomic, copy) NSString *sectionTitle;
@property (nonatomic, assign) NSInteger groupIndex;
@property (nonatomic, assign) BOOL removable;

+ (instancetype)dataWithRow:(TGContactRowData *)row;

@end

TGContactRowData *TGContactRowDataOfRow(TGContactRowData *row);
