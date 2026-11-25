#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NSData * _Nullable (^TGStagingEncoder)(void);

void TGStageEncodedFile(TGStagingEncoder encode, NSString *path, void (^completion)(NSString *_Nullable path));

NS_ASSUME_NONNULL_END
