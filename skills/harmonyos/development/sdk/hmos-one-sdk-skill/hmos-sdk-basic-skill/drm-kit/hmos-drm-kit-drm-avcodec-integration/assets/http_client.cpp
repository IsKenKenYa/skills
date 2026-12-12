/**
 * @file http_client.cpp
 * @brief 简易HTTP客户端示例,用于向DRM服务器发送请求并接收响应
 * @details 实际应用中建议使用成熟的HTTP库(如libcurl、cpp-httplib等)
 *          本示例仅演示基本的网络请求流程
 */

#include <iostream>
#include <string>
#include <cstring>
#include <vector>

#ifdef _WIN32
    #include <winsock2.h>
    #include <ws2tcpip.h>
    #pragma comment(lib, "ws2_32.lib")
#else
    #include <sys/socket.h>
    #include <netinet/in.h>
    #include <arpa/inet.h>
    #include <unistd.h>
    #include <netdb.h>
#endif

/**
 * @class SimpleHttpClient
 * @brief 简易HTTP客户端类
 */
class SimpleHttpClient {
public:
    SimpleHttpClient() : socketFd(-1) {
#ifdef _WIN32
        // Windows下初始化Winsock
        WSADATA wsaData;
        if (WSAStartup(MAKEWORD(2, 2), &wsaData) != 0) {
            std::cerr << "WSAStartup failed" << std::endl;
        }
#endif
    }
    
    ~SimpleHttpClient() {
        closeSocket();
#ifdef _WIN32
        WSACleanup();
#endif
    }
    
    /**
     * @brief 发送POST请求到指定URL
     * @param url 目标URL (例如: http://drm-server.com/license)
     * @param requestBody 请求体数据
     * @param responseBody 响应体数据(输出)
     * @return 是否成功
     */
    bool postRequest(
        const std::string& url,
        const std::vector<uint8_t>& requestBody,
        std::vector<uint8_t>& responseBody
    ) {
        // 解析URL
        std::string host;
        std::string path;
        int port = 80;
        
        if (!parseUrl(url, host, path, port)) {
            std::cerr << "Failed to parse URL: " << url << std::endl;
            return false;
        }
        
        std::cout << "Parsed URL: host=" << host << ", port=" << port << ", path=" << path << std::endl;
        
        // 建立TCP连接
        if (!connectToServer(host, port)) {
            std::cerr << "Failed to connect to server" << std::endl;
            return false;
        }
        
        // 构建HTTP POST请求
        std::string httpRequest = buildHttpPostRequest(host, path, requestBody);
        
        std::cout << "Sending HTTP request..." << std::endl;
        // std::cout << httpRequest << std::endl; // 可选:打印请求内容
        
        // 发送请求
        if (!sendData(httpRequest)) {
            std::cerr << "Failed to send HTTP request" << std::endl;
            closeSocket();
            return false;
        }
        
        // 接收响应
        std::string httpResponse;
        if (!receiveData(httpResponse)) {
            std::cerr << "Failed to receive HTTP response" << std::endl;
            closeSocket();
            return false;
        }
        
        closeSocket();
        
        // 解析HTTP响应,提取响应体
        if (!parseHttpResponse(httpResponse, responseBody)) {
            std::cerr << "Failed to parse HTTP response" << std::endl;
            return false;
        }
        
        std::cout << "Received response body: " << responseBody.size() << " bytes" << std::endl;
        
        return true;
    }
    
private:
    int socketFd;
    
    /**
     * @brief 解析URL
     */
    bool parseUrl(
        const std::string& url,
        std::string& host,
        std::string& path,
        int& port
    ) {
        // 简化实现,仅支持http://格式
        if (url.substr(0, 7) != "http://") {
            return false;
        }
        
        std::string urlWithoutProtocol = url.substr(7);
        
        // 查找第一个/
        size_t slashPos = urlWithoutProtocol.find('/');
        if (slashPos == std::string::npos) {
            host = urlWithoutProtocol;
            path = "/";
        } else {
            host = urlWithoutProtocol.substr(0, slashPos);
            path = urlWithoutProtocol.substr(slashPos);
        }
        
        // 检查是否有端口指定
        size_t colonPos = host.find(':');
        if (colonPos != std::string::npos) {
            std::string portStr = host.substr(colonPos + 1);
            host = host.substr(0, colonPos);
            port = std::stoi(portStr);
        }
        
        return true;
    }
    
    /**
     * @brief 建立TCP连接
     */
    bool connectToServer(const std::string& host, int port) {
        // 创建socket
        socketFd = socket(AF_INET, SOCK_STREAM, 0);
        if (socketFd < 0) {
            std::cerr << "Failed to create socket" << std::endl;
            return false;
        }
        
        // 解析主机名
        struct hostent* server = gethostbyname(host.c_str());
        if (server == nullptr) {
            std::cerr << "Failed to resolve hostname: " << host << std::endl;
            closeSocket();
            return false;
        }
        
        // 设置服务器地址
        struct sockaddr_in serverAddr;
        memset(&serverAddr, 0, sizeof(serverAddr));
        serverAddr.sin_family = AF_INET;
        serverAddr.sin_port = htons(port);
        memcpy(&serverAddr.sin_addr.s_addr, server->h_addr, server->h_length);
        
        // 连接服务器
        if (connect(socketFd, (struct sockaddr*)&serverAddr, sizeof(serverAddr)) < 0) {
            std::cerr << "Failed to connect to " << host << ":" << port << std::endl;
            closeSocket();
            return false;
        }
        
        std::cout << "Connected to " << host << ":" << port << std::endl;
        
        return true;
    }
    
    /**
     * @brief 构建HTTP POST请求
     */
    std::string buildHttpPostRequest(
        const std::string& host,
        const std::string& path,
        const std::vector<uint8_t>& body
    ) {
        std::string request;
        
        request += "POST " + path + " HTTP/1.1\r\n";
        request += "Host: " + host + "\r\n";
        request += "User-Agent: HarmonyOS-DRM-Client/1.0\r\n";
        request += "Content-Type: application/octet-stream\r\n";
        request += "Content-Length: " + std::to_string(body.size()) + "\r\n";
        request += "Connection: close\r\n";
        request += "\r\n";
        
        // 添加请求体
        request.append(reinterpret_cast<const char*>(body.data()), body.size());
        
        return request;
    }
    
    /**
     * @brief 发送数据
     */
    bool sendData(const std::string& data) {
        int totalSent = 0;
        int dataLen = data.size();
        
        while (totalSent < dataLen) {
            int sent = send(socketFd, data.c_str() + totalSent, dataLen - totalSent, 0);
            if (sent < 0) {
                return false;
            }
            totalSent += sent;
        }
        
        return true;
    }
    
    /**
     * @brief 接收数据
     */
    bool receiveData(std::string& response) {
        char buffer[4096];
        int received;
        
        while ((received = recv(socketFd, buffer, sizeof(buffer) - 1, 0)) > 0) {
            buffer[received] = '\0';
            response += buffer;
        }
        
        return received >= 0;
    }
    
    /**
     * @brief 解析HTTP响应
     */
    bool parseHttpResponse(
        const std::string& response,
        std::vector<uint8_t>& body
    ) {
        // 查找响应头结束位置(\r\n\r\n)
        size_t headerEndPos = response.find("\r\n\r\n");
        if (headerEndPos == std::string::npos) {
            return false;
        }
        
        // 提取响应体
        std::string bodyStr = response.substr(headerEndPos + 4);
        body.assign(bodyStr.begin(), bodyStr.end());
        
        // 可选:检查HTTP状态码(简化实现)
        if (response.find("HTTP/1.1 200") == std::string::npos) {
            std::cerr << "Warning: HTTP response may not be 200 OK" << std::endl;
        }
        
        return true;
    }
    
    /**
     * @brief 关闭socket
     */
    void closeSocket() {
        if (socketFd >= 0) {
#ifdef _WIN32
            closesocket(socketFd);
#else
            close(socketFd);
#endif
            socketFd = -1;
        }
    }
};

/**
 * @brief DRM许可证请求示例函数
 * @param requestData 媒体密钥请求数据(从OH_MediaKeySession_GenerateMediaKeyRequest获取)
 * @param requestLen 请求数据长度
 * @param licenseUrl DRM许可证服务器URL(从mediaKeyRequest.defaultUrl获取)
 * @param responseData 响应数据(输出)
 * @param responseLen 响应数据长度(输出)
 * @return 是否成功
 */
bool requestDrmLicense(
    const uint8_t* requestData,
    int32_t requestLen,
    const char* licenseUrl,
    uint8_t* responseData,
    int32_t* responseLen
) {
    if (requestData == nullptr || licenseUrl == nullptr || 
        responseData == nullptr || responseLen == nullptr) {
        std::cerr << "Invalid parameters" << std::endl;
        return false;
    }
    
    std::cout << "Requesting DRM license from: " << licenseUrl << std::endl;
    std::cout << "Request data size: " << requestLen << " bytes" << std::endl;
    
    SimpleHttpClient client;
    
    // 构建请求体
    std::vector<uint8_t> requestBody(requestData, requestData + requestLen);
    
    // 发送POST请求
    std::vector<uint8_t> responseBody;
    bool success = client.postRequest(licenseUrl, requestBody, responseBody);
    
    if (!success) {
        std::cerr << "Failed to request DRM license" << std::endl;
        return false;
    }
    
    // 检查响应长度
    if (responseBody.size() > static_cast<size_t>(*responseLen)) {
        std::cerr << "Response too large: " << responseBody.size() 
                  << " > " << *responseLen << std::endl;
        return false;
    }
    
    // 复制响应数据
    memcpy(responseData, responseBody.data(), responseBody.size());
    *responseLen = static_cast<int32_t>(responseBody.size());
    
    std::cout << "Successfully received DRM license: " << *responseLen << " bytes" << std::endl;
    
    return true;
}

/**
 * @brief 主函数示例
 */
int main() {
    std::cout << "=== HTTP Client Example for DRM License Request ===" << std::endl;
    
    // 模拟DRM请求数据
    uint8_t mockRequestData[100];
    memset(mockRequestData, 0xAA, sizeof(mockRequestData));
    
    // 模拟DRM许可证URL(实际应用中使用真实URL)
    const char* mockLicenseUrl = "http://drm-license-server.example.com/api/license";
    
    // 响应缓冲区
    uint8_t responseBuffer[8192];
    int32_t responseLen = sizeof(responseBuffer);
    
    // 发送请求(注意:实际测试需要真实DRM服务器)
    std::cout << "\nNote: This example requires a real DRM license server URL" << std::endl;
    std::cout << "The mock URL will not work in actual testing" << std::endl;
    std::cout << "\nTo test with real DRM:" << std::endl;
    std::cout << "1. Replace mockLicenseUrl with actual DRM server URL" << std::endl;
    std::cout << "2. Use real mediaKeyRequest data from OH_MediaKeySession_GenerateMediaKeyRequest" << std::endl;
    std::cout << "3. Ensure network connectivity to DRM server" << std::endl;
    
    // 实际调用示例(注释掉,避免网络错误)
    // bool success = requestDrmLicense(
    //     mockRequestData,
    //     sizeof(mockRequestData),
    //     mockLicenseUrl,
    //     responseBuffer,
    //     &responseLen
    // );
    
    std::cout << "\nRecommendation: Use production HTTP libraries" << std::endl;
    std::cout << "  - libcurl: https://curl.se/libcurl/" << std::endl;
    std::cout << "  - cpp-httplib: https://github.com/yhirose/cpp-httplib" << std::endl;
    std::cout << "  - Boost.Beast: https://www.boost.org/doc/libs/release/libs/beast/" << std::endl;
    
    return 0;
}