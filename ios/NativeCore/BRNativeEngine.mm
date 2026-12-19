#import "BRNativeEngine.h"
#include "NativeEngine.h"

@implementation BRNativeEngine {
    BRNative::Engine *_engine;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _engine = new BRNative::Engine();
    }
    return self;
}

- (void)dealloc {
    delete _engine;
    _engine = nullptr;
}

- (void)initializeWithNick:(NSString *)nick {
    _engine->initialize(nick.UTF8String ?: "");
}

- (void)setParameters:(NSData *)parameters {
    const char *bytes = static_cast<const char *>(parameters.bytes);
    _engine->setParameters(bytes, parameters.length);
}

- (void)connectToHost:(NSString *)host port:(uint16_t)port nick:(NSString *)nick {
    _engine->connect(host.UTF8String, port, nick.UTF8String);
}

- (void)disconnect {
    _engine->disconnect();
}

- (void)step {
    _engine->step();
}

- (void)pause {
    _engine->pause();
}

- (void)resume {
    _engine->resume();
}

- (BOOL)sendChatMessage:(NSString *)message {
    return _engine->sendChatMessage(message.UTF8String ?: "");
}

- (BOOL)sendServerCommand:(NSString *)command {
    return _engine->sendServerCommand(command.UTF8String ?: "");
}

- (BOOL)sendDialogResponseWithDialogID:(uint16_t)dialogID buttonID:(uint8_t)buttonID listItem:(uint16_t)listItem input:(NSString *)input {
    return _engine->sendDialogResponse(
        dialogID,
        buttonID,
        listItem,
        input.UTF8String ?: ""
    );
}

- (BOOL)requestClass:(int32_t)classID {
    return _engine->requestClass(classID);
}

- (BOOL)sendJSONWithGuiID:(int32_t)guiID payload:(NSData *)payload {
    return _engine->sendJSON(guiID, static_cast<const char *>(payload.bytes), payload.length);
}

- (NSData *)lastPacketPayload {
    std::vector<unsigned char> payload = _engine->takeLastPacket();
    if (payload.empty()) {
        return nil;
    }
    return [NSData dataWithBytes:payload.data() length:payload.size()];
}

- (int32_t)lastPacketGuiID {
    return static_cast<int32_t>(_engine->takeLastGuiID());
}

- (void)sendTouchWithAction:(int32_t)action pointerID:(int32_t)pointerID x:(int32_t)x y:(int32_t)y {
    _engine->sendTouch(action, pointerID, x, y);
}

- (BOOL)isConnected {
    return _engine->isConnected();
}

@end
