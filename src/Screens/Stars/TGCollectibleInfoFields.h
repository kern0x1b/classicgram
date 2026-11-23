#import <Foundation/Foundation.h>

NSString *TGCollectibleInfoCryptoText(NSString *currency, long long amount);
NSString *TGCollectibleInfoFiatText(long long amount, NSString *currency);
NSString *TGCollectibleInfoFragmentUrl(NSString *url);
BOOL TGCollectibleInfoPhoneVisible(BOOL loaded, BOOL phone);
BOOL TGCollectibleInfoUsernameVisible(BOOL loaded, BOOL phone);
