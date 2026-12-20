#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef void (^BLLaunchCompletion)(NSDictionary<NSString *, id> *result);

FOUNDATION_EXPORT void BLRequestLaunch(NSString *bundleIdentifier, BLLaunchCompletion completion);

NS_ASSUME_NONNULL_END
