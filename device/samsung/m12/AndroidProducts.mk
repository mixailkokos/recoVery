#
# SPDX-License-Identifier: Apache-2.0
#

PRODUCT_MAKEFILES := \
    $(LOCAL_DIR)/twrp_m12.mk \
    $(LOCAL_DIR)/omni_m12.mk \
    $(LOCAL_DIR)/ofox_m12.mk \
    $(LOCAL_DIR)/shrp_m12.mk \
    $(LOCAL_DIR)/pbrp_m12.mk \
    $(LOCAL_DIR)/lineage_m12.mk

COMMON_LUNCH_CHOICES := \
    twrp_m12-eng \
    twrp_m12-userdebug \
    omni_m12-eng \
    omni_m12-userdebug \
    ofox_m12-eng \
    ofox_m12-userdebug \
    shrp_m12-eng \
    shrp_m12-userdebug \
    pbrp_m12-eng \
    pbrp_m12-userdebug \
    lineage_m12-eng \
    lineage_m12-userdebug
