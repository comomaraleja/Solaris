"use client";

import { Badge } from "@/components/ui/badge";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { useDevLink, useWorld } from "./providers";
import { EntityLink } from "./value-view";

/** Estado del juego en vivo: zona, posición, inventario y flags. */
export function LivePanel() {
  const { status, game, hello, url } = useDevLink();
  const { world } = useWorld();

  if (status !== "open" || !game) {
    return (
      <Card>
        <CardHeader>
          <CardTitle>Juego en vivo</CardTitle>
          <CardDescription>
            {status === "connecting" ? "Conectando…" : "No hay un juego conectado."}
          </CardDescription>
        </CardHeader>
        <CardContent className="space-y-2 text-sm text-muted-foreground">
          <p>Abrí el juego en debug (F5 en Godot) y esta página se conecta sola a <code className="font-mono">{url}</code>.</p>
          <p>Mientras tanto podés navegar la documentación; los botones “Ir in-game” se activan al conectar.</p>
        </CardContent>
      </Card>
    );
  }

  const inventory = Object.entries(game.inventory).filter(([, n]) => n > 0);
  const [x, y, z] = game.player.position;
  return (
    <Card>
      <CardHeader>
        <CardTitle>Juego en vivo</CardTitle>
        <CardDescription>
          commit <code className="font-mono">{hello?.commit}</code>{hello?.dirty && " (con cambios sin commitear)"}
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4 text-sm">
        <dl className="grid grid-cols-[auto_1fr] gap-x-4 gap-y-1.5">
          <dt className="text-muted-foreground">Zona</dt>
          <dd>{game.player.zone ? <EntityLink id={game.player.zone} /> : <span className="text-muted-foreground">ninguna</span>}</dd>
          <dt className="text-muted-foreground">Anchor cercano</dt>
          <dd>{game.player.anchor ? <EntityLink id={game.player.anchor} /> : "—"}</dd>
          <dt className="text-muted-foreground">Posición</dt>
          <dd className="font-mono">{x.toFixed(1)}, {y.toFixed(1)}, {z.toFixed(1)}</dd>
        </dl>
        <div>
          <div className="mb-1.5 text-muted-foreground">Inventario</div>
          {inventory.length === 0 ? <span className="text-muted-foreground">vacío</span> : (
            <div className="flex flex-wrap gap-1.5">
              {inventory.map(([id, n]) => (
                <Badge key={id} variant="secondary">{world?.content.entities[id]?.display_name ?? id} ×{n}</Badge>
              ))}
            </div>
          )}
        </div>
        <div>
          <div className="mb-1.5 text-muted-foreground">Flags</div>
          {game.flags.length === 0 ? <span className="text-muted-foreground">ninguno</span> : (
            <div className="flex flex-wrap gap-1.5">{game.flags.map((f) => <Badge key={f} variant="outline" className="font-mono">{f}</Badge>)}</div>
          )}
        </div>
      </CardContent>
    </Card>
  );
}
