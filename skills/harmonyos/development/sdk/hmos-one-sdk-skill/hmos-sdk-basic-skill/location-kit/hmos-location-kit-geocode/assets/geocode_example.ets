import { geoLocationManager } from '@kit.LocationKit';
import { BusinessError } from '@kit.BasicServicesKit';

const TAG: string = 'GeocodeExample';
const MAX_RETRY: number = 2;

class GeocodeService {
  // 判断地理编码与逆地理编码服务是否可用
  checkGeocoderAvailable(): boolean {
    try {
      let isAvailable: boolean = geoLocationManager.isGeocoderAvailable();
      if (isAvailable) {
        console.info(`${TAG}: 地理编码服务可用`);
      } else {
        console.error(`${TAG}: 地理编码服务不可用`);
      }
      return isAvailable;
    } catch (err) {
      let error = err as BusinessError;
      console.error(`${TAG}: isGeocoderAvailable异常, errCode: ${error.code}, message: ${error.message}`);
      return false;
    }
  }

  // 调用逆地理编码服务，将经纬度坐标转换为地理描述
  async reverseGeocode(latitude: number, longitude: number, maxItems: number = 1): Promise<Array<geoLocationManager.GeoAddress>> {
    // 调用前必须先通过 isGeocoderAvailable() 判断服务可用性，不可用时禁止调用转化接口
    if (!this.checkGeocoderAvailable()) {
      console.warn(`${TAG}: 地理编码服务不可用，无法进行逆地理编码`);
      return [];
    }
    // latitude 取值 -90 到 90（正值北纬，负值南纬）；longitude 取值 -180 到 180（正值东经，负值西经）
    if (latitude < -90 || latitude > 90 || longitude < -180 || longitude > 180) {
      console.error(`${TAG}: 经纬度超出有效范围`);
      return [];
    }
    let reverseGeocodeRequest: geoLocationManager.ReverseGeoCodeRequest = {
      latitude: latitude,
      longitude: longitude,
      maxItems: maxItems
    };
    // 建议增加重试机制（如重试1-2次），仍失败则提示网络异常
    for (let i = 0; i < MAX_RETRY; i++) {
      try {
        const data: Array<geoLocationManager.GeoAddress> =
          await geoLocationManager.getAddressesFromLocation(reverseGeocodeRequest);
        console.info(`${TAG}: 逆地理编码成功, 结果数量: ${data.length}`);
        return data;
      } catch (err) {
        let error = err as BusinessError;
        // 3301000：位置服务不可用
        if (error.code === 3301000) {
          console.error(`${TAG}: 位置服务不可用，停止重试`);
          return [];
        }
        // 801：设备能力不支持（设备无地理编码芯片或能力）
        if (error.code === 801) {
          console.error(`${TAG}: 设备不支持地理编码能力，停止重试`);
          return [];
        }
        console.warn(`${TAG}: 第${i + 1}次逆地理编码失败: ${error.message}`);
      }
    }
    console.warn(`${TAG}: 逆地理编码重试次数已达上限`);
    return [];
  }

  // 调用地理编码服务，将地理描述转换为具体经纬度坐标
  async forwardGeocode(description: string, maxItems: number = 1): Promise<Array<geoLocationManager.GeoAddress>> {
    // 调用前必须先通过 isGeocoderAvailable() 判断服务可用性，不可用时禁止调用转化接口
    if (!this.checkGeocoderAvailable()) {
      console.warn(`${TAG}: 地理编码服务不可用，无法进行正地理编码`);
      return [];
    }
    if (!description || description.length === 0) {
      console.error(`${TAG}: 地址描述不能为空`);
      return [];
    }
    // 地理编码请求的 description 字段字符串长度不超过100
    if (description.length > 100) {
      console.error(`${TAG}: 地址描述长度超过100字符`);
      return [];
    }
    let geocodeRequest: geoLocationManager.GeoCodeRequest = {
      description: description,
      maxItems: maxItems
    };
    // 建议增加重试机制（如重试1-2次），仍失败则提示网络异常
    for (let i = 0; i < MAX_RETRY; i++) {
      try {
        const data: Array<geoLocationManager.GeoAddress> =
          await geoLocationManager.getAddressesFromLocationName(geocodeRequest);
        console.info(`${TAG}: 正地理编码成功, 结果数量: ${data.length}`);
        return data;
      } catch (err) {
        let error = err as BusinessError;
        // 3301000：位置服务不可用
        if (error.code === 3301000) {
          console.error(`${TAG}: 位置服务不可用，停止重试`);
          return [];
        }
        // 801：设备能力不支持（设备无地理编码芯片或能力）
        if (error.code === 801) {
          console.error(`${TAG}: 设备不支持地理编码能力，停止重试`);
          return [];
        }
        console.warn(`${TAG}: 第${i + 1}次正地理编码失败: ${error.message}`);
      }
    }
    console.warn(`${TAG}: 正地理编码重试次数已达上限`);
    return [];
  }

  // 对于可能重名的地址，可设置经纬度范围以缩小查询区域，提升重名地址查询准确度
  // 经纬度范围参数（minLatitude/minLongitude/maxLatitude/maxLongitude）需同时设置，不可部分设置
  async forwardGeocodeWithRange(
    description: string,
    minLatitude: number,
    minLongitude: number,
    maxLatitude: number,
    maxLongitude: number,
    maxItems: number = 5
  ): Promise<Array<geoLocationManager.GeoAddress>> {
    if (!this.checkGeocoderAvailable()) {
      console.warn(`${TAG}: 地理编码服务不可用`);
      return [];
    }
    if (!description || description.length > 100) {
      console.error(`${TAG}: 地址描述为空或超过100字符`);
      return [];
    }
    if (minLatitude < -90 || minLatitude > 90 || maxLatitude < -90 || maxLatitude > 90) {
      console.error(`${TAG}: 纬度范围超出有效值(-90~90)`);
      return [];
    }
    if (minLongitude < -180 || minLongitude > 180 || maxLongitude < -180 || maxLongitude > 180) {
      console.error(`${TAG}: 经度范围超出有效值(-180~180)`);
      return [];
    }
    let geocodeRequest: geoLocationManager.GeoCodeRequest = {
      description: description,
      maxItems: maxItems,
      minLatitude: minLatitude,
      minLongitude: minLongitude,
      maxLatitude: maxLatitude,
      maxLongitude: maxLongitude
    };
    try {
      const data: Array<geoLocationManager.GeoAddress> =
        await geoLocationManager.getAddressesFromLocationName(geocodeRequest);
      if (data.length === 0) {
        console.warn(`${TAG}: 在指定范围内未找到匹配的地址`);
        return [];
      }
      console.info(`${TAG}: 范围查询成功, 结果数量: ${data.length}`);
      return data;
    } catch (err) {
      let error = err as BusinessError;
      console.error(`${TAG}: 范围查询失败, errCode: ${error.code}, message: ${error.message}`);
      return [];
    }
  }

  printGeoAddress(address: geoLocationManager.GeoAddress): void {
    console.info(`  - 经纬度: (${address.latitude}, ${address.longitude})`);
    if (address.placeName) {
      console.info(`  - 地址: ${address.placeName}`);
    }
    if (address.countryName) {
      console.info(`  - 国家: ${address.countryName}`);
    }
    if (address.administrativeArea) {
      console.info(`  - 行政区: ${address.administrativeArea}`);
    }
    if (address.locality) {
      console.info(`  - 城市: ${address.locality}`);
    }
    if (address.subLocality) {
      console.info(`  - 区县: ${address.subLocality}`);
    }
    if (address.roadName) {
      console.info(`  - 路名: ${address.roadName}`);
    }
    if (address.premises) {
      console.info(`  - 门牌号: ${address.premises}`);
    }
  }

  formatGeoAddress(address: geoLocationManager.GeoAddress): string {
    let parts: string[] = [];
    parts.push(`经纬度: (${address.latitude}, ${address.longitude})`);
    if (address.placeName) {
      parts.push(`地址: ${address.placeName}`);
    }
    if (address.countryName) {
      parts.push(`国家: ${address.countryName}`);
    }
    if (address.administrativeArea) {
      parts.push(`行政区: ${address.administrativeArea}`);
    }
    if (address.locality) {
      parts.push(`城市: ${address.locality}`);
    }
    if (address.subLocality) {
      parts.push(`区县: ${address.subLocality}`);
    }
    if (address.roadName) {
      parts.push(`路名: ${address.roadName}`);
    }
    if (address.premises) {
      parts.push(`门牌号: ${address.premises}`);
    }
    return parts.join('\n');
  }
}

async function main(): Promise<void> {
  let geocodeService = new GeocodeService();

  if (!geocodeService.checkGeocoderAvailable()) {
    console.error('地理编码服务不可用，请检查设备能力和网络');
    return;
  }

  console.info('\n=== 逆地理编码示例（坐标转地址）===');
  let reverseResults = await geocodeService.reverseGeocode(31.12, 121.11, 1);
  for (let addr of reverseResults) {
    geocodeService.printGeoAddress(addr);
  }

  console.info('\n=== 正地理编码示例（地址转坐标）===');
  let forwardResults = await geocodeService.forwardGeocode('上海市浦东新区xx路xx号', 1);
  for (let addr of forwardResults) {
    geocodeService.printGeoAddress(addr);
  }

  console.info('\n=== 带经纬度范围的精准查询示例 ===');
  let rangeResults = await geocodeService.forwardGeocodeWithRange(
    '南京路', 30.0, 120.0, 32.0, 122.0, 5
  );
  for (let addr of rangeResults) {
    geocodeService.printGeoAddress(addr);
  }
}

export { GeocodeService, main };
