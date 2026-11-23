#import <Foundation/Foundation.h>

id TGRenderCacheValue(NSString *key, id (^produce)(void));
void TGRenderCacheClear(void);
