"use client";

import { MapPinIcon } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Tooltip, TooltipContent, TooltipTrigger } from "@/components/ui/tooltip";
import { isLocatable } from "@/lib/data";
import { useDevLink, useWorld } from "./providers";

/** "Ir in-game": manda `goto` al juego. Deshabilitado si no hay conexión o el id no tiene ubicación. */
export function GotoButton({ id, size = "sm", label = "Ir in-game" }: { id: string; size?: "sm" | "xs" | "default"; label?: string }) {
  const { world } = useWorld();
  const { status, goto } = useDevLink();
  const locatable = !!world && isLocatable(world, id);
  const connected = status === "open";
  const reason = !locatable ? "Esto no tiene ubicación en el mundo." : !connected ? "El juego no está conectado." : null;

  const button = (
    <Button size={size} variant="secondary" disabled={!!reason} onClick={() => void goto(id)}>
      <MapPinIcon data-icon="inline-start" /> {label}
    </Button>
  );
  if (!reason) return button;
  return (
    <Tooltip>
      <TooltipTrigger render={<span tabIndex={0} />}>{button}</TooltipTrigger>
      <TooltipContent>{reason}</TooltipContent>
    </Tooltip>
  );
}
