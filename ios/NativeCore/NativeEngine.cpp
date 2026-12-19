#include "NativeEngine.h"

#include "RakNet/RakNetworkFactory.h"
#include "RakNet/RakClientInterface.h"
#include "RakNet/BitStream.h"
#include "RakNet/PacketEnumerations.h"
#include "RakNet/SAMP/SAMPRPC.h"

#include <cstring>
#include <mutex>
#include <vector>

namespace BRNative {

struct Engine::Impl {
    RakClientInterface *client = nullptr;
    std::string nick;
    std::string parameters;
    std::vector<unsigned char> lastPacket;
    std::mutex packetMutex;
    bool paused = false;

    Impl() {
        client = RakNetworkFactory::GetRakClientInterface();
    }

    ~Impl() {
        if (client) {
            client->Disconnect(0);
            RakNetworkFactory::DestroyRakClientInterface(client);
        }
    }
};

Engine::Engine() : impl(new Impl()) {}

Engine::~Engine() {
    delete impl;
}

void Engine::initialize(const std::string &nickValue) {
    impl->nick = nickValue;
}

void Engine::setParameters(const char *data, std::size_t length) {
    impl->parameters.assign(data, length);
}

bool Engine::connect(const char *host, std::uint16_t port, const char *nickValue) {
    if (!impl->client) {
        return false;
    }
    impl->nick = nickValue ? nickValue : impl->nick;
    impl->paused = false;
    return impl->client->Connect(host, port, 0, 0, 0);
}

void Engine::disconnect() {
    if (impl->client) {
        impl->client->Disconnect(0);
    }
}

void Engine::pause() {
    impl->paused = true;
}

void Engine::resume() {
    impl->paused = false;
}

void Engine::step() {
    if (!impl->client || impl->paused) {
        return;
    }

    for (Packet *packet = impl->client->Receive(); packet; packet = impl->client->Receive()) {
        if (packet->length > 0) {
            std::lock_guard<std::mutex> lock(impl->packetMutex);
            impl->lastPacket.assign(packet->data, packet->data + packet->length);
        }

        if (packet->length > 3 && packet->data[0] == 251) {
            std::uint8_t guiID = packet->data[1];
            std::uint16_t payloadLength =
                static_cast<std::uint16_t>(packet->data[2]) |
                (static_cast<std::uint16_t>(packet->data[3]) << 8);
            if (packet->length >= payloadLength + 4) {
                std::lock_guard<std::mutex> lock(impl->packetMutex);
                impl->lastPacket.assign(
                    packet->data + 4,
                    packet->data + 4 + payloadLength
                );
            }
        }

        impl->client->DeallocatePacket(packet);
    }
}

bool Engine::sendChatMessage(const std::string &message) {
    if (!impl->client || impl->paused) {
        return false;
    }

    RakNet::BitStream stream;
    const std::uint8_t length = static_cast<std::uint8_t>(message.size());
    stream.Write(length);
    stream.Write(message.data(), length);
    return impl->client->RPC(
        &RPC_Chat,
        &stream,
        HIGH_PRIORITY,
        RELIABLE,
        0,
        false,
        UNASSIGNED_NETWORK_ID,
        nullptr
    );
}

bool Engine::sendJSON(std::int32_t guiID, const char *payload, std::size_t length) {
    if (!impl->client || impl->paused || length > 65535) {
        return false;
    }

    void Engine::sendTouch(int action, int pointerID, int x, int y) {
        // Touch state is consumed by the iOS renderer/UI layer. This native hook
        // preserves the Android JNILib.multiTouchEvent contract for future Metal input.
        (void)action;
        (void)pointerID;
        (void)x;
        (void)y;
    }

    RakNet::BitStream stream;
    stream.Write(static_cast<std::uint8_t>(251));
    stream.Write(static_cast<std::uint8_t>(guiID));
    stream.Write(static_cast<std::uint16_t>(length));
    stream.Write(payload, static_cast<std::uint32_t>(length));
    return impl->client->Send(
        &stream,
        SYSTEM_PRIORITY,
        RELIABLE_SEQUENCED,
        0
    );
}

std::vector<unsigned char> Engine::takeLastPacket() {
    std::lock_guard<std::mutex> lock(impl->packetMutex);
    std::vector<unsigned char> packet;
    packet.swap(impl->lastPacket);
    return packet;
}

bool Engine::isConnected() const {
    return impl->client && impl->client->IsConnected();
}

}
