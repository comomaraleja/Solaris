"use client";

import Link from "next/link";
import { cn } from "@/lib/utils";
import { resolve } from "@/lib/data";
import { useWorld } from "./providers";

export function entityHref(id: string): string {
  return `/entity/?id=${encodeURIComponent(id)}`;
}

/** Link a la página de un id (entidad, anchor o zona). Si no existe, lo muestra como texto. */
export function EntityLink({ id, className }: { id: string; className?: string }) {
  const { world } = useWorld();
  const found = world ? resolve(world, id) : null;
  const name = found?.kind === "entity" ? found.entity.display_name : "";
  if (!found) return <span className={cn("font-mono text-xs", className)}>{id}</span>;
  return (
    <Link href={entityHref(id)} className={cn("hover:underline", className)}>
      {name && <span className="mr-1.5 font-medium">{name}</span>}
      <span className="font-mono text-xs text-muted-foreground">{id}</span>
    </Link>
  );
}

/** Muestra cualquier valor del JSON; los strings que son ids se vuelven links. */
export function ValueView({ value }: { value: unknown }) {
  const { world } = useWorld();
  if (value === null || value === undefined || value === "") return <span className="text-muted-foreground">—</span>;
  if (typeof value === "boolean") return <span>{value ? "sí" : "no"}</span>;
  if (typeof value === "number") return <span className="font-mono">{value}</span>;
  if (typeof value === "string") {
    if (world && resolve(world, value)) return <EntityLink id={value} />;
    return <span className={value.includes("\n") || value.length > 60 ? "whitespace-pre-wrap" : "font-mono text-xs"}>{value}</span>;
  }
  if (Array.isArray(value)) {
    if (value.length === 0) return <span className="text-muted-foreground">(vacío)</span>;
    return <ul className="space-y-1">{value.map((v, i) => <li key={i}><ValueView value={v} /></li>)}</ul>;
  }
  const entries = Object.entries(value as Record<string, unknown>);
  if (entries.length === 0) return <span className="text-muted-foreground">(vacío)</span>;
  return (
    <dl className="grid grid-cols-[auto_1fr] gap-x-3 gap-y-1">
      {entries.map(([k, v]) => (
        <div key={k} className="contents">
          <dt className="text-xs text-muted-foreground">{k}</dt>
          <dd><ValueView value={v} /></dd>
        </div>
      ))}
    </dl>
  );
}
