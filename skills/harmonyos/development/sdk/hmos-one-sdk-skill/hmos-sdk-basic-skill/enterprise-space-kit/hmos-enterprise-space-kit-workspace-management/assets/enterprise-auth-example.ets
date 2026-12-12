import { osAccount } from '@kit.BasicServicesKit';
import { spaceManager } from '@kit.EnterpriseSpaceKit';
import { BusinessError } from '@kit.BasicServicesKit';

enum AuthModeType {
  SASL = 'SASL',
}

enum CertifiedProtocolType {
  GSSAPI = 'GSSAPI/Kerberos',
  OAUTH2 = 'OAuth 2.0',
}

enum LdapEncryptMode {
  LDAP = 'LDAP',
  LDAPS = 'LDAPS',
  LDAP_STARTTLS = 'LDAP STARTTLS',
}

enum ServerType {
  NONE = '',
  LDAP = 'LDAP',
  AD = 'AD',
  IDaaS = 'IDaaS',
}

type ADConfig = Record<string, string>;
type LDAPConfig = Record<string, string>;
type OAuthConfig = Record<string, string>;
type IDaaSConfig = Record<string, string | OAuthConfig>;
type ServerConfigParams = Record<string, string | ADConfig | LDAPConfig | IDaaSConfig>;
type ServerConfig = Record<string, string | ServerConfigParams>;

interface AuthenticationResult {
  success: boolean;
  authResult?: spaceManager.AuthResult;
  accessToken?: Uint8Array;
  error?: BusinessError;
}

@Entry
@Component
struct EnterpriseAuthExample {
  @State message: string = '企业账号认证示例';
  @State authStatus: string = '未认证';
  @State serverConfigId: string = '';

  aboutToAppear() {
    this.initWorkspace();
  }

  async initWorkspace() {
    try {
      await spaceManager.enableWorkspace(true);
      console.info('企业空间已启用');
    } catch (err) {
      const error = err as BusinessError;
      console.error(`启用企业空间失败: ${error.code}, ${error.message}`);
    }
  }

  // 获取IDaaS协议服务器配置
  public getIDaaSServerConfig(): ServerConfig {
    const idaasConfigData: IDaaSConfig = {
      'authProtocol': 'OAuth 2.0',
      'oauthConfig': {
        'userAuthenRequestUri': 'iDaaSUserAuthUrl',
        'authorizationRequestUri': 'iDaaSAuthUrl',
        'tokenRequestUri': 'iDaaSTokenUrl',
        'userInfoRequestUri': 'iDaaSUserUrl',
        'clientId': 'iDaaSClientID',
        'clientSecret': 'iDaaSClientSecret',
        'scope': 'iDaaSScope',
        'accountIdAttributeName': 'iDaaSAccountID',
        'accountNameAttributeName': 'iDaaSAccountName',
      },
    };
    const parameters: ServerConfigParams = {
      'serverType': 'IDaas',
      'idaasConfig': idaasConfigData,
    };
    const serverConfig: ServerConfig = {
      'parameters': parameters,
    };
    return serverConfig;
  }

  // 获取LDAP协议服务器配置
  private getLDAPServerConfig(): ServerConfig {
    const ldapConfig: LDAPConfig = {
      'authServerAddress': 'domainName',
      'authenMode': AuthModeType.SASL,
      'authenProtocol': CertifiedProtocolType.GSSAPI,
      'kdcAddress': 'kdcAddress',
      'accountIdAttributeName': 'accountId',
      'accountNameAttributeName': 'accountName',
      'encryptMode': LdapEncryptMode.LDAP,
      'ldapPort': 'portNum',
      'baseDN': 'baseDN',
    };
    if (ldapConfig['encryptMode'] !== LdapEncryptMode.LDAP) {
      ldapConfig['kdcAddress'] = '';
    }
    const parameters: ServerConfigParams = {
      'ldapConfig': ldapConfig,
    };
    const serverConfig: ServerConfig = {
      'authServerName': ldapConfig['authServerAddress'],
      'parameters': parameters,
    };
    return serverConfig;
  }

  // 获取AD协议服务器配置
  private getADServerConfig(): ServerConfig {
    const adConfig: ADConfig = {
      'adDomain': 'domainName',
      'authenMode': AuthModeType.SASL,
    };
    const parameters: ServerConfigParams = {
      'adConfig': adConfig,
    };
    const serverConfig: ServerConfig = {
      'authServerName': 'domainName',
      'parameters': parameters,
    };
    return serverConfig;
  }

  private getServiceConfig(serverType: string): ServerConfig {
    let serverConfig: ServerConfig;
    if (serverType === ServerType.IDaaS) {
      serverConfig = this.getIDaaSServerConfig();
    } else if (serverType === ServerType.LDAP) {
      serverConfig = this.getLDAPServerConfig();
    } else {
      serverConfig = this.getADServerConfig();
    }
    return serverConfig;
  }

  // 绑定域服务器：通过osAccount.DomainServerConfigManager.addServerConfig添加配置后，调用getAllServerConfigs获取serverConfigId
  async bindDomainServer(serverType: string): Promise<string> {
    try {
      const serverConfig: ServerConfig = this.getServiceConfig(serverType);
      await osAccount.DomainServerConfigManager.addServerConfig(serverConfig);
      console.info('域服务器配置已添加');

      const servers: osAccount.DomainServerConfig[] = await osAccount.DomainServerConfigManager.getAllServerConfigs();
      let serverConfigId: string = '';
      servers.forEach((server) => {
        serverConfigId = server.id;
      });

      if (serverConfigId) {
        this.serverConfigId = serverConfigId;
        console.info(`域服务器ID: ${serverConfigId}`);
        return serverConfigId;
      } else {
        console.error('未找到域服务器配置ID');
        return '';
      }
    } catch (err) {
      const error = err as BusinessError;
      console.error(`绑定域服务器失败: ${error.code}, ${error.message}`);
      return '';
    }
  }

  // 企业账号认证并返回结果；enterpriseAuthInfo为工作空间域账号信息，credential为员工密码的ASCII码数组
  async authenticate(domain: string, workspaceName: string, password: string): Promise<AuthenticationResult> {
    if (!this.serverConfigId) {
      const serverConfigId = await this.bindDomainServer(ServerType.AD);
      if (!serverConfigId) {
        return { success: false, error: { code: 1020400007, message: 'Enterprise workspace not enabled' } };
      }
    }

    const enterpriseAuthInfo: spaceManager.WorkspaceDomainInfo = {
      domain: domain,
      workspaceName: workspaceName,
      serverConfigId: this.serverConfigId,
    };

    const credentialArray: number[] = [];
    for (let i = 0; i < password.length; i++) {
      credentialArray.push(password.charCodeAt(i));
    }
    const credential = new Uint8Array(credentialArray);

    try {
      const authResult: spaceManager.AuthResult = await spaceManager.authenticate(enterpriseAuthInfo, credential);
      console.info('认证成功: ' + JSON.stringify(authResult));
      this.authStatus = '已认证';
      return { success: true, authResult };
    } catch (err) {
      const error = err as BusinessError;
      console.error(`认证失败: ${error.code}, ${error.message}`);
      this.authStatus = '认证失败';
      return { success: false, error };
    }
  }

  // 获取企业应用令牌并返回结果；clientId为企业应用在域服务器的唯一标识，返回值为从域服务器获取的一次性授权码，可与域服务器直接交互
  async getAccessToken(clientId: string): Promise<Uint8Array | null> {
    const params: Record<string, string> = {
      'clientId': clientId,
    };

    try {
      const result: Uint8Array = await spaceManager.getAccessToken(params);
      console.info('获取企业应用令牌成功: ' + JSON.stringify(result));
      return result;
    } catch (err) {
      const error = err as BusinessError;
      console.error(`获取企业应用令牌失败: ${error.code}, ${error.message}`);
      return null;
    }
  }

  async performFullAuthentication() {
    const result = await this.authenticate('testDomain', 'testAccountName', 'testPassword');
    if (result.success) {
      const token = await this.getAccessToken('testClientId');
      if (token) {
        this.message = '认证和获取令牌成功';
      } else {
        this.message = '认证成功但获取令牌失败';
      }
    } else {
      this.message = '认证失败';
    }
  }

  build() {
    Column() {
      Text(this.message)
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 });

      Text(`认证状态: ${this.authStatus}`)
        .fontSize(16)
        .margin({ bottom: 20 });

      Row() {
        Button('绑定AD域服务器')
          .width(180)
          .height(50)
          .backgroundColor('#6366F1')
          .fontColor('#FFFFFF')
          .fontSize(14)
          .margin({ left: 10, right: 10 })
          .onClick(() => {
            this.bindDomainServer(ServerType.AD);
          });

        Button('绑定LDAP域服务器')
          .width(180)
          .height(50)
          .backgroundColor('#10B981')
          .fontColor('#FFFFFF')
          .fontSize(14)
          .margin({ left: 10, right: 10 })
          .onClick(() => {
            this.bindDomainServer(ServerType.LDAP);
          });
      }
      .margin({ bottom: 20 });

      Row() {
        Button('企业账号认证')
          .width(180)
          .height(50)
          .backgroundColor('#F59E0B')
          .fontColor('#FFFFFF')
          .fontSize(14)
          .margin({ left: 10, right: 10 })
          .onClick(() => {
            this.authenticate('testDomain', 'testAccountName', 'testPassword');
          });

        Button('获取企业应用令牌')
          .width(180)
          .height(50)
          .backgroundColor('#EC4899')
          .fontColor('#FFFFFF')
          .fontSize(14)
          .margin({ left: 10, right: 10 })
          .onClick(() => {
            this.getAccessToken('testClientId');
          });
      }
      .margin({ bottom: 20 });

      Button('完整认证流程')
        .width(360)
        .height(50)
        .backgroundColor('#8B5CF6')
        .fontColor('#FFFFFF')
        .fontSize(14)
        .margin({ bottom: 20 })
        .onClick(() => {
          this.performFullAuthentication();
        });
    }
    .width('100%')
    .height('100%')
    .padding(20);
  }
}
