#import <Foundation/Foundation.h>

@class TDSession;

NSString *TGSessionTitle(TDSession *session);
NSString *TGSessionSubtitle(TDSession *session);
BOOL TGSessionUnconfirmed(TDSession *session);
BOOL TGSessionConfirmed(TDSession *session);
