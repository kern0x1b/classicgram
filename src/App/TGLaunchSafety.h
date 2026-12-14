#import <Foundation/Foundation.h>

extern const NSUInteger kUncleanLaunchLimit;
extern const NSTimeInterval kUncleanLaunchWindow;

void TGClearUncleanLaunches(void);
void TGNoteUncleanLaunch(void);
BOOL TGShouldEnterSafeMode(void);
void TGRecordLaunchSafeMode(BOOL enabled);
BOOL TGLaunchSafeMode(void);
