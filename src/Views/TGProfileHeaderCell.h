#import <UIKit/UIKit.h>
#import "TGTableSlot.h"
#import "TGTableAvatarSource.h"
#import "TGPhotoViewer.h"

@interface TGProfileHeaderCell : UITableViewCell <TGTableSlotCell, TGTablePhotoSource>

@property (nonatomic, strong) id<TGTableAvatarSource> avatarSource;

@end
