#
# SPDX-License-Identifier: Apache-2.0
#

LOCAL_PATH := $(call my-dir)

ifeq ($(TARGET_DEVICE),m12)
include $(call all-makefiles-under,$(LOCAL_PATH))
endif
