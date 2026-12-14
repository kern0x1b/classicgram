#ifndef TG_DEBUG_HARNESS_ROUTE_H
#define TG_DEBUG_HARNESS_ROUTE_H

#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, TGDebugHarnessRoute) {
	TGDebugHarnessRouteNone = 0,
	TGDebugHarnessRouteOpenStickers,
	TGDebugHarnessRouteCommand
};

TGDebugHarnessRoute TGDebugHarnessRouteForURL(NSURL *url, NSString *scheme);

#endif
