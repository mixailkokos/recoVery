#
# SPDX-License-Identifier: Apache-2.0
#

$(call inherit-product, device/samsung/a12s/omni_a12s.mk)
$(call inherit-product-if-exists, vendor/lineage/config/common_full_phone.mk)

PRODUCT_NAME := lineage_a12s
