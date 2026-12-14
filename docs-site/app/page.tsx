"use client";

import { useMemo, useState } from "react";
import { Badge } from "@/components/ui/badge";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { DataGate } from "@/components/data-gate";
import { GotoButton } from "@/components/goto-button";
import { LivePanel } from "@/components/live-panel";
import { useDevLink } from "@/components/providers";
import { EntityLink } from "@/components/value-view";
import { entityTypes, TYPE_LABELS, type World } from "@/lib/data";
import { matches } from "@/lib/search";
import type { QuestStep } from "@/lib/types";

export default function Home() {
  return <DataGate>{(world) => <Dashboard world={world} />}</DataGate>;
}

const STATUS_LABEL = { not_started: "sin empezar", in_progress: "en curso", done: "completa" } as const;

function Dashboard({ world }: { world: World }) {
  const { game } = useDevLink();
  const quests = Object.values(world.content.entities).filter((e) => e.type === "quest");

  return (
    <div className="space-y-8">
      <div className="grid gap-6 md:grid-cols-[minmax(0,2fr)_minmax(0,3fr)]">
        <LivePanel />
        <Card>
          <CardHeader>
            <CardTitle>Quests</CardTitle>
            <CardDescription>{game ? "Estado en vivo de la partida." : "Conectá el juego para ver el avance."}</CardDescription>
          </CardHeader>
          <CardContent className="space-y-3">
            {quests.length === 0 && <p className="text-sm text-muted-foreground">No hay quests.</p>}
            {quests.map((q) => {
              const live = game?.quest_status[q.id];
              const steps = (q.steps as QuestStep[]) ?? [];
              const current = live ? live.current : steps[0] && { step_id: steps[0].step_id, description: steps[0].description, anchor: steps[0].anchor };
              return (
                <div key={q.id} className="space-y-1.5 rounded-lg border p-3">
                  <div className="flex items-center gap-2">
                    <EntityLink id={q.id} />
                    {live && <Badge variant={live.status === "done" ? "secondary" : "default"}>{STATUS_LABEL[live.status]} · {live.done_steps}/{live.total_steps}</Badge>}
                  </div>
                  {current ? (
                    <div className="flex items-start justify-between gap-3 text-sm">
                      <p className="text-muted-foreground">
                        <span className="font-mono text-xs text-foreground">{current.step_id}</span>
                        {current.description && ` — ${current.description}`}
                      </p>
                      {current.anchor && <GotoButton id={current.anchor} size="xs" label="Ir" />}
                    </div>
                  ) : <p className="text-sm text-muted-foreground">Todos los pasos completos.</p>}
                </div>
              );
            })}
          </CardContent>
        </Card>
      </div>
      <Browser world={world} />
    </div>
  );
}

function Browser({ world }: { world: World }) {
  const types = entityTypes(world);
  const [type, setType] = useState<string | null>(null);
  const [query, setQuery] = useState("");

  const items = useMemo(
    () => Object.values(world.content.entities)
      .filter((e) => (!type || e.type === type) && matches(query, e.id, e.display_name, e.description))
      .sort((a, b) => a.id.localeCompare(b.id)),
    [world, type, query],
  );

  return (
    <section className="space-y-3">
      <div className="flex flex-wrap items-center gap-2">
        <h2 className="mr-2 text-lg font-semibold">Entidades</h2>
        {[null, ...types].map((t) => (
          <Badge key={t ?? "all"} variant={t === type ? "default" : "outline"} className="cursor-pointer" render={<button onClick={() => setType(t)} />}>
            {t ? (TYPE_LABELS[t] ?? t) : "Todas"}
          </Badge>
        ))}
        <Input className="ml-auto w-64" placeholder="Filtrar…" value={query} onChange={(e) => setQuery(e.target.value)} />
      </div>
      <div className="grid gap-2 sm:grid-cols-2 lg:grid-cols-3">
        {items.map((e) => (
          <div key={e.id} className="rounded-lg border p-3">
            <EntityLink id={e.id} />
            {e.description && <p className="mt-1 line-clamp-2 text-sm text-muted-foreground">{e.description}</p>}
          </div>
        ))}
        {items.length === 0 && <p className="text-sm text-muted-foreground">Sin resultados.</p>}
      </div>
      <p className="text-xs text-muted-foreground">
        {Object.keys(world.manifest.anchors).length} anchors · {Object.keys(world.manifest.zones).length} zonas · exportado del commit <code className="font-mono">{world.content.commit}</code>
      </p>
    </section>
  );
}
