#import <Foundation/Foundation.h>

@class TDWebDomainException;

NSString *TGWebBrowserExceptionRemovalURL(TDWebDomainException *entry);
NSArray *TGWebBrowserExceptionRows(NSArray *entries, NSString *identifierPrefix, void (^remove)(NSString *url));
