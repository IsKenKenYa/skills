// 证书链本地CRL校验终端实体证书吊销状态示例（API 22+）。
// 本地CRL校验仅校验终端实体证书，适用于离线场景或性能要求高的场景。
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

// 创建证书吊销列表对象，调用 cert.createX509CRL 创建CRL，cert.createCertCRLCollection 创建CRL集合
async function createCRL(crlPem: string): Promise<cert.CertCRLCollection> {
  try {
    let crlEncodingBlob: cert.EncodingBlob = {
      data: stringToUint8Array(crlPem),
      encodingFormat: cert.EncodingFormat.FORMAT_PEM
    };
    let crl: cert.X509CRL = await cert.createX509CRL(crlEncodingBlob);
    let collection: cert.CertCRLCollection = cert.createCertCRLCollection([], [crl]);
    console.info('createCRL result: success.');
    return collection;
  } catch (error) {
    let e: BusinessError = error as BusinessError;
    console.error(`createCRL failed: errCode: ${e.code}, message: ${e.message}`);
    throw error;
  }
}

// 本地CRL仅校验终端实体证书的吊销状态（API 22+）。
// date 校验日期格式为 YYYYMMDDHHmmssZ；certCRLs 提供本地CRL集合；
// options：LOCAL_CRL_ONLY_CHECK_END_ENTITY_CERT 本地CRL仅校验终端实体证书，该选项与 CHECK_INTERMEDIATE_CA_ONLINE 不能同时开启。
// 错误码：401 参数错误，19030002 证书签名验证失败，19030003 证书尚未生效，19030004 证书已过期，19030005 无法获取证书颁发者。
async function validateWithLocalCRL(
  certChainData: string,
  trustRootCertPem: string,
  crlPem: string
): Promise<void> {
  try {
    let x509CertChain: cert.X509CertChain = await createCertChain(certChainData);
    let x509Cert: cert.X509Cert = await createCert(trustRootCertPem);
    let caCollection: cert.CertCRLCollection = await createCRL(crlPem);
    
    // 构造证书链校验参数，trustAnchors 必须提供至少一个有效的 X509Cert 信任锚
    const param: cert.CertChainValidationParameters = {
      date: '20250926080000Z',
      trustAnchors: [{
        CACert: x509Cert
      }],
      certCRLs: [caCollection],
      revocationCheckParam: {
        options: [
          cert.RevocationCheckOptions.REVOCATION_CHECK_OPTION_LOCAL_CRL_ONLY_CHECK_END_ENTITY_CERT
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
  let certChainData: string = '-----BEGIN CERTIFICATE-----\n...\n-----END CERTIFICATE-----';
  let trustRootCertPem: string = '-----BEGIN CERTIFICATE-----\n...\n-----END CERTIFICATE-----';
  let crlPem: string = '-----BEGIN X509 CRL-----\n...\n-----END X509 CRL-----';
  
  await validateWithLocalCRL(certChainData, trustRootCertPem, crlPem);
}

main();