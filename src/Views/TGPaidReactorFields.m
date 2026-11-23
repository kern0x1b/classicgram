#import "TGPaidReactorFields.h"
#import "TGStrings.h"

NSString *TGPaidReactorName(NSString *name) {
	return name.length ? name : TGStr_Reactions_UnknownReactor();
}

long long TGPaidReactorUserId(int64_t senderId) {
	return senderId > 0 ? senderId : 0;
}

long long TGPaidReactorChatId(int64_t senderId) {
	return senderId < 0 ? senderId : 0;
}

BOOL TGPaidReactorIsUser(int64_t senderId) {
	return senderId > 0;
}

BOOL TGPaidReactorIsChat(int64_t senderId) {
	return senderId < 0;
}

BOOL TGPaidReactorIsOther(int64_t senderId) {
	return senderId == 0;
}
