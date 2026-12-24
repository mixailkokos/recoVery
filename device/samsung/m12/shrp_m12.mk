#
# SPDX-License-Identifier: Apache-2.0
#

$(call inherit-product, device/samsung/m12/omni_m12.mk)
$(call inherit-product-if-exists, vendor/shrp/config/common.mk)

PRODUCT_NAME := shrp_m12
