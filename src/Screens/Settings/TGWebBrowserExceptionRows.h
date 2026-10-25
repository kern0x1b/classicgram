#import <Foundation/Foundation.h>

NSString *TGWebBrowserExceptionRemovalURL(NSDictionary *entry);
NSArray *TGWebBrowserExceptionRows(NSArray *entries, NSString *identifierPrefix, void (^remove)(NSString *url));
