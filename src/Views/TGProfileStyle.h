#import <UIKit/UIKit.h>

extern const CGFloat kButtonsRowHeight;
extern const CGFloat kButtonGutter;
extern const CGFloat kGroupedInset;
extern const CGFloat kButtonsRowGutter;
extern const CGFloat kTitleContainerHeight;
extern const CGFloat kGroupTitleContainerHeight;
extern const CGFloat kProfileNameGap;
extern const CGFloat kGroupNameGap;

CGFloat TGProfileRetinaPixel(void);
NSString *TGProfileText(id value);
BOOL TGProfileBool(id value);
BOOL TGProfileNotBool(id value);
int TGProfileInt(id value);
int64_t TGProfileInt64(id value);
id TGProfileObject(id value);
NSString *TGProfileInitial(NSString *name);
UIImage *TGProfileStretched(NSString *name);
BOOL TGProfileCanRenderText(NSString *text);
NSString *TGProfileLastSeenText(long long wasOnline);
