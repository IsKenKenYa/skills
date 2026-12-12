// 证书链校验时忽略在线吊销检查网络不可达异常示例（API 23+）。
// 适用于网络不稳定场景，允许在无法获取在线信息时忽略异常继续校验。
import { cert } from '@kit.DeviceCertificateKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS';

const encoder = new util.TextEncoder();

// string 转 Uint8Array
function stringToUint8Array(str: string): Uint8Array {
  return encoder.encodeInto(str);
}

// 创建 X509 证书对象，调用 cert.createX509Cert
async function createX509Cert(certData: string): Promise<cert.X509Cert> {
  // 证书二进制数据，需业务自行赋值
  let encodingBlob: cert.EncodingBlob = {
    data: stringToUint8Array(certData),
    // 根据数据格式赋值，支持 FORMAT_PEM 和 FORMAT_DER
    encodingFormat: cert.EncodingFormat.FORMAT_PEM
  };
  let x509Cert: cert.X509Cert = {} as cert.X509Cert;
  try {
    x509Cert = await cert.createX509Cert(encodingBlob);
    console.info('createX509Cert result: success.');
  } catch (error) {
    let e: BusinessError = error as BusinessError;
    console.error(`createX509Cert failed: errCode: ${e.code}, message: ${e.message}`);
    throw error;
  }
  return x509Cert;
}

// 通过证书数组创建证书链对象，调用 cert.createX509CertChain
async function createX509CertChain(
  rootCert: string,
  intermediateCert: string,
  leafCert: string
): Promise<cert.X509CertChain> {
  const root = await createX509Cert(rootCert);
  const intermediate = await createX509Cert(intermediateCert);
  const leaf = await createX509Cert(leafCert);
  
  let x509CertChain: cert.X509CertChain = {} as cert.X509CertChain;
  try {
    x509CertChain = cert.createX509CertChain([leaf, intermediate, root]);
    console.info('createX509CertChain result: success.');
  } catch (error) {
    let e: BusinessError = error as BusinessError;
    console.error(`createX509CertChain failed: errCode: ${e.code}, message: ${e.message}`);
    throw error;
  }
  return x509CertChain;
}

// 忽略网络不可达异常的在线吊销检查（API 23+）。
// options：IGNORE_NETWORK_ERROR 忽略网络不可达异常；ACCESS_NETWORK 访问网络获取CRL/OCSP。
// 错误码：401 参数错误，19030002 证书签名验证失败，19030003 证书尚未生效，19030004 证书已过期，19030005 无法获取证书颁发者。
async function validateCRL(
  rootCert: string,
  intermediateCert: string,
  leafCert: string
): Promise<void> {
  const certChain = await createX509CertChain(rootCert, intermediateCert, leafCert);
  console.info('createX509CertChain result: success.');
  
  const root = await createX509Cert(rootCert);
  
  // 证书链校验数据，需业务自行赋值；trustAnchors 必须提供至少一个有效的 X509Cert 信任锚
  const param: cert.CertChainValidationParameters = {
    trustAnchors: [{ CACert: root }],
    revocationCheckParam: {
      options: [
        cert.RevocationCheckOptions.REVOCATION_CHECK_OPTION_IGNORE_NETWORK_ERROR,
        cert.RevocationCheckOptions.REVOCATION_CHECK_OPTION_ACCESS_NETWORK
      ],
    }
  };
  
  try {
    await certChain.validate(param);
    console.info('validateCRL result: success.');
  } catch (err) {
    let e: BusinessError = err as BusinessError;
    console.error(`X509CertChain validate failed: errCode: ${e.code}, message: ${e.message}`);
    throw err;
  }
}

async function main(): Promise<void> {
  let rootCert: string = '-----BEGIN CERTIFICATE-----\n...\n-----END CERTIFICATE-----';
  let intermediateCert: string = '-----BEGIN CERTIFICATE-----\n...\n-----END CERTIFICATE-----';
  let leafCert: string = '-----BEGIN CERTIFICATE-----\n...\n-----END CERTIFICATE-----';
  
  await validateCRL(rootCert, intermediateCert, leafCert);
}

main();