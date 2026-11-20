#import <Foundation/Foundation.h>

long long TGOldChannelId(id value);
NSString *TGOldChannelTitle(id value);
NSString *TGOldChannelSubtitle(id isChannel, id memberCount, id lastActivityDate);
NSString *TGOldChannelInactivityText(NSTimeInterval date, NSDate *now);
