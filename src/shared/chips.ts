// How the program can be read out of a board. Decided by the chip and the upload method its package names, never by the brand.
type Props = Record<string, string>;
export type Way = 'avrdude' | 'esptool' | 'picotool' | 'bossac' | 'stm32' | 'uf2' | 'probe' | 'wch' | 'mspdebug' | 'pic32' | 'isp' | 'none';
export interface Route {
  /** In the order they are tried. */
  ways: Way[];
  /** Where the flash begins, for reading it as memory. */
  base: number;
  /** The family is not known: the chip is asked where its program lies. */
  ask?: boolean;
  /** Chip file of OpenOCD, needed for writing back. Reading an ARM chip works without one. */
  target?: string;
  core: 'arm' | 'riscv' | 'avr' | 'stm8' | 'other';
  /** Why there is no way, when `ways` is ['none']. */
  why?: 'closed' | 'unknown';
}
/** Chip family, OpenOCD file, first flash address. First match wins. */
const ARM: [RegExp, string | undefined, number][] = [
  ...['c0x', 'f0x', 'f1x', 'f2x', 'f3x', 'f4x', 'f7x', 'g0x', 'g4x', 'h7x', 'l0', 'l1', 'l4x', 'l5x', 'u0x', 'u5x', 'wbax', 'wbx', 'wlx'].map((f): [RegExp, string, number] => [new RegExp('stm32' + f.replace(/x$/, ''), 'i'), 'stm32' + f, 0x08000000]),
  [/stm32/i, undefined, 0x08000000], [/gd32e23/i, 'gd32e23x', 0x08000000], [/gd32|at32f|hk32|apm32|air32|mm32|ch32f/i, undefined, 0x08000000],
  [/nrf51/i, 'nrf51', 0], [/nrf52/i, 'nrf52', 0], [/nrf53/i, 'nrf53', 0], [/nrf91/i, 'nrf91', 0], [/nrf54/i, undefined, 0],
  [/sam[de]5\d|atsame5|samd51/i, 'atsame5x', 0], [/sam(d|l|c)[012]\d|at?samd|saml21|samr21|__samd/i, 'at91samdXX', 0], [/sam3x|sam3a/i, 'at91sam3ax_8x', 0x80000], [/sam3u/i, undefined, 0x80000], [/sam3|sam4/i, undefined, 0x400000], [/sam[esv]7/i, 'atsamv', 0x400000],
  [/rp2350/i, undefined, 0x10000000], [/rp2040/i, 'rp2040', 0x10000000], [/xmc1/i, 'xmc1xxx', 0x10001000], [/xmc4/i, 'xmc4xxx', 0x0c000000], [/xmc7/i, undefined, 0x10000000],
  [/ef[rm]32|mgm2|bgm2/i, undefined, 0], [/tm4c|lm4f|stellaris/i, 'stellaris', 0], [/msp432/i, 'ti_msp432', 0], [/cc13.0|cc26.0/i, 'ti_cc13x0', 0], [/cc13.2|cc26.2/i, 'ti_cc13x2', 0], [/cc3220sf/i, 'ti_cc3220sf', 0x01000000],
  [/imxrt|i\.mx ?rt|rt10\d\d|mimxrt/i, undefined, 0x60000000], [/mk20|mk6[046]|mkl2|kinetis/i, undefined, 0], [/lpc17/i, 'lpc17xx', 0], [/lpc|mcx|ra4m|ra6m|ra8|r7fa|apollo|ambiq|psoc|cy8c|asr650|nuc|maxim|max32/i, undefined, 0],
];
export function route(p: Props): Route {
  const mcu = (p['build.mcu'] ?? '').toLowerCase(), tool = p['upload.tool.default'] || p['upload.tool'] || p['upload.tool.serial'] || '';
  const id = [mcu, p['build.chip'], p['build.board'], p['build.variant'], p['build.series'], p['build.product_line'], p['build.arch'], p['build.core'], p['build.extra_flags'], p['build.variant_system_lib'], p['build.ldscript'], p['build.mbed'], p['build.fqbn'], p.platform ?? /packages[\\/]([^\\/]+)[\\/]hardware[\\/]([^\\/]+)/.exec(p['runtime.platform.path'] ?? '')?.slice(1).join('~'), tool].join(' ');
  const avr = /^(at(mega|tiny|90|xmega)|avr\d|lgt8)/.test(mcu);
  if (avr) return { ways: /avrdude/.test(tool) && p['upload.protocol'] && p['upload.protocol'] !== 'micronucleus' ? ['avrdude', 'isp'] : ['isp'], base: 0, core: 'avr' };
  if (/^esp/.test(mcu) || /esptool/.test(tool)) return { ways: ['esptool'], base: 0, core: 'other' };
  if (/rp2040|rp2350/i.test([p['build.chip'], mcu, tool, p['build.board'], id.match(/rp2\d+/i)?.[0]].join(' ')) || /picotool|uf2conv/.test(tool)) return { ways: ['picotool', 'probe'], base: 0x10000000, target: 'rp2040', core: 'arm' };
  if (/^msp430|^cc430/.test(mcu) || /mspdebug/.test(tool) || /msp430/i.test(id) && !/msp432/i.test(id)) return { ways: ['mspdebug'], base: 0, core: 'other' };
  if (/^(pic)?32m[xz]/.test(mcu)) return { ways: ['pic32'], base: 0x1d000000, core: 'other' };
  if (/ch32v|ch32x|ch32l|wch/i.test(id)) return { ways: ['wch'], base: 0x08000000, core: 'riscv' };
  if (/gd32vf/i.test(id)) return { ways: ['probe'], base: 0x08000000, target: 'gd32vf103', core: 'riscv' };
  if (/stm8/i.test(id)) return { ways: ['probe'], base: 0x8000, target: 'stm8s', core: 'stm8' };
  // The chip of a Teensy 4 is reached over USB only, and its loader has no command for reading.
  if (/teensy/i.test(tool)) return { ways: ['none'], base: 0, core: 'arm', why: 'closed' };
  if (/cortex|arm/.test(mcu) || ARM.some(([r]) => r.test(id))) {
    const boss = /bossac/.test(tool), known = ARM.find(([r]) => r.test(id)) ?? (boss && /m3/.test(mcu) ? ARM.find(([r]) => r.test('sam3x')) : undefined), at = Number(p['upload.address']) || 0;
    // Some packages do not name the chip, but the address the program goes to.
    const target = known?.[1], base = known?.[2] || (at >= 0x08000000 ? at - (at % 0x01000000) : 0), st = /stm32/i.test(id);
    const ways: Way[] = st ? ['stm32'] : boss && (/m3/.test(mcu) || /sam[dcl]|sam3|same5|sam4|sam7/i.test(id)) ? ['bossac', 'uf2', 'probe'] : ['uf2', 'probe'];
    return { ways, base, target, core: 'arm', ...(known || base ? {} : { ask: true }) };
  }
  return { ways: ['none'], base: 0, core: 'other', why: 'unknown' };
}
