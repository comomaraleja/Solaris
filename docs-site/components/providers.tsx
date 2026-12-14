"use client";

import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState } from "react";
import { toast } from "sonner";
import { TooltipProvider } from "@/components/ui/tooltip";
import { Toaster } from "@/components/ui/sonner";
import { loadWorld, type World } from "@/lib/data";
import { DevLinkClient, type Status } from "@/lib/devlink";
import type { GameState, Hello } from "@/lib/types";

// --- Datos exportados del proyecto (content.json + world_manifest.json) ---

interface DataValue {
  world: World | null;
  error: string | null;
  reload: () => Promise<void>;
}
const DataContext = createContext<DataValue | null>(null);

export function useWorld(): DataValue {
  const ctx = useContext(DataContext);
  if (!ctx) throw new Error("useWorld fuera de <Providers>");
  return ctx;
}

// --- Conexión con el juego (DevLink) ---

interface LinkValue {
  status: Status;
  hello: Hello | null;
  /** Último estado conocido del juego; null si no hay conexión. */
  game: GameState | null;
  /** Pide el estado al juego (se hace solo al conectar y cuando el juego avisa un cambio). */
  refresh: () => Promise<void>;
  /** Lleva al jugador a un id (anchor, zona, NPC o quest) y avisa el resultado. */
  goto: (id: string) => Promise<void>;
  url: string;
}
const LinkContext = createContext<LinkValue | null>(null);

export function useDevLink(): LinkValue {
  const ctx = useContext(LinkContext);
  if (!ctx) throw new Error("useDevLink fuera de <Providers>");
  return ctx;
}

const DEFAULT_URL = process.env.NEXT_PUBLIC_DEVLINK_URL ?? "ws://127.0.0.1:8765";

export function Providers({ children }: { children: React.ReactNode }) {
  // Datos
  const [world, setWorld] = useState<World | null>(null);
  const [error, setError] = useState<string | null>(null);
  const reload = useCallback(async () => {
    try {
      setWorld(await loadWorld());
      setError(null);
    } catch (e) {
      setError(e instanceof Error ? e.message : String(e));
    }
  }, []);
  useEffect(() => {
    let cancelled = false;
    loadWorld().then(
      (w) => { if (!cancelled) { setWorld(w); setError(null); } },
      (e) => { if (!cancelled) setError(e instanceof Error ? e.message : String(e)); },
    );
    return () => { cancelled = true; };
  }, []);

  // DevLink. El cliente se crea en el navegador (no durante el prerender del export).
  const clientRef = useRef<DevLinkClient | null>(null);
  const [status, setStatus] = useState<Status>("closed");
  const [hello, setHello] = useState<Hello | null>(null);
  const [game, setGame] = useState<GameState | null>(null);

  const refresh = useCallback(async () => {
    const client = clientRef.current;
    if (!client || client.status !== "open") return;
    try {
      setGame(await client.inspect());
    } catch {
      /* si falla, llega el próximo evento */
    }
  }, []);

  useEffect(() => {
    const client = new DevLinkClient(DEFAULT_URL);
    clientRef.current = client;
    const offs = [
      client.on("status", (s: Status) => {
        setStatus(s);
        if (s !== "open") { setHello(null); setGame(null); }
      }),
      client.on("hello", (h: Hello) => { setHello(h); void refresh(); }),
      client.on("state", (s: GameState) => setGame(s)),
      // Los cambios de zona no traen el estado completo: lo pedimos.
      client.on("zone_entered", () => void refresh()),
      client.on("zone_exited", () => void refresh()),
    ];
    client.connect();
    return () => { offs.forEach((off) => off()); client.close(); };
  }, [refresh]);

  const goto = useCallback(async (id: string) => {
    const client = clientRef.current;
    if (!client) return;
    try {
      await client.goto(id);
      toast.success(`Llevé al jugador a ${id}`);
      void refresh();
    } catch (e) {
      toast.error(e instanceof Error ? e.message : String(e));
    }
  }, [refresh]);

  const link = useMemo<LinkValue>(
    () => ({ status, hello, game, refresh, goto, url: DEFAULT_URL }),
    [status, hello, game, refresh, goto],
  );

  return (
    <DataContext.Provider value={{ world, error, reload }}>
      <LinkContext.Provider value={link}>
        <TooltipProvider>{children}</TooltipProvider>
        <Toaster theme="dark" position="bottom-right" />
      </LinkContext.Provider>
    </DataContext.Provider>
  );
}
