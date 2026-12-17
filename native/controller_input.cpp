#include "xr_session.h"
#include "controller_input.h"
#include "log.h"
#include <algorithm>
#include <cmath>
#include <cstring>
#include <string>
#include <vector>

namespace p5m {
bool ControllerInput::Initialize(XrInstance instance, XrSession session) {
    XrActionSetCreateInfo info{XR_TYPE_ACTION_SET_CREATE_INFO};
    std::strcpy(info.actionSetName, "pili_controls");
    std::strcpy(info.localizedActionSetName, "PiliPlus controls");
    if (XR_FAILED(xrCreateActionSet(instance, &info, &set_))) return false;

    const char *handPaths[] = {"/user/hand/left", "/user/hand/right"};
    for (int h = 0; h < 2; ++h)
        if (XR_FAILED(xrStringToPath(instance, handPaths[h], &hands_[h]))) return false;

    auto action = [&](XrAction &out, const char *name, XrActionType type) {
        XrActionCreateInfo ci{XR_TYPE_ACTION_CREATE_INFO};
        ci.actionType = type;
        std::strcpy(ci.actionName, name);
        std::strcpy(ci.localizedActionName, name);
        ci.countSubactionPaths = 2;
        ci.subactionPaths = hands_;
        return XR_SUCCEEDED(xrCreateAction(set_, &ci, &out));
    };
    if (!action(aim_, "aim", XR_ACTION_TYPE_POSE_INPUT) ||
        !action(stick_, "thumbstick", XR_ACTION_TYPE_VECTOR2F_INPUT) ||
        !action(trigger_, "trigger", XR_ACTION_TYPE_FLOAT_INPUT) ||
        !action(grip_, "grip", XR_ACTION_TYPE_FLOAT_INPUT) ||
        !action(primary_, "primary", XR_ACTION_TYPE_BOOLEAN_INPUT) ||
        !action(secondary_, "secondary", XR_ACTION_TYPE_BOOLEAN_INPUT) ||
        !action(menu_, "menu", XR_ACTION_TYPE_BOOLEAN_INPUT)) return false;

    std::vector<XrActionSuggestedBinding> bindings;
    auto bind = [&](int hand, XrAction action, const char *input) {
        XrPath path{};
        std::string full = std::string(handPaths[hand]) + "/input/" + input;
        if (XR_SUCCEEDED(xrStringToPath(instance, full.c_str(), &path)))
            bindings.push_back({action, path});
    };
    for (int h = 0; h < 2; ++h) {
        bind(h, aim_, "aim/pose");
        bind(h, stick_, "thumbstick");
        bind(h, trigger_, "trigger/value");
        bind(h, grip_, "squeeze/value");
        bind(h, primary_, h == 0 ? "x/click" : "a/click");
        bind(h, secondary_, h == 0 ? "y/click" : "b/click");
    }
    bind(0, menu_, "menu/click");
    XrPath profile{};
    if (XR_FAILED(xrStringToPath(instance, "/interaction_profiles/oculus/touch_controller", &profile))) return false;
    XrInteractionProfileSuggestedBinding suggestion{XR_TYPE_INTERACTION_PROFILE_SUGGESTED_BINDING};
    suggestion.interactionProfile = profile;
    suggestion.countSuggestedBindings = static_cast<uint32_t>(bindings.size());
    suggestion.suggestedBindings = bindings.data();
    if (XR_FAILED(xrSuggestInteractionProfileBindings(instance, &suggestion))) return false;

    for (int h = 0; h < 2; ++h) {
        XrActionSpaceCreateInfo space{XR_TYPE_ACTION_SPACE_CREATE_INFO};
        space.action = aim_;
        space.subactionPath = hands_[h];
        space.poseInActionSpace.orientation.w = 1;
        if (XR_FAILED(xrCreateActionSpace(session, &space, &aim_spaces_[h]))) return false;
    }
    XrSessionActionSetsAttachInfo attach{XR_TYPE_SESSION_ACTION_SETS_ATTACH_INFO};
    attach.countActionSets = 1;
    attach.actionSets = &set_;
    ready_ = XR_SUCCEEDED(xrAttachSessionActionSets(session, &attach));
    return ready_;
}

void ControllerInput::Update(XrSession session, XrSpace reference, XrTime time, XrVideoSession &renderer) {
    std::array<float, 16> next{};
    XrActiveActionSet active{set_, XR_NULL_PATH};
    XrActionsSyncInfo sync{XR_TYPE_ACTIONS_SYNC_INFO};
    sync.countActiveActionSets = 1;
    sync.activeActionSets = &active;
    if (ready_ && xrSyncActions(session, &sync) == XR_SUCCESS) {
        auto info = [&](XrAction action, int hand) {
            XrActionStateGetInfo get{XR_TYPE_ACTION_STATE_GET_INFO};
            get.action = action;
            get.subactionPath = hands_[hand];
            return get;
        };
        auto boolean = [&](XrAction action, int hand) {
            auto get = info(action, hand);
            XrActionStateBoolean value{XR_TYPE_ACTION_STATE_BOOLEAN};
            return XR_SUCCEEDED(xrGetActionStateBoolean(session, &get, &value)) && value.isActive && value.currentState;
        };
        auto scalar = [&](XrAction action, int hand) {
            auto get = info(action, hand);
            XrActionStateFloat value{XR_TYPE_ACTION_STATE_FLOAT};
            return XR_SUCCEEDED(xrGetActionStateFloat(session, &get, &value)) && value.isActive ? value.currentState : 0.f;
        };
        int buttons = 0;
        XrSpaceLocation locations[2]{{XR_TYPE_SPACE_LOCATION}, {XR_TYPE_SPACE_LOCATION}};
        bool tracked[2]{};
        for (int h = 0; h < 2; ++h) {
            auto get = info(stick_, h);
            XrActionStateVector2f value{XR_TYPE_ACTION_STATE_VECTOR2F};
            if (XR_SUCCEEDED(xrGetActionStateVector2f(session, &get, &value)) && value.isActive) {
                next[1 + h*2] = value.currentState.x;
                next[2 + h*2] = value.currentState.y;
            }
            next[5+h] = scalar(trigger_, h);
            next[10+h] = scalar(grip_, h);
            if (next[5+h] > .35f) buttons |= h == 0 ? 0x20 : 0x40;
            if (next[10+h] > .40f) buttons |= h == 0 ? 0x200 : 0x400;
            if (boolean(primary_, h)) buttons |= h == 0 ? 0x4 : 0x1;
            if (boolean(secondary_, h)) buttons |= h == 0 ? 0x8 : 0x2;
            auto pose = info(aim_, h);
            XrActionStatePose state{XR_TYPE_ACTION_STATE_POSE};
            const auto flags = XR_SPACE_LOCATION_POSITION_VALID_BIT | XR_SPACE_LOCATION_ORIENTATION_VALID_BIT;
            tracked[h] = XR_SUCCEEDED(xrGetActionStatePose(session, &pose, &state)) && state.isActive &&
                XR_SUCCEEDED(xrLocateSpace(aim_spaces_[h], reference, time, &locations[h])) &&
                (locations[h].locationFlags & flags) == flags;
        }
        if (boolean(menu_, 0)) buttons |= 0x10;
        next[0] = static_cast<float>(buttons);
        int hand = tracked[1] ? 1 : (tracked[0] ? 0 : -1);
        if (tracked[0] && (next[5] > .35f || next[10] > .4f) &&
            !(next[6] > .35f || next[11] > .4f)) hand = 0;
        if (hand >= 0) {
            const auto &p = locations[hand].pose.position;
            const auto &q = locations[hand].pose.orientation;
            float dx = -2.f * (q.x*q.z + q.w*q.y);
            float dy = -2.f * (q.y*q.z - q.w*q.x);
            float dz = -(1.f - 2.f * (q.x*q.x + q.y*q.y));
            next[7] = static_cast<float>(renderer.UpdateControllerRay(p.x, p.y, p.z, dx, dy, dz, buttons, &next[8], &next[9]));
            next[12] = std::atan2(-dx, -dz);
            next[13] = std::asin(std::clamp(dy, -1.f, 1.f));
        } else {
            renderer.UpdateControllerRay(0, 0, 0, 0, 0, 0, 0, nullptr, nullptr);
        }
    }
    std::lock_guard<std::mutex> guard(lock_);
    state_ = next;
}

bool ControllerInput::Poll(float *output) {
    std::lock_guard<std::mutex> guard(lock_);
    std::copy(state_.begin(), state_.end(), output);
    return ready_;
}

void ControllerInput::Destroy() {
    ready_ = false;
    for (auto &space : aim_spaces_) {
        if (space != XR_NULL_HANDLE) xrDestroySpace(space);
        space = XR_NULL_HANDLE;
    }
    if (set_ != XR_NULL_HANDLE) xrDestroyActionSet(set_);
    set_ = XR_NULL_HANDLE;
    std::lock_guard<std::mutex> guard(lock_);
    state_.fill(0.f);
}
}
