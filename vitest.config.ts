import { defineConfig } from 'vitest/config';
// Tests that start other programs need time on a busy computer.
export default defineConfig({ test: { testTimeout: 60000, hookTimeout: 60000 } });
