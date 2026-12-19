#import <Foundation/Foundation.h>

@interface BRNativeEngine : NSObject

- (void)initializeWithNick:(nonnull NSString *)nick;
- (void)setParameters:(nonnull NSData *)parameters;
- (void)connectToHost:(nonnull NSString *)host port:(uint16_t)port nick:(nonnull NSString *)nick;
- (void)disconnect;
- (void)step;
- (void)pause;
- (void)resume;
- (BOOL)sendChatMessage:(nonnull NSString *)message;
- (BOOL)sendServerCommand:(nonnull NSString *)command;
- (BOOL)sendDialogResponseWithDialogID:(uint16_t)dialogID buttonID:(uint8_t)buttonID listItem:(uint16_t)listItem input:(nonnull NSString *)input;
- (BOOL)requestClass:(int32_t)classID;
- (BOOL)sendJSONWithGuiID:(int32_t)guiID payload:(nonnull NSData *)payload;
- (void)sendTouchWithAction:(int32_t)action pointerID:(int32_t)pointerID x:(int32_t)x y:(int32_t)y;
- (nullable NSData *)lastPacketPayload;
- (int32_t)lastPacketGuiID;
- (BOOL)isConnected;

@end
