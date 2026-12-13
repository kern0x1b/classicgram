#import <Foundation/Foundation.h>

// Launch and open timing ("PERF" log lines). Lives below App so TDLibClient
// and Screens can mark stages without importing the application delegate.

// App registers how a frame is captured to disk when capture is enabled.
typedef void (^TGOpenTimingFrameCapture)(NSString *name);
void TGOpenTimingSetFrameCapture(TGOpenTimingFrameCapture capture);

unsigned long long TGResidentBytes(void);
unsigned long long TGResidentPeakBytes(void);
double TGProcessCPUSeconds(void);

void TGNoteImageReady(NSTimeInterval when);
void TGMarkLaunchStage(NSString *stage);
void TGMarkFirstFrame(NSString *stage);
void TGBeginOpenTiming(void);
void TGBeginOpenTimingFromTap(void);
void TGMarkOpenStage(NSString *stage);
void TGMarkOpenFrame(NSString *stage);
void TGMarkOpenSettledFrame(NSString *stage);
