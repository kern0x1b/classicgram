#import <Foundation/Foundation.h>
#import "TGWebBrowserSettingsScreen.h"

@class TGTableScreenController;

@interface TGWebBrowserSettingsDataSource : NSObject <TGWebBrowserSettingsScreenSource>

@property (nonatomic, weak) TGTableScreenController *controller;

@end
