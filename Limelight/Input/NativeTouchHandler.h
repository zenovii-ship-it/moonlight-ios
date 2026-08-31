//
//  NativeTouchHandler.h
//  Moonlight
//
//  Passes touchscreen input directly to the host as native touch events,
//  allowing Windows to treat the client as a touch digitizer.
//

#import "StreamView.h"

NS_ASSUME_NONNULL_BEGIN

@interface NativeTouchHandler : UIResponder

-(id)initWithView:(StreamView*)view;

@end

NS_ASSUME_NONNULL_END
