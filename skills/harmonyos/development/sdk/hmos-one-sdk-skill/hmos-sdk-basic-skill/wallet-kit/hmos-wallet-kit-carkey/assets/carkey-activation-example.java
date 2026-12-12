import com.alibaba.fastjson.JSONObject;
import com.huawei.wallet.model.*;
import com.huawei.wallet.util.*;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

public class CarKeyActivationExample {
    
    private String appletAuthPublicKey;
    private String serverPrivateKey;
    private String serverPublicKey;
    
    // 设备认证阶段缓存的证书：key为userDeviceId
    private Map<String, Certificate> deviceIdCertMap = new ConcurrentHashMap<>();
    // 获取个人化Token阶段缓存的token：key为userDeviceId
    private Map<String, String> deviceIdTokenMap = new ConcurrentHashMap<>();
    
    public CarKeyActivationExample() {
        this.appletAuthPublicKey = ConfigUtil.instants().getValue("appletAuthPublicKey");
        this.serverPrivateKey = Constants.SERVER_SECRET_KEY;
        this.serverPublicKey = Constants.SERVER_PUBLIC_KEY;
    }
    
    // 设备认证：预个人化执行完成后，华为钱包App经由钱包云服务中转后请求认证设备
    // 将applet身份公钥及身份公钥的钱包服务器签名携带在请求体中，向三方业务管理服务请求认证授权证书
    // 接口URL: /v1/passes/registrations
    public RegistrationsResponse dealWithRegisterRequest(String token, RegistrationsRequest request) {
        System.out.println("=== 开始设备认证 ===");
        
        RegistrationsResponse response = new RegistrationsResponse();
        
        if (token == null) {
            response.setHttpStatus(String.valueOf(Constants.RESULT_CODE_PARAM_ERROR));
            System.out.println("设备认证失败: token为空");
            return response;
        }
        
        if (!ParamChecker.isValidRegistrationsRequest(request)) {
            response.setHttpStatus(String.valueOf(Constants.RESULT_CODE_PARAM_ERROR));
            System.out.println("设备认证失败: 参数无效");
            return response;
        }
        
        Certificate walletCertificate = request.getCertificate();
        if (!verifyWalletCert(walletCertificate)) {
            response.setHttpStatus(String.valueOf(Constants.RESULT_CODE_SIGN_ERROR));
            System.out.println("设备认证失败: 钱包证书验证失败");
            return response;
        }
        
        if (!ParamChecker.hashSignatureCheck(request.toJsonString(), request.getSignature(),
                appletAuthPublicKey, DataConvertUtil.SIGN_MODE_SHA256_RSA_MGF1)) {
            response.setHttpStatus(String.valueOf(Constants.RESULT_CODE_SIGN_ERROR));
            System.out.println("设备认证失败: 签名验证失败");
            return response;
        }
        
        String userDeviceId = request.getRequestBody().getUserDeviceId();
        System.out.println("设备认证成功: userDeviceId=" + userDeviceId);
        
        response.setHttpStatus(String.valueOf(Constants.RESULT_CODE_OK));
        Response responseBody = new Response();
        // DK业务管理服务使用创建Wallet Kit服务时生成的私钥对publicKey进行签名后返回服务器证书
        Certificate serverCert = PassData.getServerCert(appletAuthPublicKey);
        responseBody.setCertificate(serverCert);
        response.setResponse(responseBody);
        
        // 缓存服务器证书，供后续获取个人化Token和个人化数据使用
        deviceIdCertMap.put(userDeviceId, serverCert);
        
        System.out.println("服务器证书已返回");
        return response;
    }
    
    private boolean verifyWalletCert(Certificate walletCertificate) {
        try {
            String walletPublicKey = ConfigUtil.instants().getValue("walletPublicKey");
            String signature = walletCertificate.getSignature();
            String publicKey = walletCertificate.getPublicKey();
            
            boolean verified = DataConvertUtil.checkSign(publicKey.getBytes(), signature, 
                walletPublicKey, DataConvertUtil.SIGN_MODE_SHA256_RSA_MGF1);
            
            return verified;
        } catch (Exception e) {
            System.out.println("钱包证书验证异常: " + e.getMessage());
            return false;
        }
    }
    
    // 获取个人化数据Token：华为钱包APP经由钱包云服务中转后向三方业务管理服务平台获取token
    // 该token参与个人化数据请求报文里计算hash；接口URL: /v1/passes/requestPersonalizeToken
    public RequestTokenResponse dealWithTokenRequest(RequestTokenRequest request) {
        System.out.println("=== 开始获取个人化Token ===");
        
        RequestTokenResponse response = new RequestTokenResponse();
        
        String userDeviceId = request.getRequestBody().getUserDeviceId();
        Certificate spCertFromRequest = request.getCertificate();
        
        if (CommonUtils.isStringEmpty(userDeviceId) || !ParamChecker.checkSpServerCertificate(spCertFromRequest)) {
            response.setHttpStatus(String.valueOf(Constants.RESULT_CODE_PARAM_ERROR));
            System.out.println("获取Token失败: 参数无效");
            return response;
        }
        
        // 校验设备认证阶段缓存的证书是否存在
        Certificate cachedCert = deviceIdCertMap.get(userDeviceId);
        if (cachedCert == null) {
            response.setHttpStatus(String.valueOf(Constants.RESULT_CODE_SIGN_ERROR));
            System.out.println("获取Token失败: 未找到设备证书");
            return response;
        }
        
        if (!ParamChecker.hashSignatureCheck(request.toJsonString(), request.getSignature(),
                appletAuthPublicKey, DataConvertUtil.SIGN_MODE_SHA256_RSA_MGF1)) {
            response.setHttpStatus(String.valueOf(Constants.RESULT_CODE_SIGN_ERROR));
            System.out.println("获取Token失败: 签名验证失败");
            return response;
        }
        
        response.setHttpStatus(String.valueOf(Constants.RESULT_CODE_OK));
        Response responseBody = new Response();
        String personalizeToken = PassData.getPersonalizeToken();
        responseBody.setToken(personalizeToken);
        // 缓存token，供获取个人化数据阶段校验使用
        deviceIdTokenMap.put(userDeviceId, personalizeToken);
        response.setResponse(responseBody);
        
        System.out.println("个人化Token已生成: " + personalizeToken);
        return response;
    }
    
    // 获取个人化数据：华为钱包APP经由钱包云服务中转后向三方业务管理服务获取个人化数据
    // 返回encryptSessionKey、encryptAppletPersonalizeFields、encryptDevicePass；接口URL: /v1/passes/requestPersonalize
    public PersonalizeResponse dealWithPersonalizeDataRequest(String token, PersonalizeRequest request) {
        System.out.println("=== 开始获取个人化数据 ===");
        
        PersonalizeResponse response = new PersonalizeResponse();
        RequestBody requestBody = request.getRequestBody();
        
        String userDeviceId = requestBody.getUserDeviceId();
        Certificate spCertFromRequest = request.getCertificate();
        
        // 校验token是否有效（取出后即移除，一次性使用）
        String cachedToken = deviceIdTokenMap.remove(userDeviceId);
        if (cachedToken == null || !cachedToken.equals(token)) {
            response.setHttpStatus(String.valueOf(Constants.RESULT_CODE_PARAM_ERROR));
            System.out.println("获取个人化数据失败: token无效");
            return response;
        }
        
        if (CommonUtils.isStringEmpty(userDeviceId) || !ParamChecker.checkSpServerCertificate(spCertFromRequest)) {
            response.setHttpStatus(String.valueOf(Constants.RESULT_CODE_PARAM_ERROR));
            System.out.println("获取个人化数据失败: 参数无效");
            return response;
        }
        
        Certificate cachedCert = deviceIdCertMap.get(userDeviceId);
        if (cachedCert == null) {
            response.setHttpStatus(String.valueOf(Constants.RESULT_CODE_PARAM_ERROR));
            System.out.println("获取个人化数据失败: 未找到设备证书");
            return response;
        }
        
        if (!ParamChecker.hashSignatureCheck(request.toJsonString(token), request.getSignature(),
                appletAuthPublicKey, DataConvertUtil.SIGN_MODE_SHA256_RSA_MGF1)) {
            response.setHttpStatus(String.valueOf(Constants.RESULT_CODE_SIGN_ERROR));
            System.out.println("获取个人化数据失败: 签名验证失败");
            return response;
        }
        
        // 校验Applet个人化公钥的签名
        String personalizePKSign = requestBody.getPersonalizeCert();
        byte[] srcBytes = DataConvertUtil.base64Decode(requestBody.getPersonalizePublicKey());
        if (!DataConvertUtil.checkSign(srcBytes, personalizePKSign,
                appletAuthPublicKey, DataConvertUtil.SIGN_MODE_SHA256_RSA_MGF1)) {
            response.setHttpStatus(String.valueOf(Constants.RESULT_CODE_SIGN_ERROR));
            System.out.println("获取个人化数据失败: 个人化公钥签名验证失败");
            return response;
        }
        
        response.setHttpStatus(String.valueOf(Constants.RESULT_CODE_OK));
        PassDataResponse passData = getDevicePassData(requestBody);
        response.setResponse(passData);
        
        // DK业务管理服务使用创建Wallet Kit服务时生成的私钥对response的Hash值进行签名
        String passDataStr = passData.toJsonString();
        String passHashValue = DataConvertUtil.encodeSHA256(passDataStr);
        String signature = DataConvertUtil.signData(passHashValue, serverPrivateKey);
        response.setSignature(signature);
        
        System.out.println("个人化数据已生成并签名");
        System.out.println("encryptSessionKey已生成");
        System.out.println("encryptAppletPersonalizeFields已生成");
        
        return response;
    }
    
    // 生成个人化数据：使用transPublicKey加密sessionKey生成encryptSessionKey，使用sessionKey加密Applet个人化参数生成encryptAppletPersonalizeFields
    private PassDataResponse getDevicePassData(RequestBody requestBody) {
        PassDataResponse passData = new PassDataResponse();
        
        try {
            String transPublicKey = requestBody.getTransPublicKey();
            String transId = requestBody.getTransId();
            String appletPublicKey = requestBody.getPersonalizePublicKey();
            String serialNumber = requestBody.getSerialNumber();
            
            // 生成AES128的aesKey和aesIv，用于加密生成encryptAppletPersonalizeFields和encryptDevicePass
            String aesKey = generateSecureRandomFactor(16);
            String aesIv = generateSecureRandomFactor(16);
            
            // encryptSessionKey：使用transPublicKey加密transId+aesKey+aesIv，算法RSA/ECB/OAEPWithSHA-256AndMGF1Padding
            String sessionKeyData = transId + aesKey + aesIv;
            byte[] encryptedSessionKey = RsaUtil.encrypt(sessionKeyData.getBytes(), transPublicKey, "RSA/ECB/OAEPWithSHA-256AndMGF1Padding");
            passData.setEncryptSessionKey(Base64.getEncoder().encodeToString(encryptedSessionKey));
            
            Map<String, String> appletFields = new HashMap<>();
            
            // temp_key：aesKey明文前拼接固定十六进制前缀"34810233"后，使用appletPublicKey加密，算法RSA/NONE/OAEPWithSHA1AndMGF1Padding
            String tempKeyData = "34810233" + aesKey;
            byte[] encryptedTempKey = RsaUtil.encrypt(tempKeyData.getBytes(), appletPublicKey, "RSA/NONE/OAEPWithSHA1AndMGF1Padding");
            appletFields.put("temp_key", Base64.getEncoder().encodeToString(encryptedTempKey));
            
            // temp_iv：aesIv使用appletPublicKey加密，算法RSA/NONE/OAEPWithSHA1AndMGF1Padding
            byte[] encryptedTempIv = RsaUtil.encrypt(aesIv.getBytes(), appletPublicKey, "RSA/NONE/OAEPWithSHA1AndMGF1Padding");
            appletFields.put("temp_iv", Base64.getEncoder().encodeToString(encryptedTempIv));
            
            // card_id：TLV格式存储(T=9F3B,Lc=10,V=CardId)，使用aesKey/aesIv加密转十六进制字符串，算法AES/CBC/NoPadding
            String cardIdData = "9F3B10" + serialNumber;
            byte[] encryptedCardId = AesUtil.encrypt(cardIdData.getBytes(), aesKey.getBytes(), aesIv.getBytes(), "AES/CBC/NoPadding");
            appletFields.put("card_id", bytesToHex(encryptedCardId));
            
            // card_key：发卡方发放的卡片密钥，使用"34010133"前缀拼接后用appletPublicKey加密，算法RSA/NONE/OAEPWithSHA1AndMGF1Padding
            String cardKeyData = "34010133" + generateCardKey();
            byte[] encryptedCardKey = RsaUtil.encrypt(cardKeyData.getBytes(), appletPublicKey, "RSA/NONE/OAEPWithSHA1AndMGF1Padding");
            appletFields.put("card_key", Base64.getEncoder().encodeToString(encryptedCardKey));
            
            // card_info：卡片私有信息TLV格式(9F05+Lc+CardInfo1+9F31+Lc+CardAuthParameter)，补800...00后用aesKey/aesIv加密，算法AES/CBC/NoPadding
            String cardInfoData = "9F0508" + generateCardInfo() + "9F3108" + generateCardAuthParam();
            byte[] encryptedCardInfo = AesUtil.encrypt(cardInfoData.getBytes(), aesKey.getBytes(), aesIv.getBytes(), "AES/CBC/NoPadding");
            appletFields.put("card_info", bytesToHex(encryptedCardInfo));
            
            // card_privateInfo：卡片私有信息(有效期、权限等)，补800...00后用aesKey/aesIv加密，算法AES/CBC/NoPadding
            String cardPrivateInfo = generateCardPrivateInfo();
            byte[] encryptedCardPrivate = AesUtil.encrypt(cardPrivateInfo.getBytes(), aesKey.getBytes(), aesIv.getBytes(), "AES/CBC/NoPadding");
            appletFields.put("card_privateInfo", bytesToHex(encryptedCardPrivate));
            
            // card_key_iv：交易流程协商的SessionKey使用，16字节，无需使用时传入全0
            String cardKeyIv = "00000000000000000000000000000000";
            appletFields.put("card_key_iv", cardKeyIv);
            
            String appletFieldsJson = JSONObject.toJSONString(appletFields);
            passData.setEncryptAppletPersonalizeFields(appletFieldsJson);
            
            // encryptDevicePass为空字符串
            passData.setEncryptDevicePass("");
            
        } catch (Exception e) {
            System.out.println("生成个人化数据异常: " + e.getMessage());
        }
        
        return passData;
    }
    
    private String generateSecureRandomFactor(int length) {
        SecureRandom random = new SecureRandom();
        byte[] bytes = new byte[length];
        random.nextBytes(bytes);
        return bytesToHex(bytes);
    }
    
    private String generateCardKey() {
        return generateSecureRandomFactor(16);
    }
    
    private String generateCardInfo() {
        return "12345678";
    }
    
    private String generateCardAuthParam() {
        return "87654321";
    }
    
    private String generateCardPrivateInfo() {
        return "abcdefghijklmnop";
    }
    
    private String bytesToHex(byte[] bytes) {
        StringBuilder sb = new StringBuilder();
        for (byte b : bytes) {
            sb.append(String.format("%02X", b));
        }
        return sb.toString();
    }
}