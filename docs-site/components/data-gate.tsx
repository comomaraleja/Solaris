"use client";

import { useWorld } from "./providers";
import type { World } from "@/lib/data";

/** Muestra el error de carga o un estado de espera hasta que los datos exportados estén listos. */
export function DataGate({ children }: { children: (world: World) => React.ReactNode }) {
  const { world, error } = useWorld();
  if (error) {
    return (
      <div className="rounded-lg border border-destructive/50 bg-destructive/10 p-4 text-sm">
        <p className="font-medium">No pude cargar los datos del proyecto.</p>
        <p className="mt-1 text-muted-foreground">{error}</p>
        <p className="mt-2 text-muted-foreground">Generalos con <code className="font-mono">npm run export</code> (corre Godot en headless y copia los JSON).</p>
      </div>
    );
  }
  if (!world) return <p className="text-sm text-muted-foreground">Cargando…</p>;
  return <>{children(world)}</>;
}
