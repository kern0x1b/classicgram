#import <Foundation/Foundation.h>
#import "TGPaidReactors.h"

NSString *TGPaidReactorName(NSString *name);
long long TGPaidReactorUserId(int64_t senderId);
long long TGPaidReactorChatId(int64_t senderId);
BOOL TGPaidReactorIsUser(int64_t senderId);
BOOL TGPaidReactorIsChat(int64_t senderId);
BOOL TGPaidReactorIsOther(int64_t senderId);
