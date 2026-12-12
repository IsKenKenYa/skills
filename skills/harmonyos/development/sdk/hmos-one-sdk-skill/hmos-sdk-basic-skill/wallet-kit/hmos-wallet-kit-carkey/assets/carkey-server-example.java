import com.alibaba.fastjson.JSONObject;
import com.huawei.wallet.util.ConfigUtil;
import com.huawei.wallet.util.HwWalletObjectUtil;
import com.huawei.wallet.api.ServerApiService;

public class CarKeyServerExample {
    
    private ServerApiService serverApiService;
    private String clientId;
    private String clientSecret;
    
    public CarKeyServerExample() {
        this.serverApiService = new ServerApiService();
        this.clientId = ConfigUtil.instants().getValue("gw.appid");
        this.clientSecret = ConfigUtil.instants().getValue("gw.appid.secret");
    }
    
    // 预置模板：卡片模板创建是接入流程的第一步，通过https向华为钱包云服务提供卡券样式信息（卡面主标题、副标题、logo、背景图片等）
    // 一个模板可供多张钥匙使用，一张钥匙只能使用一个模板ID；接口URL: /v2/key_stdcar/model
    public void createStdCarKeyModel() {
        System.out.println("=== 开始预置模板 ===");
        
        JSONObject model = JSONObject.parseObject(ConfigUtil.readFile("StdCarKeyModel.json"));
        HwWalletObjectUtil.validateModel(model);
        
        String urlSegment = "/v2/key_stdcar/model";
        JSONObject responseModel = serverApiService.postToWalletServer(urlSegment, JSONObject.toJSONString(model));
        
        if (responseModel != null) {
            System.out.println("模板预置成功");
            System.out.println("模板ID: " + responseModel.getString("passStyleIdentifier"));
            System.out.println("商户名称: " + responseModel.getString("organizationName"));
        } else {
            System.out.println("模板预置失败");
        }
    }
    
    // 申请钥匙卡片：DK业务管理服务向华为钱包云服务请求创建车钥匙卡片，并生成JWE数据返回给车主APP
    // serialNumber为车钥匙卡片在华为钱包服务器中的卡号(instanceId)，长度16字节，字母数字全大写；接口URL: /v2/key_stdcar/instance
    public String addStdCarKeyInstance() {
        System.out.println("=== 开始申请钥匙卡片 ===");
        
        JSONObject instance = JSONObject.parseObject(ConfigUtil.readFile("StdCarKeyInstance.json"));
        HwWalletObjectUtil.validateInstance(instance);
        
        String urlSegment = "/v2/key_stdcar/instance";
        JSONObject responseInstance = serverApiService.postToWalletServer(urlSegment, JSONObject.toJSONString(instance));
        
        if (responseInstance != null && responseInstance.containsKey("serialNumber")) {
            String serialNumber = responseInstance.getString("serialNumber");
            System.out.println("钥匙卡片申请成功");
            System.out.println("卡券唯一标识(serialNumber): " + serialNumber);
            System.out.println("服务号(passTypeIdentifier): " + responseInstance.getString("passTypeIdentifier"));
            
            String jweContent = generateJwe(serialNumber);
            System.out.println("JWE数据已生成，长度: " + jweContent.length());
            
            return jweContent;
        } else {
            System.out.println("钥匙卡片申请失败");
            return null;
        }
    }
    
    // 生成JWE数据：华为钱包车钥匙卡片的开通基于JWE(JSON Web Encryption)方式
    // JWE串包含JWE Encrypted Key、iv、Ciphertext、signature；步骤：1.生成随机CEK 2.RSA-OAEP加密CEK 3.生成iv 4.AES GCM加密明文 5.私钥签名
    public String generateJwe(String serialNumber) {
        System.out.println("=== 开始生成JWE数据 ===");
        
        try {
            String jwePrivateKey = ConfigUtil.instants().getValue("servicePrivateKey");
            String payload = buildJwePayload(serialNumber);
            
            Map<String, String> jweHeader = getHeader();
            String jweHeaderEncode = getEncodeHeader(jweHeader);
            
            // 生成随机的Content Encryption Key(CEK)
            String sessionKey = generateSecureRandomFactor(16);
            String sessionKeyPublicKey = getSessionKeyPublicKey();
            // 使用RSA-OAEP加密算法，用钱包服务器给的公钥加密CEK，生成JWE Encrypted Key
            String encryptedKeyEncode = getEncryptedKey(sessionKey, sessionKeyPublicKey);
            
            // 生成JWE初始化向量
            byte[] iv = AesUtil.getIvByte(12);
            String ivHexStr = new String(Hex.encodeHex(iv, false));
            String ivEncode = Base64.encodeBase64URLSafeString(ivHexStr.getBytes(StandardCharsets.UTF_8));
            
            // 使用AES GCM加密算法对明文部分进行加密生成密文Ciphertext
            String cipherTextEncode = getCipherText(payload, sessionKey, iv);
            
            // 使用创建Wallet Kit服务时生成的私钥对以上部分进行签名
            String signature = getSignature(jwePrivateKey, sessionKey, payload, jweHeaderEncode, ivEncode);
            
            StringBuilder stringBuilder = new StringBuilder()
                .append(jweHeaderEncode)
                .append(".")
                .append(encryptedKeyEncode)
                .append(".")
                .append(ivEncode)
                .append(".")
                .append(cipherTextEncode)
                .append(".")
                .append(signature);
            
            String jweContent = stringBuilder.toString();
            System.out.println("JWE数据生成成功");
            
            return jweContent;
        } catch (Exception e) {
            System.out.println("JWE数据生成失败: " + e.getMessage());
            return null;
        }
    }
    
    private String buildJwePayload(String serialNumber) {
        JSONObject payload = new JSONObject();
        payload.put("serialNumber", serialNumber);
        payload.put("passTypeIdentifier", ConfigUtil.instants().getValue("passTypeIdentifier"));
        payload.put("timestamp", System.currentTimeMillis());
        return payload.toJSONString();
    }
    
    private Map<String, String> getHeader() {
        Map<String, String> header = new HashMap<>();
        header.put("alg", "RSA-OAEP");
        header.put("enc", "A256GCM");
        header.put("typ", "JWE");
        return header;
    }
    
    private String getEncodeHeader(Map<String, String> header) {
        String headerJson = JSONObject.toJSONString(header);
        return Base64.encodeBase64URLSafeString(headerJson.getBytes(StandardCharsets.UTF_8));
    }
    
    private String generateSecureRandomFactor(int length) {
        SecureRandom random = new SecureRandom();
        byte[] bytes = new byte[length];
        random.nextBytes(bytes);
        return Hex.encodeHexString(bytes);
    }
    
    private String getSessionKeyPublicKey() {
        return ConfigUtil.instants().getValue("sessionKeyPublicKey");
    }
    
    private String getEncryptedKey(String sessionKey, String publicKey) throws Exception {
        byte[] keyBytes = Hex.decodeHex(sessionKey);
        byte[] encryptedBytes = RsaUtil.encrypt(keyBytes, publicKey, "RSA-OAEP");
        return Base64.encodeBase64URLSafeString(encryptedBytes);
    }
    
    private String getCipherText(String payload, String sessionKey, byte[] iv) throws Exception {
        byte[] keyBytes = Hex.decodeHex(sessionKey);
        byte[] payloadBytes = payload.getBytes(StandardCharsets.UTF_8);
        byte[] encryptedBytes = AesUtil.encrypt(payloadBytes, keyBytes, iv, "AES/GCM/NoPadding");
        return Base64.encodeBase64URLSafeString(encryptedBytes);
    }
    
    private String getSignature(String privateKey, String sessionKey, String payload, 
                                String headerEncode, String ivEncode) throws Exception {
        StringBuilder dataBuilder = new StringBuilder()
            .append(headerEncode)
            .append(".")
            .append(sessionKey)
            .append(".")
            .append(payload)
            .append(".")
            .append(ivEncode);
        
        String data = dataBuilder.toString();
        byte[] dataBytes = data.getBytes(StandardCharsets.UTF_8);
        byte[] signatureBytes = RsaUtil.sign(dataBytes, privateKey, "SHA256withRSA");
        return Base64.encodeBase64URLSafeString(signatureBytes);
    }
    
    public static void main(String[] args) {
        CarKeyServerExample example = new CarKeyServerExample();
        
        example.createStdCarKeyModel();
        
        String jweContent = example.addStdCarKeyInstance();
        
        if (jweContent != null) {
            System.out.println("=== JWE数据已生成，可返回给车主APP ===");
            System.out.println("JWE Content: " + jweContent);
        }
    }
}