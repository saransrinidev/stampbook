import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  experimental: {
    serverActions: {
      // Stamp image uploads allow up to 5 MB files; multipart adds overhead.
      bodySizeLimit: "6mb",
    },
  },
};

export default nextConfig;
