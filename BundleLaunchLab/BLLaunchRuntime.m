#import "BLLaunchRuntime.h"
#import <objc/message.h>
#import <objc/runtime.h>

NSDictionary<NSString *, id> *BLRequestLaunch(NSString *bundleIdentifier) {
    NSString *identifier = [bundleIdentifier stringByTrimmingCharactersInSet:
                            [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (identifier.length == 0) {
        return @{@"accepted": @NO, @"message": @"Bundle ID is empty."};
    }

    Class workspaceClass = NSClassFromString(@"LSApplicationWorkspace");
    if (workspaceClass == Nil) {
        return @{@"accepted": @NO, @"message": @"LSApplicationWorkspace class was not found."};
    }

    SEL defaultSelector = NSSelectorFromString(@"defaultWorkspace");
    if (![workspaceClass respondsToSelector:defaultSelector]) {
        return @{@"accepted": @NO, @"message": @"defaultWorkspace selector is unavailable."};
    }

    id (*sendClassMessage)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
    id workspace = sendClassMessage((id)workspaceClass, defaultSelector);
    if (workspace == nil) {
        return @{@"accepted": @NO, @"message": @"Could not obtain the default workspace."};
    }

    SEL openSelector = NSSelectorFromString(@"openApplicationWithBundleID:");
    if (![workspace respondsToSelector:openSelector]) {
        return @{@"accepted": @NO, @"message": @"openApplicationWithBundleID: selector is unavailable."};
    }

    BOOL (*sendOpenMessage)(id, SEL, id) = (BOOL (*)(id, SEL, id))objc_msgSend;
    BOOL accepted = sendOpenMessage(workspace, openSelector, identifier);

    NSString *message = accepted
        ? [NSString stringWithFormat:@"LaunchServices accepted the request for %@. Foreground launch is not independently verified.", identifier]
        : [NSString stringWithFormat:@"LaunchServices rejected the request for %@. The app may be unavailable or blocked by iOS.", identifier];

    return @{@"accepted": @(accepted), @"message": message};
}
