//
//  NativeTouchHandler.m
//  Moonlight
//
//  Passes touchscreen input directly to the host as native touch events,
//  allowing Windows to treat the client as a touch digitizer.
//

#import "NativeTouchHandler.h"
#import "AbsoluteTouchHandler.h"

#include <Limelight.h>

@implementation NativeTouchHandler {
    StreamView* view;

    // Set once the host reports that it doesn't support touch passthrough,
    // after which all touch input is emulated as an absolute-position mouse.
    AbsoluteTouchHandler* fallbackHandler;
}

- (id)initWithView:(StreamView*)view {
    self = [self init];
    self->view = view;
    return self;
}

- (BOOL)sendTouchEvent:(UITouch*)touch ofType:(uint8_t)eventType {
    CGPoint location = [view adjustCoordinatesForVideoArea:[touch locationInView:view]];
    CGSize videoSize = [view getVideoAreaSize];

    float normalizedX = MIN(MAX(location.x / videoSize.width, 0.0f), 1.0f);
    float normalizedY = MIN(MAX(location.y / videoSize.height, 0.0f), 1.0f);

    // 0.0 indicates the pressure is unknown, which is the case for
    // touchscreens without force support
    float pressure = 0.0f;
    if (touch.maximumPossibleForce > 0) {
        pressure = touch.force / touch.maximumPossibleForce;
    }

    // The UITouch object is stable for the whole duration of a touch
    // interaction, so its address works as the required unique pointer ID
    int err = LiSendTouchEvent(eventType,
                               (uint32_t)(uintptr_t)touch,
                               normalizedX, normalizedY,
                               pressure,
                               0.0f, 0.0f, // Contact area unknown
                               LI_ROT_UNKNOWN);
    return err != LI_ERR_UNSUPPORTED;
}

- (BOOL)activateFallbackIfUnsupported:(UITouch*)touch {
    if (![self sendTouchEvent:touch ofType:LI_TOUCH_EVENT_DOWN]) {
        Log(LOG_W, @"Host doesn't support touch passthrough; falling back to absolute touch mode");
        fallbackHandler = [[AbsoluteTouchHandler alloc] initWithView:view];
        return YES;
    }
    return NO;
}

- (void)touchesBegan:(NSSet *)touches withEvent:(UIEvent *)event {
    if (fallbackHandler != nil) {
        [fallbackHandler touchesBegan:touches withEvent:event];
        return;
    }

    for (UITouch* touch in touches) {
        if ([self activateFallbackIfUnsupported:touch]) {
            [fallbackHandler touchesBegan:touches withEvent:event];
            return;
        }
    }
}

- (void)touchesMoved:(NSSet *)touches withEvent:(UIEvent *)event {
    if (fallbackHandler != nil) {
        [fallbackHandler touchesMoved:touches withEvent:event];
        return;
    }

    for (UITouch* touch in touches) {
        [self sendTouchEvent:touch ofType:LI_TOUCH_EVENT_MOVE];
    }
}

- (void)touchesEnded:(NSSet *)touches withEvent:(UIEvent *)event {
    if (fallbackHandler != nil) {
        [fallbackHandler touchesEnded:touches withEvent:event];
        return;
    }

    for (UITouch* touch in touches) {
        [self sendTouchEvent:touch ofType:LI_TOUCH_EVENT_UP];
    }
}

- (void)touchesCancelled:(NSSet *)touches withEvent:(UIEvent *)event {
    if (fallbackHandler != nil) {
        [fallbackHandler touchesCancelled:touches withEvent:event];
        return;
    }

    for (UITouch* touch in touches) {
        [self sendTouchEvent:touch ofType:LI_TOUCH_EVENT_CANCEL];
    }
}

@end
