"use client";

import Link from "next/link";
import { Suspense } from "react";
import { useSearchParams } from "next/navigation";
import { ExternalLinkIcon, MapIcon } from "lucide-react";
import { Badge } from "@/components/ui/badge";
import { buttonVariants } from "@/components/ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { DataGate } from "@/components/data-gate";
import { GotoButton } from "@/components/goto-button";
import { QuestSteps } from "@/components/quest-steps";
import { EntityLink, ValueView } from "@/components/value-view";
import { resolve, sourceUrl, TYPE_LABELS, typeOf, type World } from "@/lib/data";
import { cn } from "@/lib/utils";

export default function EntityPage() {
  return (
    <Suspense fallback={<p className="text-sm text-muted-foreground">Cargando…</p>}>
      <DataGate>{(world) => <Entity world={world} />}</DataGate>
    </Suspense>
  );
}

// Campos que la cabecera ya muestra; el resto va en la tabla "Datos".
const HEADER_FIELDS = new Set(["id", "type", "file", "display_name", "description", "deprecated"]);

function Entity({ world }: { world: World }) {
  const id = useSearchParams().get("id") ?? "";
  const found = resolve(world, id);

  if (!found) {
    return (
      <div className="space-y-2">
        <h1 className="text-xl font-semibold">No encontré “{id}”</h1>
        <p className="text-sm text-muted-foreground">Puede que el id sea nuevo y falte volver a exportar (<code className="font-mono">npm run export</code>), o que se haya retirado.</p>
        <Link href="/" className={buttonVariants({ variant: "outline", size: "sm" })}>Volver al inicio</Link>
      </div>
    );
  }

  const entity = found.kind === "entity" ? found.entity : null;
  const anchor = world.manifest.anchors[id];
  const zone = world.manifest.zones[id];
  const dialogue = found.kind === "dialogue" ? found.dialogue : null;
  const type = typeOf(id);
  const links = world.links.get(id) ?? [];
  const backlinks = world.backlinks.get(id) ?? [];
  const file = entity?.file ?? dialogue?.file ?? anchor?.scene ?? zone?.scene;
  const fields = entity ? Object.entries(entity).filter(([k]) => !HEADER_FIELDS.has(k) && !(type === "quest" && k === "steps")) : [];
  const inZone = zone ? Object.entries(world.manifest.anchors).filter(([, a]) => a.zone === id) : [];

  return (
    <div className="space-y-6">
      <div className="space-y-2">
        <div className="flex flex-wrap items-center gap-2">
          <Badge variant="outline">{TYPE_LABELS[type] ?? type}</Badge>
          {entity?.deprecated && <Badge variant="destructive">deprecado</Badge>}
        </div>
        <h1 className="text-2xl font-semibold tracking-tight">{entity?.display_name || id}</h1>
        <p className="font-mono text-sm text-muted-foreground">{id}</p>
        {entity?.description && <p className="max-w-prose">{entity.description}</p>}
        <div className="flex flex-wrap gap-2 pt-1">
          <GotoButton id={id} size="default" />
          {(anchor || zone) && (
            <Link href={`/map/?focus=${encodeURIComponent(id)}`} className={buttonVariants({ variant: "outline" })}>
              <MapIcon data-icon="inline-start" /> Ver en el mapa
            </Link>
          )}
          {file && (
            <a href={sourceUrl(file, world.content.commit)} target="_blank" rel="noreferrer" className={buttonVariants({ variant: "ghost" })}>
              <ExternalLinkIcon data-icon="inline-start" /> Ver fuente
            </a>
          )}
        </div>
      </div>

      {entity && type === "quest" && (
        <Section title="Pasos"><QuestSteps quest={entity} /></Section>
      )}

      {dialogue && (
        <Section title="Texto del diálogo">
          <pre className="overflow-x-auto whitespace-pre-wrap font-mono text-sm">{dialogue.text}</pre>
        </Section>
      )}

      {(anchor || zone) && (
        <Section title="Ubicación">
          <dl className="grid grid-cols-[auto_1fr] gap-x-4 gap-y-1.5 text-sm">
            {anchor && (<>
              <dt className="text-muted-foreground">Posición</dt><dd className="font-mono">{anchor.position.join(", ")}</dd>
              <dt className="text-muted-foreground">Tipo</dt><dd>{anchor.kind}</dd>
              <dt className="text-muted-foreground">Zona</dt><dd>{anchor.zone ? <EntityLink id={anchor.zone} /> : "—"}</dd>
            </>)}
            {zone && (<>
              <dt className="text-muted-foreground">Origen de la caja</dt><dd className="font-mono">{zone.aabb[0].join(", ")}</dd>
              <dt className="text-muted-foreground">Tamaño</dt><dd className="font-mono">{zone.aabb[1].join(" × ")}</dd>
            </>)}
            <dt className="text-muted-foreground">Escena</dt>
            <dd className="font-mono text-xs">{(anchor ?? zone).scene} · {(anchor ?? zone).node_path}</dd>
          </dl>
          {inZone.length > 0 && (
            <div className="mt-4 space-y-1">
              <div className="text-sm text-muted-foreground">Anchors en esta zona</div>
              {inZone.map(([aid]) => <div key={aid}><EntityLink id={aid} /></div>)}
            </div>
          )}
        </Section>
      )}

      {fields.length > 0 && (
        <Section title="Datos">
          <dl className="grid grid-cols-[auto_1fr] gap-x-6 gap-y-3 text-sm">
            {fields.map(([k, v]) => (
              <div key={k} className="contents">
                <dt className="text-muted-foreground">{k}</dt>
                <dd><ValueView value={v} /></dd>
              </div>
            ))}
          </dl>
        </Section>
      )}

      <div className="grid gap-6 md:grid-cols-2">
        <Section title={`Referenciado por (${backlinks.length})`}>
          {backlinks.length === 0 ? <Empty /> : (
            <ul className="space-y-1.5 text-sm">
              {backlinks.map((b) => (
                <li key={`${b.from}:${b.field}`} className="flex items-baseline justify-between gap-3">
                  <EntityLink id={b.from} /><span className="font-mono text-xs text-muted-foreground">{b.field}</span>
                </li>
              ))}
            </ul>
          )}
        </Section>
        <Section title={`Referencia a (${links.length})`}>
          {links.length === 0 ? <Empty /> : (
            <ul className="space-y-1.5 text-sm">
              {links.map((l) => (
                <li key={`${l.to}:${l.field}`} className="flex items-baseline justify-between gap-3">
                  <EntityLink id={l.to} /><span className="font-mono text-xs text-muted-foreground">{l.field}</span>
                </li>
              ))}
            </ul>
          )}
        </Section>
      </div>
    </div>
  );
}

function Section({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <Card className={cn("min-w-0")}>
      <CardHeader><CardTitle className="text-base">{title}</CardTitle></CardHeader>
      <CardContent>{children}</CardContent>
    </Card>
  );
}

const Empty = () => <p className="text-sm text-muted-foreground">Nada.</p>;
