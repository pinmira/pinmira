// Makes the pictures of README.md from the built app. Usage: PINMIRA_E2E=<folder> node shots.mjs
import { _electron } from 'playwright-core';
import fs from 'node:fs';
import path from 'node:path';
const appDir = path.resolve(import.meta.dirname, '../..'), out = path.join(appDir, 'docs'), root = process.env.PINMIRA_E2E;
if (!root) { console.error('Set PINMIRA_E2E.'); process.exit(2); }
const work = path.join(root, 'work', 'shots'), sketch = path.join(work, 'Greenhouse'), profile = path.join(work, 'profile');
fs.rmSync(work, { recursive: true, force: true }); fs.mkdirSync(sketch, { recursive: true }); fs.mkdirSync(profile, { recursive: true }); fs.mkdirSync(out, { recursive: true });
fs.writeFileSync(path.join(sketch, 'Greenhouse.ino'), `#include "fan.h"

const int FAN_PIN = 9;
float temperature = 24;
unsigned long lastPrint = 0;

void setup() {
  Serial.begin(115200);
  pinMode(FAN_PIN, OUTPUT);
}

void loop() {
  if (millis() - lastPrint < 40) return;
  lastPrint = millis();
  int fan = fanSpeed(temperature);
  analogWrite(FAN_PIN, fan);
  temperature = 24 + 6 * sin(millis() / 900.0);
  Serial.print("temperature:"); Serial.print(temperature);
  Serial.print(" fan:"); Serial.println(fan / 10.0);
}
`);
fs.writeFileSync(path.join(sketch, 'fan.h'), '#pragma once\n// Fan speed from 0 to 255 for a temperature in degrees Celsius.\nint fanSpeed(float celsius);\n');
fs.writeFileSync(path.join(sketch, 'fan.cpp'), '#include "fan.h"\n\nint fanSpeed(float celsius) {\n  if (celsius < 22) return 0;\n  int speed = (celsius - 22) * 32;\n  return speed > 255 ? 255 : speed;\n}\n');
fs.writeFileSync(path.join(profile, 'settings.json'), JSON.stringify({ language: 'en', theme: 'dark', recent: [sketch], boards: { [sketch]: { fqbn: 'arduino:avr:uno', port: '', programmer: '' } } }));
const app = await _electron.launch({ args: [appDir], env: { ...process.env, PINMIRA_PROFILE: profile, PINMIRA_DATA: path.join(root, 'data'), PINMIRA_USER: path.join(root, 'user') } });
const w = await app.firstWindow(), nav = (n) => w.locator('nav').getByRole('button', { name: n, exact: true }).click(), shot = (n) => w.screenshot({ path: path.join(out, n + '.png') });
await app.evaluate(({ BrowserWindow }) => { const z = BrowserWindow.getAllWindows()[0]; z.unmaximize(); z.setContentSize(1440, 860); });
await w.locator('.recent').first().click(); await w.locator('.tab.on').waitFor(); await w.locator('.dock .chip').waitFor({ timeout: 90000 });
await w.locator('footer .dot.ok', { hasText: 'Code check' }).waitFor({ timeout: 90000 });
await w.getByRole('button', { name: 'Simulate', exact: true }).click(); await w.locator('.ln').nth(5).waitFor({ timeout: 120000 });
await nav('Simulator and tests'); await w.locator('.btabs button', { hasText: 'Plotter' }).click(); await w.waitForTimeout(11000); await shot('simulator');
await w.getByRole('button', { name: 'Stop simulator' }).click(); await nav('Debug');
await w.locator('.margin .line-numbers', { hasText: /^16$/ }).click(); await w.getByRole('button', { name: 'Start in the simulator' }).click(); await w.locator('.stopline').waitFor({ timeout: 90000 });
for (let i = 0; i < 20; i++) { await w.getByRole('button', { name: 'Resume' }).click({ timeout: 5000 }); await w.waitForTimeout(120); await w.locator('.stopline').waitFor(); }
await w.waitForTimeout(500); await shot('debugger');
await w.locator('.dbar').getByRole('button', { name: 'Stop' }).click(); await w.locator('.step').nth(1).click(); await w.waitForTimeout(500); await w.locator('.step.ok').nth(1).waitFor({ timeout: 90000 });
await nav('Flash / RAM').catch(async () => { console.log(await w.locator('nav button').evaluateAll((b) => b.map((x) => x.getAttribute('aria-label')))); }); await w.waitForTimeout(2500); await shot('memory');
await app.close(); console.log('done');
