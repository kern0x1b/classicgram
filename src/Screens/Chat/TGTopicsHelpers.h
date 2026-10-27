#import <UIKit/UIKit.h>

extern const CGFloat kTopicRowHeight;
extern const CGFloat kTopicAvatar;
extern const CGFloat kTopicAvatarLeft;
extern const CGFloat kTopicTextLeft;
extern NSMutableDictionary *TGTopicAvatarCache;
extern const NSInteger kTopicNameAlertEdit;
extern const NSInteger kTopicDeleteAlert;
extern const NSInteger kTopicUnpinAllAlert;

UIImage *TGTopicBadgeImage(void);
UIImage *TGTopicBadgeHighlightedImage(void);
NSString *TGTopicDate(NSTimeInterval unix);
BOOL TGTopicFlag(NSDictionary *topic, NSString *key);
NSInteger TGTopicInteger(NSDictionary *topic, NSString *key);
long long TGTopicLongLong(NSDictionary *topic, NSString *key);
double TGTopicDouble(NSDictionary *topic, NSString *key);
NSString *TGTopicString(NSDictionary *topic, NSString *key);
NSString *TGTopicInitial(NSString *name);
UIImage *TGTopicPlateImage(void);
CGFloat TGTopicAvatarCornerRadius(CGFloat side);
UIImage *TGTopicDrawAvatar(NSString *initials, CGFloat size, NSInteger rgb);
void TGTopicFlushAvatarCache(void);
UIImage *TGTopicAvatarImage(NSString *initials, CGFloat size, NSInteger rgb);
