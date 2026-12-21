import type { NextConfig } from 'next';

const config: NextConfig = {
  // A small self-contained server for the Docker image.
  output: 'standalone',
  poweredByHeader: false,
};
export default config;
