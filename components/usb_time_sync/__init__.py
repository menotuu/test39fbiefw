import esphome.codegen as cg
import esphome.config_validation as cv
from esphome.components import text_sensor
from esphome.const import CONF_ID

try:
    from esphome.components.logger import request_console
except ImportError:  # ESPHome before 2026.12
    request_console = None

DEPENDENCIES = ["logger"]

usb_time_sync_ns = cg.esphome_ns.namespace("usb_time_sync")
UsbTimeSync = usb_time_sync_ns.class_(
    "UsbTimeSync", cg.Component, text_sensor.TextSensor
)

CONFIG_SCHEMA = text_sensor.text_sensor_schema(UsbTimeSync).extend(
    cv.COMPONENT_SCHEMA
)


async def to_code(config):
    var = await text_sensor.new_text_sensor(config)
    await cg.register_component(var, config)
    if request_console is not None:
        # TIME:<13-digit Unix milliseconds> plus newline; leave margin.
        request_console(128)
