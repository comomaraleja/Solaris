"use client";

import Link from "next/link";
import { Suspense, useEffect, useMemo, useState } from "react";
import { useSearchParams } from "next/navigation";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { buttonVariants } from "@/components/ui/button";
import { DataGate } from "@/components/data-gate";
import { GotoButton } from "@/components/goto-button";
import { useDevLink } from "@/components/providers";
import { entityHref } from "@/components/value-view";
import type { World } from "@/lib/data";

export default function MapPage() {
  return (
    <Suspense fallback={<p className="text-sm text-muted-foreground">Cargando…</p>}>
      <DataGate>{(world) => <MapView world={world} />}</DataGate>
    </Suspense>
  );
}

const KIND_COLOR: Record<string, string> = {
  spawn: "#34d399", poi: "#60a5fa", quest_marker: "#fbbf24", zone_center: "#a78bfa",
};
const ZONE_COLORS = ["#38bdf8", "#f472b6", "#a3e635", "#fb923c", "#c084fc"];

// Vista cenital del manifest: x del mundo → derecha, z → abajo (el norte, -Z, queda arriba).
// Todavía no hay render del mapa (ver docs/ROADMAP.md); esto dibuja las cajas de las zonas y los anchors.
function MapView({ world }: { world: World }) {
  const focus = useSearchParams().get("focus") ?? "";
  const { game, status, refresh } = useDevLink();
  // Lo elegido con un click pisa a `?focus=` hasta que cambie el focus.
  const [picked, setPicked] = useState<{ focus: string; id: string } | null>(null);
  const selected = picked && picked.focus === focus ? picked.id : focus;
  const setSelected = (id: string) => setPicked({ focus, id });

  // Mientras el mapa está abierto y hay juego, se pide la posición cada segundo.
  useEffect(() => {
    if (status !== "open") return;
    const t = setInterval(() => void refresh(), 1000);
    return () => clearInterval(t);
  }, [status, refresh]);

  const zones = Object.entries(world.manifest.zones);
  const anchors = Object.entries(world.manifest.anchors);

  const box = useMemo(() => {
    const xs: number[] = [], zs: number[] = [];
    zones.forEach(([, z]) => { xs.push(z.aabb[0][0], z.aabb[0][0] + z.aabb[1][0]); zs.push(z.aabb[0][2], z.aabb[0][2] + z.aabb[1][2]); });
    anchors.forEach(([, a]) => { xs.push(a.position[0]); zs.push(a.position[2]); });
    if (xs.length === 0) return { x: -10, z: -10, w: 20, h: 20 };
    const pad = 4;
    const x = Math.min(...xs) - pad, z = Math.min(...zs) - pad;
    return { x, z, w: Math.max(...xs) + pad - x, h: Math.max(...zs) + pad - z };
  }, [zones, anchors]);

  const scale = box.w / 100; // tamaños de texto y puntos relativos al ancho del mapa
  const player = game?.player.position;
  const sel = selected in world.manifest.anchors ? "anchor" : selected in world.manifest.zones ? "zone" : null;

  return (
    <div className="grid gap-6 lg:grid-cols-[minmax(0,1fr)_320px]">
      <Card>
        <CardContent className="p-2">
          <svg viewBox={`${box.x} ${box.z} ${box.w} ${box.h}`} className="h-auto max-h-[75vh] w-full rounded-md bg-muted/30" role="img" aria-label="Mapa cenital">
            {zones.map(([id, z], i) => {
              const color = ZONE_COLORS[i % ZONE_COLORS.length];
              return (
                <g key={id} onClick={() => setSelected(id)} className="cursor-pointer">
                  <rect x={z.aabb[0][0]} y={z.aabb[0][2]} width={z.aabb[1][0]} height={z.aabb[1][2]} fill={color} fillOpacity={selected === id ? 0.22 : 0.1} stroke={color} strokeWidth={scale * (selected === id ? 0.5 : 0.25)} />
                  <text x={z.aabb[0][0] + scale} y={z.aabb[0][2] + scale * 3} fontSize={scale * 2.4} fill={color}>{id}</text>
                </g>
              );
            })}
            {anchors.map(([id, a]) => (
              <g key={id} onClick={() => setSelected(id)} className="cursor-pointer">
                <circle cx={a.position[0]} cy={a.position[2]} r={scale * (selected === id ? 1.4 : 0.9)} fill={KIND_COLOR[a.kind] ?? "#9ca3af"} stroke="white" strokeWidth={scale * 0.15} />
                <text x={a.position[0] + scale * 1.6} y={a.position[2] + scale * 0.7} fontSize={scale * 1.9} fill="currentColor" className="fill-foreground">{id.split(".").slice(1).join(".")}</text>
              </g>
            ))}
            {player && (
              <g pointerEvents="none">
                <circle cx={player[0]} cy={player[2]} r={scale * 2.2} fill="#ef4444" fillOpacity={0.25} />
                <circle cx={player[0]} cy={player[2]} r={scale * 0.9} fill="#ef4444" stroke="white" strokeWidth={scale * 0.2} />
              </g>
            )}
          </svg>
          <div className="flex flex-wrap items-center gap-4 px-2 pt-2 text-xs text-muted-foreground">
            {Object.entries(KIND_COLOR).map(([k, c]) => <span key={k} className="flex items-center gap-1.5"><span className="size-2.5 rounded-full" style={{ background: c }} />{k}</span>)}
            <span className="flex items-center gap-1.5"><span className="size-2.5 rounded-full bg-red-500" />jugador {status === "open" ? "(en vivo)" : "(sin juego)"}</span>
          </div>
        </CardContent>
      </Card>

      <Card className="h-fit">
        <CardHeader><CardTitle className="text-base">{selected && sel ? selected : "Seleccioná un punto"}</CardTitle></CardHeader>
        <CardContent className="space-y-3 text-sm">
          {!sel && <p className="text-muted-foreground">Hacé click en un anchor o una zona para ver sus datos e ir ahí en el juego.</p>}
          {sel === "anchor" && (
            <dl className="grid grid-cols-[auto_1fr] gap-x-3 gap-y-1">
              <dt className="text-muted-foreground">Tipo</dt><dd>{world.manifest.anchors[selected].kind}</dd>
              <dt className="text-muted-foreground">Posición</dt><dd className="font-mono">{world.manifest.anchors[selected].position.join(", ")}</dd>
              <dt className="text-muted-foreground">Zona</dt><dd className="font-mono text-xs">{world.manifest.anchors[selected].zone || "—"}</dd>
            </dl>
          )}
          {sel === "zone" && (
            <dl className="grid grid-cols-[auto_1fr] gap-x-3 gap-y-1">
              <dt className="text-muted-foreground">Tamaño</dt><dd className="font-mono">{world.manifest.zones[selected].aabb[1].join(" × ")}</dd>
            </dl>
          )}
          {sel && (
            <div className="flex gap-2">
              <GotoButton id={selected} />
              <Link href={entityHref(selected)} className={buttonVariants({ variant: "outline", size: "sm" })}>Ver ficha</Link>
            </div>
          )}
        </CardContent>
      </Card>
    </div>
  );
}
