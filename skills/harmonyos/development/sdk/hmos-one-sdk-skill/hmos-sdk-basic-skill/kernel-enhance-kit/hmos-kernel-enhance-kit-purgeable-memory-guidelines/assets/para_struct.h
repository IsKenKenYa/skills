/**
 * 参数结构体定义
 * 用于PurgeableMemory重建函数和扩展修改函数
 */

#ifndef PARA_STRUCT_H
#define PARA_STRUCT_H

/**
 * 重建函数参数结构体
 */
struct ParaData {
    int start;
    int end;
};

/**
 * 扩展修改函数参数结构体
 */
struct AppendParaData {
    int newPara;
};

/**
 * 示例业务对象结构体
 */
typedef struct {
    int value;
    char data[100];
} ReqObj;

#endif // PARA_STRUCT_H