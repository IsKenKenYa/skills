// X509 证书对象的创建、解析和校验完整示例（Callback 模式）。
// 支持 PEM/DER 格式，提供字段解析、签名验证、有效期校验能力。
import { cert } from '@kit.DeviceCertificateKit';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS';

// PEM 格式证书数据，需为有效的 X.509 格式且数据完整（含 BEGIN/END 标记）
let certData = '-----BEGIN CERTIFICATE-----\n' +
  'MIIBLzCB1QIUO/QDVJwZLIpeJyPjyTvE43xvE5cwCgYIKoZIzj0EAwIwGjEYMBYG\n' +
  'A1UEAwwPRXhhbXBsZSBSb290IENBMB4XDTIzMDkwNDExMjAxOVoXDTI2MDUzMDEx\n' +
  'MjAxOVowGjEYMBYGA1UEAwwPRXhhbXBsZSBSb290IENBMFkwEwYHKoZIzj0CAQYI\n' +
  'KoZIzj0DAQcDQgAEHjG74yMIueO7z3T+dyuEIrhxTg2fqgeNB3SGfsIXlsiUfLTa\n' +
  'tUsU0i/sePnrKglj2H8Abbx9PK0tsW/VgqwDIDAKBggqhkjOPQQDAgNJADBGAiEA\n' +
  '0ce/fvA4tckNZeB865aOApKXKlBjiRlaiuq5mEEqvNACIQDPD9WyC21MXqPBuRUf\n' +
  'BetUokslUfjT6+s/X4ByaxycAA==\n' +
  '-----END CERTIFICATE-----\n';

function certSample(): void {
  // 证书数据需转换为 Uint8Array 格式传入
  let textEncoder = new util.TextEncoder();
  // encodingFormat 必须与证书数据实际格式匹配，支持 FORMAT_PEM 和 FORMAT_DER
  let encodingBlob: cert.EncodingBlob = {
    data: textEncoder.encodeInto(certData),
    encodingFormat: cert.EncodingFormat.FORMAT_PEM
  };
  
  // 创建 X509 证书对象（callback 模式）
  cert.createX509Cert(encodingBlob, (err, x509Cert) => {
    if (err != null) {
      // 401 参数错误（证书数据格式不正确）；19020001 内存分配失败；19030001 加密算法操作错误
      console.error(`createX509Cert failed, errCode:${err.code}, errMsg:${err.message}`);
      return;
    }
    console.info('createX509Cert result: success.');
    
    // 获取证书版本
    let version = x509Cert.getVersion();
    // 获取证书序列号，返回 bigint 类型（API 10+），旧方法 getSerialNumber() 已废弃
    let serial = x509Cert.getCertSerialNumber();
    console.info(`X509 version: ${version} , X509 serial:${serial}`);
    
    // 获取证书颁发者名称。API 20+ getIssuerName(EncodingType) 返回 string；
    // API 20 以下 getIssuerName() 返回 DataBlob，需用 TextDecoder 解码
    let issuerName = x509Cert.getIssuerName(cert.EncodingType.ENCODING_UTF8);
    console.info(`X509 issuerName: ${issuerName}`);
    
    // 获取证书主体名称。注意：getSubjectName() 始终返回 DataBlob，即使传入 EncodingType 也需解码 .data 字段
    let subjectNameBin = x509Cert.getSubjectName(cert.EncodingType.ENCODING_UTF8);
    let encoder = util.TextDecoder.create();
    let subjectName = encoder.decodeToString(subjectNameBin.data);
    console.info(`X509 subjectName: ${subjectName}`);
    
    // 获取证书字符串表示。API 20+ toString(EncodingType) 返回 string
    let certString = x509Cert.toString(cert.EncodingType.ENCODING_UTF8);
    console.info(`X509 certString: ${certString}`);
    
    try {
      // 获取公钥，返回 cryptoFramework.PubKey 类型；自签名证书使用自身公钥验签
      let pubKey: cryptoFramework.PubKey = x509Cert.getPublicKey();
      // 验证证书签名（callback 模式）。错误码 19030002 表示证书签名验证失败
      x509Cert.verify(pubKey, (err, data) => {
        if (err == null) {
          console.info('verify result: success.');
        } else {
          console.error(`verify failed, errCode: ${err.code} , errMsg:${err.message}`);
        }
      });
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`getPublicKey failed, errCode: ${e.code} , errMsg:${e.message}`);
    }
    
    // 校验证书在指定日期的有效期，日期格式为 ASN.1 时间格式（如 20230930000001Z）
    let date = '20230930000001Z';
    try {
      // 19030003 证书尚未生效；19030004 证书已过期
      x509Cert.checkValidityWithDate(date);
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`checkValidityWithDate failed, errCode: ${e.code}, errMsg:${e.message}`);
    }
  });
}

certSample();