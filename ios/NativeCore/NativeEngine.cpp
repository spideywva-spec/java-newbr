#include "NativeEngine.h"

#include "RakNet/RakNetworkFactory.h"
#include "RakNet/RakClientInterface.h"
#include "RakNet/BitStream.h"
#include "RakNet/PacketEnumerations.h"
#include "RakNet/SAMP/SAMPRPC.h"

#include <cstring>
#include <mutex>
#include <vector>

void gen_auth_key(char buf[260], char* auth_in);

namespace BRNative {

namespace {
std::mutex g_rpcMutex;
std::vector<unsigned char> g_lastRPCPacket;
std::int32_t g_lastRPCID = -1;

void appendIncomingRPC(int rpcID, RPCParameters *rpcParams) {
    if (!rpcParams) {
        return;
    }
    const std::size_t byteLength = rpcParams->numberOfBitsOfData / 8;
    std::lock_guard<std::mutex> lock(g_rpcMutex);
    g_lastRPCPacket.resize(4 + byteLength);
    g_lastRPCPacket[0] = 0xF9;
    g_lastRPCPacket[1] = static_cast<unsigned char>(rpcID & 0xff);
    g_lastRPCPacket[2] = static_cast<unsigned char>((rpcID >> 8) & 0xff);
    g_lastRPCPacket[3] = static_cast<unsigned char>(byteLength & 0xff);
    if (byteLength > 0 && rpcParams->input) {
        std::memcpy(g_lastRPCPacket.data() + 4, rpcParams->input, byteLength);
    }
    g_lastRPCID = rpcID;
}

void RPC_ServerJoinHandler(RPCParameters *rpcParams) { appendIncomingRPC(RPC_ServerJoin, rpcParams); }
void RPC_InitGameHandler(RPCParameters *rpcParams) { appendIncomingRPC(RPC_InitGame, rpcParams); }
void RPC_ChatHandler(RPCParameters *rpcParams) { appendIncomingRPC(RPC_Chat, rpcParams); }
void RPC_DialogHandler(RPCParameters *rpcParams) { appendIncomingRPC(RPC_ScrDialogBox, rpcParams); }
void RPC_SpawnHandler(RPCParameters *rpcParams) { appendIncomingRPC(RPC_Spawn, rpcParams); }
void RPC_RequestClassHandler(RPCParameters *rpcParams) { appendIncomingRPC(RPC_RequestClass, rpcParams); }
void RPC_RequestSpawnHandler(RPCParameters *rpcParams) { appendIncomingRPC(RPC_RequestSpawn, rpcParams); }
void RPC_WorldPlayerAddHandler(RPCParameters *rpcParams) { appendIncomingRPC(RPC_WorldPlayerAdd, rpcParams); }
void RPC_WorldPlayerRemoveHandler(RPCParameters *rpcParams) { appendIncomingRPC(RPC_WorldPlayerRemove, rpcParams); }
void RPC_WorldVehicleAddHandler(RPCParameters *rpcParams) { appendIncomingRPC(RPC_WorldVehicleAdd, rpcParams); }
void RPC_WorldVehicleRemoveHandler(RPCParameters *rpcParams) { appendIncomingRPC(RPC_WorldVehicleRemove, rpcParams); }
void RPC_ClientMessageHandler(RPCParameters *rpcParams) { appendIncomingRPC(RPC_ClientMessage, rpcParams); }
void RPC_UpdateScoresHandler(RPCParameters *rpcParams) { appendIncomingRPC(RPC_UpdateScoresPingsIPs, rpcParams); }
void RPC_GameTextHandler(RPCParameters *rpcParams) { appendIncomingRPC(RPC_ScrDisplayGameText, rpcParams); }
}

struct Engine::Impl {
    RakClientInterface *client = nullptr;
    std::string nick;
    std::string parameters;
    std::vector<unsigned char> lastPacket;
    std::int32_t lastGuiID = -1;
    std::mutex packetMutex;
    bool paused = false;

    Impl() {
        client = RakNetworkFactory::GetRakClientInterface();
        if (client) {
            client->RegisterAsRemoteProcedureCall(&RPC_ServerJoin, RPC_ServerJoinHandler);
            client->RegisterAsRemoteProcedureCall(&RPC_InitGame, RPC_InitGameHandler);
            client->RegisterAsRemoteProcedureCall(&RPC_Chat, RPC_ChatHandler);
            client->RegisterAsRemoteProcedureCall(&RPC_ScrDialogBox, RPC_DialogHandler);
            client->RegisterAsRemoteProcedureCall(&RPC_Spawn, RPC_SpawnHandler);
            client->RegisterAsRemoteProcedureCall(&RPC_RequestClass, RPC_RequestClassHandler);
            client->RegisterAsRemoteProcedureCall(&RPC_RequestSpawn, RPC_RequestSpawnHandler);
            client->RegisterAsRemoteProcedureCall(&RPC_WorldPlayerAdd, RPC_WorldPlayerAddHandler);
            client->RegisterAsRemoteProcedureCall(&RPC_WorldPlayerRemove, RPC_WorldPlayerRemoveHandler);
            client->RegisterAsRemoteProcedureCall(&RPC_WorldVehicleAdd, RPC_WorldVehicleAddHandler);
            client->RegisterAsRemoteProcedureCall(&RPC_WorldVehicleRemove, RPC_WorldVehicleRemoveHandler);
            client->RegisterAsRemoteProcedureCall(&RPC_ClientMessage, RPC_ClientMessageHandler);
            client->RegisterAsRemoteProcedureCall(&RPC_UpdateScoresPingsIPs, RPC_UpdateScoresHandler);
            client->RegisterAsRemoteProcedureCall(&RPC_ScrDisplayGameText, RPC_GameTextHandler);
        }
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
        if (packet->data[0] == ID_AUTH_KEY && packet->length >= 3) {
            RakNet::BitStream authChallenge(packet->data, packet->length, false);
            std::uint8_t packetID = 0;
            std::uint8_t challengeLength = 0;
            char challenge[260] = {};
            authChallenge.Read(packetID);
            authChallenge.Read(challengeLength);
            if (challengeLength > 0 && challengeLength < sizeof(challenge)) {
                authChallenge.Read(challenge, challengeLength);
                challenge[challengeLength] = '\0';
                char authKey[260] = {};
                ::gen_auth_key(authKey, challenge);

                RakNet::BitStream authResponse;
                const std::uint8_t keyLength = static_cast<std::uint8_t>(std::strlen(authKey));
                authResponse.Write(static_cast<std::uint8_t>(ID_AUTH_KEY));
                authResponse.Write(keyLength);
                authResponse.Write(authKey, keyLength);
                impl->client->Send(&authResponse, SYSTEM_PRIORITY, RELIABLE, 0);
            }
        } else if (packet->data[0] == ID_CONNECTION_REQUEST_ACCEPTED && packet->length >= 32) {
            RakNet::BitStream accepted(packet->data, packet->length, false);
            std::uint8_t packetID = 0;
            accepted.Read(packetID);
            accepted.IgnoreBits(32);
            accepted.IgnoreBits(16);

            std::uint16_t playerID = 0;
            std::uint32_t challenge = 0;
            accepted.Read(playerID);
            accepted.Read(challenge);

            const int netGameVersion = 4057;
            const char authBS[] = "10B3D2B1317ADD02CC1F680BC500A8BC0FD7AD42CE7";
            const char sampVersion[] = "0.3.7";
            const std::uint8_t nameLength = static_cast<std::uint8_t>(impl->nick.size());
            const std::uint32_t challengeResponse = challenge ^ netGameVersion;

            RakNet::BitStream join;
            join.Write(netGameVersion);
            join.Write(static_cast<std::uint8_t>(1));
            join.Write(nameLength);
            join.Write(impl->nick.c_str(), nameLength);
            join.Write(challengeResponse);
            const std::uint8_t authLength = sizeof(authBS) - 1;
            join.Write(authLength);
            join.Write(authBS, authLength);
            const std::uint8_t sampLength = sizeof(sampVersion) - 1;
            join.Write(sampLength);
            join.Write(sampVersion, sampLength);
            impl->client->RPC(
                &RPC_ClientJoin,
                &join,
                HIGH_PRIORITY,
                RELIABLE,
                0,
                false,
                UNASSIGNED_NETWORK_ID,
                nullptr
            );
        }

        if (packet->length > 0) {
            std::lock_guard<std::mutex> lock(impl->packetMutex);
            impl->lastPacket.assign(packet->data, packet->data + packet->length);
        }

        if (packet->length > 3 && packet->data[0] == 251) {
            std::uint8_t guiID = packet->data[1];
            impl->lastGuiID = guiID;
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

bool Engine::sendServerCommand(const std::string &command) {
    if (!impl->client || impl->paused) {
        return false;
    }
    RakNet::BitStream stream;
    const int length = static_cast<int>(command.size());
    stream.Write(length);
    stream.Write(command.data(), length);
    return impl->client->RPC(
        &RPC_ServerCommand,
        &stream,
        HIGH_PRIORITY,
        RELIABLE,
        0,
        false,
        UNASSIGNED_NETWORK_ID,
        nullptr
    );
}

bool Engine::sendDialogResponse(std::uint16_t dialogID, std::uint8_t buttonID,
                                std::uint16_t listItem, const std::string &input) {
    if (!impl->client || impl->paused) {
        return false;
    }
    RakNet::BitStream stream;
    const std::uint8_t length = static_cast<std::uint8_t>(input.size());
    stream.Write(dialogID);
    stream.Write(buttonID);
    stream.Write(listItem);
    stream.Write(length);
    stream.Write(input.data(), length);
    return impl->client->RPC(
        &RPC_DialogResponse,
        &stream,
        HIGH_PRIORITY,
        RELIABLE_ORDERED,
        0,
        false,
        UNASSIGNED_NETWORK_ID,
        nullptr
    );
}

bool Engine::requestClass(int classID) {
    if (!impl->client || impl->paused) {
        return false;
    }
    RakNet::BitStream stream;
    stream.Write(static_cast<std::int32_t>(classID));
    return impl->client->RPC(
        &RPC_RequestClass,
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

void Engine::sendTouch(int action, int pointerID, int x, int y) {
    // The Metal/UI renderer can consume these values directly. Keep the native
    // bridge method as the Android JNILib.multiTouchEvent-compatible entry point.
    (void)action;
    (void)pointerID;
    (void)x;
    (void)y;
}

std::vector<unsigned char> Engine::takeLastPacket() {
    std::lock_guard<std::mutex> lock(impl->packetMutex);
    {
        std::lock_guard<std::mutex> rpcLock(g_rpcMutex);
        if (!g_lastRPCPacket.empty()) {
            impl->lastPacket = g_lastRPCPacket;
            g_lastRPCPacket.clear();
        }
    }
    std::vector<unsigned char> packet;
    packet.swap(impl->lastPacket);
    return packet;
}

std::int32_t Engine::takeLastGuiID() {
    std::lock_guard<std::mutex> lock(impl->packetMutex);
    std::int32_t guiID = impl->lastGuiID;
    impl->lastGuiID = -1;
    return guiID;
}

bool Engine::isConnected() const {
    return impl->client && impl->client->IsConnected();
}

}
