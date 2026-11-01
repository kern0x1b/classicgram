#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class TDFile;

@interface TGFileState : NSObject

@property (nonatomic, readonly) long long fileId;
@property (nonatomic, readonly) long long size;
@property (nonatomic, readonly) long long downloaded;
@property (nonatomic, readonly) BOOL complete;
@property (nonatomic, readonly) BOOL active;
@property (nonatomic, readonly, copy) NSString *path;

+ (nullable instancetype)stateOfFile:(nullable TDFile *)file;

- (BOOL)isEqualToFileState:(nullable TGFileState *)state;

@end

NS_ASSUME_NONNULL_END
