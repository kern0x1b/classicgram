#import <Foundation/Foundation.h>
#import "TDFileType.h"

@class TDStorageStatistics;

TDFileType *TGStorageFileTypeObject(TDFileTypeKind kind);
NSArray *TGStorageUserMediaFileTypes(void);
NSArray *TGStorageAllFileTypes(void);
long long TGStorageFreedBytes(TDStorageStatistics *statistics);
