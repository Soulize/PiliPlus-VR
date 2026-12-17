#pragma once
#include <openxr/openxr.h>
#include <array>
#include <mutex>

namespace p5m {
class XrVideoSession;

class ControllerInput {
public:
    bool Initialize(XrInstance instance, XrSession session);
    void Update(XrSession session, XrSpace reference, XrTime time, XrVideoSession &renderer);
    bool Poll(float *output);
    void Destroy();
private:
    XrActionSet set_ = XR_NULL_HANDLE;
    XrPath hands_[2]{};
    XrAction aim_ = XR_NULL_HANDLE;
    XrAction stick_ = XR_NULL_HANDLE;
    XrAction trigger_ = XR_NULL_HANDLE;
    XrAction grip_ = XR_NULL_HANDLE;
    XrAction primary_ = XR_NULL_HANDLE;
    XrAction secondary_ = XR_NULL_HANDLE;
    XrAction menu_ = XR_NULL_HANDLE;
    XrSpace aim_spaces_[2]{};
    bool ready_ = false;
    std::mutex lock_;
    std::array<float, 16> state_{};
};
}
