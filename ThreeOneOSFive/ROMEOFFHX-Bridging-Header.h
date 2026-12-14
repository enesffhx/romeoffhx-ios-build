#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "helpers/gx_runtime.h"
#import "exploit/mcm_bridge.h"

#ifdef __cplusplus
extern "C" {
#endif

@interface DisplayIdentity : NSObject
+ (NSString *)DisplayIdentityAttestationToken;
@end

NSString *DisplayIdentityAttestationToken(void);
int sandbox_escape(void);
BOOL openApplicationForBundleID(NSString *bundleID);

#ifdef __cplusplus
}
#endif
