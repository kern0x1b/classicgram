#import <Foundation/Foundation.h>

BOOL TGPerfLogging(void);
void TGSetPerfLogging(BOOL enabled);
void TGPerfLog(NSString *format, ...);
void TGPerfCount(NSString *name, NSInteger amount);
