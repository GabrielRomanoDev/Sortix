import { defineConfig } from "vitest/config";

export default defineConfig({
  test: {
    // Every test talks to the same emulator and clears it first, so they run one at a time.
    fileParallelism: false,
    testTimeout: 30_000,
    hookTimeout: 30_000,
  },
});
