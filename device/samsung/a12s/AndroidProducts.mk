#
# SPDX-License-Identifier: Apache-2.0
#

PRODUCT_MAKEFILES := \
    $(LOCAL_DIR)/twrp_a12s.mk \
    $(LOCAL_DIR)/omni_a12s.mk \
    $(LOCAL_DIR)/ofox_a12s.mk \
    $(LOCAL_DIR)/shrp_a12s.mk \
    $(LOCAL_DIR)/pbrp_a12s.mk \
    $(LOCAL_DIR)/lineage_a12s.mk

COMMON_LUNCH_CHOICES := \
    twrp_a12s-eng \
    twrp_a12s-userdebug \
    omni_a12s-eng \
    omni_a12s-userdebug \
    ofox_a12s-eng \
    ofox_a12s-userdebug \
    shrp_a12s-eng \
    shrp_a12s-userdebug \
    pbrp_a12s-eng \
    pbrp_a12s-userdebug \
    lineage_a12s-eng \
    lineage_a12s-userdebug
