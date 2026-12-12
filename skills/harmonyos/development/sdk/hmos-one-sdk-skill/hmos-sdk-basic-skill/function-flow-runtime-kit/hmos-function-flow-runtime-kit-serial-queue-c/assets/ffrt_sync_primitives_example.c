#include <stdio.h>
#include <string.h>
#include <time.h>
#include "ffrt/mutex.h"
#include "ffrt/shared_mutex.h"
#include "ffrt/condition_variable.h"
#include "ffrt/sleep.h"
#include "ffrt/task.h"

// 互斥锁示例：使用递归锁保护共享资源
static void demo_mutex(void)
{
    ffrt_mutexattr_t attr;
    ffrt_mutex_t lock;
    int sum = 0;

    // 初始化锁属性
    ffrt_mutexattr_init(&attr);
    // 设置为递归锁，type仅支持ffrt_mutex_normal(互斥锁)和ffrt_mutex_recursive(递归锁)
    ffrt_mutexattr_settype(&attr, ffrt_mutex_recursive);
    // 初始化FFRT锁
    ffrt_mutex_init(&lock, &attr);

    void worker(void* data)
    {
        // 加锁，阻塞当前任务直到成功获得锁
        ffrt_mutex_lock(&lock);
        sum++;
        // 解锁
        ffrt_mutex_unlock(&lock);
    }

    for (int i = 0; i < 5; i++) {
        ffrt_submit_f(worker, NULL, NULL, NULL, NULL);
    }
    ffrt_wait();
    printf("mutex demo: sum = %d\n", sum);

    // 销毁锁属性，必须在ffrt_mutex_destroy之前调用ffrt_mutexattr_destroy
    ffrt_mutexattr_destroy(&attr);
    // 销毁锁
    ffrt_mutex_destroy(&lock);
}

// 互斥锁trylock示例：尝试加锁，不阻塞
static void demo_mutex_trylock(void)
{
    ffrt_mutex_t lock;
    // attr为NULL表示互斥锁(ffrt_mutex_normal)
    ffrt_mutex_init(&lock, NULL);

    // 尝试加锁，持锁成功返回ffrt_success，持锁失败返回ffrt_error_busy
    int ret = ffrt_mutex_trylock(&lock);
    printf("trylock first: %d (expected 0)\n", ret);

    ret = ffrt_mutex_trylock(&lock);
    printf("trylock second: %d (expected non-zero for normal mutex)\n", ret);

    ffrt_mutex_unlock(&lock);
    ffrt_mutex_destroy(&lock);
}

// 读写锁示例：读锁共享、写锁独占
static void demo_rwlock(void)
{
    ffrt_rwlock_t rwlock;
    int shared_data = 0;

    // 初始化读写锁，attr必须为空指针(仅支持默认模式)
    ffrt_rwlock_init(&rwlock, NULL);

    void writer(void* data)
    {
        // 加写锁
        ffrt_rwlock_wrlock(&rwlock);
        shared_data++;
        ffrt_rwlock_unlock(&rwlock);
    }

    void reader(void* data)
    {
        // 加读锁
        ffrt_rwlock_rdlock(&rwlock);
        printf("reader sees: %d\n", shared_data);
        ffrt_rwlock_unlock(&rwlock);
    }

    for (int i = 0; i < 3; i++) {
        ffrt_submit_f(writer, NULL, NULL, NULL, NULL);
    }
    for (int i = 0; i < 2; i++) {
        ffrt_submit_f(reader, NULL, NULL, NULL, NULL);
    }
    ffrt_wait();
    printf("rwlock demo: shared_data = %d\n", shared_data);

    // 销毁读写锁
    ffrt_rwlock_destroy(&rwlock);
}

// 读写锁trylock示例：尝试加读锁/写锁
static void demo_rwlock_try(void)
{
    ffrt_rwlock_t rwlock;
    ffrt_rwlock_init(&rwlock, NULL);

    // 尝试加写锁
    int ret = ffrt_rwlock_trywrlock(&rwlock);
    printf("trywrlock: %d\n", ret);
    if (ret == ffrt_success) {
        ffrt_rwlock_unlock(&rwlock);
    }

    // 尝试加读锁
    ret = ffrt_rwlock_tryrdlock(&rwlock);
    printf("tryrdlock: %d\n", ret);
    if (ret == ffrt_success) {
        ffrt_rwlock_unlock(&rwlock);
    }

    ffrt_rwlock_destroy(&rwlock);
}

// 条件变量示例：等待-通知机制
static void demo_condition_variable(void)
{
    ffrt_cond_t cond;
    ffrt_mutex_t lock;
    int ready = 0;

    // 初始化FFRT条件变量，attr为NULL表示使用默认属性
    ffrt_cond_init(&cond, NULL);
    ffrt_mutex_init(&lock, NULL);

    void waiter(void* data)
    {
        ffrt_mutex_lock(&lock);
        while (ready == 0) {
            // 在条件变量上等待，释放互斥量并进入等待状态，收到通知后重新获取互斥量
            ffrt_cond_wait(&cond, &lock);
        }
        printf("waiter woke up, ready = %d\n", ready);
        ffrt_mutex_unlock(&lock);
    }

    void setter(void* data)
    {
        // 微秒级睡眠
        ffrt_usleep(1000);
        ffrt_mutex_lock(&lock);
        ready = 1;
        // 唤醒所有等待条件变量的任务
        ffrt_cond_broadcast(&cond);
        ffrt_mutex_unlock(&lock);
    }

    ffrt_submit_f(waiter, NULL, NULL, NULL, NULL);
    ffrt_submit_f(setter, NULL, NULL, NULL, NULL);
    ffrt_wait();
    printf("condition variable demo done\n");

    // 销毁条件变量
    ffrt_cond_destroy(&cond);
    ffrt_mutex_destroy(&lock);
}

// 条件变量超时等待示例：等待直到指定超时时间到达
static void demo_cond_timedwait(void)
{
    ffrt_cond_t cond;
    ffrt_mutex_t lock;

    ffrt_cond_init(&cond, NULL);
    ffrt_mutex_init(&lock, NULL);

    void timed_waiter(void* data)
    {
        struct timespec ts;
        clock_gettime(CLOCK_REALTIME, &ts);
        ts.tv_sec += 1;

        ffrt_mutex_lock(&lock);
        // 在条件变量上等待一段时间，超时后任务被唤醒
        int ret = ffrt_cond_timedwait(&cond, &lock, &ts);
        printf("timedwait returned: %d\n", ret);
        ffrt_mutex_unlock(&lock);
    }

    ffrt_submit_f(timed_waiter, NULL, NULL, NULL, NULL);
    ffrt_wait();

    ffrt_cond_destroy(&cond);
    ffrt_mutex_destroy(&lock);
}

int main(void)
{
    printf("=== FFRT Sync Primitives Demo ===\n");
    demo_mutex();
    demo_mutex_trylock();
    demo_rwlock();
    demo_rwlock_try();
    demo_condition_variable();
    demo_cond_timedwait();
    printf("=== All sync demos completed ===\n");
    return 0;
}
