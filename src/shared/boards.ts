// Which kind of chip sits on a port, as far as its USB identity tells. Chips with a USB port of their
// own carry the number of their maker; converters such as FTDI and CH340 say nothing about the board.
import type { PortInfo } from './api';

const MAKERS: Record<string, { name: string; fits: RegExp }> = {
  '0483': { name: 'STM32', fits: /stm32/i }, '2e8a': { name: 'Raspberry Pi Pico (RP2040, RP2350)', fits: /rp2040|rp2350|mbed_rp|pico/i }, '303a': { name: 'ESP32', fits: /esp32/i }, '1eaf': { name: 'STM32 (Maple)', fits: /stm32/i }, '1fc9': { name: 'NXP', fits: /nxp|mcx|imxrt|lpc|teensy/i }, '2886': { name: 'Seeed Studio', fits: /seeed|rp2040|esp32|samd|nrf|renesas|silabs|zephyr/i },
};
const family = (fqbn: string) => fqbn.split(':').slice(0, 2).join(':');
/** The name of what is on the port, when it cannot be the selected board. */
export function mismatch(port: PortInfo | undefined, fqbn: string): string | undefined {
  if (!port || !fqbn) return undefined;
  if (port.boards.length) return port.boards.some((b) => family(b.fqbn) === family(fqbn)) ? undefined : port.boards[0].name;
  const m = MAKERS[(port.properties.vid ?? '').toLowerCase().replace(/^0x/, '')];
  return m && !m.fits.test(fqbn) ? m.name : undefined;
}
