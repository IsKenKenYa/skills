/**
 * Location Details Display Example
 * 
 * This example demonstrates how to use sceneMap.queryLocation API
 * to display location details with navigation and taxi service entry points.
 * 
 * Supported devices: Phone, Tablet, PC/2in1, Car (from API 26.0.0)
 * Minimum API version: 4.1.0(11)
 * Model: Stage model only
 */

import { sceneMap } from '@kit.MapKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';

@Entry
@Component
struct LocationDetailsExample {
  
  /**
   * Example 1: Query location details by siteId
   * siteId can be obtained from MapEventManager poiClick event
   */
  async queryLocationBySiteId(): Promise<void> {
    let queryLocationOptions: sceneMap.LocationQueryOptions = {
      siteId: "922207154068557824"
    };
    
    try {
      await sceneMap.queryLocation(
        this.getUIContext().getHostContext() as common.UIAbilityContext,
        queryLocationOptions
      );
      console.info("QueryLocation", "Succeeded in querying location by siteId");
    } catch (error) {
      let err = error as BusinessError;
      this.handleQueryError(err, "queryLocationBySiteId");
    }
  }
  
  /**
   * Example 2: Query location details by coordinates and name
   * Used when siteId is not available
   */
  async queryLocationByCoordinates(): Promise<void> {
    let queryLocationOptions: sceneMap.LocationQueryOptions = {
      location: {
        latitude: 39.9175,
        longitude: 116.3972
      },
      name: '故宫博物院',
      address: '北京市东城区景山前街4号'
    };
    
    try {
      await sceneMap.queryLocation(
        this.getUIContext().getHostContext() as common.UIAbilityContext,
        queryLocationOptions
      );
      console.info("QueryLocation", "Succeeded in querying location by coordinates");
    } catch (error) {
      let err = error as BusinessError;
      this.handleQueryError(err, "queryLocationByCoordinates");
    }
  }
  
  /**
   * Example 3: Query location details with all optional parameters
   * Demonstrates customization options
   */
  async queryLocationWithOptions(): Promise<void> {
    let queryLocationOptions: sceneMap.LocationQueryOptions = {
      siteId: "922207154068557824",
      language: "zh",
      // 是否显示商业信息（打车），默认true，6.0.0(20)开始生效
      showBusiness: true,
      // 自定义主题颜色（brand），从5.0.3(15)开始支持
      themeColor: {
        brand: '#FF0000'
      },
      // 关闭事件回调，从5.0.3(15)开始支持
      cancelCallback: () => {
        console.info("QueryLocation", "Location details control closed by user");
      },
      // 转场动效时间，从6.0.2(22)开始支持，2in1设备不显示转场动效，该配置不生效
      transitionDuration: 300
    };
    
    try {
      await sceneMap.queryLocation(
        this.getUIContext().getHostContext() as common.UIAbilityContext,
        queryLocationOptions
      );
      console.info("QueryLocation", "Succeeded in querying location with options");
    } catch (error) {
      let err = error as BusinessError;
      this.handleQueryError(err, "queryLocationWithOptions");
    }
  }
  
  /**
   * Example 4: Query location with validation and error handling
   * Demonstrates best practices for parameter validation
   */
  async queryLocationWithValidation(): Promise<void> {
    const latitude = 39.9175;
    const longitude = 116.3972;
    const name = '故宫博物院';
    
    // Validate coordinate ranges
    if (latitude < -90 || latitude > 90) {
      console.error("Validation", "Latitude must be between -90 and 90");
      return;
    }
    
    if (longitude < -180 || longitude > 180) {
      console.error("Validation", "Longitude must be between -180 and 180");
      return;
    }
    
    // Validate name
    if (!name || name.trim().length === 0) {
      console.error("Validation", "Name cannot be empty");
      return;
    }
    
    let queryLocationOptions: sceneMap.LocationQueryOptions = {
      location: {
        latitude: latitude,
        longitude: longitude
      },
      name: name.trim(),
      address: '北京市东城区景山前街4号'
    };
    
    try {
      await sceneMap.queryLocation(
        this.getUIContext().getHostContext() as common.UIAbilityContext,
        queryLocationOptions
      );
      console.info("QueryLocation", "Succeeded in querying location with validation");
    } catch (error) {
      let err = error as BusinessError;
      this.handleQueryError(err, "queryLocationWithValidation");
    }
  }
  
  /**
   * Example 5: Query location with retry mechanism
   * Demonstrates error recovery strategy
   */
  async queryLocationWithRetry(): Promise<void> {
    const maxRetries = 3;
    let queryLocationOptions: sceneMap.LocationQueryOptions = {
      siteId: "922207154068557824"
    };
    
    for (let i = 0; i < maxRetries; i++) {
      try {
        await sceneMap.queryLocation(
          this.getUIContext().getHostContext() as common.UIAbilityContext,
          queryLocationOptions
        );
        console.info("QueryLocation", `Succeeded after ${i + 1} attempts`);
        return;
      } catch (error) {
        let err = error as BusinessError;
        
        // Only retry for network errors
        if (err.code === 1002600002 && i < maxRetries - 1) {
          console.warn("QueryLocation", `Retry ${i + 1} failed, waiting before next attempt`);
          await new Promise<void>(resolve => setTimeout(resolve, 1000 * (i + 1)));
          continue;
        }
        
        // Handle final failure
        this.handleQueryError(err, "queryLocationWithRetry");
        return;
      }
    }
  }
  
  /**
   * Centralized error handler
   * Provides detailed error code handling
   */
  private handleQueryError(err: BusinessError, methodName: string): void {
    switch (err.code) {
      case 401:
        console.error(`[${methodName}]`, "Invalid input parameter");
        console.error(`[${methodName}]`, "Check siteId format or coordinate ranges");
        break;
        
      case 1002600001:
        console.error(`[${methodName}]`, "System internal error");
        console.error(`[${methodName}]`, "Please try again later or contact support");
        break;
        
      case 1002600002:
        console.error(`[${methodName}]`, "Failed to connect to Map Kit server");
        console.error(`[${methodName}]`, "Please check network connection and retry");
        break;
        
      case 1002600003:
        console.error(`[${methodName}]`, "App authentication failed");
        console.error(`[${methodName}]`, "Please verify app configuration and API key");
        break;
        
      case 1002600004:
        console.error(`[${methodName}]`, "Map permission not enabled");
        console.error(`[${methodName}]`, "Please enable Map permission in device settings");
        break;
        
      case 801:
        console.error(`[${methodName}]`, "Capability not supported on this device");
        console.error(`[${methodName}]`, "This feature only works on phone/tablet/PC/2in1/Car");
        break;
        
      default:
        console.error(`[${methodName}]`, `Unknown error: code=${err.code}, message=${err.message}`);
    }
  }
  
  build() {
    Column({ space: 20 }) {
      Text('Location Details Display Example')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20 })
      
      Button('Query by siteId')
        .width('80%')
        .onClick(() => {
          this.queryLocationBySiteId();
        })
      
      Button('Query by coordinates')
        .width('80%')
        .onClick(() => {
          this.queryLocationByCoordinates();
        })
      
      Button('Query with all options')
        .width('80%')
        .onClick(() => {
          this.queryLocationWithOptions();
        })
      
      Button('Query with validation')
        .width('80%')
        .onClick(() => {
          this.queryLocationWithValidation();
        })
      
      Button('Query with retry')
        .width('80%')
        .onClick(() => {
          this.queryLocationWithRetry();
        })
      
      Text('Note: Location details will be displayed in a control')
        .fontSize(14)
        .fontColor('#888888')
        .margin({ top: 20 })
      
      Text('Supported devices: Phone, Tablet, PC/2in1, Car')
        .fontSize(12)
        .fontColor('#888888')
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }
}