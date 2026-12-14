import type { NextConfig } from "next";

// Export estático: la misma salida (`out/`) se sirve desde cualquier servidor local
// y se empaqueta dentro de Electron. Por eso las páginas son 100% cliente y las
// entidades se eligen por query string (`/entity?id=...`), no por rutas dinámicas.
const nextConfig: NextConfig = {
  output: "export",
  trailingSlash: true,
  images: { unoptimized: true },
  // Tailwind 4 con Turbopack (lo genera create-next-app; sin esto no resuelve los imports del CSS).
  turbopack: {
    rules: {
      "*.css": { loaders: ["@tailwindcss/turbopack"], as: "*.css" },
    },
  },
};

export default nextConfig;
