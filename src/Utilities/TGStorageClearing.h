#import <Foundation/Foundation.h>
#import "TDFileType.h"

@class TDError;
@class TDStorageStatistics;

NSString *TGStorageClearResultText(long long freed, TDError *error);
TDFileType *TGStorageFileTypeObject(TDFileTypeKind kind);
NSArray *TGStorageUserMediaFileTypes(void);
NSArray *TGStorageAllFileTypes(void);
long long TGStorageFreedBytes(TDStorageStatistics *statistics);
