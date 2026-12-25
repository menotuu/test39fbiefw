#include "usb_time_sync.h"

#include "esphome/components/logger/logger.h"

#include <cerrno>
#include <cstdint>
#include <cstdlib>

namespace esphome {
namespace usb_time_sync {

void UsbTimeSync::setup() {
  line_.reserve(40);
  ESP_LOGI("usb_time", "USB-Zeitempfang bereit. Erwartet: TIME:<Unixzeit in ms>");
}

void UsbTimeSync::loop() {
  if (logger::global_logger == nullptr)
    return;

  uint8_t byte;
  while (logger::global_logger->console_read(byte)) {
    if (byte == '\n') {
      if (!line_.empty())
        this->handle_line_(line_);
      line_.clear();
    } else if (byte != '\r') {
      if (line_.size() < 40) {
        line_.push_back(static_cast<char>(byte));
      } else {
        line_.clear();
      }
    }
  }
}

void UsbTimeSync::handle_line_(const std::string &line) {
  static const std::string prefix = "TIME:";
  if (line.compare(0, prefix.size(), prefix) != 0)
    return;

  const char *value = line.c_str() + prefix.size();
  char *end = nullptr;
  errno = 0;
  const unsigned long long epoch_ms = std::strtoull(value, &end, 10);

  // Accept dates from 2025 through 2099; reject malformed/overflowed input.
  if (errno != 0 || end == value || *end != '\0' ||
      epoch_ms < 1735689600000ULL || epoch_ms >= 4102444800000ULL) {
    ESP_LOGW("usb_time", "Ungueltiger USB-Zeitwert verworfen.");
    return;
  }

  ESP_LOGI("usb_time", "Gueltiger PC-Zeitwert empfangen: %llu ms UTC",
           epoch_ms);
  this->publish_state(std::to_string(epoch_ms));
}

}  // namespace usb_time_sync
}  // namespace esphome
