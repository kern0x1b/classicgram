#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>

@class TDUser;

extern const CGFloat kContactRowHeight;

NSString *TGContactString(NSDictionary *u, NSString *key);
NSString *TGContactName(TDUser *u);
NSNumber *TGContactPhotoFileId(TDUser *u);
