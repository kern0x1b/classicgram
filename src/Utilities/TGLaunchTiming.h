#import <Foundation/Foundation.h>

void TGNoteImageReady(NSTimeInterval when);
void TGMarkLaunchStage(NSString *stage);
void TGMarkFirstFrame(NSString *stage);
void TGBeginOpenTiming(void);
void TGBeginOpenTimingFromTap(void);
void TGMarkOpenStage(NSString *stage);
void TGMarkOpenFrame(NSString *stage);
void TGMarkOpenSettledFrame(NSString *stage);
