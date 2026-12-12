#   - make                      -> host x86_64 build (a330_pm4_disasm, a330_pm4_asm)
#   - make TARGET=android-arm   -> Android/Replicant ARMv7-A + NEON ASM
#   - make TARGET=android-arm64 -> Android/Replicant AArch64 + NEON ASM

ifdef BUILD_EXECUTABLE

ifeq ($(strip $(LOCAL_PATH)),)
LOCAL_PATH := $(call my-dir)
endif

# Target static library: liba330_pm4 (C99 decoder + ARM NEON ASM kernels)
include $(CLEAR_VARS)

LOCAL_MODULE := liba330_pm4
LOCAL_MODULE_TAGS := optional
LOCAL_C_INCLUDES := $(LOCAL_PATH)
LOCAL_EXPORT_C_INCLUDE_DIRS := $(LOCAL_PATH)
LOCAL_ARM_MODE := arm

LOCAL_SRC_FILES := a330_pm4_decode.c
LOCAL_CFLAGS := -O2 -Wall -Wextra -std=c99

ifeq ($(ARCH_ARM_HAVE_NEON),true)
LOCAL_SRC_FILES_arm += a330_pm4_neon.S
LOCAL_CFLAGS_arm += -DA330_USE_NEON_ASM
LOCAL_ASFLAGS_arm += -mfpu=neon
endif

LOCAL_SRC_FILES_arm64 += a330_pm4_neon.S
LOCAL_CFLAGS_arm64 += -DA330_USE_NEON_ASM

include $(BUILD_STATIC_LIBRARY)

# Target executable: a330_pm4_disasm
include $(CLEAR_VARS)

LOCAL_MODULE := a330_pm4_disasm
LOCAL_MODULE_TAGS := optional
LOCAL_C_INCLUDES := $(LOCAL_PATH)
LOCAL_ARM_MODE := arm
LOCAL_SRC_FILES := a330_pm4_disasm.cpp
LOCAL_STATIC_LIBRARIES := liba330_pm4
LOCAL_CPPFLAGS := -O2 -Wall -Wextra -std=c++17

include $(BUILD_EXECUTABLE)

# Target executable: a330_pm4_asm
include $(CLEAR_VARS)

LOCAL_MODULE := a330_pm4_asm
LOCAL_MODULE_TAGS := optional
LOCAL_C_INCLUDES := $(LOCAL_PATH)
LOCAL_ARM_MODE := arm
LOCAL_SRC_FILES := a330_pm4_asm.cpp
LOCAL_STATIC_LIBRARIES := liba330_pm4
LOCAL_CPPFLAGS := -O2 -Wall -Wextra -std=c++17

include $(BUILD_EXECUTABLE)

# Host executables (optional)
ifdef BUILD_HOST_EXECUTABLE
include $(CLEAR_VARS)
LOCAL_MODULE := a330_pm4_disasm_host
LOCAL_MODULE_TAGS := optional
LOCAL_C_INCLUDES := $(LOCAL_PATH)
LOCAL_SRC_FILES := a330_pm4_decode.c a330_pm4_disasm.cpp
LOCAL_CFLAGS := -O2 -Wall -Wextra -std=c99
LOCAL_CPPFLAGS := -O2 -Wall -Wextra -std=c++17
include $(BUILD_HOST_EXECUTABLE)

include $(CLEAR_VARS)
LOCAL_MODULE := a330_pm4_asm_host
LOCAL_MODULE_TAGS := optional
LOCAL_C_INCLUDES := $(LOCAL_PATH)
LOCAL_SRC_FILES := a330_pm4_decode.c a330_pm4_asm.cpp
LOCAL_CFLAGS := -O2 -Wall -Wextra -std=c99
LOCAL_CPPFLAGS := -O2 -Wall -Wextra -std=c++17
include $(BUILD_HOST_EXECUTABLE)
endif

else
# Standalone Make / Android NDK cross-compilation fallback

TARGET ?= host
ANDROID_API ?= 21
NDK_DIR ?= $(firstword $(wildcard $(ANDROID_NDK_HOME) $(HOME)/Android/Sdk/ndk/*))
NDK_BIN := $(NDK_DIR)/toolchains/llvm/prebuilt/linux-x86_64/bin

A330_C_SRCS      := a330_pm4_decode.c
A330_DISASM_SRCS := a330_pm4_disasm.cpp
A330_ASM_TOOL_SRCS := a330_pm4_asm.cpp

ifeq ($(TARGET),android-arm)
CC       := $(NDK_BIN)/armv7a-linux-androideabi$(ANDROID_API)-clang
CXX      := $(NDK_BIN)/armv7a-linux-androideabi$(ANDROID_API)-clang++
AS       := $(CC)
CFLAGS   := -O2 -Wall -Wextra -std=c99 -march=armv7-a -mfpu=neon -mfloat-abi=softfp -DA330_USE_NEON_ASM
ASFLAGS  := -march=armv7-a -mfpu=neon -mfloat-abi=softfp -DA330_USE_NEON_ASM
CXXFLAGS := -O2 -Wall -Wextra -std=c++17 -march=armv7-a -mfpu=neon -mfloat-abi=softfp -DA330_USE_NEON_ASM
LDFLAGS  := -static-libstdc++
A330_ASM_SRCS := a330_pm4_neon.S
A330_DISASM_BIN := a330_pm4_disasm_arm
A330_ASM_BIN    := a330_pm4_asm_arm
else ifeq ($(TARGET),android-arm64)
CC       := $(NDK_BIN)/aarch64-linux-android$(ANDROID_API)-clang
CXX      := $(NDK_BIN)/aarch64-linux-android$(ANDROID_API)-clang++
AS       := $(CC)
CFLAGS   := -O2 -Wall -Wextra -std=c99 -DA330_USE_NEON_ASM
ASFLAGS  := -DA330_USE_NEON_ASM
CXXFLAGS := -O2 -Wall -Wextra -std=c++17 -DA330_USE_NEON_ASM
LDFLAGS  := -static-libstdc++
A330_ASM_SRCS := a330_pm4_neon.S
A330_DISASM_BIN := a330_pm4_disasm_arm64
A330_ASM_BIN    := a330_pm4_asm_arm64
else
CC       ?= gcc
CXX      ?= g++
AS       ?= $(CC)
CFLAGS   ?= -O2 -Wall -Wextra -std=c99
ASFLAGS  ?=
CXXFLAGS ?= -O2 -Wall -Wextra -std=c++17
LDFLAGS  ?=
A330_ASM_SRCS :=
A330_DISASM_BIN := a330_pm4_disasm
A330_ASM_BIN    := a330_pm4_asm
endif

A330_BINS        := $(A330_DISASM_BIN) $(A330_ASM_BIN)
A330_OBJ_DIR     := .obj_$(TARGET)
A330_C_OBJS      := $(patsubst %.c,$(A330_OBJ_DIR)/%.o,$(A330_C_SRCS))
A330_ASM_OBJS    := $(patsubst %.S,$(A330_OBJ_DIR)/%.o,$(A330_ASM_SRCS))
A330_DISASM_OBJS := $(patsubst %.cpp,$(A330_OBJ_DIR)/%.o,$(A330_DISASM_SRCS))
A330_ASM_TOOL_OBJS := $(patsubst %.cpp,$(A330_OBJ_DIR)/%.o,$(A330_ASM_TOOL_SRCS))

$(A330_OBJ_DIR):
	@mkdir -p $(A330_OBJ_DIR)

$(A330_OBJ_DIR)/%.o: %.c a330_pm4_isa.h | $(A330_OBJ_DIR)
	$(CC) $(CFLAGS) -c $< -o $@

$(A330_OBJ_DIR)/%.o: %.cpp a330_pm4_isa.h | $(A330_OBJ_DIR)
	$(CXX) $(CXXFLAGS) -c $< -o $@

$(A330_OBJ_DIR)/%.o: %.S | $(A330_OBJ_DIR)
	$(AS) $(ASFLAGS) -c $< -o $@

$(A330_DISASM_BIN): $(A330_C_OBJS) $(A330_ASM_OBJS) $(A330_DISASM_OBJS)
	$(CXX) $(CXXFLAGS) $^ $(LDFLAGS) -o $@

$(A330_ASM_BIN): $(A330_C_OBJS) $(A330_ASM_OBJS) $(A330_ASM_TOOL_OBJS)
	$(CXX) $(CXXFLAGS) $^ $(LDFLAGS) -o $@

endif
