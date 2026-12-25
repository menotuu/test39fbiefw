#pragma once

#include "esphome/core/component.h"
#include "esphome/components/text_sensor/text_sensor.h"

#include <string>

namespace esphome {
namespace usb_time_sync {

class UsbTimeSync : public Component, public text_sensor::TextSensor {
 public:
  void setup() override;
  void loop() override;

 protected:
  std::string line_;
  void handle_line_(const std::string &line);
};

}  // namespace usb_time_sync
}  // namespace esphome
