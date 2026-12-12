// 证书链在线校验中间CA证书吊销状态示例（API 22+）。
// 在线校验需配置网络并声明 ohos.permission.INTERNET 权限，在线校验仅支持 HTTP 协议的 CRL 分发点和 OCSP 服务器。
import { cert } from '@kit.DeviceCertificateKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS';

const encoder = new util.TextEncoder();

// string 转 Uint8Array
function stringToUint8Array(str: string): Uint8Array {
  return encoder.encodeInto(str);
}

// 创建证书链对象，调用 cert.createX509CertChain
async function createCertChain(certData: string): Promise<cert.X509CertChain> {
  // 证书二进制数据，需业务自行赋值
  let encodingBlob: cert.EncodingBlob = {
    data: stringToUint8Array(certData),
    // 根据数据格式赋值，支持 FORMAT_PEM 和 FORMAT_DER
    encodingFormat: cert.EncodingFormat.FORMAT_PEM
  };
  let x509CertChain: cert.X509CertChain = {} as cert.X509CertChain;
  try {
    x509CertChain = await cert.createX509CertChain(encodingBlob);
    console.info('createCertChain result: success.');
  } catch (err) {
    let e: BusinessError = err as BusinessError;
    console.error(`createCertChain failed: errCode: ${e.code}, message: ${e.message}`);
    throw err;
  }
  return x509CertChain;
}

// 创建 X509 证书对象，调用 cert.createX509Cert
async function createCert(certData: string): Promise<cert.X509Cert> {
  // 证书二进制数据，需业务自行赋值
  let encodingBlob: cert.EncodingBlob = {
    data: stringToUint8Array(certData),
    // 根据数据格式赋值，支持 FORMAT_PEM 和 FORMAT_DER
    encodingFormat: cert.EncodingFormat.FORMAT_PEM
  };
  let x509Cert: cert.X509Cert = {} as cert.X509Cert;
  try {
    x509Cert = await cert.createX509Cert(encodingBlob);
    console.info('createCert result: success.');
  } catch (err) {
    let e: BusinessError = err as BusinessError;
    console.error(`createCert failed: errCode: ${e.code}, message: ${e.message}`);
    throw err;
  }
  return x509Cert;
}

// 在线校验中间CA证书的吊销状态（API 22+）。
// options：ACCESS_NETWORK 访问网络获取CRL/OCSP；CHECK_INTERMEDIATE_CA_ONLINE 在线校验中间CA证书。
// 注意：LOCAL_CRL_ONLY_CHECK_END_ENTITY_CERT 与 CHECK_INTERMEDIATE_CA_ONLINE 不能同时开启。
// 错误码：401 参数错误，19030002 证书签名验证失败，19030003 证书尚未生效，19030004 证书已过期，19030005 无法获取证书颁发者。
async function validateWithOnlineCACheck(
  caChain: string,
  caTrustCert: string
): Promise<void> {
  try {
    let x509CertChain: cert.X509CertChain = await createCertChain(caChain);
    let x509Cert: cert.X509Cert = await createCert(caTrustCert);
    
    // 构造证书链校验参数，trustAnchors 必须提供至少一个有效的 X509Cert 信任锚
    const param: cert.CertChainValidationParameters = {
      trustAnchors: [{
        CACert: x509Cert
      }],
      revocationCheckParam: {
        options: [
          cert.RevocationCheckOptions.REVOCATION_CHECK_OPTION_ACCESS_NETWORK,
          cert.RevocationCheckOptions.REVOCATION_CHECK_OPTION_CHECK_INTERMEDIATE_CA_ONLINE
        ],
      }
    };
    
    await x509CertChain.validate(param);
    console.info('validate result: success.');
  } catch (error) {
    let e: BusinessError = error as BusinessError;
    console.error(`validate failed: errCode: ${e.code}, message: ${e.message}`);
    throw error;
  }
}

async function main(): Promise<void> {
  let caChain: string = '-----BEGIN CERTIFICATE-----\n...\n-----END CERTIFICATE-----';
  let caTrustCert: string = '-----BEGIN CERTIFICATE-----\n...\n-----END CERTIFICATE-----';
  
  await validateWithOnlineCACheck(caChain, caTrustCert);
}

main();