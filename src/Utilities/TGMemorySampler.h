#import <Foundation/Foundation.h>

extern volatile BOOL TGStackSamplingOn;

unsigned long long TGResidentBytes(void);
double TGProcessCPUSeconds(void);
void TGMemZoneReport(NSString *tag);
void TGRegionReport(NSString *tag);
void TGMemMark(NSString *tag);
void TGLogMainStack(void);
void TGStartMemorySampler(void);
void TGStartMemorySamplerIfRequested(void);
