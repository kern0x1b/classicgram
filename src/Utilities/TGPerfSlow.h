#import <Foundation/Foundation.h>

extern const NSTimeInterval TGPerfSlowThreshold;

BOOL TGPerfSlowShouldReport(NSTimeInterval elapsed);
NSTimeInterval TGPerfSlowBegin(void);
void TGPerfSlowEnd(NSString *label, NSTimeInterval started);
NSString *TGPerfSlowBatchSummary(NSDictionary *counts);
void TGPerfSlowBatch(NSString *label, NSTimeInterval started, NSUInteger count, NSDictionary *counts);
NSDictionary *TGPerfSlowCounts(void);
NSArray *TGPerfSlowTop(NSDictionary *counts, NSUInteger limit);
void TGPerfSlowReset(void);

#define TGPerfSlowFinish(label, started) do { if ((started) > 0) TGPerfSlowEnd((label), (started)); } while (0)
