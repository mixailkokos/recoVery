#
# SPDX-License-Identifier: Apache-2.0
#

LOCAL_PATH := device/samsung/m12

# Dynamic partitions
PRODUCT_USE_DYNAMIC_PARTITIONS := true

# Fastbootd
PRODUCT_PACKAGES += \
    android.hardware.fastboot@1.0-impl-mock \
    fastbootd

# Shipping API level
PRODUCT_SHIPPING_API_LEVEL := 30
