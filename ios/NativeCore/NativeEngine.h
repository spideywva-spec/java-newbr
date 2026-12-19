#pragma once

#include <cstddef>
#include <cstdint>
#include <string>
#include <vector>

namespace BRNative {

class Engine {
public:
    Engine();
    ~Engine();

    void initialize(const std::string &nick);
    void setParameters(const char *data, std::size_t length);
    bool connect(const char *host, std::uint16_t port, const char *nick);
    void disconnect();
    void step();
    void pause();
    void resume();
    bool sendChatMessage(const std::string &message);
    bool sendServerCommand(const std::string &command);
    bool sendDialogResponse(std::uint16_t dialogID, std::uint8_t buttonID,
                            std::uint16_t listItem, const std::string &input);
    bool requestClass(int classID);
    bool sendJSON(std::int32_t guiID, const char *payload, std::size_t length);
    void sendTouch(int action, int pointerID, int x, int y);
    std::vector<unsigned char> takeLastPacket();
    std::int32_t takeLastGuiID();

    bool isConnected() const;

private:
    struct Impl;
    Impl *impl;
};

}
