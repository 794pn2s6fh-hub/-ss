#import "BLLaunchRuntime.h"
#import <objc/message.h>
#import <objc/runtime.h>
#import <dlfcn.h>
#import <mach/mach.h>

static NSDictionary<NSString *, id> *BLLaunchThroughLaunchServices(NSString *identifier) {
    Class workspaceClass = NSClassFromString(@"LSApplicationWorkspace");
    if (workspaceClass == Nil) {
        return @{
            @"accepted": @NO,
            @"message": @"FrontBoard was unavailable and LSApplicationWorkspace was not found."
        };
    }

    SEL defaultSelector = NSSelectorFromString(@"defaultWorkspace");
    if (![workspaceClass respondsToSelector:defaultSelector]) {
        return @{
            @"accepted": @NO,
            @"message": @"FrontBoard was unavailable and defaultWorkspace is unavailable."
        };
    }

    id (*sendClassMessage)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
    id workspace = sendClassMessage((id)workspaceClass, defaultSelector);
    if (workspace == nil) {
        return @{
            @"accepted": @NO,
            @"message": @"FrontBoard was unavailable and the default LaunchServices workspace could not be obtained."
        };
    }

    SEL openSelector = NSSelectorFromString(@"openApplicationWithBundleID:");
    if (![workspace respondsToSelector:openSelector]) {
        return @{
            @"accepted": @NO,
            @"message": @"FrontBoard was unavailable and openApplicationWithBundleID: is unavailable."
        };
    }

    BOOL (*sendOpenMessage)(id, SEL, id) = (BOOL (*)(id, SEL, id))objc_msgSend;
    BOOL accepted = sendOpenMessage(workspace, openSelector, identifier);

    NSString *message = accepted
        ? [NSString stringWithFormat:@"FrontBoard was unavailable; LaunchServices accepted the request for %@. Foreground launch is not independently verified.", identifier]
        : [NSString stringWithFormat:@"FrontBoard was unavailable and LaunchServices rejected %@.", identifier];

    return @{@"accepted": @(accepted), @"message": message};
}

static NSString *BLErrorDescription(NSError *error) {
    NSMutableArray<NSString *> *parts = [NSMutableArray array];
    [parts addObject:[NSString stringWithFormat:@"%@ (%ld): %@", error.domain, (long)error.code, error.localizedDescription ?: @"Unknown error"]];

    NSError *underlying = error.userInfo[NSUnderlyingErrorKey];
    if ([underlying isKindOfClass:[NSError class]]) {
        [parts addObject:[NSString stringWithFormat:@"Underlying %@ (%ld): %@", underlying.domain, (long)underlying.code, underlying.localizedDescription ?: @"Unknown error"]];
    }

    return [parts componentsJoinedByString:@" | "];
}

void BLRequestLaunch(NSString *bundleIdentifier, BLLaunchCompletion completion) {
    NSString *identifier = [bundleIdentifier stringByTrimmingCharactersInSet:
                            [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (identifier.length == 0) {
        completion(@{@"accepted": @NO, @"message": @"Bundle ID is empty."});
        return;
    }

    // This is a FrontBoard request, not the SpringBoard WebClip-icon activation path.
    // Keep the framework loaded for the lifetime of the request.
    dlopen("/System/Library/PrivateFrameworks/FrontBoardServices.framework/FrontBoardServices", RTLD_LAZY | RTLD_GLOBAL);

    Class serviceClass = NSClassFromString(@"FBSSystemService");
    if (serviceClass == Nil) {
        completion(BLLaunchThroughLaunchServices(identifier));
        return;
    }

    SEL sharedSelector = NSSelectorFromString(@"sharedService");
    if (![serviceClass respondsToSelector:sharedSelector]) {
        completion(BLLaunchThroughLaunchServices(identifier));
        return;
    }

    id (*sendClassMessage)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
    id service = sendClassMessage((id)serviceClass, sharedSelector);
    if (service == nil) {
        completion(BLLaunchThroughLaunchServices(identifier));
        return;
    }

    void (^resultHandler)(NSError *) = ^(NSError *error) {
        if (error == nil) {
            completion(@{
                @"accepted": @YES,
                @"message": [NSString stringWithFormat:@"FrontBoard accepted the launch request for %@. This does not prove the app reached the foreground.", identifier]
            });
            return;
        }

        NSDictionary<NSString *, id> *lsResult = BLLaunchThroughLaunchServices(identifier);
        NSString *message = [NSString stringWithFormat:
            @"FrontBoard rejected %@: %@. %@",
            identifier,
            BLErrorDescription(error),
            lsResult[@"message"] ?: @"LaunchServices returned no details."];

        completion(@{
            @"accepted": lsResult[@"accepted"] ?: @NO,
            @"message": message
        });
    };

    // Newer FrontBoard builds expose a client-port variant. Prefer it when present.
    SEL createPortSelector = NSSelectorFromString(@"createClientPort");
    SEL openWithPortSelector = NSSelectorFromString(@"openApplication:options:clientPort:withResult:");
    if ([service respondsToSelector:createPortSelector] && [service respondsToSelector:openWithPortSelector]) {
        mach_port_t (*sendCreatePort)(id, SEL) = (mach_port_t (*)(id, SEL))objc_msgSend;
        mach_port_t clientPort = sendCreatePort(service, createPortSelector);
        if (clientPort != MACH_PORT_NULL) {
            void (*sendOpenRequestWithPort)(id, SEL, id, id, mach_port_t, id) =
                (void (*)(id, SEL, id, id, mach_port_t, id))objc_msgSend;
            void (^portResultHandler)(NSError *) = ^(NSError *error) {
                SEL cleanupSelector = NSSelectorFromString(@"cleanupClientPort:");
                if ([service respondsToSelector:cleanupSelector]) {
                    void (*sendCleanup)(id, SEL, mach_port_t) = (void (*)(id, SEL, mach_port_t))objc_msgSend;
                    sendCleanup(service, cleanupSelector, clientPort);
                }
                resultHandler(error);
            };
            sendOpenRequestWithPort(service, openWithPortSelector, identifier, @{}, clientPort, portResultHandler);
            return;
        }
    }

    // Older iOS releases expose the simpler selector without a client port.
    SEL openSelector = NSSelectorFromString(@"openApplication:options:withResult:");
    if ([service respondsToSelector:openSelector]) {
        void (*sendOpenRequest)(id, SEL, id, id, id) = (void (*)(id, SEL, id, id, id))objc_msgSend;
        sendOpenRequest(service, openSelector, identifier, @{}, resultHandler);
        return;
    }

    completion(BLLaunchThroughLaunchServices(identifier));
}
