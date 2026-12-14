"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect, useState } from "react";
import { MapIcon, SearchIcon, TriangleAlertIcon, HomeIcon } from "lucide-react";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { APP_NAME } from "@/lib/brand";
import { cn } from "@/lib/utils";
import { CommandPalette } from "./command-palette";
import { useDevLink, useWorld } from "./providers";

const NAV = [
  { href: "/", label: "Inicio", icon: HomeIcon },
  { href: "/map/", label: "Mapa", icon: MapIcon },
];

export function Shell({ children }: { children: React.ReactNode }) {
  const pathname = usePathname();
  const [open, setOpen] = useState(false);

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.key.toLowerCase() === "k" && (e.metaKey || e.ctrlKey)) {
        e.preventDefault();
        setOpen((o) => !o);
      }
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, []);

  return (
    <div className="flex min-h-screen flex-col">
      <header className="sticky top-0 z-30 flex items-center gap-4 border-b bg-background/90 px-4 py-2 backdrop-blur">
        <Link href="/" className="font-semibold tracking-tight">{APP_NAME}</Link>
        <nav className="flex gap-1">
          {NAV.map(({ href, label, icon: Icon }) => (
            <Link
              key={href}
              href={href}
              className={cn(
                "flex items-center gap-1.5 rounded-md px-2.5 py-1.5 text-sm text-muted-foreground hover:bg-muted hover:text-foreground",
                (href === "/" ? pathname === "/" : pathname.startsWith(href)) && "bg-muted text-foreground",
              )}
            >
              <Icon className="size-4" /> {label}
            </Link>
          ))}
        </nav>
        <div className="ml-auto flex items-center gap-3">
          <Button variant="outline" size="sm" onClick={() => setOpen(true)} className="w-56 justify-start text-muted-foreground">
            <SearchIcon data-icon="inline-start" /> Buscar…
            <kbd className="ml-auto rounded border px-1.5 text-[10px]">⌘K</kbd>
          </Button>
          <ConnectionBadge />
        </div>
      </header>
      <main className="mx-auto w-full max-w-6xl flex-1 p-4 md:p-6">{children}</main>
      <CommandPalette open={open} onOpenChange={setOpen} />
    </div>
  );
}

function ConnectionBadge() {
  const { status, hello, url } = useDevLink();
  const { world } = useWorld();
  const mismatch = status === "open" && hello && world && hello.commit !== world.content.commit;

  if (status === "open") {
    return (
      <div className="flex items-center gap-2">
        {mismatch && (
          <Badge variant="destructive" title={`El juego corre ${hello.commit}; la doc se exportó de ${world.content.commit}. Corré npm run export.`}>
            <TriangleAlertIcon className="size-3" /> desfasado
          </Badge>
        )}
        <Badge variant="secondary" className="gap-1.5">
          <span className="size-2 rounded-full bg-emerald-500" /> Juego conectado
        </Badge>
      </div>
    );
  }
  return (
    <Badge variant="outline" className="gap-1.5 text-muted-foreground" title={`Buscando el juego en ${url}`}>
      <span className={cn("size-2 rounded-full", status === "connecting" ? "animate-pulse bg-amber-500" : "bg-muted-foreground/50")} />
      {status === "connecting" ? "Conectando…" : "Sin juego"}
    </Badge>
  );
}
