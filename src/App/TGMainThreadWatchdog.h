#import <Foundation/Foundation.h>

extern const NSTimeInterval TGMainThreadWatchdogThreshold;

BOOL TGMainThreadWatchdogShouldReport(NSTimeInterval now, NSTimeInterval lastPing, NSTimeInterval threshold);

void TGMainThreadWatchdogInstall(NSTimeInterval threshold, void (^logStack)(void));
