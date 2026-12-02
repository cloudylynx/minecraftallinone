# native/

## mc_jni.c

cubiomes 的 JNI 桥，244 行，封装 11 个函数给 Kotlin 调用。

## build.sh

交叉编译 `libmcjni.so` 到三个 Android ABI。

```bash
./native/build.sh
# 或指定 NDK
NDK=/path/to/ndk ./native/build.sh
```

产物输出到 `android/app/src/main/jniLibs/<abi>/libmcjni.so`。
**这些 .so 不入 git**（编译产物），clone 后必须自己跑一次 build.sh。

## 依赖

- Android NDK **r26 或更新**（需要 C23 支持；NDK 24 会报错）
- cubiomes 源码在 `../third_party/cubiomes/`

## 已知编译参数

```
-std=gnu11 -Wno-c23-extensions
```

cubiomes 用了 C23 的「标签后声明变量」语法，
用 gnu11 + 屏蔽该警告可以编过。
