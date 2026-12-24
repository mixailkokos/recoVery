#
# SPDX-License-Identifier: Apache-2.0
#

$(call inherit-product, device/samsung/m12/omni_m12.mk)
$(call inherit-product-if-exists, vendor/lineage/config/common_full_phone.mk)

PRODUCT_NAME := lineage_m12
